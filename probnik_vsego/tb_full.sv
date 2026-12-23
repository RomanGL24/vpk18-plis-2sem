`timescale 1ns / 1ps
// Полный сценарий верификации для отчёта ЛР2: конфигурация регистров,
// запуск, ожидание DONE, чтение результата и запись sim_output.txt.
module tb_full;
    logic clk = 1'b0, rst = 1'b1;
    always #5 clk = ~clk;

    logic [31:0] a_addr, a_wdata;
    logic [3:0]  a_be = 4'hF;
    logic a_read = 0, a_write = 0;
    logic a_waitrequest, a_readdatavalid, a_writeresponsevalid;
    logic [31:0] a_readdata;
    logic [1:0]  a_response;

    top_project u_dut (
        .clk(clk), .rst(rst),
        .avalon_read(a_read), .avalon_write(a_write),
        .avalon_waitrequest(a_waitrequest),
        .avalon_address(a_addr), .avalon_writedata(a_wdata),
        .avalon_byteenable(a_be),
        .avalon_readdatavalid(a_readdatavalid),
        .avalon_writeresponsevalid(a_writeresponsevalid),
        .avalon_readdata(a_readdata), .avalon_response(a_response)
    );

    logic signed [15:0] stim [0:255];
    logic [31:0] cfg [0:3];

    task automatic wr(input [31:0] addr, input [31:0] data);
        @(posedge clk);
        a_addr <= addr; a_wdata <= data; a_write <= 1;
        @(posedge clk);
        while (a_waitrequest) @(posedge clk);
        a_write <= 0;
        @(posedge clk);
    endtask

    task automatic rd(input [31:0] addr, output [31:0] data);
        @(posedge clk);
        a_addr <= addr; a_read <= 1;
        @(posedge clk);
        while (a_waitrequest) @(posedge clk);
        a_read <= 0;
        while (!a_readdatavalid) @(posedge clk);
        data = a_readdata;
        @(posedge clk);
    endtask

    logic signed [15:0] y_real_cap, y_imag_cap;
    logic signed [35:0] acc_real_cap, acc_imag_cap;
    logic capture_en = 1'b0;
    always_ff @(posedge clk) begin
        if (capture_en && u_dut.u_dsp.valid_out) begin
            y_real_cap   <= u_dut.u_dsp.y_real;
            y_imag_cap   <= u_dut.u_dsp.y_imag;
            acc_real_cap <= u_dut.u_dsp.accum_real;
            acc_imag_cap <= u_dut.u_dsp.accum_imag;
        end
    end

    logic [31:0] rdv;
    integer fout, i;
    initial begin
        $readmemh("stimulus.mem", stim);
        $readmemh("config.mem", cfg);

        rst = 1'b1;
        repeat (20) @(posedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        // заполнение RAM напрямую (как в test_bench_prob.sv)
        for (i = 0; i < 256; i = i + 1)
            u_dut.u_ram.mem[i] = {32'b0, stim[i]};
        for (i = 0; i < 4096; i = i + 1)
            u_dut.u_dsp.u_shift_reg.shift_pipe[i] = '0;
        for (i = 0; i < 256; i = i + 1)
            u_dut.u_fifo.mem[i] = '0;

        fout = $fopen("sim_output.txt", "w");

        wr(32'h0C, cfg[0]);                       // DELAY_TAP
        wr(32'h10, {cfg[1][15:0], cfg[2][15:0]}); // TWIDDLE: [31:16]=imag, [15:0]=real
        wr(32'h20, 32'h2);                        // CONTROL.START

        capture_en <= 1'b1;
        @(posedge clk);

        // ждём DONE в STATUS
        rd(32'h24, rdv);
        $display("[TB] STATUS initial: %h", rdv);
        while (!rdv[2]) begin
            rd(32'h24, rdv);
        end
        $display("[TB] DONE seen, STATUS=%h", rdv);

        repeat (10) @(posedge clk);
        capture_en <= 1'b0;

        $fdisplay(fout, "%0d %0d %0d %0d %0d",
                  cfg[3], $signed(acc_real_cap), $signed(acc_imag_cap),
                  $signed(y_real_cap), $signed(y_imag_cap));
        $fclose(fout);
        $display("[TB] DONE. bin=%0d acc=(%0d,%0d) y=(%0d,%0d)",
                 cfg[3], $signed(acc_real_cap), $signed(acc_imag_cap),
                 $signed(y_real_cap), $signed(y_imag_cap));
        $finish;
    end

    initial begin
        #2_000_000;
        $display("[TB] TIMEOUT");
        $finish;
    end
endmodule