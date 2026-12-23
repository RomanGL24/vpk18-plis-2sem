`timescale 1ns / 1ps
module tb_dbg_core;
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

    task automatic wr(input [31:0] addr, input [31:0] data);
        @(posedge clk);
        a_addr <= addr; a_wdata <= data; a_write <= 1;
        @(posedge clk);
        while (a_waitrequest) @(posedge clk);
        a_write <= 0;
        @(posedge clk);
    endtask

    logic signed [15:0] stim [0:255];
    logic [31:0] cfg [0:3];
    integer i, fd;
    initial begin
        $readmemh("stimulus.mem", stim);
        $readmemh("config.mem", cfg);
        fd = $fopen("trace.txt", "w");
        repeat (10) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);
        for (i = 0; i < 256; i = i + 1)
            u_dut.u_ram.mem[i] = {32'b0, stim[i]};

        wr(32'h0C, cfg[0]);
        wr(32'h10, {cfg[1][15:0], cfg[2][15:0]}); // TWIDDLE: [31:16]=imag, [15:0]=real
        wr(32'h20, 32'h2);  // START

        for (i = 0; i < 300; i = i + 1) begin
            $fdisplay(fd, "%0d %0d %0d %0d %0d %0d", i,
                $signed(u_dut.pipeline_x_in), $signed(u_dut.u_dsp.sample_delayed),
                $signed(u_dut.u_dsp.difference_out),
                $signed(u_dut.u_dsp.accum_real), $signed(u_dut.u_dsp.accum_imag));
            @(posedge clk);
        end
        $fclose(fd);
        $finish;
    end
endmodule