`timescale 1ns / 1ps

module tb_top_project;
    logic clk = 1'b0;
    logic rst = 1'b1;
    always #5 clk = ~clk;

    logic        avalon_read  = 1'b0;
    logic        avalon_write = 1'b0;
    logic        avalon_waitrequest;
    logic [31:0] avalon_address    = '0;
    logic [31:0] avalon_writedata  = '0;
    logic [3:0]  avalon_byteenable = '0;
    logic        avalon_readdatavalid;
    logic        avalon_writeresponsevalid;
    logic [31:0] avalon_readdata;
    logic [1:0]  avalon_response;

    top_project u_dut (
        .clk(clk), .rst(rst),
        .avalon_read(avalon_read),
        .avalon_write(avalon_write),
        .avalon_waitrequest(avalon_waitrequest),
        .avalon_address(avalon_address),
        .avalon_writedata(avalon_writedata),
        .avalon_byteenable(avalon_byteenable),
        .avalon_readdatavalid(avalon_readdatavalid),
        .avalon_writeresponsevalid(avalon_writeresponsevalid),
        .avalon_readdata(avalon_readdata),
        .avalon_response(avalon_response)
    );

    localparam int N = 256;
    localparam int SHIFT_DEPTH = 4096;

    logic signed [15:0] stim [0:N-1];
    logic [31:0]        cfg  [0:3];
    integer fout, i;

    task automatic avalon_write_t(input [31:0] addr, input [31:0] data);
        @(posedge clk);
        avalon_address    <= addr;
        avalon_writedata  <= data;
        avalon_byteenable <= 4'hF;
        avalon_write      <= 1'b1;
        @(posedge clk);
        while (avalon_waitrequest) @(posedge clk);
        avalon_write <= 1'b0;
        @(posedge clk);
    endtask

    task automatic avalon_read_t(input [31:0] addr, output [31:0] data);
        @(posedge clk);
        avalon_address <= addr;
        avalon_read    <= 1'b1;
        @(posedge clk);
        while (avalon_waitrequest) @(posedge clk);
        avalon_read <= 1'b0;
        while (!avalon_readdatavalid) @(posedge clk);
        data = avalon_readdata;
        @(posedge clk);
    endtask

    logic signed [15:0] y_real_cap, y_imag_cap;
    logic capture_en = 1'b0;

    always_ff @(posedge clk) begin
        if (capture_en && u_dut.u_dsp.valid_out) begin
            y_real_cap <= u_dut.u_dsp.y_real;
            y_imag_cap <= u_dut.u_dsp.y_imag;
        end
    end

    logic [31:0] rd;
    initial begin
        $readmemh("stimulus.mem", stim);
        $readmemh("config.mem",   cfg);

        rst = 1'b1;
        repeat (20) @(posedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        for (i = 0; i < N; i = i + 1)
            u_dut.u_ram.mem[i] = {32'b0, stim[i]};
        for (i = 0; i < SHIFT_DEPTH; i = i + 1)
            u_dut.u_dsp.u_shift_reg.shift_pipe[i] = '0;
        for (i = 0; i < 256; i = i + 1)
            u_dut.u_fifo.mem[i] = '0;

        fout = $fopen("sim_output.txt", "w");

        avalon_write_t(32'd3, cfg[0]);                       // 0x0C: DELAY_TAP
        avalon_write_t(32'd4, {cfg[1][15:0], cfg[2][15:0]}); // 0x10: TWIDDLE ([31:16]=imag,[15:0]=real)
        avalon_write_t(32'd8, 32'h0000_0002);                // 0x20: CONTROL.START = 1

        @(posedge clk);
        capture_en <= 1'b1;

        do avalon_read_t(32'd9, rd); while (!rd[2]);         // 0x24: STATUS.DONE

        repeat (10) @(posedge clk);
        capture_en <= 1'b0;

        $fdisplay(fout, "%0d %0d %0d",
                  cfg[3], $signed(y_real_cap), $signed(y_imag_cap));
        $fclose(fout);
        $display("[TB] DONE. bin=%0d  y_real=%0d  y_imag=%0d",
                 cfg[3], $signed(y_real_cap), $signed(y_imag_cap));
        $finish;
    end

    initial begin
        #2_000_000;
        $display("[TB] TIMEOUT");
        $finish;
    end
endmodule