module minus #(
    parameter int IN_W  = 16,
    parameter int OUT_W = 17
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic signed [IN_W-1:0]   sample_current, // Текущий отсчет x(n)
    input  logic signed [IN_W-1:0]   sample_delayed, // Задержанный отсчет x(n-tau)
    output logic signed [OUT_W-1:0]  difference_out, // Разность d(n)
    output logic                     valid_out
);
    always_ff @(posedge clk) begin
        if (valid) begin
            // Явное расширение знака перед вычитанием
            difference_out <= {sample_current[IN_W-1], sample_current} - 
                              {sample_delayed[IN_W-1], sample_delayed};
        end
        valid_out <= valid;
    end
endmodule