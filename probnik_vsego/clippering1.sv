`timescale 1ns / 1ps

module clippering1 #(
    parameter int IN_W  = 36,
    parameter int OUT_W = 16
)(
    input  logic signed [IN_W-1:0]  accum_value_in,
    output logic signed [OUT_W-1:0] saturated_out
);
    localparam int MAX_C = (1 << (OUT_W-1)) - 1;
    localparam int MIN_C = -(1 << (OUT_W-1));
    localparam signed [IN_W-1:0] MAX_VAL = MAX_C;
    localparam signed [IN_W-1:0] MIN_VAL = MIN_C;

    always_comb begin
        if (accum_value_in > MAX_VAL) begin
            saturated_out = MAX_VAL[OUT_W-1:0];
        end else if (accum_value_in < MIN_VAL) begin
            saturated_out = MIN_VAL[OUT_W-1:0];
        end else begin
            saturated_out = accum_value_in[OUT_W-1:0];
        end
    end
endmodule