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

    input  logic        avalon_read,
    input  logic        avalon_write,
    output logic        avalon_waitrequest,
    input  logic [31:0] avalon_address,
    input  logic [31:0] avalon_writedata,
    input  logic [3:0]  avalon_byteenable,
    output logic        avalon_readdatavalid,
    output logic        avalon_writeresponsevalid,
    output logic [31:0] avalon_readdata,
    output logic [1:0]  avalon_response
);

    logic ctrl_reset, ctrl_start, ctrl_clear;
    logic signed [15:0] hw_x_in;
    logic [11:0] hw_delay_tap;
    logic signed [15:0] hw_twiddle_real, hw_twiddle_imag;
    logic sw_valid_in;

    logic fsm_busy, fsm_done;
    logic fifo_wr_en, fifo_full, fifo_empty, fifo_rd_en;
    logic [31:0] fifo_wr_data, fifo_rd_data;

    dsp_regs_wrapper u_regs (
        .i_clk(clk),
        .i_rst(rst),

        .avalon_read(avalon_read),
        .avalon_write(avalon_write),
        .avalon_waitrequest(avalon_waitrequest),
        .avalon_address(avalon_address),
        .avalon_writedata(avalon_writedata),
        .avalon_byteenable(avalon_byteenable),
        .avalon_readdatavalid(avalon_readdatavalid),
        .avalon_writeresponsevalid(avalon_writeresponsevalid),
        .avalon_readdata(avalon_readdata),
        .avalon_response(avalon_response),

        .hw_busy(fsm_busy),
        .hw_done(fsm_done),
        .fifo_rd_data(fifo_rd_data),
        .fifo_rd_en(fifo_rd_en),

        .ctrl_reset(ctrl_reset),
        .ctrl_start(ctrl_start),
        .ctrl_clear(ctrl_clear),
        .hw_x_in(hw_x_in),
        .hw_delay_tap(hw_delay_tap),
        .hw_twiddle_real(hw_twiddle_real),
        .hw_twiddle_imag(hw_twiddle_imag),
        .sw_valid_in(sw_valid_in)
    );

    logic [RAM_ADDR_W-1:0] ram_addr_cnt;
    logic [47:0] ram_rd_data;

    ram1 #(.DATA_WIDTH(48), .ADDR_WIDTH(RAM_ADDR_W), .DEPTH(RAM_DEPTH)) u_ram (
        .i_clk(clk),
        .i_wr_en_0(1'b0), .i_wr_addr_0(8'b0), .i_wr_data_0(48'b0),
        .i_wr_en_1(1'b0), .i_wr_addr_1(8'b0), .i_wr_data_1(48'b0),
        .i_rd_addr(ram_addr_cnt), .o_rd_data(ram_rd_data)
    );

    localparam [1:0] IDLE = 2'd0, PROCESS = 2'd1, WAIT_PIPE = 2'd2, DONE = 2'd3;
    logic [1:0] state;
    logic [3:0] flush_cnt;

    logic ctrl_start_r;
    wire  ctrl_start_pulse = ctrl_start & ~ctrl_start_r;

    always_ff @(posedge clk) begin
        ctrl_start_r <= ctrl_start;
    end

    // state
    always_ff @(posedge clk) begin
        if (rst || ctrl_reset) begin
            state <= IDLE;
        end else begin
            case (state)
                IDLE:      if (ctrl_start_pulse) state <= PROCESS;
                PROCESS:   if (ram_addr_cnt == RAM_DEPTH-1) state <= WAIT_PIPE;
                WAIT_PIPE: if (flush_cnt == 4'd3) state <= DONE;
                DONE:      state <= IDLE;
                default:   state <= IDLE;
            endcase
        end
    end

    // ram_addr_cnt
    always_ff @(posedge clk) begin
        if (rst || ctrl_reset) begin
            ram_addr_cnt <= '0;
        end else if (state == PROCESS && ram_addr_cnt != RAM_DEPTH-1) begin
            ram_addr_cnt <= ram_addr_cnt + 1'b1;
        end
    end

    // flush_cnt
    always_ff @(posedge clk) begin
        if (rst || ctrl_reset) begin
            flush_cnt <= '0;
        end else if (state == PROCESS && ram_addr_cnt == RAM_DEPTH-1) begin
            flush_cnt <= '0;
        end else if (state == WAIT_PIPE && flush_cnt != 4'd3) begin
            flush_cnt <= flush_cnt + 4'd1;
        end
    end

    // fsm_done
    always_ff @(posedge clk) begin
        if (rst || ctrl_reset) begin
            fsm_done <= 1'b0;
        end else if (ctrl_start_pulse) begin
            fsm_done <= 1'b0;
        end else if (state == DONE) begin
            fsm_done <= 1'b1;
        end
    end

    assign fsm_busy = (state != IDLE);

    logic pipeline_valid_in;
    logic signed [15:0] pipeline_x_in;
    assign pipeline_valid_in = fsm_busy ? (state == PROCESS) : sw_valid_in;
    assign pipeline_x_in     = fsm_busy ? $signed(ram_rd_data[15:0]) : hw_x_in;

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
        .y_real(y_real), .y_imag(y_imag),
        .valid_out(valid_out)
    );

    assign fifo_wr_en   = valid_out && (state == WAIT_PIPE || state == DONE || state == PROCESS);
    assign fifo_wr_data = {y_imag, y_real};

    fifo1 #(.DATA_WIDTH(32), .DEPTH(FIFO_DEPTH), .ADDR_WIDTH(FIFO_ADDR_W)) u_fifo (
        .i_clk(clk),
        .rst(rst || ctrl_reset),
        .i_wr_en(fifo_wr_en), .i_wr_data(fifo_wr_data),
        .o_full(fifo_full),
        .i_rd_en(fifo_rd_en), .o_rd_data(fifo_rd_data),
        .o_empty(fifo_empty)
    );

endmodule