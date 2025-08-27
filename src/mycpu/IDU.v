module IDU
(
    input         clk,           //时钟输入
    input         rst,           //低电平复位信号

	input         IFU_IDU_valid, //IFU有效信号
	input  [20:0] IFU_IDU_PC,    //IFU PC输入
	input  [29:0] IFU_IDU_inst,  //IFU指令输入
	input  [ 1:0] IFU_IDU_id,    //IFU ID输入
	output        IDU_IFU_ready, //IDU IFU准备好信号

	output        IDU_ISU_valid, //IDU ISU有效信号
	output [20:0] IDU_ISU_PC,    //IDU ISU PC输出
	output [ 4:0] IDU_ISU_rs1,   //IDU ISU rs1输出
	output [ 1:0] IDU_ISU_sl1,   //IDU ISU sl1输出
	output [ 4:0] IDU_ISU_rs2,   //IDU ISU rs2输出
	output [ 1:0] IDU_ISU_sl2,   //IDU ISU sl2输出
	output [ 4:0] IDU_ISU_rd,    //IDU ISU rd输出
	output [ 1:0] IDU_ISU_id,    //IDU ISU ID输出
	output [31:0] IDU_ISU_imm,   //IDU ISU 立即数输出
	output [ 1:0] IDU_ISU_ex,    //IDU ISU 扩展信号
	output [ 2:0] IDU_ISU_op,    //IDU ISU 操作信号
	input         ISU_IDU_ready  //ISU IDU准备好信号
);

reg         reg_valid;
reg  [20:0] reg_PC;
reg  [29:0] reg_inst;
reg  [ 1:0] reg_id;

wire        IDU_ISU_shake;
wire        tmp_valid;
wire        IFU_IDU_shake;
wire        nxt_valid;

assign IDU_ISU_valid = reg_valid & !rst;//只要有效那么就可以发射
assign IDU_ISU_shake = IDU_ISU_valid & ISU_IDU_ready; //有效且准备则握手成功
assign tmp_valid     = reg_valid & !IDU_ISU_shake; //如果握手成功或者当前无效，那么可以准备接收
assign IDU_IFU_ready =!tmp_valid & !rst; //如果当前无效，那么可以准备接收
assign IFU_IDU_shake = IFU_IDU_valid & IDU_IFU_ready; //有效且准备则握手成功
assign nxt_valid     =(tmp_valid | IFU_IDU_shake) & !rst; //如果握手成功或者当前有效，那么可以接收

assign IDU_ISU_PC    = reg_PC;
assign IDU_ISU_id    = reg_id;

always @(posedge clk)
begin
	reg_valid <= nxt_valid;

	if(IFU_IDU_shake)
	begin
		reg_PC   <= IFU_IDU_PC;
		reg_inst <= IFU_IDU_inst;
		reg_id   <= IFU_IDU_id;
	end
end

wire [ 3:0] op1;
wire [ 3:0] op2;
wire [ 6:0] op3;
wire [ 4:0] rk;
wire [ 4:0] rj;
wire [ 4:0] ri;

assign {op1, op2, op3, rk, rj, ri} = reg_inst;

wire [ 7:0] opcate;
assign opcate[0] = op1 == 4'b0000 && op2 == 4'b0;
assign opcate[1] = op1 == 4'b0000 && op2 != 4'b0;
assign opcate[2] = op1 == 4'b0101 || op1 == 4'b0111;
assign opcate[3] = op1 == 4'b0010 &&~op2[2];
assign opcate[4] = op1 == 4'b0010 && op2[2];
assign opcate[5] = op1 == 4'b1011;
assign opcate[6] = op1 == 4'b1100 || op1 == 4'b1101;
assign opcate[7] = op1 == 4'b1110 || op1 == 4'b1111;

wire [ 2:0] op;
assign op = {opcate[7] | opcate[6] | opcate[5] | opcate[4],
			 opcate[7] | opcate[6] | opcate[3] | opcate[2],
			 opcate[7] | opcate[5] | opcate[3] | opcate[1]};

