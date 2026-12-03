module multiplex (
    input logic i_clk,
    input logic a, b, c, d,
    output logic y
);
    
    logic a_reg, b_reg, c_reg, d_reg;
    logic y_reg;
    logic or1_out, or2_out, or3_out, or4_out;
    logic and3_out;
    logic y_comb;
    
    // Регистры на входе
    always_ff @(posedge i_clk) begin
        a_reg <= a;
        b_reg <= b;
        c_reg <= c;
        d_reg <= d;
    end
    
    // Комбинационная логика
    assign or1_out = a_reg | b_reg;
    assign or2_out = c_reg | d_reg;
    assign or3_out = c_reg | a_reg;
    assign or4_out = d_reg | a_reg;
    assign and3_out = or1_out & or2_out & or3_out;
    assign y_comb = and3_out | or4_out;
    
    // Регистры на выходе
    always_ff @(posedge i_clk) begin
        y_reg <= y_comb;
    end
    
    assign y = y_reg;
    
endmodule