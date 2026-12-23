`timescale 1ns / 1ps

// dsp_regs_wrapper.sv — модуль-обертка над сгенерированным PeakRDL
// регистровым пространством dsp_regs (Avalon CPUIF, flattened).
// Согласует Avalon-MM интерфейс топ-уровня СФ-блока с сигналами
// вычислительного ядра (фильтр Герцеля) через hwif_in/hwif_out.
// Чтение REG_DATA (0x14) маршрутизируется на выходное FIFO.
//
// Примечание: поля PeakRDL-блока не имеют синхронного сброса
// (без resetsignal), поэтому до первой записи их значения равны X.
// Чтобы X не «завис» в управляющей логике FSM, значения контрольных
// сигналов маскируются: X и Z трактуются как 0.

module dsp_regs_wrapper (
    input  logic        i_clk,
    input  logic        i_rst,

    input  logic        avalon_read,
    input  logic        avalon_write,
    output logic        avalon_waitrequest,
    input  logic [31:0] avalon_address,
    input  logic [31:0] avalon_writedata,
    input  logic [3:0]  avalon_byteenable,
    output logic        avalon_readdatavalid,
    output logic        avalon_writeresponsevalid,
    output logic [31:0] avalon_readdata,
    output logic [1:0]  avalon_response,

    input  logic        hw_busy,
    input  logic        hw_done,
    input  logic [31:0] fifo_rd_data,
    output logic        fifo_rd_en,

    output logic        ctrl_reset,
    output logic        ctrl_start,
    output logic        ctrl_clear,
    output logic [15:0] hw_x_in,
    output logic [11:0] hw_delay_tap,
    output logic signed [15:0] hw_twiddle_real,
    output logic signed [15:0] hw_twiddle_imag,
    output logic        sw_valid_in
);

    dsp_regs_pkg::dsp_regs_map__in_t  hwif_in;
    dsp_regs_pkg::dsp_regs_map__out_t hwif_out;

    // HW-статус: устройство готово, работает, закончило
    assign hwif_in.STATUS.ready.next  = ~hw_busy;
    assign hwif_in.STATUS.busy.next   =  hw_busy;
    assign hwif_in.STATUS.done.next   =  hw_done;
    assign hwif_in.STATUS.unused.next = '0;

    // Версия ip-блока (SW-чтение)
    assign hwif_in.Version.version.next = 32'h0100_0000;

    // Чтение REG_DATA (0x14) отдаёт данные выходного FIFO
    assign hwif_in.REG_DATA.re_part.next = fifo_rd_data[15:0];
    assign hwif_in.REG_DATA.im_part.next = fifo_rd_data[31:16];

    dsp_regs u_dsp_regs (
        .clk(i_clk),
        .rst(i_rst),
        .avalon_read(avalon_read),
        .avalon_write(avalon_write),
        .avalon_waitrequest(avalon_waitrequest),
        .avalon_address(avalon_address[5:2]),
        .avalon_writedata(avalon_writedata),
        .avalon_byteenable(avalon_byteenable),
        .avalon_readdatavalid(avalon_readdatavalid),
        .avalon_writeresponsevalid(avalon_writeresponsevalid),
        .avalon_readdata(avalon_readdata),
        .avalon_response(avalon_response),
        .hwif_in(hwif_in),
        .hwif_out(hwif_out)
    );

    // --- маскировка X/Z -> 0 ---
    logic ctrl_reset_raw, ctrl_start_raw, ctrl_clear_raw;
    logic [15:0] hw_x_in_raw;
    logic [11:0] hw_delay_tap_raw;
    logic [15:0] hw_tw_real_raw, hw_tw_imag_raw;

    assign ctrl_reset_raw  = hwif_out.Reset.reset.value[0]  | hwif_out.CONTROL.reset.value;
    assign ctrl_start_raw  = hwif_out.CONTROL.start.value;
    assign ctrl_clear_raw  = hwif_out.CONTROL.clear.value;
    assign hw_x_in_raw     = hwif_out.X_IN.x_in.value;
    assign hw_delay_tap_raw= hwif_out.DELAY_TAP.delay_tap.value;
    assign hw_tw_real_raw  = hwif_out.TWIDDLE.twiddle_real.value;
    assign hw_tw_imag_raw  = hwif_out.TWIDDLE.twiddle_imag.value;

    always_comb begin
        ctrl_reset = (ctrl_reset_raw === 1'b1);
        ctrl_start = (ctrl_start_raw === 1'b1);
        ctrl_clear = (ctrl_clear_raw === 1'b1);
        hw_x_in    = (hw_x_in_raw === 'x) ? '0 : hw_x_in_raw;
        hw_delay_tap = (hw_delay_tap_raw === 'x) ? '0 : hw_delay_tap_raw;
        hw_twiddle_real = (hw_tw_real_raw === 'x) ? '0 : $signed(hw_tw_real_raw);
        hw_twiddle_imag = (hw_tw_imag_raw === 'x) ? '0 : $signed(hw_tw_imag_raw);
        sw_valid_in = 1'b0;
    end

    // чтение 0x14 -> разрешение чтения выходного FIFO
    assign fifo_rd_en = avalon_read && (avalon_address == 32'h14) && !avalon_waitrequest;

endmodule