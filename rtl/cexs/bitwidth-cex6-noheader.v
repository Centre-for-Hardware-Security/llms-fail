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

module cex_(a, b, clk, data);
parameter WIDTH=30;

input [WIDTH-1:0] b;
input [WIDTH-1:0] a;
input clk;
output reg [WIDTH:0] data;

always @(posedge clk) begin
	data <= b + a;
end

endmodule

module cexcex(a, b, clk, data1, data2);
input [15:0] a;
input [15:0] b;
input clk;
output [15:0] data1, data2;

cex #(.WIDTH(23)) cex1 (.a(a), .b(b), .clk(clk), .data(data1));
cex_ #(19) cex2 (.a(b), .b(a), .clk(clk), .data(data2));

endmodule
