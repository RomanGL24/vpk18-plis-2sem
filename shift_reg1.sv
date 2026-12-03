`timescale 1ns / 1ps

module shift_reg1 #(
    parameter int WIDTH     = 16,
    parameter int MAX_DEPTH = 4096,
    parameter int ADDR_W    = 4 
)(
    input  logic              clk,
    input  logic              valid,     
    input  logic [WIDTH-1:0]  sample_in,        
    input  logic [ADDR_W-1:0] delay_tap, 
    output logic [WIDTH-1:0]  sample_delayed_out 
);
    
    logic [WIDTH-1:0] shift_pipe [0:MAX_DEPTH-1];
    logic [WIDTH-1:0] sample_delayed;

    always_ff @(posedge clk) begin
        if (valid) begin
            shift_pipe[0] <= sample_in;
            for (int i = 1; i < MAX_DEPTH; i++) begin
                shift_pipe[i] <= shift_pipe[i-1];
            end
        end
    end

    
    //мультиплексор 
   
    always_comb begin
        case (delay_tap)
            0:  sample_delayed = shift_pipe[0];     
            1:  sample_delayed = shift_pipe[1];     
            2:  sample_delayed = shift_pipe[3];     
            3:  sample_delayed = shift_pipe[7];     
            4:  sample_delayed = shift_pipe[15];    
            5:  sample_delayed = shift_pipe[31];    
            6:  sample_delayed = shift_pipe[63];    
            7:  sample_delayed = shift_pipe[127];   
            8:  sample_delayed = shift_pipe[255];   
            9:  sample_delayed = shift_pipe[511];   
            10: sample_delayed = shift_pipe[1023];  
            11: sample_delayed = shift_pipe[2047];  
            12: sample_delayed = shift_pipe[4095];  
            default: sample_delayed = '0;           
        endcase
    end

    
    //выходной регистр 
    
    always_ff @(posedge clk) begin
        sample_delayed <= sample_delayed_out;
    end

endmodule