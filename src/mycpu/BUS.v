module BUS
(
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
    input         rxd,             // Direct UART receive end

	input         requ_valid,       // Request valid
    input  [21:0] requ_addr,        // Request address
    input         requ_type,        // Request type (0 for read, 1 for write)
    input  [31:0] requ_wdata,       // Request write data
    input  [ 3:0] requ_wstrb,       // Request write strobe
    input         requ_exdat,       // Request exclusive access
    output        requ_ready,       // Request ready

    output        resp_valid,      // Response valid
    output [31:0] resp_rdata,      // Response read data
    output        resp_exdat,      // Response exclusive access
    input         resp_ready       // Response ready
);

wire base_requ_ready;
wire ext_requ_ready;
wire uart_requ_ready;
wire base_resp_valid;
wire ext_resp_valid;
wire uart_resp_valid;
wire base_resp_exdat;
wire ext_resp_exdat;
wire uart_resp_exdat;
wire [31:0] base_resp_rdata;
wire [31:0] ext_resp_rdata;
wire [31:0] uart_resp_rdata;
wire base_resp_ready;
wire ext_resp_ready;
wire uart_resp_ready;

assign requ_ready = (requ_addr[21:20] == 2'b00 & base_requ_ready)
				  | (requ_addr[21:20] == 2'b01 & ext_requ_ready)
				  | (requ_addr[21:20] == 2'b11 & uart_requ_ready);

wire base_resp;
wire ext_resp;
wire uart_resp;

assign uart_resp = uart_resp_valid;
assign base_resp = base_resp_valid && !uart_resp;
assign ext_resp  = ext_resp_valid  && !uart_resp && !base_resp;

assign resp_valid = uart_resp_valid || base_resp_valid || ext_resp_valid;
assign resp_rdata = uart_resp_valid? uart_resp_rdata : (base_resp_valid? base_resp_rdata : ext_resp_rdata);
assign resp_exdat = uart_resp_valid? uart_resp_exdat : (base_resp_valid? base_resp_exdat : ext_resp_exdat);
assign base_resp_ready = base_resp && resp_ready;
assign ext_resp_ready  = ext_resp  && resp_ready;
assign uart_resp_ready = uart_resp && resp_ready;

RAM BaseRAM
(
	.clk(clk),
	.rst(rst),
    
	.ram_rdat(base_ram_rdat),
	.ram_wdat(base_ram_wdat),
	.ram_addr(base_ram_addr),
	.ram_be_n(base_ram_be_n),
	.ram_ce_n(base_ram_ce_n),
	.ram_oe_n(base_ram_oe_n),
	.ram_we_n(base_ram_we_n),

	.requ_valid(requ_valid && requ_addr[21:20] == 2'b00),
	.requ_addr (requ_addr[19:0]),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(base_requ_ready),

	.resp_valid(base_resp_valid),
	.resp_rdata(base_resp_rdata),
	.resp_exdat(base_resp_exdat),
	.resp_ready(base_resp_ready)
);

RAM ExtRAM
(
	.clk(clk),
	.rst(rst),

	.ram_rdat(ext_ram_rdat),
	.ram_wdat(ext_ram_wdat),
	.ram_addr(ext_ram_addr),
	.ram_be_n(ext_ram_be_n),
	.ram_ce_n(ext_ram_ce_n),
	.ram_oe_n(ext_ram_oe_n),
	.ram_we_n(ext_ram_we_n),

	.requ_valid(requ_valid && requ_addr[21:20] == 2'b01),
	.requ_addr (requ_addr[19:0]),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(ext_requ_ready),

	.resp_valid(ext_resp_valid),
	.resp_rdata(ext_resp_rdata),
	.resp_exdat(ext_resp_exdat),
	.resp_ready(ext_resp_ready)
);

UART DirectUART
(
	.clk(clk),
	.rst(rst),

	.txd(txd),
	.rxd(rxd),

	.requ_valid(requ_valid && requ_addr[21:20] == 2'b11),
	.requ_addr (requ_addr[0]),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(uart_requ_ready),

	.resp_valid(uart_resp_valid),
	.resp_rdata(uart_resp_rdata),
	.resp_exdat(uart_resp_exdat),
	.resp_ready(uart_resp_ready)
);
endmodule