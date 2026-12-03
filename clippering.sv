module clippering #(
    parameter int IN_W  = 36,
    parameter int OUT_W = 16
)(
    input  logic signed [IN_W-1:0]  accum_value_in, // Входное накопленное значение
    output logic signed [OUT_W-1:0] saturated_out   // Выход после ограничения (сатурации)
);
    localparam logic signed [OUT_W-1:0] MAX_SAT_VAL = {1'b0, {(OUT_W-1){1'b1}}};
    localparam logic signed [OUT_W-1:0] MIN_SAT_VAL = {1'b1, {(OUT_W-1){1'b0}}};

    logic result_sign; // Знак результата
    logic is_overflow; // Флаг переполнения

    always_comb begin
        result_sign = accum_value_in[OUT_W-1];
        is_overflow = 1'b0;
        
        // Проверяем, отличаются ли старшие биты от знакового
        for (int i = OUT_W; i < IN_W; i++) begin
            if (accum_value_in[i] !== result_sign) is_overflow = 1'b1;
        end

        if (is_overflow) saturated_out = result_sign ? MIN_SAT_VAL : MAX_SAT_VAL;
        else             saturated_out = accum_value_in[OUT_W-1:0];
    end
endmodule