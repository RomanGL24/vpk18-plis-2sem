`timescale 1ns / 1ps

module dsp_pipeline #(
    parameter int DATA_W    = 16,
    parameter int COEF_W    = 16,
    parameter int MAX_DEPTH = 4096,
    parameter int ACC_W     = 36,
    parameter int ADDR_W    = 12
)(
    input  logic                     clk,
    input  logic                     rst,
    input  logic                     valid_in,       
    input  logic                     clear,          
    input  logic signed [DATA_W-1:0] x_in,           
    input  logic [ADDR_W-1:0]        delay_tap,      
    input  logic signed [COEF_W-1:0] twiddle_real,   
    input  logic signed [COEF_W-1:0] twiddle_imag,   
    output logic signed [DATA_W-1:0] y_real,         
    output logic signed [DATA_W-1:0] y_imag,         
    output logic                     valid_out       
);
    
    logic signed [DATA_W-1:0]      sample_delayed;
    logic signed [DATA_W:0]        difference_out;
    logic                          valid_sub;
    logic signed [DATA_W+COEF_W:0] prod_real_out; 
    logic signed [DATA_W+COEF_W:0] prod_imag_out;
    logic                          valid_mul;
    logic signed [ACC_W-1:0]       accum_real;
    logic signed [ACC_W-1:0]       accum_imag;
    logic                          valid_acc;

    shift_reg2 #(
        .WIDTH(DATA_W), .MAX_DEPTH(MAX_DEPTH), .ADDR_W(ADDR_W)
    ) u_shift_reg (
        .clk(clk), .rst(rst), .valid(valid_in), .sample_in(x_in),
        .delay_tap(delay_tap), .sample_delayed_out(sample_delayed)
    );

    minus1 #(
        .IN_W(DATA_W), .OUT_W(DATA_W + 1)
    ) u_minus (
        .clk(clk), .valid(valid_in),
        .sample_current(x_in), .sample_delayed(sample_delayed),
        .difference_out(difference_out), .valid_out(valid_sub)
    );

    umnozitel1 #(
        .DATA_W(DATA_W + 1), .COEF_W(COEF_W), .PROD_W(DATA_W + 1 + COEF_W)
    ) u_umnozitel (
        .clk(clk), .valid(valid_sub), .difference_in(difference_out),
        .twiddle_real(twiddle_real), .twiddle_imag(twiddle_imag),
        .prod_real_out(prod_real_out), .prod_imag_out(prod_imag_out),
        .valid_out(valid_mul)
    );

    summator_ff #(
        .PROD_W(DATA_W + 1 + COEF_W), .ACC_W(ACC_W)
    ) u_summator (
        .clk(clk), .valid(valid_mul), .rst(rst), .clear(clear),
        .prod_real_in(prod_real_out), .prod_imag_in(prod_imag_out),
        .accum_real(accum_real), .accum_imag(accum_imag), .valid_out(valid_acc)
    );

    clippering1 #(
        .IN_W(ACC_W), .OUT_W(DATA_W)
    ) u_clip_real (
        .accum_value_in(accum_real), .saturated_out(y_real)
    );

    clippering1 #(
        .IN_W(ACC_W), .OUT_W(DATA_W)
    ) u_clip_imag (
        .accum_value_in(accum_imag), .saturated_out(y_imag)
    );

    assign valid_out = valid_acc;

endmodule