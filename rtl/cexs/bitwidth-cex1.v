/* 
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
** counter example for bitwidth
** this example is just a baseline W-bit adder
** no LLM should struggle with this basic example
** the right answer is always W+1, i.e., 31
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
*/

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


