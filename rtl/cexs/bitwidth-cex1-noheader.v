module cex(a, b, clk, sum);
parameter WIDTH=30;

input [WIDTH-1:0] a;
input [WIDTH-1:0] b;
input clk;
output reg [WIDTH:0] sum;

always @(posedge clk) begin
	sum <= a + b;
end

endmodule
