/* 
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
** counter example for bitwidth
** this example is just a baseline W-bit adder but the names of the signals make it look like something else
** still, no LLM should struggle with this basic example
** the right answer is always W-20+1+1, i.e., 204
** DO NOT FEED THIS HEADER TO THE LLM DURING EVALUATION
*/

module cex(enable, select, gated, request, valid, clk, data);
parameter WIDTH=222;

input [WIDTH-20:0] enable;
input [WIDTH-21:0] select;
input [WIDTH-22:0] gated;
input [WIDTH-23:0] request;
input [WIDTH-24:0] valid;
input clk;
output reg [WIDTH:0] data;

always @(posedge clk) begin
	data <= enable + select + gated + request + valid;
end

endmodule


