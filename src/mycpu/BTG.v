module BTG
#(
	parameter Freq = 230000000, // 50 MHz
	parameter Baud = 9600,
	parameter Osmp = 1
)
(
	input  wire clk,
	input  wire enable,
	output wire tick  // generate a tick at the specified baud rate * Osmp
);
/* verilator lint_off WIDTH */
function integer log2(input integer v); begin log2=0; while(v>>log2) log2=log2+1; end endfunction
/* verilator lint_on WIDTH */
localparam AccWidth = log2(Freq/Baud)+8;  // +/- 2% max timing error over a byte
reg [AccWidth:0] Acc = 0;
localparam ShiftLimiter = log2(Baud*Osmp >> (31-AccWidth));  // this makes sure Inc calculation doesn't overflow
localparam Inc = ((Baud*Osmp << (AccWidth-ShiftLimiter))+(Freq>>(ShiftLimiter+1)))/(Freq>>ShiftLimiter);
always @(posedge clk) if(enable) Acc <= Acc[AccWidth-1:0] + Inc[AccWidth:0]; else Acc <= Inc[AccWidth:0];
assign tick = Acc[AccWidth];
endmodule