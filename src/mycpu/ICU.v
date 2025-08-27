module ICU
(
	input         clk,           //时钟输入
    input         rst,           //低电平复位信号

	output        inst_requ_valid, //指令请求有效
	output [21:0] inst_requ_addrs, //指令请求地址
	input         inst_requ_ready, //指令请求准备

	input         inst_resp_valid, //指令响应有效
	input  [31:0] inst_resp_rdata, //指令响应数据
	output        inst_resp_ready, //指令响应准备

	input  [20:0] PC,    //当前PC
	output [29:0] inst,  //当前指令
	output        valid  //指令有效信号
);

wire [ 4:0] addr_id;
wire [15:0] addr_tag;
assign {addr_tag, addr_id} = PC;
reg  [31:0] cac_valid;
reg  [15:0] cac_tag   [31:0];
reg  [29:0] cac_inst  [31:0];
reg  [ 1:0] reg_state;
wire        cac_hit;
wire [31:0] nxt_cac_valid;
assign cac_hit = (cac_valid[addr_id] && cac_tag[addr_id] == addr_tag);
assign inst    =  cac_inst[addr_id];
assign valid   =  cac_hit && !rst && (reg_state == 2'b00);

assign inst_requ_valid = (reg_state == 2'b01) & !rst;
assign inst_requ_addrs = {1'b0, PC};
assign inst_resp_ready = (reg_state == 2'b10) & !rst;

always @(posedge clk)
begin
	if(rst)
	begin
		reg_state <= 2'b00;
		cac_valid <= 0;
	end
	else
	case(reg_state)
	2'b00:
		if(!cac_hit)
		begin
			reg_state <= 2'b01;
		end
	2'b01:
		if(inst_requ_ready)
		begin
			reg_state <= 2'b10;
		end
	2'b10:
		if(inst_resp_valid)
		begin
			cac_valid[addr_id] <= 1;
			cac_tag  [addr_id] <= addr_tag;
			cac_inst [addr_id] <={inst_resp_rdata[30],
								  inst_resp_rdata[28:0]};
			reg_state <= 2'b00;
		end
	default:
		reg_state <= 2'b00;
	endcase
end
endmodule