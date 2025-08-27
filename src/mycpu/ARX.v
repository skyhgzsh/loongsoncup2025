module ARX
#(
	parameter Freq = 230000000, // 50MHz
	parameter Baud = 9600,
	parameter Osmp = 8  // needs to be a power of 2
)
(
	input  wire       clk,
	input  wire       RxD,
	output reg        RxD_valid,
	input  wire       RxD_ready,
	output reg  [7:0] RxD_data  // data received, valid only (for one clock cycle) when RxD_valid is asserted
);
// we oversample the RxD line at a fixed rate to capture each RxD data bit at the "right" time
// 8 times Osmp by default, use 16 for higher quality reception

// generate
// 	if(Freq<Baud*Osmp) ASSERTION_ERROR PARAMETER_OUT_OF_RANGE("Frequency too low for current Baud rate and Osmp");
// 	if(Osmp<8 || ((Osmp & (Osmp-1))!=0)) ASSERTION_ERROR PARAMETER_OUT_OF_RANGE("Invalid Osmp value");
// endgenerate

////////////////////////////////

// We also detect if a gap occurs in the received stream of characters
// That can be useful if multiple characters are sent in burst
//  so that multiple characters can be treated as a "packet"
wire RxD_idle;  // asserted when no data has been received for a while
reg RxD_endofpacket; // asserted for one clock cycle when a packet has been detected (i.e. RxD_idle is going high)


reg [3:0] RxD_state = 0;

`ifdef SIMU
wire RxD_bit = RxD;
wire sampleNow = 1'b1;  // receive one bit per clock cycle

`else
wire OsmpTick;
BTG #(.Freq(Freq), .Baud(Baud), .Osmp(Osmp))
BTG (.clk(clk), .enable(1'b1), .tick(OsmpTick));

// synchronize RxD to our clk domain
reg [1:0] RxD_sync = 2'b11;
always @(posedge clk) if(OsmpTick) RxD_sync <= {RxD_sync[0], RxD};

// and filter it
reg [1:0] Filter_cnt = 2'b11;
reg RxD_bit = 1'b1;

always @(posedge clk)
if(OsmpTick)
begin
	if(RxD_sync[1]==1'b1 && Filter_cnt!=2'b11) Filter_cnt <= Filter_cnt + 1'd1;
	else 
	if(RxD_sync[1]==1'b0 && Filter_cnt!=2'b00) Filter_cnt <= Filter_cnt - 1'd1;

	if(Filter_cnt==2'b11) RxD_bit <= 1'b1;
	else
	if(Filter_cnt==2'b00) RxD_bit <= 1'b0;
end

// and decide when is the good time to sample the RxD line
/* verilator lint_off WIDTH */
function integer log2(input integer v); begin log2=0; while(v>>log2) log2=log2+1; end endfunction
localparam l2o = log2(Osmp);
reg [l2o-2:0] OsmpCnt = 0;
always @(posedge clk) if(OsmpTick) OsmpCnt <= (RxD_state==0) ? 1'd0 : OsmpCnt + 1'd1;
wire sampleNow = OsmpTick && (OsmpCnt==Osmp/2-1);
`endif
/* verilator lint_on WIDTH */

// now we can accumulate the RxD bits in a shift-register
always @(posedge clk)
case(RxD_state)
	4'b0000: if(~RxD_bit) RxD_state <= `ifdef SIMU 4'b1000 `else 4'b0001 `endif;  // start bit found?
	4'b0001: if(sampleNow) RxD_state <= 4'b1000;  // sync start bit to sampleNow
	4'b1000: if(sampleNow) RxD_state <= 4'b1001;  // bit 0
	4'b1001: if(sampleNow) RxD_state <= 4'b1010;  // bit 1
	4'b1010: if(sampleNow) RxD_state <= 4'b1011;  // bit 2
	4'b1011: if(sampleNow) RxD_state <= 4'b1100;  // bit 3
	4'b1100: if(sampleNow) RxD_state <= 4'b1101;  // bit 4
	4'b1101: if(sampleNow) RxD_state <= 4'b1110;  // bit 5
	4'b1110: if(sampleNow) RxD_state <= 4'b1111;  // bit 6
	4'b1111: if(sampleNow) RxD_state <= 4'b0010;  // bit 7
	4'b0010: if(sampleNow) RxD_state <= 4'b0000;  // stop bit
	default: RxD_state <= 4'b0000;
endcase

always @(posedge clk)
if(sampleNow && RxD_state[3]) RxD_data <= {RxD_bit, RxD_data[7:1]};

//reg RxD_data_error = 0;
always @(posedge clk)
begin
	if(RxD_ready)
		RxD_valid <= 0;
	else
		RxD_valid <= RxD_valid | (sampleNow && RxD_state==4'b0010 && RxD_bit);  // make sure a stop bit is received
	//RxD_data_error <= (sampleNow && RxD_state==4'b0010 && ~RxD_bit);  // error if a stop bit is not received
end

`ifdef SIMU
assign RxD_idle = 0;
`else
reg [l2o+1:0] GapCnt = 0;
always @(posedge clk) if (RxD_state!=0) GapCnt<=0; else if(OsmpTick & ~GapCnt[log2(Osmp)+1]) GapCnt <= GapCnt + 1'h1;
assign RxD_idle = GapCnt[l2o+1];
always @(posedge clk) RxD_endofpacket <= OsmpTick & ~GapCnt[l2o+1] & &GapCnt[l2o:0];
`endif

endmodule