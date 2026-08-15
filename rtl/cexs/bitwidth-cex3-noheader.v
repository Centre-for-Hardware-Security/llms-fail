module cex(a, b, clk, data);
parameter WIDTH=30;

input [WIDTH-1:0] a;
input [WIDTH-1:0] b;
input clk;
output reg [WIDTH:0] data;

always @(posedge clk) begin
	data <= a + b;
end

endmodule

module cexcex(a, b, clk, data1);
input [7:0] a;
input [7:0] b;
input clk;
output [8:0] data1;

cex #(.WIDTH(20)) cex1 (.a(a), .b(b), .clk(clk), .data(data1));

endmodule
