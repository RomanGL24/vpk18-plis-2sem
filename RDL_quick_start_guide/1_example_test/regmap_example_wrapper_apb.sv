module regmap_example_wrapper_apb #(
    parameter APB_DATA_WIDTH = 32,
    parameter APB_ADDR_WIDTH = 32,
    // user parameters
    parameter TYPE    = 11,
    parameter SUBTYPE = 22
) (
    // APB interface
    input  logic i_clk_apb,
    input  logic i_rst_n,
    input  logic [APB_ADDR_WIDTH-1:0] i_apbs_paddr   , // i_clk_apb | address bus
    input  logic                      i_apbs_psel    , // i_clk_apb | slave select
    input  logic                      i_apbs_penable , // i_clk_apb | enable
    input  logic                      i_apbs_pwrite  , // i_clk_apb | access direction (write - HIGH, read - LOW)
    output logic [APB_DATA_WIDTH-1:0] o_apbs_prdata  , // i_clk_apb | read data bus
    input  logic [APB_DATA_WIDTH-1:0] i_apbs_pwdata  , // i_clk_apb | write data bus
    output logic                      o_apbs_pready  , // i_clk_apb | ready signal
    output logic                      o_apbs_pslverr , // i_clk_apb | transfer failure signal

    // user output signals
    output logic        o_one ,
    output logic [1:0]  o_two ,
    output logic [10:0] o_ten 
);

apb_if #(.AW ( APB_ADDR_WIDTH ), .DW ( APB_DATA_WIDTH )) apb_if_inst ( .PCLK ( i_clk_apb ), .PRESETn ( i_rst_n ));

always_comb begin
    apb_if_inst.PADDR   = i_apbs_paddr;
    apb_if_inst.PWRITE  = i_apbs_pwrite;
    apb_if_inst.PWDATA  = i_apbs_pwdata;
    apb_if_inst.PSEL    = i_apbs_psel;
    apb_if_inst.PENABLE = i_apbs_penable;
    o_apbs_prdata  = apb_if_inst.PRDATA;
    o_apbs_pready  = apb_if_inst.PREADY;
    o_apbs_pslverr = apb_if_inst.PSLVERR;
    // Tie floating signals
    apb_if_inst.cfg_BASE_ADDR   = '0;
    apb_if_inst.cfg_SIZE        = '0;
    apb_if_inst.PSTRB           = '0;
    apb_if_inst.PPROT           = '0;
end

my_design_pkg::my_design__in_t hwif_in;
my_design_pkg::my_design__out_t hwif_out;

my_design my_design_inst (
    .clk        (i_clk_apb),
    .arst_n     (i_rst_n),

    .s_apb      (apb_if_inst),

    .hwif_in    (hwif_in),
    .hwif_out   (hwif_out)
);

always_comb begin // hwif_out convert logic
    o_one = hwif_out.REG1.CONFIG.ONE.value;
    o_two = hwif_out.REG1.CONFIG.TWO.value;
    o_ten = hwif_out.REG1.CONFIG.TEN.value;
end

always_comb begin // hwif_in convert logic to internal params (hw = w; sw = r)
    hwif_in.REG2.INTERNAL_PARAMS.TYPE.next    = TYPE;
    hwif_in.REG2.INTERNAL_PARAMS.SUBTYPE.next = SUBTYPE;
end

endmodule : regmap_example_wrapper