module ALU
(
	input         clk,
	input         rst,

	input         ISU_ALU_valid,
	input  [ 2:0] ISU_ALU_op,
	input  [31:0] ISU_ALU_src1,
	input  [31:0] ISU_ALU_src2,
	input  [ 4:0] ISU_ALU_rd,
	output        ALU_ISU_ready,

	output        ALU_WBU_valid,
	output [ 4:0] ALU_WBU_waddr,
	output [31:0] ALU_WBU_wdata,
	input         WBU_ALU_ready
);

localparam [ 2:0] opadd = 3'b000;
localparam [ 2:0] opsub = 3'b001;
localparam [ 2:0] opsll = 3'b010;
localparam [ 2:0] opsrl = 3'b011;
localparam [ 2:0] opmul = 3'b100;
localparam [ 2:0] opand = 3'b101;
localparam [ 2:0] opor  = 3'b110;
localparam [ 2:0] opxor = 3'b111;

reg         reg_valid;
reg  [ 1:0] reg_cntr ;

reg  [ 2:0] reg_op;
reg  [31:0] reg_src1;
reg  [31:0] reg_src2;
reg  [ 4:0] reg_rd;

wire [ 2:0] op;
wire [31:0] src1;
wire [31:0] src2;
wire [ 4:0] rd;

assign op   = reg_op;
assign src1 = reg_src1;
assign src2 = reg_src2;
assign rd   = reg_rd;

wire [31:0] res [ 7:0];
assign res[opadd] = src1 +  src2;
assign res[opsub] = src1 -  src2;
assign res[opsll] = src1 << src2 [ 4:0];
assign res[opsrl] = src1 >> src2 [ 4:0];
assign res[opmul] ={31'b0,src1 == src2};
assign res[opand] = src1 &  src2;
assign res[opor ] = src1 |  src2;
assign res[opxor] = src1 ^  src2;

assign ALU_WBU_valid = reg_valid;
assign ALU_WBU_waddr = rd;
assign ALU_WBU_wdata = res[op[2:0]];
wire        ALU_WBU_shake;
assign ALU_WBU_shake = WBU_ALU_ready && ALU_WBU_valid;
wire        tmp_valid;
assign tmp_valid     = reg_valid && !ALU_WBU_shake;
assign ALU_ISU_ready =~tmp_valid;
wire        ISU_ALU_shake;
assign ISU_ALU_shake = ALU_ISU_ready && ISU_ALU_valid;
wire        nxt_valid;
assign nxt_valid     =(ISU_ALU_shake || tmp_valid) & !rst;

always @(posedge clk)
begin
	reg_valid <= nxt_valid;
	if(ISU_ALU_shake)
	begin
		reg_op   <= ISU_ALU_op;
		reg_src1 <= ISU_ALU_src1;
		reg_src2 <= ISU_ALU_src2;
		reg_rd   <= ISU_ALU_rd;
	end
end

endmodule