`timescale 1ns / 1ps

module tb_top_project;
    // ---------- clock / reset ----------
    logic clk = 0;
    logic rst = 1;
    always #5 clk = ~clk;      // 100 MHz

    // ---------- AXI-Lite ----------
    logic        awvalid = 0;
    logic [31:0] awaddr  = 0;
    logic [2:0]  awprot  = 0;
    logic        awready;
    logic        wvalid  = 0;
    logic [31:0] wdata   = 0;
    logic [3:0]  wstrb   = 0;
    logic        wready;
    logic        bready  = 0;
    logic        bvalid;
    logic [1:0]  bresp;
    logic        arvalid = 0;
    logic [31:0] araddr  = 0;
    logic [2:0]  arprot  = 0;
    logic        arready;
    logic        rready  = 0;
    logic [31:0] rdata;
    logic [1:0]  rresp;
    logic        rvalid;

    // ---------- DUT ----------
    top_project u_dut (
        .clk(clk), .rst(rst),
        .awvalid(awvalid), .awaddr(awaddr), .awprot(awprot), .awready(awready),
        .wvalid(wvalid),   .wdata(wdata),   .wstrb(wstrb),   .wready(wready),
        .bready(bready),   .bvalid(bvalid), .bresp(bresp),
        .arvalid(arvalid), .araddr(araddr), .arprot(arprot), .arready(arready),
        .rready(rready),   .rdata(rdata),   .rresp(rresp),   .rvalid(rvalid)
    );

    // ---------- параметры ----------
    localparam int N = 256;
    localparam int SHIFT_DEPTH = 4096;

    logic signed [15:0] stim  [0:N-1];
    logic [31:0]        cfg   [0:3];   // delay_tap, tw_re, tw_im, bin_k
    integer fout, i;

    // ---------- задачи AXI ----------
    task automatic axi_write(input [31:0] addr, input [31:0] data);
        @(posedge clk);
        awaddr <= addr; awvalid <= 1;
        wdata  <= data; wvalid <= 1; wstrb <= 4'hF;
        fork
            begin @(posedge clk); while (!awready) @(posedge clk); awvalid <= 0; end
            begin @(posedge clk); while (!wready)  @(posedge clk); wvalid  <= 0; end
        join
        bready <= 1;
        @(posedge clk); while (!bvalid) @(posedge clk);
        bready <= 0;
        @(posedge clk);
    endtask

    task automatic axi_read(input [31:0] addr, output [31:0] data);
        @(posedge clk);
        araddr <= addr; arvalid <= 1;
        @(posedge clk); while (!arready) @(posedge clk);
        arvalid <= 0;
        rready  <= 1;
        @(posedge clk); while (!rvalid) @(posedge clk);
        data = rdata;
        rready <= 0;
        @(posedge clk);
    endtask

    // ---------- захват выхода ----------
    logic signed [15:0] y_real_cap, y_imag_cap;
    logic capture_en = 0;
    always @(posedge clk) begin
        if (capture_en && u_dut.u_dsp.valid_out) begin
            y_real_cap <= u_dut.u_dsp.y_real;
            y_imag_cap <= u_dut.u_dsp.y_imag;
        end
    end

    // ---------- основной сценарий ----------
    logic [31:0] rd;
    initial begin
        $readmemh("stimulus.mem", stim);
        $readmemh("config.mem",   cfg);

        // reset
        rst = 1; repeat (20) @(posedge clk); rst = 0; repeat (5) @(posedge clk);

        // 1) загрузка RAM (иерархически, без AXI — быстрее и надёжнее)
        for (i = 0; i < N; i = i + 1)
            u_dut.u_ram.mem[i] = {32'b0, stim[i]};
        // 2) обнуление shift_pipe (иначе X-ы в симуляции)
        for (i = 0; i < SHIFT_DEPTH; i = i + 1)
            u_dut.u_dsp.u_shift_reg.shift_pipe[i] = '0;
        // 3) обнуление FIFO
        for (i = 0; i < 256; i = i + 1)
            u_dut.u_fifo.mem[i] = '0;

        fout = $fopen("sim_output.txt", "w");

        // 4) программируем регистры через AXI
        axi_write(32'h0C, cfg[0]);                              // delay_tap
        axi_write(32'h10, {cfg[2][15:0], cfg[1][15:0]});        // twiddle (imag:real)
        // 5) старт FSM: control[1]=1
        axi_write(32'h04, 32'h0000_0002);

        // 6) включаем захват
        @(posedge clk); capture_en <= 1;

        // 7) ждём done (reg 0x24, bit[1])
        do axi_read(32'h24, rd); while (!rd[1]);

        repeat (10) @(posedge clk);
        capture_en <= 0;

        // 8) пишем результат
        $fdisplay(fout, "%0d %0d %0d",
                  cfg[3], $signed(y_real_cap), $signed(y_imag_cap));
        $fclose(fout);
        $display("[TB] DONE. bin=%0d  y_real=%0d  y_imag=%0d",
                 cfg[3], $signed(y_real_cap), $signed(y_imag_cap));
        $finish;
    end

    // ---------- таймаут ----------
    initial begin
        #2_000_000;
        $display("[TB] TIMEOUT");
        $finish;
    end
endmodule