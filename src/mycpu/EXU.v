module EXU
(
	input         clk,
	input         rst,

	input  [ 1:0] ISU_EXU_valid,
	input  [ 2:0] ISU_EXU_op,
	input  [31:0] ISU_EXU_src1,
	input  [31:0] ISU_EXU_src2,
	input  [31:0] ISU_EXU_imm,
	input  [ 4:0] ISU_EXU_rd,
	output [ 1:0] EXU_ISU_ready,

	output        data_requ_valid,
	output [21:0] data_requ_addr,
	output        data_requ_type,
	output [31:0] data_requ_wdata,
	output [ 3:0] data_requ_wstrb,
	input         data_requ_ready,

	input         data_resp_valid,
	input  [31:0] data_resp_rdata,
	output        data_resp_ready,

	output        WBU_ISU_wen,
	output [ 4:0] WBU_ISU_waddr,
	output [31:0] WBU_ISU_wdata
);

wire        ALU_WBU_valid;
wire [31:0] ALU_WBU_wdata;
wire [ 4:0] ALU_WBU_waddr;
wire        WBU_ALU_ready;

ALU ALU
(
	.clk(clk),
	.rst(rst),

	.ISU_ALU_valid(ISU_EXU_valid[0]),
	.ISU_ALU_op   (ISU_EXU_op),
	.ISU_ALU_src1 (ISU_EXU_src1),
	.ISU_ALU_src2 (ISU_EXU_src2),
	.ISU_ALU_rd   (ISU_EXU_rd),
	.ALU_ISU_ready(EXU_ISU_ready[0]),

	.ALU_WBU_valid(ALU_WBU_valid),
	.ALU_WBU_waddr(ALU_WBU_waddr),
	.ALU_WBU_wdata(ALU_WBU_wdata),
	.WBU_ALU_ready(WBU_ALU_ready)
);

wire        LSU_WBU_valid;
wire [ 4:0] LSU_WBU_rd;
wire [31:0] LSU_WBU_data;

LSU LSU
(
	.clk(clk),
	.rst(rst),

	.ISU_LSU_valid(ISU_EXU_valid[1]),
	.ISU_LSU_op   (ISU_EXU_op),
	.ISU_LSU_src1 (ISU_EXU_src1),
	.ISU_LSU_src2 (ISU_EXU_src2),
	.ISU_LSU_imm  (ISU_EXU_imm),
	.ISU_LSU_rd   (ISU_EXU_rd),
	.LSU_ISU_ready(EXU_ISU_ready[1]),

	.data_requ_valid(data_requ_valid),
	.data_requ_addr (data_requ_addr),
	.data_requ_type (data_requ_type),
	.data_requ_wdata(data_requ_wdata),
	.data_requ_wstrb(data_requ_wstrb),
	.data_requ_ready(data_requ_ready),

	.data_resp_valid(data_resp_valid),
	.data_resp_rdata(data_resp_rdata),
	.data_resp_ready(data_resp_ready),

	.LSU_WBU_valid(LSU_WBU_valid),
	.LSU_WBU_rd   (LSU_WBU_rd),
	.LSU_WBU_data (LSU_WBU_data)
);

assign WBU_ISU_wen   =      LSU_WBU_valid
					 |      ALU_WBU_valid;
assign WBU_ISU_waddr = { 5{ LSU_WBU_valid}} & LSU_WBU_rd
					 | { 5{~LSU_WBU_valid}} & ALU_WBU_waddr;
assign WBU_ISU_wdata = {32{ LSU_WBU_valid}} & LSU_WBU_data
					 | {32{~LSU_WBU_valid}} & ALU_WBU_wdata;
assign WBU_ALU_ready =     ~LSU_WBU_valid;

endmodule