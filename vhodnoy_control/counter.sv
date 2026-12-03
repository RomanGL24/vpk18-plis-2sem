module counter (
    input  logic       i_clk,      
    input  logic       i_rst,      
    input  logic       i_eneble,       
    output logic [3:0] count       
);

    localparam [3:0] MAX = 4'd12;

    always_ff @(posedge i_clk) begin
        if (i_rst) begin
            count <= '0;
        end else if (i_eneble) begin
            if (count == MAX) 
            begin
                count <= '0;      
            end else 
            
            begin
                count <= count + 1'b1;
            end
        end
    end
endmodule