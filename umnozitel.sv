module umnozitel #(
    parameter int DATA_W = 17,
    parameter int COEF_W = 16,
    parameter int PROD_W = DATA_W + COEF_W
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic signed [DATA_W-1:0] difference_in, // Входная разность d(n)
    input  logic signed [COEF_W-1:0] twiddle_real,  // Поворотный коэффициент (Re)
    input  logic signed [COEF_W-1:0] twiddle_imag,  // Поворотный коэффициент (Im)
    output logic signed [PROD_W-1:0] prod_real_out, // Произведение (Re)
    output logic signed [PROD_W-1:0] prod_imag_out, // Произведение (Im)
    output logic                     valid_out
);
    always_ff @(posedge clk) begin
        if (valid) begin
            prod_real_out <= difference_in * twiddle_real;
            prod_imag_out <= difference_in * twiddle_imag;
        end
        valid_out <= valid;
    end
endmodule