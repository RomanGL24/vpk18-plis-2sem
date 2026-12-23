`timescale 1ns / 1ps
module tb_fsm;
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

    integer i;
    initial begin
        repeat (10) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);

        wr(32'h0C, 32'hC);
        wr(32'h10, 32'h1234_5678);
        wr(32'h20, 32'h2);

        for (i = 0; i < 300; i = i + 1) begin
            if (i % 50 == 0 || u_dut.u_dsp.valid_out)
                $display("t=%0t i=%0d vo=%b y=%0d,%0d acc=%0d,%0d diff=%0d sdel=%0d prod=%0d,%0d",
                         $time, i, u_dut.u_dsp.valid_out,
                         $signed(u_dut.u_dsp.y_real), $signed(u_dut.u_dsp.y_imag),
                         $signed(u_dut.u_dsp.accum_real), $signed(u_dut.u_dsp.accum_imag),
                         $signed(u_dut.u_dsp.difference_out), $signed(u_dut.u_dsp.sample_delayed),
                         $signed(u_dut.u_dsp.prod_real_out), $signed(u_dut.u_dsp.prod_imag_out));
            @(posedge clk);
        end
        $display("FINAL: state=%0d done=%b addr_cnt=%0d flush=%0d",
                 u_dut.state, u_dut.fsm_done, u_dut.ram_addr_cnt, u_dut.flush_cnt);
        $finish;
    end
endmodule