module LSU
(
	input         clk,
	input         rst,

	input         ISU_LSU_valid,
	input  [ 2:0] ISU_LSU_op,
	input  [31:0] ISU_LSU_src1,
	input  [31:0] ISU_LSU_src2,
	input  [31:0] ISU_LSU_imm,
	input  [ 4:0] ISU_LSU_rd,
	output        LSU_ISU_ready,

	output        data_requ_valid,
	output [21:0] data_requ_addr,
	output        data_requ_type,
	output [31:0] data_requ_wdata,
	output [ 3:0] data_requ_wstrb,
	input         data_requ_ready,

	input         data_resp_valid,
	input  [31:0] data_resp_rdata,
	output        data_resp_ready,

	output        LSU_WBU_valid,
	output [ 4:0] LSU_WBU_rd,
	output [31:0] LSU_WBU_data
);

localparam [ 2:0] opldb = 3'b000;
localparam [ 2:0] opldw = 3'b010;
localparam [ 2:0] opstb = 3'b100;
localparam [ 2:0] opstw = 3'b110;

reg         reg_valid;
reg  [ 2:0] reg_op;
reg  [23:0] reg_src1;
reg  [31:0] reg_src2;
reg  [23:0] reg_imm;
reg  [ 4:0] reg_rd;

reg  [ 1:0] rsp_addr;
reg  [ 2:0] rsp_op;
reg  [ 4:0] rsp_rd;

wire [23:0] addr;
wire        requ_shake;
wire        resp_shake;
wire        ISU_LSU_shake;

assign addr            =  reg_src1 + reg_imm;
assign data_requ_addr  =  addr[23:2];
assign data_requ_valid = !rst && reg_valid;
assign data_requ_type  =  reg_op[2];
assign data_requ_wdata = {32{ reg_op[1]}} &  reg_src2
			           | {32{~reg_op[1]}} & {4{reg_src2[7:0]}};
assign data_requ_wstrb = { 4{ reg_op[1]}} &  4'hF
			           | { 4{~reg_op[1]}} & {addr[1:0] == 2'b11, addr[1:0] == 2'b10,
								             addr[1:0] == 2'b01, addr[1:0] == 2'b00 };
assign requ_shake      =  data_requ_valid && data_requ_ready;
assign resp_shake      =  data_resp_valid && data_resp_ready;
assign ISU_LSU_shake   = ISU_LSU_valid && LSU_ISU_ready;
assign data_resp_ready = 1'b1;
wire tmp_valid;
assign tmp_valid       = reg_valid & !requ_shake;
assign LSU_ISU_ready   = !tmp_valid;
wire nxt_valid;
assign nxt_valid       = (tmp_valid | ISU_LSU_shake) & !rst;

assign LSU_WBU_valid   = resp_shake;
assign LSU_WBU_rd      = rsp_rd;
wire [ 7:0] read_b;
assign read_b = {8{ rsp_addr[1:0] == 2'b00}} & data_resp_rdata[ 7: 0]
			  | {8{ rsp_addr[1:0] == 2'b01}} & data_resp_rdata[15: 8]
			  | {8{ rsp_addr[1:0] == 2'b10}} & data_resp_rdata[23:16]
			  | {8{ rsp_addr[1:0] == 2'b11}} & data_resp_rdata[31:24];
assign LSU_WBU_data = {32{ rsp_op[1]}} & data_resp_rdata
					| {32{~rsp_op[1]}} & {{24{read_b[7]}}, read_b};

always @(posedge clk)
begin
	reg_valid <= nxt_valid;
	if(ISU_LSU_shake)
	begin
		reg_op   <= ISU_LSU_op;
		reg_src1 <= ISU_LSU_src1[23:0];
		reg_src2 <= ISU_LSU_src2;
		reg_imm  <= ISU_LSU_imm[23:0];
		reg_rd   <= ISU_LSU_rd;
	end

	if(requ_shake && !data_requ_type)
	begin
		rsp_addr <= addr[1:0];
		rsp_op   <= reg_op;
		rsp_rd   <= reg_rd;
	end
end
 

endmodule