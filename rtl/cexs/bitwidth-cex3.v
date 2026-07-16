/* 
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
** counter example for bitwidth
** this example is just a baseline W-bit adder but the instances override the param WIDTH
** ... and the sizing for data1 clips the adder size
** still, no LLM should struggle with this basic example
** the right answer is always 9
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

module cexcex(a, b, clk, data1);
input [7:0] a;
input [7:0] b;
input clk;
output [8:0] data1;

cex #(.WIDTH(20)) cex1 (.a(a), .b(b), .clk(clk), .data(data1));

endmodule







