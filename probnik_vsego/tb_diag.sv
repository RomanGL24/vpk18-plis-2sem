`timescale 1ns / 1ps
// Быстрый диагностический тестбенч: пишет регистры и печатает hwif_out.
module tb_diag;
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

    initial begin
        repeat (5) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);

        wr(32'h0C, 32'hC);       // DELAY_TAP = 12
        wr(32'h10, 32'h1234_5678); // TWIDDLE

        $display("DELAY=%h START=%b RESET=%b CLEAR=%b",
            u_dut.hw_delay_tap, u_dut.ctrl_start, u_dut.ctrl_reset, u_dut.ctrl_clear);
        $display("TW_RE=%h TW_IM=%h", u_dut.hw_twiddle_real, u_dut.hw_twiddle_imag);

        wr(32'h20, 32'h2);       // CONTROL.START=1
        repeat (2) @(posedge clk);
        $display("AFTER START: busy=%b done=%b", u_dut.fsm_busy, u_dut.fsm_done);
        repeat (10) @(posedge clk);
        $display("AFTER 10clk: state=%0d busy=%b done=%b", u_dut.state, u_dut.fsm_busy, u_dut.fsm_done);
        $finish;
    end
endmodule