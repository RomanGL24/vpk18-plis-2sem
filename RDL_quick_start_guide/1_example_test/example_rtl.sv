module example_rtl #(
    parameter DATA_WIDTH     = 32,
    parameter AXI_DATA_WIDTH = 32,
    parameter ADDR_WIDTH     = 32
)(
    input wire i_clk,
    input wire i_rst,

    // Input AXI-Stream
    input  logic                    i_tvalid,
    input  logic [15:0]             i_tdata,

    // Output AXI-Stream
    output logic [15:0]             o_tdata,
    output logic                    o_tvalid,

    //// AXI4-Lite Interface
    input  logic                    i_awvalid,
    input  logic [ADDR_WIDTH - 1:0] i_awaddr,
    input  logic [2:0]              i_awprot,
    output logic                    o_awready,

    input  logic                    i_wvalid,
    input  logic [AXI_DATA_WIDTH - 1:0] i_wdata,
    input  logic [AXI_DATA_WIDTH/8-1:0] i_wstrb,
    output logic                    o_wready,

    input  logic                    i_bready,
    output logic                    o_bvalid,
    output logic [1:0]              o_bresp,

    input  logic                    i_arvalid,
    input  logic [ADDR_WIDTH - 1:0] i_araddr,
    input  logic [2:0]              i_arprot,
    output logic                    o_arready,

    input  logic                    i_rready,
    output logic [AXI_DATA_WIDTH - 1:0] o_rdata,
    output logic [1:0]              o_rresp,
    output logic                    o_rvalid
);

always_ff @(posedge i_clk) begin
    o_tvalid <= i_tvalid;
    o_tdata  <= i_tdata;
end

logic [DATA_WIDTH-1 : 0] counter_one;
logic [DATA_WIDTH-1 : 0] counter_two;
logic [DATA_WIDTH-1 : 0] one;
logic [DATA_WIDTH-1 : 0] two;

always_ff @(posedge i_clk) begin
    if(i_rst) begin
        counter_one <= '0;
        counter_two <= '0;
    end else begin
        counter_one <= one + 1'b1;
        counter_two <= two - 1'b1;
    end
end

regmap_example_wrapper_axi4lite #(
    .DATA_WIDTH ( AXI_DATA_WIDTH ),
    .ADDR_WIDTH ( ADDR_WIDTH )
) regmap_inst (
    
    .i_clk      ( i_clk ),
    .i_rst      ( i_rst ),

    /// AXI-Lite Reg space interface
    .i_awvalid  ( i_awvalid ),
    .i_awaddr   ( i_awaddr  ),
    .i_awprot   ( i_awprot  ),
    .o_awready  ( o_awready ),

    .i_wvalid   ( i_wvalid  ),
    .i_wdata    ( i_wdata   ),
    .i_wstrb    ( i_wstrb   ),
    .o_wready   ( o_wready  ),

    .i_bready   ( i_bready  ),
    .o_bvalid   ( o_bvalid  ),
    .o_bresp    ( o_bresp   ),

    .i_arvalid  ( i_arvalid ),
    .i_araddr   ( i_araddr  ),
    .i_arprot   ( i_arprot  ),
    .o_arready  ( o_arready ),    

    .i_rready   ( i_rready  ),
    .o_rdata    ( o_rdata   ),
    .o_rresp    ( o_rresp   ),
    .o_rvalid   ( o_rvalid  ),

    /// Hardware signals to reg space
    .i_one ( counter_one ),
    .i_two ( counter_two ),

    .o_one ( one ),
    .o_two ( two )
);

endmodule : example_rtl