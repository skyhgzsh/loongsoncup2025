module PCU
(
	input         clk,           //时钟输入
    input         rst,           //低电平复位信号
	
	output [20:0] PC,    //当前PC
	output [ 1:0] id,    //当前指令ID
	input         fnish, //指令结束信号
	input  [29:0] inst,  //当前指令

	input         PCmis, //PC预测错误
	input  [20:0] PCnew  //新PC
);

localparam [20:0] rst_PC = 21'h0;

wire [ 3:0] op;
wire [15:0] off16;
wire [ 4:0] rj, ri;
assign {op, off16, rj, ri} = inst;

reg  [20:0] reg_PC;
reg  [ 1:0] reg_id;
reg         reg_PCmis;
reg  [20:0] reg_PCnew;

wire [20:0] imm_lst [3:0];
wire        imm_b16;
wire        imm_b21;
wire [20:0] imm;
wire        newPC_en;
wire [20:0] prd_PC;

assign PC = reg_PC;
assign id = reg_id;

assign imm_lst[0] = 1; //正常加一
assign imm_lst[1] = {{5{off16[15]}}, off16}; //16位立即数
assign imm_lst[2] = {            ri, off16}; //21（实际上是16，但是PC本身就21位）
assign imm_b16    = (op[3:1] == 3'b111 && off16[15]); //分支预测，向前跳向后不跳
assign imm_b21    = (op[3:1] == 3'b110);         //必定的相对PC跳转
assign prd_PC     = reg_PC + imm_lst[{imm_b21, imm_b16}];

always @(posedge clk)
begin
	if(rst)
	begin
		reg_PCnew <= rst_PC;
		reg_PCmis <= 1'b0;
	end	
	else if(PCmis)
	begin
		reg_PCnew <= PCnew;
		reg_PCmis <= 1'b1;
	end
	else if(fnish)
	begin
		reg_PCnew <= rst_PC;
		reg_PCmis <= 1'b0;
	end
end

always @(posedge clk)
begin
	if(rst)
	begin
		reg_PC <= rst_PC;
		reg_id <= 2'b00;
	end
	else if(fnish)
	begin
		if(reg_PCmis)
		begin
			reg_PC <= reg_PCnew;
			reg_id <= reg_id + 1;
		end
		else
		begin
			reg_PC <= prd_PC;
		end
	end
end

endmodule