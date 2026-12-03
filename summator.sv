module summator #(
    parameter int PROD_W = 33,
    parameter int ACC_W  = 36
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic                     rst,
    input  logic                     clear,     
    input  logic signed [PROD_W-1:0] prod_real_in, // Входное произведение (Re)
    input  logic signed [PROD_W-1:0] prod_imag_in, // Входное произведение (Im)
    output logic signed [ACC_W-1:0]  accum_real,   // Накопленная сумма (Re)
    output logic signed [ACC_W-1:0]  accum_imag,   // Накопленная сумма (Im)
    output logic                     valid_out
);
    logic signed [ACC_W-1:0] prod_real_extended; // Расширенное произведение (Re)
    logic signed [ACC_W-1:0] prod_imag_extended; // Расширенное произведение (Im)

    // Знаковое расширение (знак числа дублируется в старших битах)
    assign prod_real_extended = {{(ACC_W-PROD_W){prod_real_in[PROD_W-1]}}, prod_real_in};
    assign prod_imag_extended = {{(ACC_W-PROD_W){prod_imag_in[PROD_W-1]}}, prod_imag_in};

    always_ff @(posedge clk) begin
        if (valid) begin
            if (rst || clear) begin
                accum_real <= '0;
                accum_imag <= '0;
            end else begin
                accum_real <= accum_real + prod_real_extended;
                accum_imag <= accum_imag + prod_imag_extended;
            end
        end
        valid_out <= valid;
    end
endmodule