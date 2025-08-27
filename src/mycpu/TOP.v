module TOP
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
    output        resp_ready       // Response ready
);

wire        inst_requ_valid;
wire [21:0] inst_requ_addr;
wire        inst_requ_ready;
wire        inst_resp_valid;
wire [31:0] inst_resp_rdata;
wire        inst_resp_ready;

wire        data_requ_valid;
wire [21:0] data_requ_addr;
wire        data_requ_type;
wire [31:0] data_requ_wdata;
wire [ 3:0] data_requ_wstrb;
wire        data_requ_ready;
wire        data_resp_valid;
wire [31:0] data_resp_rdata;
wire        data_resp_ready;

ARB ARB
(
	.clk(clk),
	.rst(rst),

	.requ_valid(requ_valid),
	.requ_addr (requ_addr),
	.requ_type (requ_type),
	.requ_wdata(requ_wdata),
	.requ_wstrb(requ_wstrb),
	.requ_exdat(requ_exdat),
	.requ_ready(requ_ready),

	.resp_valid(resp_valid),
	.resp_rdata(resp_rdata),
	.resp_exdat(resp_exdat),
	.resp_ready(resp_ready),

	.inst_requ_valid(inst_requ_valid),
	.inst_requ_addr (inst_requ_addr),
	.inst_requ_ready(inst_requ_ready),

	.inst_resp_valid(inst_resp_valid),
	.inst_resp_rdata(inst_resp_rdata),
	.inst_resp_ready(inst_resp_ready),

	.data_requ_valid(data_requ_valid),
	.data_requ_addr (data_requ_addr),
	.data_requ_type (data_requ_type),
	.data_requ_wdata(data_requ_wdata),
	.data_requ_wstrb(data_requ_wstrb),
	.data_requ_ready(data_requ_ready),

	.data_resp_valid(data_resp_valid),
	.data_resp_rdata(data_resp_rdata),
	.data_resp_ready(data_resp_ready)
);


wire        IFU_IDU_valid;
wire [20:0] IFU_IDU_PC;
wire [29:0] IFU_IDU_inst;
wire [ 1:0] IFU_IDU_id;
wire        IDU_IFU_ready;

wire        ISU_IFU_PCmis;
wire [20:0] ISU_IFU_PCnew;

IFU IFU
(
	.clk(clk),
	.rst(rst),

	.IFU_IDU_valid(IFU_IDU_valid),
	.IFU_IDU_PC   (IFU_IDU_PC),
	.IFU_IDU_inst (IFU_IDU_inst),
	.IFU_IDU_id   (IFU_IDU_id),
	.IDU_IFU_ready(IDU_IFU_ready),

	.ISU_IFU_PCmis(ISU_IFU_PCmis),
	.ISU_IFU_PCnew(ISU_IFU_PCnew),

	.inst_requ_valid(inst_requ_valid),
	.inst_requ_addr (inst_requ_addr),
	.inst_requ_ready(inst_requ_ready),
	.inst_resp_valid(inst_resp_valid),
	.inst_resp_rdata(inst_resp_rdata),
	.inst_resp_ready(inst_resp_ready)
);


wire        IDU_ISU_valid;
wire [20:0] IDU_ISU_PC;
wire [ 4:0] IDU_ISU_rs1;
wire [ 1:0] IDU_ISU_sl1;
wire [ 4:0] IDU_ISU_rs2;
wire [ 1:0] IDU_ISU_sl2;
wire [ 4:0] IDU_ISU_rd;
wire [ 1:0] IDU_ISU_id;
wire [31:0] IDU_ISU_imm;
wire [ 1:0] IDU_ISU_ex;
wire [ 2:0] IDU_ISU_op;
wire        ISU_IDU_ready;

