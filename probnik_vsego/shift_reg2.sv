`timescale 1ns / 1ps

module shift_reg2 #(
    parameter int WIDTH     = 16,
    parameter int MAX_DEPTH = 4096,
    parameter int ADDR_W    = 12
)(
    input  logic              clk,
    input  logic              rst,
    input  logic              valid,
    input  logic [WIDTH-1:0]  sample_in,
    input  logic [ADDR_W-1:0] delay_tap,
    output logic [WIDTH-1:0]  sample_delayed_out
);
    logic [WIDTH-1:0] shift_pipe [0:MAX_DEPTH-1];
    logic [WIDTH-1:0] sample_delayed;

    genvar gi;
    generate
        for (gi = 0; gi < MAX_DEPTH; gi = gi + 1) begin : g_shift
            if (gi == 0) begin : g_first
                always_ff @(posedge clk) begin
                    if (rst) shift_pipe[0] <= '0;
                    else if (valid) shift_pipe[0] <= sample_in;
                end
            end else begin : g_rest
                always_ff @(posedge clk) begin
                    if (rst) shift_pipe[gi] <= '0;
                    else if (valid) shift_pipe[gi] <= shift_pipe[gi-1];
                end
            end
        end
    endgenerate

    always_comb begin
        case (delay_tap)
            12'd0:   sample_delayed = shift_pipe[0];
            12'd1:   sample_delayed = shift_pipe[1];
            12'd2:   sample_delayed = shift_pipe[3];
            12'd3:   sample_delayed = shift_pipe[7];
            12'd4:   sample_delayed = shift_pipe[15];
            12'd5:   sample_delayed = shift_pipe[31];
            12'd6:   sample_delayed = shift_pipe[63];
            12'd7:   sample_delayed = shift_pipe[127];
            12'd8:   sample_delayed = shift_pipe[255];
            12'd9:   sample_delayed = shift_pipe[511];
            12'd10:  sample_delayed = shift_pipe[1023];
            12'd11:  sample_delayed = shift_pipe[2047];
            12'd12:  sample_delayed = shift_pipe[4095];
            default: sample_delayed = '0;
        endcase
    end

    always_ff @(posedge clk) begin
        if (rst) sample_delayed_out <= '0;
        else sample_delayed_out <= sample_delayed;
    end
endmodule