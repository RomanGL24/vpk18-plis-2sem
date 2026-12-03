import my_design_pkg::*;

module regmap_example_wrapper_axi4lite #(
    parameter DATA_WIDTH    = 32,
    parameter ADDR_WIDTH    = 32
)(
    input logic     i_clk,
    input logic     i_rst,

    // AXI-Lite interface

    input  logic                    i_awvalid,
    input  logic [ADDR_WIDTH - 1:0] i_awaddr,
    input  logic [2:0]              i_awprot,
    output logic                    o_awready,

    input  logic                    i_wvalid,
    input  logic [DATA_WIDTH - 1:0] i_wdata,
    input  logic [DATA_WIDTH/8-1:0] i_wstrb,
    output logic                    o_wready,

    input  logic                    i_bready,
    output logic                    o_bvalid,
    output logic [1:0]              o_bresp,

    input  logic                    i_arvalid,
    input  logic [ADDR_WIDTH - 1:0] i_araddr,
    input  logic [2:0]              i_arprot,
    output logic                    o_arready,

    input  logic                    i_rready,
    output logic [DATA_WIDTH - 1:0] o_rdata,
    output logic [1:0]              o_rresp,
    output logic                    o_rvalid,

    // Hardware interface
    input  logic [DATA_WIDTH - 1:0] i_one,
    input  logic [DATA_WIDTH - 1:0] i_two,

    output logic [DATA_WIDTH - 1:0] o_one, 
    output logic [DATA_WIDTH - 1:0] o_two
);

axi4lite_intf #(
    .DATA_WIDTH ( DATA_WIDTH ),
    .ADDR_WIDTH ( ADDR_WIDTH )
) axi4lite_if ();

always_comb begin
    axi4lite_if.AWVALID = i_awvalid;
    axi4lite_if.AWADDR  = i_awaddr;
    axi4lite_if.AWPROT  = i_awprot;
    o_awready = axi4lite_if.AWREADY;

    axi4lite_if.WVALID  = i_wvalid;
    axi4lite_if.WDATA   = i_wdata;
    axi4lite_if.WSTRB   = i_wstrb;
    o_wready  = axi4lite_if.WREADY;

    axi4lite_if.BREADY  = i_bready;
    o_bvalid  = axi4lite_if.BVALID;
    o_bresp   = axi4lite_if.BRESP ;

    axi4lite_if.ARVALID = i_arvalid;
    axi4lite_if.ARADDR  = i_araddr;
    axi4lite_if.ARPROT  = i_arprot;
    o_arready = axi4lite_if.ARREADY;

    axi4lite_if.RREADY  = i_rready;
    o_rdata   =  axi4lite_if.RDATA;
    o_rresp   =  axi4lite_if.RRESP;
    o_rvalid  = axi4lite_if.RVALID;
end

my_design__in_t hwif_in;
my_design__out_t hwif_out;

always_comb begin
    o_one = hwif_out.RD_REG[0].RD_FIELD.value; 
    o_two = hwif_out.RD_REG[1].RD_FIELD.value; 
    o_two = hwif_out.RD_REG[1].RD_FIELD.value; 

    hwif_in.WR_REG[0].WR_FIELD.next = i_one;
    hwif_in.WR_REG[1].WR_FIELD.next = i_two;
end

my_design regmap_inst (
    .clk        ( i_clk ),
    .rst        ( i_rst ),

    .s_axil     ( axi4lite_if ),
    
    .hwif_in    ( hwif_in  ),
    .hwif_out   ( hwif_out )
);


endmodule : regmap_example_wrapper_axi4lite