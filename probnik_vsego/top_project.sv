`timescale 1ns / 1ps

module top_project #(
    parameter int DATA_W     = 16,
    parameter int COEF_W     = 16,
    parameter int MAX_DEPTH  = 4096,
    parameter int ACC_W      = 36,
    parameter int RAM_DEPTH  = 256,
    parameter int RAM_ADDR_W = 8,
    parameter int FIFO_DEPTH = 256,
    parameter int FIFO_ADDR_W= 8
)(
    input  logic        clk,
    input  logic        rst,
    
    // ==========================================
    // ИНТЕРФЕЙС AXI4-LITE (от микроконтроллера)
    // ==========================================
    // Write Address Channel
    input  logic        awvalid,
    input  logic [31:0] awaddr,
    input  logic [2:0]  awprot,
    output logic        awready,

    // Write Data Channel
    input  logic        wvalid,
    input  logic [31:0] wdata,
    input  logic [3:0]  wstrb,
    output logic        wready,

    // Write Response Channel
    input  logic        bready,
    output logic        bvalid,
    output logic [1:0]  bresp,

    // Read Address Channel
    input  logic        arvalid,
    input  logic [31:0] araddr,
    input  logic [2:0]  arprot,
    output logic        arready,

    // Read Data Channel
    input  logic        rready,
    output logic [31:0] rdata,
    output logic [1:0]  rresp,
    output logic        rvalid
);

    // ==========================================
    // ВНУТРЕННИЕ СИГНАЛЫ
    // ==========================================
    logic ctrl_reset, ctrl_start, ctrl_clear;
    logic signed [15:0] hw_x_in;        // <-- ИСПРАВЛЕНО: добавлено signed
    logic [11:0] hw_delay_tap;
    logic signed [15:0] hw_twiddle_real, hw_twiddle_imag;
    logic sw_valid_in;
    
    logic fsm_busy, fsm_done;
    logic fifo_wr_en, fifo_full, fifo_empty, fifo_rd_en;
    logic [31:0] fifo_wr_data, fifo_rd_data;

    // ==========================================
    // 1. РЕГИСТРОВОЕ ПРОСТРАНСТВО (SystemRDL)
    // ==========================================
    dsp_regs_wrapper u_regs (
        .i_clk(clk), 
        .i_rst(rst),
        
        // AXI4-Lite порты
        .i_awvalid(awvalid), .i_awaddr(awaddr), .i_awprot(awprot), .o_awready(awready),
        .i_wvalid(wvalid),   .i_wdata(wdata),   .i_wstrb(wstrb),   .o_wready(wready),
        .i_bready(bready),   .o_bvalid(bvalid), .o_bresp(bresp),
        .i_arvalid(arvalid), .i_araddr(araddr), .i_arprot(arprot), .o_arready(arready),
        .i_rready(rready),   .o_rdata(rdata),   .o_rresp(rresp),   .o_rvalid(rvalid),

        // Аппаратные сигналы (управление от софта)
        .ctrl_reset(ctrl_reset), 
        .ctrl_start(ctrl_start), 
        .ctrl_clear(ctrl_clear),
        .hw_x_in(hw_x_in), 
        .hw_valid_pulse(sw_valid_in), 
        .hw_delay_tap(hw_delay_tap),
        .hw_twiddle_real(hw_twiddle_real), 
        .hw_twiddle_imag(hw_twiddle_imag),

        // Аппаратные сигналы (статусы)
        .hw_busy(fsm_busy), 
        .hw_done(fsm_done),

        // FIFO
        .fifo_rd_data(fifo_rd_data), 
        .fifo_rd_en(fifo_rd_en)
    );

    // ==========================================
    // 2. ПАМЯТЬ
    // ==========================================
    logic [RAM_ADDR_W-1:0] ram_addr_cnt;
    logic [47:0] ram_rd_data;

    ram1 #(
        .DATA_WIDTH(48), .ADDR_WIDTH(RAM_ADDR_W), .DEPTH(RAM_DEPTH)
    ) u_ram (
        .i_clk(clk),
        .i_wr_en_0(1'b0), .i_wr_addr_0(8'b0), .i_wr_data_0(48'b0),
        .i_wr_en_1(1'b0), .i_wr_addr_1(8'b0), .i_wr_data_1(48'b0),
        .i_rd_addr(ram_addr_cnt),
        .o_rd_data(ram_rd_data)
    );

    // ==========================================
    // 3. АВТОМАТ УПРАВЛЕНИЯ (FSM)
    // ==========================================
    typedef enum logic [1:0] {IDLE, PROCESS, WAIT_PIPE, DONE} state_t;
    state_t state;
    logic [3:0] flush_cnt;

    logic ctrl_start_r;
    wire ctrl_start_pulse = ctrl_start & ~ctrl_start_r;
    always_ff @(posedge clk) ctrl_start_r <= ctrl_start;

    always_ff @(posedge clk) begin
        if (rst || ctrl_reset) begin
            state        <= IDLE;
            ram_addr_cnt <= 0;
            flush_cnt    <= 0;
            fsm_done     <= 0;
        end else begin
            case (state)
                IDLE: begin
                    fsm_done <= 0;
                    if (ctrl_start_pulse) state <= PROCESS;
                end
                PROCESS: begin
                    if (ram_addr_cnt == RAM_DEPTH - 1) begin
                        state <= WAIT_PIPE;
                        flush_cnt <= 0;
                    end else begin
                        ram_addr_cnt <= ram_addr_cnt + 1;
                    end
                end
                WAIT_PIPE: begin
                    if (flush_cnt == 3) state <= DONE;
                    else flush_cnt <= flush_cnt + 1;
                end
                DONE: begin
                    fsm_done <= 1;
                    state    <= IDLE; 
                end
            endcase
        end
    end

    assign fsm_busy = (state != IDLE);

    // Мультиплексор источников данных (автомат или софт)
    logic pipeline_valid_in;
    logic signed [15:0] pipeline_x_in;
    
    assign pipeline_valid_in = fsm_busy ? (state == PROCESS) : sw_valid_in;
    // <-- ИСПРАВЛЕНО: явное приведение к signed для 16-битного куска из RAM
    assign pipeline_x_in     = fsm_busy ? $signed(ram_rd_data[15:0]) : hw_x_in;

    // ==========================================
    // 4. СХЕМА ОБРАБОТКИ (DSP PIPELINE)
    // ==========================================
    logic signed [15:0] y_real, y_imag;
    logic valid_out;

    dsp_pipeline #(
        .DATA_W(DATA_W), .COEF_W(COEF_W), .MAX_DEPTH(MAX_DEPTH), 
        .ACC_W(ACC_W), .ADDR_W(12)
    ) u_dsp (
        .clk(clk),
        .rst(rst || ctrl_reset),
        .valid_in(pipeline_valid_in),
        .clear(ctrl_clear || (state == IDLE && ctrl_start_pulse)),
        .x_in(pipeline_x_in),
        .delay_tap(hw_delay_tap),
        .twiddle_real(hw_twiddle_real),
        .twiddle_imag(hw_twiddle_imag),
        .y_real(y_real),
        .y_imag(y_imag),
        .valid_out(valid_out)
    );

    // ==========================================
    // 5. FIFO 
    // ==========================================
    assign fifo_wr_en   = valid_out && (state == WAIT_PIPE || state == DONE || state == PROCESS);
    assign fifo_wr_data = {y_imag, y_real};

    fifo1 #(
        .DATA_WIDTH(32), .DEPTH(FIFO_DEPTH), .ADDR_WIDTH(FIFO_ADDR_W)
    ) u_fifo (
        .i_clk(clk),
        .rst(rst || ctrl_reset),
        .i_wr_en(fifo_wr_en), .i_wr_data(fifo_wr_data),
        .o_full(fifo_full),
        .i_rd_en(fifo_rd_en), .o_rd_data(fifo_rd_data),
        .o_empty(fifo_empty)
    );

endmodule