IDU IDU
(
	.clk(clk),
	.rst(rst),

	.IFU_IDU_valid(IFU_IDU_valid),
	.IFU_IDU_PC   (IFU_IDU_PC),
	.IFU_IDU_inst (IFU_IDU_inst),
	.IFU_IDU_id   (IFU_IDU_id),
	.IDU_IFU_ready(IDU_IFU_ready),

	.IDU_ISU_valid(IDU_ISU_valid),
	.IDU_ISU_PC   (IDU_ISU_PC),
	.IDU_ISU_rs1  (IDU_ISU_rs1),
	.IDU_ISU_sl1  (IDU_ISU_sl1),
	.IDU_ISU_rs2  (IDU_ISU_rs2),
	.IDU_ISU_sl2  (IDU_ISU_sl2),
	.IDU_ISU_rd   (IDU_ISU_rd),
	.IDU_ISU_id   (IDU_ISU_id),
	.IDU_ISU_imm  (IDU_ISU_imm),
	.IDU_ISU_ex   (IDU_ISU_ex),
	.IDU_ISU_op   (IDU_ISU_op),
	.ISU_IDU_ready(ISU_IDU_ready)
);

wire [ 1:0] ISU_EXU_valid;
wire [ 2:0] ISU_EXU_op;
wire [31:0] ISU_EXU_src1;
wire [31:0] ISU_EXU_src2;
wire [23:0] ISU_EXU_imm;//for lsu only
wire [ 4:0] ISU_EXU_rd;
wire [ 1:0] EXU_ISU_ready;

wire        WBU_ISU_wen;
wire [ 4:0] WBU_ISU_waddr;
wire [31:0] WBU_ISU_wdata;

ISU ISU
(
	.clk(clk),
	.rst(rst),

	.IDU_ISU_valid(IDU_ISU_valid),
	.IDU_ISU_PC   (IDU_ISU_PC),
	.IDU_ISU_rs1  (IDU_ISU_rs1),
	.IDU_ISU_sl1  (IDU_ISU_sl1),
	.IDU_ISU_rs2  (IDU_ISU_rs2),
	.IDU_ISU_sl2  (IDU_ISU_sl2),
	.IDU_ISU_rd   (IDU_ISU_rd),
	.IDU_ISU_id   (IDU_ISU_id),
	.IDU_ISU_imm  (IDU_ISU_imm),
	.IDU_ISU_ex   (IDU_ISU_ex),
	.IDU_ISU_op   (IDU_ISU_op),
	.ISU_IDU_ready(ISU_IDU_ready),

	.ISU_IFU_PCmis(ISU_IFU_PCmis),
	.ISU_IFU_PCnew(ISU_IFU_PCnew),

	.ISU_EXU_valid(ISU_EXU_valid),
	.ISU_EXU_op   (ISU_EXU_op),
	.ISU_EXU_src1 (ISU_EXU_src1),
	.ISU_EXU_src2 (ISU_EXU_src2),
	.ISU_EXU_imm  (ISU_EXU_imm),
	.ISU_EXU_rd   (ISU_EXU_rd),
	.EXU_ISU_ready(EXU_ISU_ready),

	.WBU_ISU_wen  (WBU_ISU_wen),
	.WBU_ISU_waddr(WBU_ISU_waddr),
	.WBU_ISU_wdata(WBU_ISU_wdata)
);

EXU EXU
(
	.clk(clk),
	.rst(rst),

	.ISU_EXU_valid(ISU_EXU_valid),
	.ISU_EXU_op   (ISU_EXU_op),
	.ISU_EXU_src1 (ISU_EXU_src1),
	.ISU_EXU_src2 (ISU_EXU_src2),
	.ISU_EXU_imm  (ISU_EXU_imm),
	.ISU_EXU_rd   (ISU_EXU_rd),
	.EXU_ISU_ready(EXU_ISU_ready),

	.data_requ_valid(data_requ_valid),
	.data_requ_addr (data_requ_addr),
	.data_requ_type (data_requ_type),
	.data_requ_wdata(data_requ_wdata),
	.data_requ_wstrb(data_requ_wstrb),
	.data_requ_ready(data_requ_ready),

	.data_resp_valid(data_resp_valid),
	.data_resp_rdata(data_resp_rdata),
	.data_resp_ready(data_resp_ready),

	.WBU_ISU_wen  (WBU_ISU_wen),
	.WBU_ISU_waddr(WBU_ISU_waddr),
	.WBU_ISU_wdata(WBU_ISU_wdata)
);

endmodule