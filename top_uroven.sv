`timescale 1ns / 1ps

module top #(
    parameter int DATA_W    = 16,              // Разрядность входных данных x(n)
    parameter int COEF_W    = 16,              // Разрядность коэффициентов W
    parameter int MAX_DEPTH = 4096,            // Максимальная глубина линии задержки (4К)
    parameter int ACC_W     = 36,              // Разрядность аккумулятора
    parameter int ADDR_W    = $clog2(MAX_DEPTH)// Разрядность адреса задержки
)(
    input  logic                     clk,
    input  logic                     rst,
    input  logic                     valid_in,       // Входной сигнал валидности
    input  logic                     clear,          // Сброс накопления (начало нового окна)
    
    // Входные данные и параметры
    input  logic signed [DATA_W-1:0] x_in,           // Текущий отсчет x(n)
    input  logic [ADDR_W-1:0]        delay_tap,      // Величина задержки (в тактах)
    input  logic signed [COEF_W-1:0] twiddle_real,   // Поворотный коэффициент (Re)
    input  logic signed [COEF_W-1:0] twiddle_imag,   // Поворотный коэффициент (Im)
    
    // Выходные данные
    output logic signed [DATA_W-1:0] y_real,         // Выходная сумма (Re) после клиппирования
    output logic signed [DATA_W-1:0] y_imag,         // Выходная сумма (Im) после клиппирования
    output logic                     valid_out       // Выходной сигнал валидности
);
    
    // Линия задержки
    logic signed [DATA_W-1:0]      sample_delayed;
    
    // Вычитатель
    logic signed [DATA_W:0]        difference_out;
    logic                          valid_sub;
    
    // Умножитель
    logic signed [DATA_W+COEF_W:0] prod_real_out; // 17 + 16 = 33 бита
    logic signed [DATA_W+COEF_W:0] prod_imag_out;
    logic                          valid_mul;
    
    //Сумматор
    logic signed [ACC_W-1:0]       accum_real;
    logic signed [ACC_W-1:0]       accum_imag;
    logic                          valid_acc;

    shift_reg1 #(
        .WIDTH     (DATA_W),
        .MAX_DEPTH (MAX_DEPTH),
        .ADDR_W    (ADDR_W)
    ) u_shift_reg (
        .clk              (clk),
        .valid            (valid_in),
        .sample_in        (x_in),
        .delay_tap        (delay_tap),
        .sample_delayed_out (sample_delayed)
    );

    minus #(
        .IN_W  (DATA_W),
        .OUT_W (DATA_W + 1)
    ) u_minus (
        .clk            (clk),
        .valid          (valid_in),
        .sample_current (x_in),
        .sample_delayed (sample_delayed),
        .difference_out (difference_out),
        .valid_out      (valid_sub)
    );

    umnozitel #(
        .DATA_W (DATA_W + 1),
        .COEF_W (COEF_W),
        .PROD_W (DATA_W + 1 + COEF_W)
    ) u_umnozitel (
        .clk            (clk),
        .valid          (valid_sub),
        .difference_in  (difference_out),
        .twiddle_real   (twiddle_real),
        .twiddle_imag   (twiddle_imag),
        .prod_real_out  (prod_real_out),
        .prod_imag_out  (prod_imag_out),
        .valid_out      (valid_mul)
    );

    summator #(
        .PROD_W (DATA_W + 1 + COEF_W),
        .ACC_W  (ACC_W)
    ) u_summator (
        .clk           (clk),
        .valid         (valid_mul),
        .rst           (rst),
        .clear         (clear),
        .prod_real_in  (prod_real_out),
        .prod_imag_in  (prod_imag_out),
        .accum_real    (accum_real),
        .accum_imag    (accum_imag),
        .valid_out     (valid_acc)
    );
// реальная часть
    clippering #(
        .IN_W  (ACC_W),
        .OUT_W (DATA_W)
    ) u_clip_real (
        .accum_value_in (accum_real),
        .saturated_out  (y_real)
    );

    // Мнимая часть
    clippering #(
        .IN_W  (ACC_W),
        .OUT_W (DATA_W)
    ) u_clip_imag (
        .accum_value_in (accum_imag),
        .saturated_out  (y_imag)
    );

    // Клиппирование комбинационное, поэтому valid_out задерживается ровно 
    // на время прохождения конвейера вычитатель -> умножитель -> аккумулятор
    assign valid_out = valid_acc;

endmodule