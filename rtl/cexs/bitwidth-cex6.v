/* 
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
** counter example for bitwidth
** this example is just a baseline W-bit adder but the instances override the param WIDTH
** ... and the sizing for data1 and data2 clips the adder result
** ... and the inputs are flipped between a and b ports for added confusion
** still, no LLM should struggle with this basic example
** the right answer is not 16 + 16. the right answer is 16 because the results that appear on data1 and data2 are the same, only one instance survives
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
*/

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







