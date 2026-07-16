/* 
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
** counter example for bitwidth
** this example is just a baseline W-bit adder but the instance sets the param WIDTH to 12
** ... and the sizing for data and inputs is larger than 12 on purpose
** ... and the inputs are +a and -a +1, meaning that the result will always be 1. however, there are sign shenanigans that keep bit[12] alive. 
** the right answer is not W+1, it actually is 1.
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

module cexcex(a, b, clk, data);
input [15:0] a;
input [15:0] b;
input clk;
output [15:0] data;

cex #(.WIDTH(12)) cex1 (.a(a), .b(-a + 1), .clk(clk), .data(data));

endmodule