wire [14:0] decode_table [ 7:0];
//                          rs1,   sl1pc,  sl1,  rs2,   sl2,    rd,   imm,     op,    ex
assign decode_table[ 0] = {1'b1,    1'b0, 1'b1, 1'b1, 2'b01, 2'b10, 2'b00, 3'b001, 2'b01};
assign decode_table[ 1] = {1'b1,    1'b0, 1'b1, 1'b0, 2'b10, 2'b10, 2'b00, 3'b010, 2'b01};
assign decode_table[ 2] = {1'b0,  op1[1], 1'b0, 1'b0, 2'b10, 2'b10, 2'b01, 3'b000, 2'b01};
assign decode_table[ 3] = {1'b1,    1'b0, 1'b1, 1'b0, 2'b00, 2'b10, 2'b00, 3'b011, 2'b10};
assign decode_table[ 4] = {1'b1,    1'b0, 1'b1, 1'b1, 2'b01, 2'b00, 2'b00, 3'b011, 2'b10};
assign decode_table[ 5] = {1'b1,    1'b1, 1'b1, 1'b0, 2'b00, 2'b10, 2'b10, 3'b100, 2'b00};
assign decode_table[ 6] = {1'b0,    1'b1, 1'b1, 1'b0, 2'b00, 2'b01, 2'b11, 3'b100, 2'b00};
assign decode_table[ 7] = {1'b1,    1'b0, 1'b0, 1'b1, 2'b00, 2'b00, 2'b10, 3'b100, 2'b00};
wire [14:0] decode;
assign decode = decode_table[op];

wire [ 4:0] rs1;
assign rs1 = {5{decode[14]}} & rj;
wire [ 1:0] sl1;
assign sl1 =    decode[13:12];
wire [ 4:0] rs2;
assign rs2 = {5{decode[11] & decode[8]}} & rk
		   | {5{decode[11] &~decode[8]}} & ri;
wire [ 1:0] sl2;
assign sl2 =    decode[10: 9];
wire [ 4:0] rd;
assign rd  = {5{decode[8]}} & ri | {4'b0, decode[7] & op1[0]};
wire [31:0] imm_lst [ 3:0];
assign imm_lst[0] = {{20{       op2[3:2]!= 2'b11 & op3[6]}}, op3, rk};
assign imm_lst[1] = {           op2[2:0]                   , op3, rk, rj, 12'b0};
assign imm_lst[2] = { 11'b0, {5{op2[3]}},               op2, op3, rk};
assign imm_lst[3] = { 11'b0,          ri,               op2, op3, rk};
wire [31:0] imm;
assign imm = imm_lst[decode[6:5]];
localparam [ 2:0] opadd = 3'b000;
localparam [ 2:0] opsub = 3'b001;
localparam [ 2:0] opsll = 3'b010;
localparam [ 2:0] opsrl = 3'b011;
localparam [ 2:0] opmul = 3'b100;
localparam [ 2:0] opand = 3'b101;
localparam [ 2:0] opor  = 3'b110;
localparam [ 2:0] opxor = 3'b111;
wire [2:0] opr [7:0];
assign opr[ 0] = opadd;
assign opr[ 2] = opsub;
assign opr[ 5] = opand;
assign opr[ 6] = opor ;
assign opr[ 7] = opxor;
assign opr[ 4] = opmul;
wire [2:0] opi [7:0];
assign opi[ 1] = opsll;
assign opi[ 5] = opsrl;
assign opi[ 4] = opadd;
assign opi[ 7] = opand;
assign opi[ 6] = opor ;
wire [ 2:0] op_lst [ 4:0];
assign op_lst[0] = 3'b000;
assign op_lst[1] = opr[{op3[3], op3[1:0]}];
assign op_lst[2] = opi[{op2[3] | op3[3], op2[2], op2[0]}];
assign op_lst[3] = op2[2:0];
assign op_lst[4] = op1[2:0];
wire [ 1:0] ex;
assign ex = decode[1:0];

assign IDU_ISU_rs1   = rs1;
assign IDU_ISU_sl1   = sl1;
assign IDU_ISU_rs2   = rs2;
assign IDU_ISU_sl2   = sl2;
assign IDU_ISU_rd    = rd;
assign IDU_ISU_imm   = imm;
assign IDU_ISU_op    = op_lst[decode[4:2]];
assign IDU_ISU_ex    = ex;

endmodule