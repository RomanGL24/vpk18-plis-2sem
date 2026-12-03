`timescale 1ns / 1ps
import dsp_regs_pkg::*;

module dsp_regs_wrapper #(
    parameter int DATA_WIDTH = 32,
    parameter int ADDR_WIDTH = 32
)(
    input  logic        i_clk,
    input  logic        i_rst,

    // AXI4-Lite
    input  logic                     i_awvalid, input  logic [ADDR_WIDTH-1:0] i_awaddr,
    input  logic [2:0]               i_awprot,  output logic o_awready,
    input  logic                     i_wvalid,  input  logic [DATA_WIDTH-1:0] i_wdata,
    input  logic [DATA_WIDTH/8-1:0]  i_wstrb,   output logic o_wready,
    input  logic                     i_bready,  output logic o_bvalid, output logic [1:0] o_bresp,
    input  logic                     i_arvalid, input  logic [ADDR_WIDTH-1:0] i_araddr,
    input  logic [2:0]               i_arprot,  output logic o_arready,
    input  logic                     i_rready,  output logic [DATA_WIDTH-1:0] o_rdata,
    output logic [1:0]               o_rresp,   output logic o_rvalid,

    // Аппаратные сигналы (в DSP)
    output logic                     ctrl_reset, ctrl_start, ctrl_clear,
    output logic signed [15:0]       hw_x_in,
    output logic                     hw_valid_pulse, 
    output logic [11:0]              hw_delay_tap,
    output logic signed [15:0]       hw_twiddle_real, hw_twiddle_imag,

    input  logic                     hw_busy, hw_done,
    input  logic [31:0]              fifo_rd_data, 
    output logic                     fifo_rd_en
);

    axi4lite_intf #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) axi4lite_if();

    always_comb begin
        axi4lite_if.AWVALID = i_awvalid;
        axi4lite_if.AWADDR  = i_awaddr;
        axi4lite_if.AWPROT  = i_awprot;
        o_awready = axi4lite_if.AWREADY;

        axi4lite_if.WVALID  = i_wvalid;
        axi4lite_if.WDATA   = i_wdata;
        axi4lite_if.WSTRB   = i_wstrb;
        o_wready = axi4lite_if.WREADY;

        axi4lite_if.BREADY  = i_bready;
        o_bvalid = axi4lite_if.BVALID;
        o_bresp  = axi4lite_if.BRESP;

        axi4lite_if.ARVALID = i_arvalid;
        axi4lite_if.ARADDR  = i_araddr;
        axi4lite_if.ARPROT  = i_arprot;
        o_arready = axi4lite_if.ARREADY;

        axi4lite_if.RREADY  = i_rready;
        o_rdata  = axi4lite_if.RDATA;
        o_rresp  = axi4lite_if.RRESP;
        o_rvalid = axi4lite_if.RVALID;
    end

    dsp_regs_pkg::dsp_regs__in_t  hwif_in;
    dsp_regs_pkg::dsp_regs__out_t hwif_out;

    // Детектор чтения FIFO (по адресу 0x14)
    logic fifo_pop;
    assign fifo_pop = i_arvalid && o_arready && (i_araddr[7:0] == 8'h14);
    
    always_ff @(posedge i_clk) begin
        if (i_rst) fifo_rd_en <= 1'b0;
        else       fifo_rd_en <= fifo_pop;
    end

    // Аппаратная часть -> Регистры
    always_comb begin
        hwif_in.Version.VALUE.next = 32'h01000000; 
        hwif_in.STATUS.READY.next  = ~hw_busy;
        hwif_in.STATUS.BUSY.next   =  hw_busy;
        hwif_in.STATUS.DONE.next   =  hw_done;

        if (fifo_pop) begin
            hwif_in.REG_DATA.RE.next = fifo_rd_data[15:0];
            hwif_in.REG_DATA.IM.next = fifo_rd_data[31:16];
        end else begin
            hwif_in.REG_DATA.RE.next = hwif_out.REG_DATA.RE.value;
            hwif_in.REG_DATA.IM.next = hwif_out.REG_DATA.IM.value;
        end
    end

    // ==========================================
    // ТЕНЕВЫЕ РЕГИСТРЫ (Shadow Registers)
    // ==========================================
    logic signed [15:0] dsp_x_in;
    logic [11:0]        dsp_delay_tap;
    logic signed [15:0] dsp_twiddle_real, dsp_twiddle_imag;
    logic               dsp_ctrl_reset, dsp_ctrl_start, dsp_ctrl_clear;

    always_ff @(posedge i_clk) begin
        if (i_rst) begin
            dsp_x_in         <= 0;
            dsp_delay_tap    <= 0;
            dsp_twiddle_real <= 0;
            dsp_twiddle_imag <= 0;
            dsp_ctrl_reset   <= 0;
            dsp_ctrl_start   <= 0;
            dsp_ctrl_clear   <= 0;
        end else begin
            // 1. Прямые записи (когда SW пишет прямо в 0x08, 0x0C и т.д.)
            if (hwif_out.X_IN.SAMPLE.swmod)
                dsp_x_in <= $signed(hwif_out.X_IN.SAMPLE.value);
                
            if (hwif_out.DELAY_TAP.TAP.swmod)
                dsp_delay_tap <= hwif_out.DELAY_TAP.TAP.value;

            if (hwif_out.TWIDDLE.REAL.swmod)
                dsp_twiddle_real <= $signed(hwif_out.TWIDDLE.REAL.value);
            if (hwif_out.TWIDDLE.IMAG.swmod)
                dsp_twiddle_imag <= $signed(hwif_out.TWIDDLE.IMAG.value);

            if (hwif_out.CONTROL.SOFT_RST.swmod)
                dsp_ctrl_reset <= hwif_out.CONTROL.SOFT_RST.value;
            if (hwif_out.CONTROL.START.swmod)
                dsp_ctrl_start <= hwif_out.CONTROL.START.value;
            if (hwif_out.CONTROL.CLEAR.swmod)
                dsp_ctrl_clear <= hwif_out.CONTROL.CLEAR.value;

            // 2. Косвенные записи (срабатывают по импульсу от REG_RW)
            if (hwif_out.REG_RW.TRIGGER.value) begin
                case (hwif_out.REG_ADDR.ADDR.value)
                    32'h08: dsp_x_in         <= $signed(hwif_out.REG_DATA.RE.value);
                    32'h0C: dsp_delay_tap    <= hwif_out.REG_DATA.RE.value[11:0];
                    32'h10: begin
                        dsp_twiddle_real <= $signed(hwif_out.REG_DATA.RE.value);
                        dsp_twiddle_imag <= $signed(hwif_out.REG_DATA.IM.value);
                    end
                    32'h20: begin
                        dsp_ctrl_reset   <= hwif_out.REG_DATA.RE.value[0];
                        dsp_ctrl_start   <= hwif_out.REG_DATA.RE.value[1];
                        dsp_ctrl_clear   <= hwif_out.REG_DATA.RE.value[2];
                    end
                    default: ;
                endcase
            end
        end
    end

    // Регистры -> Аппаратная часть (DSP)
    assign ctrl_reset      = dsp_ctrl_reset;
    assign ctrl_start      = dsp_ctrl_start;
    assign ctrl_clear      = dsp_ctrl_clear;
    assign hw_x_in         = dsp_x_in;
    assign hw_delay_tap    = dsp_delay_tap;
    assign hw_twiddle_real = dsp_twiddle_real;
    assign hw_twiddle_imag = dsp_twiddle_imag;
    
    // Импульс валидности генерируется ТОЛЬКО при прямой записи в X_IN
    assign hw_valid_pulse  = hwif_out.X_IN.SAMPLE.swmod; 

    dsp_regs u_regs (
        .clk     (i_clk),
        .rst     (i_rst),
        .s_axil  (axi4lite_if),
        .hwif_in (hwif_in),
        .hwif_out(hwif_out)
    );

endmodule