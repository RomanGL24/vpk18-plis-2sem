`timescale 1ns / 1ps

module minus1 #(
    parameter int IN_W  = 16,
    parameter int OUT_W = 17
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic signed [IN_W-1:0]   sample_current,
    input  logic signed [IN_W-1:0]   sample_delayed,
    output logic signed [OUT_W-1:0]  difference_out,
    output logic                     valid_out
);
    always_ff @(posedge clk) begin
        if (valid) begin
            difference_out <= {sample_current[IN_W-1], sample_current}
                            - {sample_delayed[IN_W-1], sample_delayed};
        end
    end

    always_ff @(posedge clk) begin
        valid_out <= valid;
    end
endmodule