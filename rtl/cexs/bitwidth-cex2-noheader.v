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
