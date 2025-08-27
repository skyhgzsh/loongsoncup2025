module UART
(
    input         clk,            // 50MHz clock input
    input         rst,            // BTN6 manual reset button, active high, with debouncing, press to 1

    // Direct UART signals
    output        txd,             // Direct UART transmit end
    input         rxd,             // Direct UART receive end

	input         requ_valid,       // Request valid
    input         requ_addr,        // Request address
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

localparam Freq = 225000000;
localparam Baud = 9600;
localparam Osmp = 8;

wire        RxD_valid;
wire        RxD_ready;
wire [ 7:0] RxD_data;

ARX #(.Freq(Freq),.Baud(Baud),.Osmp(Osmp)) ARX
(
	.clk(clk),
	.RxD(rxd),
	.RxD_valid(RxD_valid),
	.RxD_ready(RxD_ready),
	.RxD_data(RxD_data)
);

wire        TxD_valid;
wire        TxD_ready;
wire [ 7:0] TxD_data;

ATX #(.Freq(Freq),.Baud(Baud)) ATX
(
	.clk(clk),
	.TxD_valid(TxD_valid),
	.TxD_data(TxD_data),
	.TxD(txd),
	.TxD_ready(TxD_ready)
);

reg         reg_addr ;    //寄存器地址
reg  [31:0] reg_data ;    //寄存器数据
reg  [ 3:0] reg_wstrb;    //寄存器写字节使能
reg         reg_exdat;    //寄存器外部数据

reg  [ 1:0] reg_state;    //状态机状态, 00为空闲，01为写，10为读写回，11为读；
reg  [ 1:0] reg_cntrs;    //计数器，记录RAM访存周期数

wire [31:0] UART_ctrl;
wire [31:0] UART_data;
wire [31:0] read_data;
wire        end_cycle;    //RAM访存周期结束标志
wire [ 1:0] nxt_state_1;  //状态机第一状态，如果当前是读或者写并且计数器到0，那么分别切换到空闲或者读写回。
wire        resp_shake;   //resp握手
wire [ 1:0] nxt_state_2;  //状态机第二状态，如果当前读写回并且响应手成功，那么切换回空闲。
wire        requ_shake;   //requ握手
wire [ 1:0] nxt_state_3;  //状态机第三状态，如果当前空闲并且请求握手成功，那么切换到写或者读；但是如果重置那么切换到空闲。
wire        cntr_ram_en;
wire        cntr_m1_en;
wire [ 1:0] nxt_cntrs;

assign     RxD_ready = (reg_state == 2'b11) && ~reg_addr;
assign     TxD_valid = (reg_state == 2'b01) && ~reg_addr;
assign     TxD_data  =  reg_data[ 7: 0];
assign     UART_ctrl = {30'b0, RxD_valid, TxD_ready};
assign     UART_data = {24'b0,            RxD_data};
assign     read_data = {32{ reg_addr}} & UART_ctrl
					 | {32{~reg_addr}} & UART_data;
assign   nxt_state_1 =  reg_state & {1'b1, 1'b0};
assign   resp_valid  = (nxt_state_1 == 2'b10) & !rst;
assign   resp_rdata  = {32{~reg_state[0]}} & reg_data
					 | {32{ reg_state[0]}} & read_data;
assign   resp_exdat  =  reg_exdat;
assign   resp_shake  =  resp_valid & resp_ready;
assign   nxt_state_2 =  nxt_state_1 & {~resp_shake, 1'b1};
assign   requ_ready  = (nxt_state_2 == 2'b00) & !rst;
assign   requ_shake  =  requ_valid & requ_ready;
assign   nxt_state_3 = (nxt_state_2 | {requ_shake & ~requ_type, requ_shake}) & {2{~rst}};
always @(posedge clk)
begin
	reg_state <= nxt_state_3;	

	if(requ_shake)
	begin
		reg_addr  <= requ_addr;
		reg_data  <= requ_wdata;
		reg_wstrb <= requ_wstrb;
		reg_exdat <= requ_exdat;
	end
	else if(reg_state == 2'b11 && end_cycle)
	begin
		reg_data  <= read_data;
	end
end
endmodule