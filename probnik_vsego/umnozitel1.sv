`timescale 1ns / 1ps

module umnozitel1 #(
    parameter int DATA_W = 17,
    parameter int COEF_W = 16,
    parameter int PROD_W = DATA_W + COEF_W
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic signed [DATA_W-1:0] difference_in,
    input  logic signed [COEF_W-1:0] twiddle_real,
    input  logic signed [COEF_W-1:0] twiddle_imag,
    output logic signed [PROD_W-1:0] prod_real_out,
    output logic signed [PROD_W-1:0] prod_imag_out,
    output logic                     valid_out
);
    always_ff @(posedge clk) begin
        if (valid) begin
            prod_real_out <= difference_in * twiddle_real;
        end
    end

    always_ff @(posedge clk) begin
        if (valid) begin
            prod_imag_out <= difference_in * twiddle_imag;
        end
    end

    always_ff @(posedge clk) begin
        valid_out <= valid;
    end
endmodule