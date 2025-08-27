module SOC(
    input         clk,            // 50MHz clock input
    input         rst,            // BTN6 manual reset button, active high, with debouncing, press to 1

    // BaseRAM signals
    input  [31:0] base_ram_rdat,  // BaseRAM read  data
	output [31:0] base_ram_wdat,  // BaseRAM write data
    output [19:0] base_ram_addr,  // BaseRAM address
    output [ 3:0] base_ram_be_n,  // BaseRAM byte enable, low active. If byte enable is not used, keep 0
    output        base_ram_ce_n,  // BaseRAM chip enable, low active
    output        base_ram_oe_n,  // BaseRAM read enable, low active
    output        base_ram_we_n,  // BaseRAM write enable, low active

    // ExtRAM signals
	input  [31:0] ext_ram_rdat,    // ExtRAM read  data
	output [31:0] ext_ram_wdat,    // ExtRAM write data
    output [19:0] ext_ram_addr,    // ExtRAM address
    output [ 3:0] ext_ram_be_n,    // ExtRAM byte enable, low active. If byte enable is not used, keep 0
    output        ext_ram_ce_n,    // ExtRAM chip enable, low active
    output        ext_ram_oe_n,    // ExtRAM read enable, low active
    output        ext_ram_we_n,    // ExtRAM write enable, low active

    // Direct UART signals
    output        txd,             // Direct UART transmit end
    input         rxd              // Direct UART receive end
);

wire        requ_valid;
wire [21:0] requ_addr; //addr[23:2]
wire        requ_type; //0 for read, 1 for write
wire [31:0] requ_wdata;
wire [ 3:0] requ_wstrb;
wire        requ_exdat;
wire        requ_ready;

wire        resp_valid;
wire [31:0] resp_rdata;
wire        resp_exdat;
wire        resp_ready;

BUS BUS
(
	.clk(clk),
	.rst(rst),
	.base_ram_rdat(base_ram_rdat),
	.base_ram_wdat(base_ram_wdat),
	.base_ram_addr(base_ram_addr),
	.base_ram_be_n(base_ram_be_n),
	.base_ram_ce_n(base_ram_ce_n),
	.base_ram_oe_n(base_ram_oe_n),
	.base_ram_we_n(base_ram_we_n),
	.ext_ram_rdat (ext_ram_rdat),
	.ext_ram_wdat (ext_ram_wdat),
	.ext_ram_addr (ext_ram_addr),
	.ext_ram_be_n (ext_ram_be_n),
	.ext_ram_ce_n (ext_ram_ce_n),
	.ext_ram_oe_n (ext_ram_oe_n),
	.ext_ram_we_n (ext_ram_we_n),
	.txd(txd),
	.rxd(rxd),
	.requ_valid(requ_valid),
	.requ_addr (requ_addr),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(requ_ready),
	.resp_valid(resp_valid),
	.resp_rdata(resp_rdata),
	.resp_exdat(resp_exdat),
	.resp_ready(resp_ready)
);

TOP TOP
(
	.clk(clk),
	.rst(rst),
	.requ_valid(requ_valid),
	.requ_addr (requ_addr),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(requ_ready),
	.resp_valid(resp_valid),
	.resp_rdata(resp_rdata),
	.resp_exdat(resp_exdat),
	.resp_ready(resp_ready)
);

endmodule
