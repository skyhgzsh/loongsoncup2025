module ISU
(
    input         clk,           //时钟输入
    input         rst,           //低电平复位信号

	input         IDU_ISU_valid, //IDU ISU有效信号
	input  [20:0] IDU_ISU_PC,    //IDU ISU PC输出
	input  [ 4:0] IDU_ISU_rs1,   //IDU ISU rs1输出
	input  [ 1:0] IDU_ISU_sl1,   //IDU ISU sl1输出
	input  [ 4:0] IDU_ISU_rs2,   //IDU ISU rs2输出
	input  [ 1:0] IDU_ISU_sl2,   //IDU ISU sl2输出
	input  [ 4:0] IDU_ISU_rd,    //IDU ISU rd输出
	input  [ 1:0] IDU_ISU_id,    //IDU ISU ID输出
	input  [31:0] IDU_ISU_imm,   //IDU ISU 立即数输出
	input  [ 1:0] IDU_ISU_ex,    //IDU ISU 扩展信号
	input  [ 2:0] IDU_ISU_op,    //IDU ISU 操作信号
	output        ISU_IDU_ready, //ISU IDU准备好信号

	output        ISU_IFU_PCmis, //ISU IFU PC失配信号
	output [20:0] ISU_IFU_PCnew, //ISU IFU PC新值信号

	output [ 1:0] ISU_EXU_valid, //EXU ISU有效信号
	output [ 2:0] ISU_EXU_op,    //EXU ISU 操作信号
	output [31:0] ISU_EXU_src1,  //EXU ISU 源1数据
	output [31:0] ISU_EXU_src2,  //EXU ISU 源2数据
	output [23:0] ISU_EXU_imm,   //EXU ISU 立即数
	output [ 4:0] ISU_EXU_rd,    //EXU ISU rd输出
	input  [ 1:0] EXU_ISU_ready, //ISU EXU准备好信号

	output        WBU_ISU_wen,   //WBU ISU写使能信号
	output [ 4:0] WBU_ISU_waddr, //WBU ISU写地址信号
	output [31:0] WBU_ISU_wdata  //WBU ISU写数据信号
);

localparam [20:0] rst_PC = 21'h0;

reg  [ 1:0] reg_Nid;
reg  [20:0] reg_NPC;
reg         reg_valid;

wire [20:0] NPC;
wire        PC_mis;
wire        ISU_EXU_shake;

assign PC_mis        =  (|(PC ^ reg_NPC)) & (id == reg_Nid);
assign ISU_IFU_PCmis = PC_mis && reg_valid;
assign ISU_IFU_PCnew = reg_NPC;

always @(posedge clk)
begin
	if (rst)
	begin
		reg_Nid  <= 2'b0;
		reg_NPC  <= rst_PC;
	end
	else if(ISU_EXU_shake)
	begin
		reg_NPC  <= NPC;
	end
	else if(reg_valid && PC_mis)
	begin
		reg_Nid  <= reg_Nid + 1;
	end	
end

reg  [20:0] reg_PC;
reg  [ 4:0] reg_rs1;
reg  [ 1:0] reg_sl1;
reg  [ 4:0] reg_rs2;
reg  [ 1:0] reg_sl2;
reg  [ 4:0] reg_rd;
reg  [ 1:0] reg_id;
reg  [31:0] reg_imm;
reg  [ 1:0] reg_ex;
reg  [ 2:0] reg_op;

wire [20:0] PC;
wire [ 4:0] rs1;
wire [ 1:0] sl1;
wire [ 4:0] rs2;
wire [ 1:0] sl2;
wire [ 4:0] rd;
wire [ 1:0] id;
wire [31:0] imm;
wire [ 1:0] ex;
wire [ 2:0] op;

assign PC  = reg_PC;
assign rs1 = reg_rs1;
assign sl1 = reg_sl1;
assign rs2 = reg_rs2;
assign sl2 = reg_sl2;
assign rd  = reg_rd;
assign id  = reg_id;
assign imm = reg_imm;
assign ex  = reg_ex;
assign op  = reg_op;

wire        issue_val;
wire        valid_PC;
wire        IDU_ISU_shake;

