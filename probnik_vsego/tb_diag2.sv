`timescale 1ns / 1ps
module tb_diag2;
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

        // прямой прогон: запись CONTROL с явным ожиданием каждого такта
        for (int i = 0; i < 8; i++) begin
            $display("t=%0t ctrl_start=%b ctrl_reset=%b ctrl_clear=%b wr=%b wait=%b",
                     $time, u_dut.ctrl_start, u_dut.ctrl_reset, u_dut.ctrl_clear,
                     a_write, a_waitrequest);
            @(posedge clk);
        end

        wr(32'h20, 32'h2);
        repeat (2) @(posedge clk);
        $display("AFTER wr(0x20,2): ctrl_start=%b busy=%b done=%b", u_dut.ctrl_start, u_dut.fsm_busy, u_dut.fsm_done);

        wr(32'h20, 32'h0);
        repeat (2) @(posedge clk);
        $display("AFTER wr(0x20,0): ctrl_start=%b busy=%b done=%b", u_dut.ctrl_start, u_dut.fsm_busy, u_dut.fsm_done);
        $finish;
    end
endmodule