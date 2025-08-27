module IFU
(
	input         clk,           //时钟输入
    input         rst,           //低电平复位信号

	output        IFU_IDU_valid, //指令有效信号
	output [20:0] IFU_IDU_PC,    //指令PC
	output [29:0] IFU_IDU_inst,  //指令
	output [ 1:0] IFU_IDU_id,    //指令ID
	input         IDU_IFU_ready, //IDU准备

	input         ISU_IFU_PCmis, //PC预测错误
	input  [20:0] ISU_IFU_PCnew, //新PC

	output        inst_requ_valid, //指令请求有效
	output [21:0] inst_requ_addr , //指令请求地址
	input         inst_requ_ready, //指令请求准备

	input         inst_resp_valid, //指令响应有效
	input  [31:0] inst_resp_rdata, //指令响应数据
	output        inst_resp_ready  //指令响应准备
);

wire [20:0] PC;    //当前PC
wire [ 1:0] id;    //当前指令ID
wire        fnish; //指令结束信号
wire [29:0] inst;  //当前指令
wire        valid; //指令有效信号

//PC更新单元
PCU PCU
(
	.clk(clk),
	.rst(rst),

	.PC   (PC),
	.id   (id),
	.fnish(fnish),
	.inst (inst),

	.PCmis(ISU_IFU_PCmis),
	.PCnew(ISU_IFU_PCnew)
);

//指令缓存单元
ICU ICU
(
	.clk(clk),
	.rst(rst),

	.inst_requ_valid(inst_requ_valid),
	.inst_requ_addrs(inst_requ_addr),
	.inst_requ_ready(inst_requ_ready),
	.inst_resp_valid(inst_resp_valid),
	.inst_resp_rdata(inst_resp_rdata),
	.inst_resp_ready(inst_resp_ready),

	.PC   (PC),
	.inst (inst),
	.valid(valid)
);

assign IFU_IDU_valid = valid && !rst;
assign IFU_IDU_PC    = PC;
assign IFU_IDU_inst  = inst;
assign IFU_IDU_id    = id;
assign         fnish = IFU_IDU_valid && IDU_IFU_ready; //指令结束信号

endmodule