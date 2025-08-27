module ARB
(
    input         clk,            // 50MHz clock input
    input         rst,            // BTN6 manual reset button, active high, with debouncing, press to 1

	output        requ_valid,       // Request valid
    output [21:0] requ_addr,        // Request address
    output        requ_type,        // Request type (0 for read, 1 for write)
    output [31:0] requ_wdata,       // Request write data
    output [ 3:0] requ_wstrb,       // Request write strobe
    output        requ_exdat,       // Request exclusive access
    input         requ_ready,       // Request ready

    input         resp_valid,      // Response valid
    input  [31:0] resp_rdata,      // Response read data
    input         resp_exdat,      // Response exclusive access
    output        resp_ready,      // Response ready

	input         inst_requ_valid,  // Instruction request valid
	input  [21:0] inst_requ_addr,   // Instruction request address
    output        inst_requ_ready,  // Instruction request ready

	output        inst_resp_valid,  // Instruction response valid
	output [31:0] inst_resp_rdata,  // Instruction response read data
	input         inst_resp_ready,  // Instruction response ready

	input         data_requ_valid,  // Data request valid
	input  [21:0] data_requ_addr,   // Data request address
	input         data_requ_type,   // Data request type (0 for read, 1 for write)
	input  [31:0] data_requ_wdata,  // Data request write data
	input  [ 3:0] data_requ_wstrb,  // Data request write strobe
	output        data_requ_ready,  // Data request ready

	output        data_resp_valid,  // Data response valid
	output [31:0] data_resp_rdata,  // Data response read data
	input         data_resp_ready   // Data response ready
);

wire data_requ;
wire inst_requ;
assign data_requ = data_requ_valid;
assign inst_requ = inst_requ_valid & !data_requ;

assign requ_valid      = { 1{inst_requ}}
				       | { 1{data_requ}} ;
assign requ_addr       = {22{inst_requ}} & inst_requ_addr
				       | {22{data_requ}} & data_requ_addr;
assign requ_type       = { 1{data_requ}} & data_requ_type;
assign requ_wdata      = {32{data_requ}} & data_requ_wdata;
assign requ_wstrb      = { 4{data_requ}} & data_requ_wstrb
					   | {4{~requ_type}} ;
assign requ_exdat      = { 1{data_requ}} ;
assign inst_requ_ready = { 1{inst_requ}} & requ_ready;
assign data_requ_ready = { 1{data_requ}} & requ_ready;

wire inst_resp;
wire data_resp;
assign inst_resp       = ~resp_exdat;
assign data_resp       =  resp_exdat;
assign inst_resp_valid = { 1{inst_resp}} & resp_valid;
assign data_resp_valid = { 1{data_resp}} & resp_valid;
assign inst_resp_rdata = resp_rdata;
assign data_resp_rdata = resp_rdata;
assign resp_ready      = { 1{inst_resp}} & inst_resp_ready
					   | { 1{data_resp}} & data_resp_ready;
endmodule