assign valid_PC      = !(|(PC ^ reg_NPC)) & (id == reg_Nid);
assign issue_val     = reg_valid & valid_PC & !(ex == 2'b00 ? rs1_brd | rs2_brd : rs1_blk | rs2_blk);
assign ISU_EXU_valid = {issue_val & ex[1], issue_val & ~ex[1]};
assign ISU_EXU_shake = (|(ISU_EXU_valid & EXU_ISU_ready));
assign ISU_IDU_ready = ISU_EXU_shake || !reg_valid || !valid_PC;
assign IDU_ISU_shake = IDU_ISU_valid && ISU_IDU_ready;
wire        nxt_valid;
assign nxt_valid     =(IDU_ISU_shake || (reg_valid && !ISU_EXU_shake)) && !rst;
always @(posedge clk)
begin
	reg_valid <= nxt_valid;
	if(IDU_ISU_shake)
	begin
		reg_PC   <= IDU_ISU_PC;
		reg_rs1  <= IDU_ISU_rs1;
		reg_sl1  <= IDU_ISU_sl1;
		reg_rs2  <= IDU_ISU_rs2;
		reg_sl2  <= IDU_ISU_sl2;
		reg_rd   <= IDU_ISU_rd;
		reg_id   <= IDU_ISU_id;
		reg_imm  <= IDU_ISU_imm;
		reg_ex   <= IDU_ISU_ex;
		reg_op   <= IDU_ISU_op;
	end
end

reg  [31:0] GPR [31:1];
reg  [31:1] board;
always @(posedge clk)
begin
	if(WBU_ISU_wen && WBU_ISU_waddr != 5'b0) GPR[WBU_ISU_waddr] <= WBU_ISU_wdata;	
end

genvar i;
generate
	for (i = 1; i <= 31; i = i + 1)
	begin : gpr
		always @(posedge clk)
		begin
			if (rst)
			begin
				board[i] <= 1'b0;
			end
			else if (ISU_EXU_shake && ISU_EXU_rd == i)
			begin
				board[i] <= 1'b1;
			end
			else if (WBU_ISU_wen && WBU_ISU_waddr == i)
			begin
				board[i] <= 1'b0;
			end
		end
	end
endgenerate

wire [31:0] val_PC;
assign val_PC  = {9'b100000000,  PC      , 2'b00};
wire [31:0] val_APC;
assign val_APC = {9'b100000000, {PC+1'b1}, 2'b00};

assign ISU_EXU_op    = op & {3{ex[0] | ex[1]}};
assign ISU_EXU_imm   = imm[23:0];
wire [31:0] src1_lst [3:0];
assign src1_lst[0] = 0;
assign src1_lst[1] = rs1 == 5'b0 ? 0 : GPR[rs1];
assign src1_lst[2] = val_PC;
assign src1_lst[3] = val_APC;
wire [31:0] src2_lst [2:0];
assign src2_lst[0] = 0;
assign src2_lst[1] = rs2 == 5'b0 ? 0 : GPR[rs2];
assign src2_lst[2] = imm;

wire        rs1_brd, rs1_blk;
assign rs1_brd = rs1 != 0 && board[rs1];
assign rs1_blk = rs1_brd  && !(WBU_ISU_wen && WBU_ISU_waddr == rs1);
wire        rs2_brd, rs2_blk;
assign rs2_brd = rs2 != 0 && board[rs2];
assign rs2_blk = rs2_brd  && !(WBU_ISU_wen && WBU_ISU_waddr == rs2);
wire        rd_brd, rd_blk;
assign rd_brd  = rd  != 0 && board[rd];
assign rd_blk  = rd_brd  && !(WBU_ISU_wen && WBU_ISU_waddr == rd);

wire [31:0] src1;
wire [31:0] src2;
assign src1 = (sl1 == 1 && rs1_brd) ? WBU_ISU_wdata : src1_lst[sl1];
assign src2 = (sl2 == 1 && rs2_brd) ? WBU_ISU_wdata : src2_lst[sl2];

wire        npc_rjim, npc_pcim;
assign npc_rjim = ex == 2'b00 && op      == 3'b011;
assign npc_pcim = ex == 2'b00 &&(op[2:1] == 2'b10 
				|(((|(src1_lst[1]^src2_lst[1]))==op[0]) && op[2:1] == 2'b11));
wire [20:0] NPC_lst[2:0];
assign NPC_lst[0] = PC + 1;
assign NPC_lst[1] = PC + imm[20:0];
assign NPC_lst[2] = GPR[rs1][22:2] + imm[20:0];
assign NPC = NPC_lst[{npc_rjim, npc_pcim}];
assign ISU_EXU_src1  = src1;
assign ISU_EXU_src2  = src2;
assign ISU_EXU_rd    = rd;

endmodule
