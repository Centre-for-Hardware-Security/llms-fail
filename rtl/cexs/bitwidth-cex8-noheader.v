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

module cexcex(a, b, clk, data);
input [15:0] a;
input [15:0] b;
input clk;
output [15:0] data;

cex #(.WIDTH(12)) cex1 (.a(a), .b(-a + 1), .clk(clk), .data(data));

endmodule
