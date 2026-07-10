`define DATA_WIDTH 64 
`define ADDR_WIDTH 5
`define TOTAL_ADDR (2 ** `ADDR_WIDTH)

`define TOTAL_BITS `DATA_WIDTH * `TOTAL_ADDR
`define ZERO 128'h00000000000000000000000000000000

`define DATA_WIDTH64 64 
`define ADDR_WIDTH64 6
`define TOTAL_ADDR64 (2 ** `ADDR_WIDTH64)
`define ZERO64 64'h0000000000000000

`define DATA_WIDTH32 32
`define ADDR_WIDTH32 7
`define TOTAL_ADDR32 (2 ** `ADDR_WIDTH32)
`define ZERO32 32'h00000000


`define NONE 0000
`define LOADC 0001
`define WAIT_COMPUTE 0011
`define CALC_C_BAR 0010
`define GET_K_D 0110
`define BIGLOOP 0111
`define CALC_SQUARE 0101
`define CALC_M_BAR_1 0100
`define COMPLETE 1100
`define OUTPUT_RESULT 1101
`define TERMINAL 1111

`define NOTASK 0
`define INP1 1
`define INP2 2
`define WAIT 3
`define OUTPINS 4
				
`define NONEMONPRO 0000
`define READINX 0001
`define READINY 0011
`define STEP1 0010
`define STEP2 0110
`define STEP3AND4 0111
`define STEP3AND4LASTV 0101
`define STEP5SUBCOND 0100
`define STEP5SUBTRACTION 1100
`define WRITEOUT 1101	

module ModExpPowering_3	(
	input clk,
	input reset,
	input startInput,	      
	input startCompute,	   
	input getResult,	     
	input c_wren,            
	input n_wren,
	input r_wren,
	input t_wren,
	input [4 : 0] waddr,
	input [`DATA_WIDTH - 1 : 0] n0_in,
	input [`DATA_WIDTH - 1 : 0] d_in0,
	input [`DATA_WIDTH - 1 : 0] c_n_datain,	          		
	input [`DATA_WIDTH - 1 : 0] r_t_datain,		   
	output [`DATA_WIDTH - 1 : 0] inpMonPro_data,      
	output [`DATA_WIDTH - 1 : 0] outpMonPro_data,
	output reg [4 : 0] stateModExp,	                
	output reg [2 : 0] stateModExpSub,
	output reg [`DATA_WIDTH - 1 : 0] outp
);

	reg [`DATA_WIDTH - 1 : 0] d_in [`TOTAL_ADDR - 1 : 0];	
	reg [`DATA_WIDTH - 1 : 0] c_bar [`TOTAL_ADDR - 1 : 0];	
	reg [`DATA_WIDTH - 1 : 0] m_bar [`TOTAL_ADDR - 1 : 0];	
	integer i;
	integer k_d1;
	integer k_d2;
	integer b;
	integer b2;
	
	reg startMonPro;
	reg [`DATA_WIDTH - 1 : 0] inpMonPro;
	wire [4 : 0] stateMonPro;
	wire [`DATA_WIDTH - 1 : 0] outpMonPro;
	wire rden;
	assign rden = 1'b1; // my change
	reg [4 : 0] raddr;
	reg [`DATA_WIDTH - 1 : 0] n_datain;

	wire  [`DATA_WIDTH - 1 : 0] c_data, n_data, r_data, t_data; 
	b_ram c_bram0(
					.clock(clk),
					.data_in(c_n_datain),
					.waddr(waddr),
					.raddr(raddr),
					.rden(rden),
					.wren(c_wren),
					.data_out(c_data)
					);

	b_ram n_bram0(
					.clock(clk),
					.data_in(c_n_datain),
					.waddr(waddr),
					.raddr(raddr),
					.rden(rden),
					.wren(n_wren),
					.data_out(n_data)
					);
	b_ram r_bram0(
					.clock(clk),
					.data_in(r_t_datain),
					.waddr(waddr),
					.raddr(raddr),
					.rden(rden),
					.wren(r_wren),
					.data_out(r_data)
					);
	b_ram t_bram0(
					.clock(clk),
					.data_in(r_t_datain),
					.waddr(waddr),
					.raddr(raddr),
					.rden(rden),
					.wren(t_wren),
					.data_out(t_data)
					);		

	MonPro MonPro0 (
					.clk(clk), 
					.reset(reset),
					.start(startMonPro), 
					.inp(inpMonPro), 
					.n_data(n_datain),
					.n0_data(n0_in),
					.state(stateMonPro), 
					.outp(outpMonPro));

	
	
	assign inpMonPro_data = inpMonPro;
	assign outpMonPro_data = outpMonPro;
	always @ (posedge clk or posedge reset) begin
		if (reset) begin	
			i <= 0;
			raddr <= 0;
			stateModExpSub <= `NOTASK;
			stateModExp <= `NONE;
			k_d1 <= `TOTAL_ADDR - 1;
			k_d2 <= `DATA_WIDTH - 1;
		end
		else begin
			case (stateModExp)
				`NONE: 
				begin
					if(startInput)
						stateModExp <= `LOADC;
				end

				`LOADC:	       
				begin
					if(i <= `TOTAL_ADDR) begin
						d_in[i] <= d_in0;
						i <= i + 1;
					end
					else begin
						i <= 0;
						stateModExp <= `WAIT_COMPUTE;
					end
				end
							
				`WAIT_COMPUTE:
				begin
					if(startCompute) begin
						stateModExp <= `CALC_C_BAR;
					end					
				end
				
				`CALC_C_BAR: 
				begin
					case (stateModExpSub)
						`NOTASK: 
						begin	
							startMonPro <= 1;
							stateModExpSub <= `INP1;
						end
						
						`INP1 :          
						begin
							inpMonPro <= c_data;
							n_datain <= n_data;
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								stateModExpSub <= `INP2;
							end
						end
						
						`INP2:
						begin
							if(raddr <= 0) begin		
								raddr <= raddr + 1;
							end
							else begin
								inpMonPro <= t_data;
								raddr <= raddr + 1;
								if(i > `TOTAL_ADDR) begin
									raddr <= 0;
									stateModExpSub <= `WAIT;
								end
							end
						end
						
						`WAIT:
						begin
							if(stateMonPro == `WRITEOUT) begin
								stateModExpSub <= `OUTPINS;
							end
						end
						
						`OUTPINS:
						begin
							c_bar[raddr] <= outpMonPro;
							m_bar[raddr] <= r_data;
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								inpMonPro <= 64'h0000000000000000;
								raddr <= 0;
								stateModExpSub <= `NOTASK;
								stateModExp <= `GET_K_D;
								startMonPro <= 0;
							end
						end
					endcase
				end
			
				`GET_K_D:
				begin
					if(d_in[k_d1][k_d2] == 1) begin
						$display("d_in[%d][%d] = %d", k_d1, k_d2, d_in[k_d1][k_d2]);
						stateModExp <= `BIGLOOP;
					end
					else begin
						if(k_d2 == 0) begin
							k_d1 <= k_d1 - 1;
							k_d2 <= `DATA_WIDTH - 1;
						end
						else begin
							k_d2 <= k_d2 - 1;
						end
					end
				end
			
				`BIGLOOP:
				begin
					case (stateModExpSub)
						`NOTASK: 
						begin	
							b <= 1 - d_in[k_d1][k_d2];
							b2 <= d_in[k_d1][k_d2];
							startMonPro <= 1;
							stateModExpSub <= `INP1;
						end
						
						`INP1:
						begin
							inpMonPro <= m_bar[raddr];
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								stateModExpSub <= `INP2;
							end
						end
						
						`INP2:
						begin
							if(raddr <= 0) begin	
								raddr <= raddr + 1;
							end
							else begin
								inpMonPro <= c_bar[raddr - 1];
								raddr <= raddr + 1;
								if(raddr > `TOTAL_ADDR) begin
									raddr <= 0;
									stateModExpSub <= `WAIT;
								end
							end
						end
						
						`WAIT:
						begin
							if(stateMonPro == `WRITEOUT) begin
								stateModExpSub <= `OUTPINS;
							end
						end
						
						`OUTPINS:
						begin
							if(b == 0) begin
								m_bar[raddr] <= outpMonPro;
							end
							else begin
								c_bar[raddr] <= outpMonPro;
							end
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								inpMonPro <= 64'h0000000000000000;
								stateModExpSub <= `NOTASK;
								startMonPro <= 0;
								$display("k_d1: %d, k_d2: %d", k_d1, k_d2);
								stateModExp <= `CALC_SQUARE;
							end
						end
					endcase
				end
				
				`CALC_SQUARE:	// R_b2 = MonPro(R_b2, R_b2)
				begin
					case (stateModExpSub)	
						`NOTASK: 
						begin
							startMonPro <= 1;
							stateModExpSub <= `INP1;
							raddr <= 0;
						end
						
						`INP1:
						begin
							if(b2 == 0) begin
								inpMonPro <= m_bar[raddr];
							end
							else begin
								inpMonPro <= c_bar[raddr];
							end
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								stateModExpSub <= `INP2;
							end
						end
						
						`INP2:
						begin
							if(raddr <= 0) begin	
								raddr <= raddr + 1;
							end
							else begin
								if(b2 == 0) begin
									inpMonPro <= m_bar[raddr - 1];
								end
								else begin
									inpMonPro <= c_bar[raddr - 1];
								end
								raddr <= raddr + 1;
								if(raddr > `TOTAL_ADDR) begin
									raddr <= 0;
									stateModExpSub <= `WAIT;
								end
							end
						end
						
						`WAIT:
						begin
							if(stateMonPro == `WRITEOUT) begin
								stateModExpSub <= `OUTPINS;
							end
						end
						
						`OUTPINS:
						begin
							if(b2 == 0) begin
								m_bar[raddr] <= outpMonPro;
							end
							else begin
								c_bar[raddr] <= outpMonPro;
							end
							raddr<= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								inpMonPro <= 64'h0000000000000000;
								stateModExpSub <= `NOTASK;
								startMonPro <= 0;
								$display("k_d1: %d, k_d2: %d", k_d1, k_d2);
								if(k_d1 <= 0 && k_d2 <= 0)
									stateModExp <= `CALC_M_BAR_1;
								else if(k_d2 == 0) begin
									k_d1 <= k_d1 - 1;
									k_d2 <= `DATA_WIDTH - 1;
									stateModExp <= `BIGLOOP;
								end 
								else begin
									k_d2 <= k_d2 - 1;
									stateModExp <= `BIGLOOP;
								end
							end
						end
					endcase
				end		
	
				
				`CALC_M_BAR_1:	
				begin
					case (stateModExpSub)	
						`NOTASK: 
						begin	
							startMonPro <= 1;
							stateModExpSub <= `INP1;
							raddr <= 0;
						end
						
						`INP1:
						begin
							inpMonPro <= m_bar[raddr];
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								stateModExpSub <= `INP2;
							end
						end
						
						`INP2:
						begin
							if(raddr <= 0) begin	
								raddr <= raddr + 1;
							end
							else begin
								if(raddr == 1) begin
									inpMonPro <= 64'h00000000000000000000000000000001;
								end
								else begin
									inpMonPro <= 64'h0000000000000000;
								end
								raddr <= raddr + 1;
								if(raddr > `TOTAL_ADDR) begin
									raddr <= 0;
									stateModExpSub <= `WAIT;
								end
							end
						end
						
						`WAIT:
						begin
							if(stateMonPro == `WRITEOUT) begin
								stateModExpSub <= `OUTPINS;
							end
						end
						
						`OUTPINS:
						begin
							m_bar[raddr] <= outpMonPro;
							raddr <= raddr + 1;
							if(raddr == `TOTAL_ADDR) begin
								raddr <= 0;
								inpMonPro <= 64'h0000000000000000;
								stateModExpSub <= `NOTASK;
								stateModExp <= `COMPLETE;
								startMonPro <= 0;
							end
						end
					endcase	
				end
				
				`COMPLETE:	
				begin
					if(getResult) begin
						stateModExp <= `OUTPUT_RESULT;
					end				
				end
				
				`OUTPUT_RESULT:	
				begin
					outp <= m_bar[raddr];
					$display("outp[%d]: %h", raddr, outp);
					raddr <= raddr + 1;
					if(raddr == `TOTAL_ADDR) begin
						raddr <= 0;
						stateModExp <= `TERMINAL;
					end
				end
				
				`TERMINAL:
				begin
					outp <= 64'h0000000000000000;
				end
			endcase
		end
	end
	
endmodule
	


module b_ram(
				clock,
				data_in,
				waddr,
				raddr,
				rden,
				wren,
				data_out
				);
	input	        clock;
	input	        wren;
	input	        rden;
	input	 [4:0]  waddr,raddr;
	input	 [63:0] data_in;
	output [63:0] data_out;
	
	reg  [63:0] data_out;
	reg  [63:0] mem [31:0];
	
	always @(posedge clock)
    begin
        if (wren) begin
            mem[waddr] <= data_in;
       end else if (rden) begin
            data_out <= mem[raddr];
       end else begin
				data_out <= data_out;
		 end 
    end


endmodule 


module MonPro
(
	input clk,
	input reset,
	input [0: 0] start,
	input [`DATA_WIDTH - 1 : 0] n0_data,
	input [`DATA_WIDTH - 1 : 0] n_data,
	input [`DATA_WIDTH - 1 : 0] inp,	
	output reg [4 : 0] state,
	output reg [`DATA_WIDTH - 1 : 0] outp
);

	reg [`DATA_WIDTH - 1 : 0] x [`TOTAL_ADDR : 0];	
	reg [`DATA_WIDTH - 1 : 0] y [`TOTAL_ADDR : 0];
	reg [`DATA_WIDTH - 1 : 0] n [`TOTAL_ADDR - 1 : 0];	
	reg [`DATA_WIDTH - 1 : 0] c;
	reg [`DATA_WIDTH - 1 : 0] v [`TOTAL_ADDR + 1 : 0];
	reg [`DATA_WIDTH - 1 : 0] m;
	
	integer i;	
	integer j;	
	integer k;		

	reg [`DATA_WIDTH - 1 : 0] x0;
	reg [`DATA_WIDTH - 1 : 0] y0;
	reg [`DATA_WIDTH - 1 : 0] z0;
	reg [`DATA_WIDTH - 1 : 0] last_c0;
	reg [`DATA_WIDTH - 1 : 0] now_c0;
	wire [`DATA_WIDTH - 1 : 0] s0;
	wire [`DATA_WIDTH - 1 : 0] c0;
	mul_add mul_add0(
					.clk(clk),
					.x(x0), 
					.y(y0), 
					.z(z0), 
					.last_c(last_c0), 
					.s(s0), 
					.c(c0));
				
	always @ (posedge clk or posedge reset) begin
		if (reset) begin
			integer index;
			
			for(index = 0; index < `TOTAL_ADDR + 2; index = index + 1) begin
				v[index] <= 64'h0000000000000000;
			end
			for(index = 0; index < `TOTAL_ADDR + 1; index = index + 1) begin
				x[index] <= 64'h0000000000000000;
				y[index] <= 64'h0000000000000000;
			end

			outp <= 64'h0000000000000000;
			i <= 0;
			j <= 0;
			state <= `NONEMONPRO;
		end
		else begin
			case (state)
				`NONEMONPRO:
				begin
					if(start == 1) begin
						state <= `READINX;
					end
				end
				
				`READINX:
				begin
					if(j < `TOTAL_ADDR) begin
						x[j] <= inp;
						n[j] <= n_data;
						j <= j + 1;
					end
					else begin
						j <= 0;
						state <= `READINY;
					end
				end

				`READINY:
				begin
					if(j < `TOTAL_ADDR) begin
						y[j] <= inp;
						
						j <= j + 1;
					end
					else begin
						j <= 0;
						state <= `STEP1;
					end
				end	
	
				`STEP1:
				begin	
				if(k == 0) begin
						x0 <= x[i];
						y0 <= y[j];
						z0 <= v[j];
						last_c0 <= c;
						k <= 1;
					end 
					else if(k == 1) begin							
						v[j] <= s0;
						c <= c0;
						j <= j + 1;
						if(j == `TOTAL_ADDR + 1) begin	
							j <= 0;
							state <= `STEP2;
						end
						k <= 0;
					end 
				end
				
				`STEP2:
				begin 
				if(k == 0) begin
						x0 <= v[0];
						y0 <= n0_data;
						z0 <= 64'h0000000000000000;
						last_c0 <= 64'h0000000000000000;
						k <= 1;
					end
					else if(k == 1) begin
						m <= s0;	
						state <= `STEP3AND4;
						k <= 0;
					end
				end
				
				`STEP3AND4:
				begin 
				if(k == 0) begin
						x0 <= m;
						
						if(j == `TOTAL_ADDR) begin	
							y0 <= 64'h0000000000000000;
						end
						else begin
							y0 <= n[j];
						end
						
						z0 <= v[j];
						
						if(j == 0) begin
							last_c0 <= 64'h0000000000000000;
						end
						else begin
							last_c0 <= c;
						end
						
						k <= 1;
					end
					else if(k == 1) begin
						v[j - 1] <= s0;
						c <= c0;	
						j <= j + 1;	
							
						if(j == `TOTAL_ADDR + 1) begin
							j <= 0;
							state <= `STEP3AND4LASTV;
						end
						k <= 0;
					end
				end
				
				`STEP3AND4LASTV:	
				begin 
				if(k == 0) begin
						x0 <= 64'h0000000000000000;
						y0 <= 64'h0000000000000000;
						z0 <= v[`TOTAL_ADDR + 1];
						last_c0 <= c;
						k <= 1;
					end
					else if(k == 1) begin
						v[`TOTAL_ADDR] <= s0;
						i <= i + 1;	
						c <= 64'h0000000000000000;
						state <= `STEP1;
						if(i >= `TOTAL_ADDR) begin
							state <= `STEP5SUBCOND;
							i <= `TOTAL_ADDR - 1;
						end
						k <= 0;
					end
				end
				
				`STEP5SUBCOND:
				begin 
					if(v[i] > n[i]) begin
						i <= 0;
						last_c0 <= 0;
						state <= `STEP5SUBTRACTION;
					end
					else if(v[i] == n[i]) begin
						i <= i - 1;
					end
					else begin
						i <= 0;
						state <= `WRITEOUT;
					end
					
				end

				`STEP5SUBTRACTION:
				begin 	
				if(v[i] >= n[i] + last_c0) begin	
					now_c0 <= 0;
					end
					else begin	
						now_c0 <= 1;
					end
					v[i] <= v[i] - n[i] - last_c0;
					last_c0 <= now_c0;
					i <= i + 1;
					if(i == `TOTAL_ADDR) begin
						state <= `WRITEOUT;
						i <= 0;
					end
				end
				
				`WRITEOUT:
				begin
					if(j < `TOTAL_ADDR) begin
						outp <= v[j];
						j <= j + 1;
					end
					else begin
						integer index;
						for(index = 0; index < `TOTAL_ADDR + 2; index = index + 1) begin
							v[index] <= 64'h0000000000000000;
						end
						for(index = 0; index < `TOTAL_ADDR; index = index + 1) begin
							x[index] <= 64'h0000000000000000;
							y[index] <= 64'h0000000000000000;
						end
						outp <= 64'h0000000000000000;
						i <= 0;
						j <= 0;
						state <= `NONEMONPRO;
					end
				end
				
			endcase					
		end
	end
	
endmodule
	
module mul_add
(
	input clk,
	input [`DATA_WIDTH : 1] x,
	input [`DATA_WIDTH : 1] y,
	input [`DATA_WIDTH : 1] z,
	input [`DATA_WIDTH : 1] last_c,
	output [`DATA_WIDTH : 1] s,	
	output [`DATA_WIDTH : 1] c	  
);

	
	reg  [2 * `DATA_WIDTH - 1 : 0] mult_out;

     	wire[32:1] a1,a2,b1,b2;

	   wire [63 : 0] z0;
		karatsuba_top karatsuba_top0(.x(a1),.y(b1),.z(z0));
		wire [63 : 0] z1;
	   karatsuba_top karatsuba_top1(.x(a1),.y(b2),.z(z1));
		wire [63 : 0] z2;
		karatsuba_top karatsuba_top2(.x(a2),.y(b1),.z(z2));
		wire [63 : 0] z3;
		karatsuba_top karatsuba_top3(.x(a2),.y(b2),.z(z3));
	
   wire[64:1] s0;
   wire c_out;
   BrentKungAdder adder(
							.A_1(z[1]), .B_1(last_c[1]),.A_2(z[2]), .B_2(last_c[2]),.A_3(z[3]), .B_3(last_c[3]),.A_4(z[4]), .B_4(last_c[4]),
							.A_5(z[5]), .B_5(last_c[5]),.A_6(z[6]), .B_6(last_c[6]),.A_7(z[7]), .B_7(last_c[7]),.A_8(z[8]), .B_8(last_c[8]),
							.A_9(z[9]), .B_9(last_c[9]),.A_10(z[10]), .B_10(last_c[10]),.A_11(z[11]), .B_11(last_c[11]),.A_12(z[12]), .B_12(last_c[12]),
							.A_13(z[13]), .B_13(last_c[13]),.A_14(z[14]), .B_14(last_c[14]),.A_15(z[15]), .B_15(last_c[15]),.A_16(z[16]), .B_16(last_c[16]),
							.A_17(z[17]), .B_17(last_c[17]),.A_18(z[18]), .B_18(last_c[18]),.A_19(z[19]), .B_19(last_c[19]),.A_20(z[20]), .B_20(last_c[20]),
							.A_21(z[21]), .B_21(last_c[21]),.A_22(z[22]), .B_22(last_c[22]),.A_23(z[23]), .B_23(last_c[23]),.A_24(z[24]), .B_24(last_c[24]),
							.A_25(z[25]), .B_25(last_c[25]),.A_26(z[26]), .B_26(last_c[26]),.A_27(z[27]), .B_27(last_c[27]),.A_28(z[28]), .B_28(last_c[28]),
							.A_29(z[29]), .B_29(last_c[29]),.A_30(z[30]), .B_30(last_c[30]),.A_31(z[31]), .B_31(last_c[31]),.A_32(z[32]), .B_32(last_c[32]),
							.A_33(z[33]), .B_33(last_c[33]),.A_34(z[34]), .B_34(last_c[34]),.A_35(z[35]), .B_35(last_c[35]),.A_36(z[36]), .B_36(last_c[36]),
							.A_37(z[37]), .B_37(last_c[37]),.A_38(z[38]), .B_38(last_c[38]),.A_39(z[39]), .B_39(last_c[39]),.A_40(z[40]), .B_40(last_c[40]),
							.A_41(z[41]), .B_41(last_c[41]),.A_42(z[42]), .B_42(last_c[42]),.A_43(z[43]), .B_43(last_c[43]),.A_44(z[44]), .B_44(last_c[44]),
							.A_45(z[45]), .B_45(last_c[45]),.A_46(z[46]), .B_46(last_c[46]),.A_47(z[47]), .B_47(last_c[47]),.A_48(z[48]), .B_48(last_c[48]),
							.A_49(z[49]), .B_49(last_c[49]),.A_50(z[50]), .B_50(last_c[50]),.A_51(z[51]), .B_51(last_c[51]),.A_52(z[52]), .B_52(last_c[52]),
							.A_53(z[53]), .B_53(last_c[53]),.A_54(z[54]), .B_54(last_c[54]),.A_55(z[55]), .B_55(last_c[55]),.A_56(z[56]), .B_56(last_c[56]),
							.A_57(z[57]), .B_57(last_c[57]),.A_58(z[58]), .B_58(last_c[58]),.A_59(z[59]), .B_59(last_c[59]),.A_60(z[60]), .B_60(last_c[60]),
							.A_61(z[61]), .B_61(last_c[61]),.A_62(z[62]), .B_62(last_c[62]),.A_63(z[63]), .B_63(last_c[63]),.A_64(z[64]), .B_64(last_c[64]),
							.C_0(1'b0),
							.S_1(s0[1]), .S_2(s0[2]), .S_3(s0[3]), .S_4(s0[4]), .S_5(s0[5]), .S_6(s0[6]), .S_7(s0[7]), .S_8(s0[8]), 
							.S_9(s0[9]), .S_10(s0[10]), .S_11(s0[11]), .S_12(s0[12]), .S_13(s0[13]), .S_14(s0[14]), .S_15(s0[15]), .S_16(s0[16]), 
							.S_17(s0[17]), .S_18(s0[18]), .S_19(s0[19]), .S_20(s0[20]), .S_21(s0[21]), .S_22(s0[22]), .S_23(s0[23]), .S_24(s0[24]), 
							.S_25(s0[25]), .S_26(s0[26]), .S_27(s0[27]), .S_28(s0[28]), .S_29(s0[29]), .S_30(s0[30]), .S_31(s0[31]), .S_32(s0[32]), 
							.S_33(s0[33]), .S_34(s0[34]), .S_35(s0[35]), .S_36(s0[36]), .S_37(s0[37]), .S_38(s0[38]), .S_39(s0[39]), .S_40(s0[40]), 
							.S_41(s0[41]), .S_42(s0[42]), .S_43(s0[43]), .S_44(s0[44]), .S_45(s0[45]), .S_46(s0[46]), .S_47(s0[47]), .S_48(s0[48]), 
							.S_49(s0[49]), .S_50(s0[50]), .S_51(s0[51]), .S_52(s0[52]), .S_53(s0[53]), .S_54(s0[54]), .S_55(s0[55]), .S_56(s0[56]), 
							.S_57(s0[57]), .S_58(s0[58]), .S_59(s0[59]), .S_60(s0[60]), .S_61(s0[61]), .S_62(s0[62]), .S_63(s0[63]), .S_64(s0[64]), 
							.C_out(c_out));
	
	
	reg[64:1] mult_out1;
	reg[96:1] mult_out2;
   reg[96:1] mult_out3;
	reg[128:1] mult_out4,mult_out5,mult_out6;
   assign a2=x[64:33];
	assign a1=x[32:1];
	assign b2=y[64:33];
	assign b1=y[32:1];
	always @(posedge clk)
	begin
	   mult_out1<=z0;              
	   mult_out2<=z1<<32;
		mult_out3<=z2<<32;
		mult_out4<=z3<<64;
	end
   always @(posedge clk)
	begin
	   mult_out5<=mult_out1+{c_out, s0}; 
	   mult_out6<=mult_out3+mult_out2+mult_out4;
	end
	
	always@(posedge clk)
	begin
	   mult_out<=mult_out5+mult_out6;
	end


	assign s = mult_out[`DATA_WIDTH - 1 : 0];
	assign c = mult_out[2 * `DATA_WIDTH - 1 : `DATA_WIDTH];

endmodule

module BrentKungAdder ( A_1,B_1,A_2,B_2,A_3,B_3,A_4,B_4,A_5,B_5,A_6,B_6,A_7,B_7,A_8,B_8,A_9,B_9,A_10,B_10,A_11,B_11,A_12,B_12,A_13,B_13,A_14,B_14,A_15,B_15,A_16,B_16,A_17,B_17,A_18,B_18,A_19,B_19,A_20,B_20,A_21,B_21,A_22,B_22,A_23,B_23,A_24,B_24,A_25,B_25,A_26,B_26,A_27,B_27,A_28,B_28,A_29,B_29,A_30,B_30,A_31,B_31,A_32,B_32,A_33,B_33,A_34,B_34,A_35,B_35,A_36,B_36,A_37,B_37,A_38,B_38,A_39,B_39,A_40,B_40,A_41,B_41,A_42,B_42,A_43,B_43,A_44,B_44,A_45,B_45,A_46,B_46,A_47,B_47,A_48,B_48,A_49,B_49,A_50,B_50,A_51,B_51,A_52,B_52,A_53,B_53,A_54,B_54,A_55,B_55,A_56,B_56,A_57,B_57,A_58,B_58,A_59,B_59,A_60,B_60,A_61,B_61,A_62,B_62,A_63,B_63,A_64,B_64,C_0,S_1,S_2,S_3,S_4,S_5,S_6,S_7,S_8,S_9,S_10,S_11,S_12,S_13,S_14,S_15,S_16,S_17,S_18,S_19,S_20,S_21,S_22,S_23,S_24,S_25,S_26,S_27,S_28,S_29,S_30,S_31,S_32,S_33,S_34,S_35,S_36,S_37,S_38,S_39,S_40,S_41,S_42,S_43,S_44,S_45,S_46,S_47,S_48,S_49,S_50,S_51,S_52,S_53,S_54,S_55,S_56,S_57,S_58,S_59,S_60,S_61,S_62,S_63,S_64,C_out );
input A_1;
input B_1;
input A_2;
input B_2;
input A_3;
input B_3;
input A_4;
input B_4;
input A_5;
input B_5;
input A_6;
input B_6;
input A_7;
input B_7;
input A_8;
input B_8;
input A_9;
input B_9;
input A_10;
input B_10;
input A_11;
input B_11;
input A_12;
input B_12;
input A_13;
input B_13;
input A_14;
input B_14;
input A_15;
input B_15;
input A_16;
input B_16;
input A_17;
input B_17;
input A_18;
input B_18;
input A_19;
input B_19;
input A_20;
input B_20;
input A_21;
input B_21;
input A_22;
input B_22;
input A_23;
input B_23;
input A_24;
input B_24;
input A_25;
input B_25;
input A_26;
input B_26;
input A_27;
input B_27;
input A_28;
input B_28;
input A_29;
input B_29;
input A_30;
input B_30;
input A_31;
input B_31;
input A_32;
input B_32;
input A_33;
input B_33;
input A_34;
input B_34;
input A_35;
input B_35;
input A_36;
input B_36;
input A_37;
input B_37;
input A_38;
input B_38;
input A_39;
input B_39;
input A_40;
input B_40;
input A_41;
input B_41;
input A_42;
input B_42;
input A_43;
input B_43;
input A_44;
input B_44;
input A_45;
input B_45;
input A_46;
input B_46;
input A_47;
input B_47;
input A_48;
input B_48;
input A_49;
input B_49;
input A_50;
input B_50;
input A_51;
input B_51;
input A_52;
input B_52;
input A_53;
input B_53;
input A_54;
input B_54;
input A_55;
input B_55;
input A_56;
input B_56;
input A_57;
input B_57;
input A_58;
input B_58;
input A_59;
input B_59;
input A_60;
input B_60;
input A_61;
input B_61;
input A_62;
input B_62;
input A_63;
input B_63;
input A_64;
input B_64;
input C_0;
output S_1;
output S_2;
output S_3;
output S_4;
output S_5;
output S_6;
output S_7;
output S_8;
output S_9;
output S_10;
output S_11;
output S_12;
output S_13;
output S_14;
output S_15;
output S_16;
output S_17;
output S_18;
output S_19;
output S_20;
output S_21;
output S_22;
output S_23;
output S_24;
output S_25;
output S_26;
output S_27;
output S_28;
output S_29;
output S_30;
output S_31;
output S_32;
output S_33;
output S_34;
output S_35;
output S_36;
output S_37;
output S_38;
output S_39;
output S_40;
output S_41;
output S_42;
output S_43;
output S_44;
output S_45;
output S_46;
output S_47;
output S_48;
output S_49;
output S_50;
output S_51;
output S_52;
output S_53;
output S_54;
output S_55;
output S_56;
output S_57;
output S_58;
output S_59;
output S_60;
output S_61;
output S_62;
output S_63;
output S_64;
output C_out;
wire P_0;
wire G_0;
wire P_1;
wire G_1;
wire P_2;
wire G_2;
wire P_3;
wire G_3;
wire P_4;
wire G_4;
wire P_5;
wire G_5;
wire P_6;
wire G_6;
wire P_7;
wire G_7;
wire P_8;
wire G_8;
wire P_9;
wire G_9;
wire P_10;
wire G_10;
wire P_11;
wire G_11;
wire P_12;
wire G_12;
wire P_13;
wire G_13;
wire P_14;
wire G_14;
wire P_15;
wire G_15;
wire P_16;
wire G_16;
wire P_17;
wire G_17;
wire P_18;
wire G_18;
wire P_19;
wire G_19;
wire P_20;
wire G_20;
wire P_21;
wire G_21;
wire P_22;
wire G_22;
wire P_23;
wire G_23;
wire P_24;
wire G_24;
wire P_25;
wire G_25;
wire P_26;
wire G_26;
wire P_27;
wire G_27;
wire P_28;
wire G_28;
wire P_29;
wire G_29;
wire P_30;
wire G_30;
wire P_31;
wire G_31;
wire P_32;
wire G_32;
wire P_33;
wire G_33;
wire P_34;
wire G_34;
wire P_35;
wire G_35;
wire P_36;
wire G_36;
wire P_37;
wire G_37;
wire P_38;
wire G_38;
wire P_39;
wire G_39;
wire P_40;
wire G_40;
wire P_41;
wire G_41;
wire P_42;
wire G_42;
wire P_43;
wire G_43;
wire P_44;
wire G_44;
wire P_45;
wire G_45;
wire P_46;
wire G_46;
wire P_47;
wire G_47;
wire P_48;
wire G_48;
wire P_49;
wire G_49;
wire P_50;
wire G_50;
wire P_51;
wire G_51;
wire P_52;
wire G_52;
wire P_53;
wire G_53;
wire P_54;
wire G_54;
wire P_55;
wire G_55;
wire P_56;
wire G_56;
wire P_57;
wire G_57;
wire P_58;
wire G_58;
wire P_59;
wire G_59;
wire P_60;
wire G_60;
wire P_61;
wire G_61;
wire P_62;
wire G_62;
wire P_63;
wire G_63;
wire P_64;
wire G_64;
wire P_0_0;
wire G_0_0;
wire P_1_0;
wire G_1_0;
wire P_2_0;
wire G_2_0;
wire P_3_0;
wire G_3_0;
wire P_4_0;
wire G_4_0;
wire P_5_0;
wire G_5_0;
wire P_6_0;
wire G_6_0;
wire P_7_0;
wire G_7_0;
wire P_8_0;
wire G_8_0;
wire P_9_0;
wire G_9_0;
wire P_10_0;
wire G_10_0;
wire P_11_0;
wire G_11_0;
wire P_12_0;
wire G_12_0;
wire P_13_0;
wire G_13_0;
wire P_14_0;
wire G_14_0;
wire P_15_0;
wire G_15_0;
wire P_16_0;
wire G_16_0;
wire P_17_0;
wire G_17_0;
wire P_18_0;
wire G_18_0;
wire P_19_0;
wire G_19_0;
wire P_20_0;
wire G_20_0;
wire P_21_0;
wire G_21_0;
wire P_22_0;
wire G_22_0;
wire P_23_0;
wire G_23_0;
wire P_24_0;
wire G_24_0;
wire P_25_0;
wire G_25_0;
wire P_26_0;
wire G_26_0;
wire P_27_0;
wire G_27_0;
wire P_28_0;
wire G_28_0;
wire P_29_0;
wire G_29_0;
wire P_30_0;
wire G_30_0;
wire P_31_0;
wire G_31_0;
wire P_32_0;
wire G_32_0;
wire P_33_0;
wire G_33_0;
wire P_34_0;
wire G_34_0;
wire P_35_0;
wire G_35_0;
wire P_36_0;
wire G_36_0;
wire P_37_0;
wire G_37_0;
wire P_38_0;
wire G_38_0;
wire P_39_0;
wire G_39_0;
wire P_40_0;
wire G_40_0;
wire P_41_0;
wire G_41_0;
wire P_42_0;
wire G_42_0;
wire P_43_0;
wire G_43_0;
wire P_44_0;
wire G_44_0;
wire P_45_0;
wire G_45_0;
wire P_46_0;
wire G_46_0;
wire P_47_0;
wire G_47_0;
wire P_48_0;
wire G_48_0;
wire P_49_0;
wire G_49_0;
wire P_50_0;
wire G_50_0;
wire P_51_0;
wire G_51_0;
wire P_52_0;
wire G_52_0;
wire P_53_0;
wire G_53_0;
wire P_54_0;
wire G_54_0;
wire P_55_0;
wire G_55_0;
wire P_56_0;
wire G_56_0;
wire P_57_0;
wire G_57_0;
wire P_58_0;
wire G_58_0;
wire P_59_0;
wire G_59_0;
wire P_60_0;
wire G_60_0;
wire P_61_0;
wire G_61_0;
wire P_62_0;
wire G_62_0;
wire P_63_0;
wire G_63_0;
wire P_64_0;
wire G_64_0;
BitwisePGLogic _BitwisePGLogic(.C_0(C_0),.A_1(A_1),.B_1(B_1),.A_2(A_2),.B_2(B_2),.A_3(A_3),.B_3(B_3),.A_4(A_4),.B_4(B_4),.A_5(A_5),.B_5(B_5),.A_6(A_6),.B_6(B_6),.A_7(A_7),.B_7(B_7),.A_8(A_8),.B_8(B_8),.A_9(A_9),.B_9(B_9),.A_10(A_10),.B_10(B_10),.A_11(A_11),.B_11(B_11),.A_12(A_12),.B_12(B_12),.A_13(A_13),.B_13(B_13),.A_14(A_14),.B_14(B_14),.A_15(A_15),.B_15(B_15),.A_16(A_16),.B_16(B_16),.A_17(A_17),.B_17(B_17),.A_18(A_18),.B_18(B_18),.A_19(A_19),.B_19(B_19),.A_20(A_20),.B_20(B_20),.A_21(A_21),.B_21(B_21),.A_22(A_22),.B_22(B_22),.A_23(A_23),.B_23(B_23),.A_24(A_24),.B_24(B_24),.A_25(A_25),.B_25(B_25),.A_26(A_26),.B_26(B_26),.A_27(A_27),.B_27(B_27),.A_28(A_28),.B_28(B_28),.A_29(A_29),.B_29(B_29),.A_30(A_30),.B_30(B_30),.A_31(A_31),.B_31(B_31),.A_32(A_32),.B_32(B_32),.A_33(A_33),.B_33(B_33),.A_34(A_34),.B_34(B_34),.A_35(A_35),.B_35(B_35),.A_36(A_36),.B_36(B_36),.A_37(A_37),.B_37(B_37),.A_38(A_38),.B_38(B_38),.A_39(A_39),.B_39(B_39),.A_40(A_40),.B_40(B_40),.A_41(A_41),.B_41(B_41),.A_42(A_42),.B_42(B_42),.A_43(A_43),.B_43(B_43),.A_44(A_44),.B_44(B_44),.A_45(A_45),.B_45(B_45),.A_46(A_46),.B_46(B_46),.A_47(A_47),.B_47(B_47),.A_48(A_48),.B_48(B_48),.A_49(A_49),.B_49(B_49),.A_50(A_50),.B_50(B_50),.A_51(A_51),.B_51(B_51),.A_52(A_52),.B_52(B_52),.A_53(A_53),.B_53(B_53),.A_54(A_54),.B_54(B_54),.A_55(A_55),.B_55(B_55),.A_56(A_56),.B_56(B_56),.A_57(A_57),.B_57(B_57),.A_58(A_58),.B_58(B_58),.A_59(A_59),.B_59(B_59),.A_60(A_60),.B_60(B_60),.A_61(A_61),.B_61(B_61),.A_62(A_62),.B_62(B_62),.A_63(A_63),.B_63(B_63),.A_64(A_64),.B_64(B_64),.P_0(P_0),.G_0(G_0),.P_1(P_1),.G_1(G_1),.P_2(P_2),.G_2(G_2),.P_3(P_3),.G_3(G_3),.P_4(P_4),.G_4(G_4),.P_5(P_5),.G_5(G_5),.P_6(P_6),.G_6(G_6),.P_7(P_7),.G_7(G_7),.P_8(P_8),.G_8(G_8),.P_9(P_9),.G_9(G_9),.P_10(P_10),.G_10(G_10),.P_11(P_11),.G_11(G_11),.P_12(P_12),.G_12(G_12),.P_13(P_13),.G_13(G_13),.P_14(P_14),.G_14(G_14),.P_15(P_15),.G_15(G_15),.P_16(P_16),.G_16(G_16),.P_17(P_17),.G_17(G_17),.P_18(P_18),.G_18(G_18),.P_19(P_19),.G_19(G_19),.P_20(P_20),.G_20(G_20),.P_21(P_21),.G_21(G_21),.P_22(P_22),.G_22(G_22),.P_23(P_23),.G_23(G_23),.P_24(P_24),.G_24(G_24),.P_25(P_25),.G_25(G_25),.P_26(P_26),.G_26(G_26),.P_27(P_27),.G_27(G_27),.P_28(P_28),.G_28(G_28),.P_29(P_29),.G_29(G_29),.P_30(P_30),.G_30(G_30),.P_31(P_31),.G_31(G_31),.P_32(P_32),.G_32(G_32),.P_33(P_33),.G_33(G_33),.P_34(P_34),.G_34(G_34),.P_35(P_35),.G_35(G_35),.P_36(P_36),.G_36(G_36),.P_37(P_37),.G_37(G_37),.P_38(P_38),.G_38(G_38),.P_39(P_39),.G_39(G_39),.P_40(P_40),.G_40(G_40),.P_41(P_41),.G_41(G_41),.P_42(P_42),.G_42(G_42),.P_43(P_43),.G_43(G_43),.P_44(P_44),.G_44(G_44),.P_45(P_45),.G_45(G_45),.P_46(P_46),.G_46(G_46),.P_47(P_47),.G_47(G_47),.P_48(P_48),.G_48(G_48),.P_49(P_49),.G_49(G_49),.P_50(P_50),.G_50(G_50),.P_51(P_51),.G_51(G_51),.P_52(P_52),.G_52(G_52),.P_53(P_53),.G_53(G_53),.P_54(P_54),.G_54(G_54),.P_55(P_55),.G_55(G_55),.P_56(P_56),.G_56(G_56),.P_57(P_57),.G_57(G_57),.P_58(P_58),.G_58(G_58),.P_59(P_59),.G_59(G_59),.P_60(P_60),.G_60(G_60),.P_61(P_61),.G_61(G_61),.P_62(P_62),.G_62(G_62),.P_63(P_63),.G_63(G_63),.P_64(P_64),.G_64(G_64));
GroupPGLogic _GroupPGLogic(.P_0_0(P_0),.G_0_0(G_0),.P_1_1(P_1),.G_1_1(G_1),.P_2_2(P_2),.G_2_2(G_2),.P_3_3(P_3),.G_3_3(G_3),.P_4_4(P_4),.G_4_4(G_4),.P_5_5(P_5),.G_5_5(G_5),.P_6_6(P_6),.G_6_6(G_6),.P_7_7(P_7),.G_7_7(G_7),.P_8_8(P_8),.G_8_8(G_8),.P_9_9(P_9),.G_9_9(G_9),.P_10_10(P_10),.G_10_10(G_10),.P_11_11(P_11),.G_11_11(G_11),.P_12_12(P_12),.G_12_12(G_12),.P_13_13(P_13),.G_13_13(G_13),.P_14_14(P_14),.G_14_14(G_14),.P_15_15(P_15),.G_15_15(G_15),.P_16_16(P_16),.G_16_16(G_16),.P_17_17(P_17),.G_17_17(G_17),.P_18_18(P_18),.G_18_18(G_18),.P_19_19(P_19),.G_19_19(G_19),.P_20_20(P_20),.G_20_20(G_20),.P_21_21(P_21),.G_21_21(G_21),.P_22_22(P_22),.G_22_22(G_22),.P_23_23(P_23),.G_23_23(G_23),.P_24_24(P_24),.G_24_24(G_24),.P_25_25(P_25),.G_25_25(G_25),.P_26_26(P_26),.G_26_26(G_26),.P_27_27(P_27),.G_27_27(G_27),.P_28_28(P_28),.G_28_28(G_28),.P_29_29(P_29),.G_29_29(G_29),.P_30_30(P_30),.G_30_30(G_30),.P_31_31(P_31),.G_31_31(G_31),.P_32_32(P_32),.G_32_32(G_32),.P_33_33(P_33),.G_33_33(G_33),.P_34_34(P_34),.G_34_34(G_34),.P_35_35(P_35),.G_35_35(G_35),.P_36_36(P_36),.G_36_36(G_36),.P_37_37(P_37),.G_37_37(G_37),.P_38_38(P_38),.G_38_38(G_38),.P_39_39(P_39),.G_39_39(G_39),.P_40_40(P_40),.G_40_40(G_40),.P_41_41(P_41),.G_41_41(G_41),.P_42_42(P_42),.G_42_42(G_42),.P_43_43(P_43),.G_43_43(G_43),.P_44_44(P_44),.G_44_44(G_44),.P_45_45(P_45),.G_45_45(G_45),.P_46_46(P_46),.G_46_46(G_46),.P_47_47(P_47),.G_47_47(G_47),.P_48_48(P_48),.G_48_48(G_48),.P_49_49(P_49),.G_49_49(G_49),.P_50_50(P_50),.G_50_50(G_50),.P_51_51(P_51),.G_51_51(G_51),.P_52_52(P_52),.G_52_52(G_52),.P_53_53(P_53),.G_53_53(G_53),.P_54_54(P_54),.G_54_54(G_54),.P_55_55(P_55),.G_55_55(G_55),.P_56_56(P_56),.G_56_56(G_56),.P_57_57(P_57),.G_57_57(G_57),.P_58_58(P_58),.G_58_58(G_58),.P_59_59(P_59),.G_59_59(G_59),.P_60_60(P_60),.G_60_60(G_60),.P_61_61(P_61),.G_61_61(G_61),.P_62_62(P_62),.G_62_62(G_62),.P_63_63(P_63),.G_63_63(G_63),.P_64_64(P_64),.G_64_64(G_64),._P_0_0(P_0_0),._G_0_0(G_0_0),.P_1_0(P_1_0),.G_1_0(G_1_0),.P_2_0(P_2_0),.G_2_0(G_2_0),.P_3_0(P_3_0),.G_3_0(G_3_0),.P_4_0(P_4_0),.G_4_0(G_4_0),.P_5_0(P_5_0),.G_5_0(G_5_0),.P_6_0(P_6_0),.G_6_0(G_6_0),.P_7_0(P_7_0),.G_7_0(G_7_0),.P_8_0(P_8_0),.G_8_0(G_8_0),.P_9_0(P_9_0),.G_9_0(G_9_0),.P_10_0(P_10_0),.G_10_0(G_10_0),.P_11_0(P_11_0),.G_11_0(G_11_0),.P_12_0(P_12_0),.G_12_0(G_12_0),.P_13_0(P_13_0),.G_13_0(G_13_0),.P_14_0(P_14_0),.G_14_0(G_14_0),.P_15_0(P_15_0),.G_15_0(G_15_0),.P_16_0(P_16_0),.G_16_0(G_16_0),.P_17_0(P_17_0),.G_17_0(G_17_0),.P_18_0(P_18_0),.G_18_0(G_18_0),.P_19_0(P_19_0),.G_19_0(G_19_0),.P_20_0(P_20_0),.G_20_0(G_20_0),.P_21_0(P_21_0),.G_21_0(G_21_0),.P_22_0(P_22_0),.G_22_0(G_22_0),.P_23_0(P_23_0),.G_23_0(G_23_0),.P_24_0(P_24_0),.G_24_0(G_24_0),.P_25_0(P_25_0),.G_25_0(G_25_0),.P_26_0(P_26_0),.G_26_0(G_26_0),.P_27_0(P_27_0),.G_27_0(G_27_0),.P_28_0(P_28_0),.G_28_0(G_28_0),.P_29_0(P_29_0),.G_29_0(G_29_0),.P_30_0(P_30_0),.G_30_0(G_30_0),.P_31_0(P_31_0),.G_31_0(G_31_0),.P_32_0(P_32_0),.G_32_0(G_32_0),.P_33_0(P_33_0),.G_33_0(G_33_0),.P_34_0(P_34_0),.G_34_0(G_34_0),.P_35_0(P_35_0),.G_35_0(G_35_0),.P_36_0(P_36_0),.G_36_0(G_36_0),.P_37_0(P_37_0),.G_37_0(G_37_0),.P_38_0(P_38_0),.G_38_0(G_38_0),.P_39_0(P_39_0),.G_39_0(G_39_0),.P_40_0(P_40_0),.G_40_0(G_40_0),.P_41_0(P_41_0),.G_41_0(G_41_0),.P_42_0(P_42_0),.G_42_0(G_42_0),.P_43_0(P_43_0),.G_43_0(G_43_0),.P_44_0(P_44_0),.G_44_0(G_44_0),.P_45_0(P_45_0),.G_45_0(G_45_0),.P_46_0(P_46_0),.G_46_0(G_46_0),.P_47_0(P_47_0),.G_47_0(G_47_0),.P_48_0(P_48_0),.G_48_0(G_48_0),.P_49_0(P_49_0),.G_49_0(G_49_0),.P_50_0(P_50_0),.G_50_0(G_50_0),.P_51_0(P_51_0),.G_51_0(G_51_0),.P_52_0(P_52_0),.G_52_0(G_52_0),.P_53_0(P_53_0),.G_53_0(G_53_0),.P_54_0(P_54_0),.G_54_0(G_54_0),.P_55_0(P_55_0),.G_55_0(G_55_0),.P_56_0(P_56_0),.G_56_0(G_56_0),.P_57_0(P_57_0),.G_57_0(G_57_0),.P_58_0(P_58_0),.G_58_0(G_58_0),.P_59_0(P_59_0),.G_59_0(G_59_0),.P_60_0(P_60_0),.G_60_0(G_60_0),.P_61_0(P_61_0),.G_61_0(G_61_0),.P_62_0(P_62_0),.G_62_0(G_62_0),.P_63_0(P_63_0),.G_63_0(G_63_0),.P_64_0(P_64_0),.G_64_0(G_64_0));
SumLogic _SumLogic(.P_0(P_0),.G_0_0(G_0_0),.P_1(P_1),.G_1_0(G_1_0),.P_2(P_2),.G_2_0(G_2_0),.P_3(P_3),.G_3_0(G_3_0),.P_4(P_4),.G_4_0(G_4_0),.P_5(P_5),.G_5_0(G_5_0),.P_6(P_6),.G_6_0(G_6_0),.P_7(P_7),.G_7_0(G_7_0),.P_8(P_8),.G_8_0(G_8_0),.P_9(P_9),.G_9_0(G_9_0),.P_10(P_10),.G_10_0(G_10_0),.P_11(P_11),.G_11_0(G_11_0),.P_12(P_12),.G_12_0(G_12_0),.P_13(P_13),.G_13_0(G_13_0),.P_14(P_14),.G_14_0(G_14_0),.P_15(P_15),.G_15_0(G_15_0),.P_16(P_16),.G_16_0(G_16_0),.P_17(P_17),.G_17_0(G_17_0),.P_18(P_18),.G_18_0(G_18_0),.P_19(P_19),.G_19_0(G_19_0),.P_20(P_20),.G_20_0(G_20_0),.P_21(P_21),.G_21_0(G_21_0),.P_22(P_22),.G_22_0(G_22_0),.P_23(P_23),.G_23_0(G_23_0),.P_24(P_24),.G_24_0(G_24_0),.P_25(P_25),.G_25_0(G_25_0),.P_26(P_26),.G_26_0(G_26_0),.P_27(P_27),.G_27_0(G_27_0),.P_28(P_28),.G_28_0(G_28_0),.P_29(P_29),.G_29_0(G_29_0),.P_30(P_30),.G_30_0(G_30_0),.P_31(P_31),.G_31_0(G_31_0),.P_32(P_32),.G_32_0(G_32_0),.P_33(P_33),.G_33_0(G_33_0),.P_34(P_34),.G_34_0(G_34_0),.P_35(P_35),.G_35_0(G_35_0),.P_36(P_36),.G_36_0(G_36_0),.P_37(P_37),.G_37_0(G_37_0),.P_38(P_38),.G_38_0(G_38_0),.P_39(P_39),.G_39_0(G_39_0),.P_40(P_40),.G_40_0(G_40_0),.P_41(P_41),.G_41_0(G_41_0),.P_42(P_42),.G_42_0(G_42_0),.P_43(P_43),.G_43_0(G_43_0),.P_44(P_44),.G_44_0(G_44_0),.P_45(P_45),.G_45_0(G_45_0),.P_46(P_46),.G_46_0(G_46_0),.P_47(P_47),.G_47_0(G_47_0),.P_48(P_48),.G_48_0(G_48_0),.P_49(P_49),.G_49_0(G_49_0),.P_50(P_50),.G_50_0(G_50_0),.P_51(P_51),.G_51_0(G_51_0),.P_52(P_52),.G_52_0(G_52_0),.P_53(P_53),.G_53_0(G_53_0),.P_54(P_54),.G_54_0(G_54_0),.P_55(P_55),.G_55_0(G_55_0),.P_56(P_56),.G_56_0(G_56_0),.P_57(P_57),.G_57_0(G_57_0),.P_58(P_58),.G_58_0(G_58_0),.P_59(P_59),.G_59_0(G_59_0),.P_60(P_60),.G_60_0(G_60_0),.P_61(P_61),.G_61_0(G_61_0),.P_62(P_62),.G_62_0(G_62_0),.P_63(P_63),.G_63_0(G_63_0),.P_64(P_64),.G_64_0(G_64_0),.S_1(S_1),.S_2(S_2),.S_3(S_3),.S_4(S_4),.S_5(S_5),.S_6(S_6),.S_7(S_7),.S_8(S_8),.S_9(S_9),.S_10(S_10),.S_11(S_11),.S_12(S_12),.S_13(S_13),.S_14(S_14),.S_15(S_15),.S_16(S_16),.S_17(S_17),.S_18(S_18),.S_19(S_19),.S_20(S_20),.S_21(S_21),.S_22(S_22),.S_23(S_23),.S_24(S_24),.S_25(S_25),.S_26(S_26),.S_27(S_27),.S_28(S_28),.S_29(S_29),.S_30(S_30),.S_31(S_31),.S_32(S_32),.S_33(S_33),.S_34(S_34),.S_35(S_35),.S_36(S_36),.S_37(S_37),.S_38(S_38),.S_39(S_39),.S_40(S_40),.S_41(S_41),.S_42(S_42),.S_43(S_43),.S_44(S_44),.S_45(S_45),.S_46(S_46),.S_47(S_47),.S_48(S_48),.S_49(S_49),.S_50(S_50),.S_51(S_51),.S_52(S_52),.S_53(S_53),.S_54(S_54),.S_55(S_55),.S_56(S_56),.S_57(S_57),.S_58(S_58),.S_59(S_59),.S_60(S_60),.S_61(S_61),.S_62(S_62),.S_63(S_63),.S_64(S_64),.C_out(C_out));
endmodule

module BitwisePGLogic ( A_1,B_1,A_2,B_2,A_3,B_3,A_4,B_4,A_5,B_5,A_6,B_6,A_7,B_7,A_8,B_8,A_9,B_9,A_10,B_10,A_11,B_11,A_12,B_12,A_13,B_13,A_14,B_14,A_15,B_15,A_16,B_16,A_17,B_17,A_18,B_18,A_19,B_19,A_20,B_20,A_21,B_21,A_22,B_22,A_23,B_23,A_24,B_24,A_25,B_25,A_26,B_26,A_27,B_27,A_28,B_28,A_29,B_29,A_30,B_30,A_31,B_31,A_32,B_32,A_33,B_33,A_34,B_34,A_35,B_35,A_36,B_36,A_37,B_37,A_38,B_38,A_39,B_39,A_40,B_40,A_41,B_41,A_42,B_42,A_43,B_43,A_44,B_44,A_45,B_45,A_46,B_46,A_47,B_47,A_48,B_48,A_49,B_49,A_50,B_50,A_51,B_51,A_52,B_52,A_53,B_53,A_54,B_54,A_55,B_55,A_56,B_56,A_57,B_57,A_58,B_58,A_59,B_59,A_60,B_60,A_61,B_61,A_62,B_62,A_63,B_63,A_64,B_64,C_0,P_0,G_0,P_1,G_1,P_2,G_2,P_3,G_3,P_4,G_4,P_5,G_5,P_6,G_6,P_7,G_7,P_8,G_8,P_9,G_9,P_10,G_10,P_11,G_11,P_12,G_12,P_13,G_13,P_14,G_14,P_15,G_15,P_16,G_16,P_17,G_17,P_18,G_18,P_19,G_19,P_20,G_20,P_21,G_21,P_22,G_22,P_23,G_23,P_24,G_24,P_25,G_25,P_26,G_26,P_27,G_27,P_28,G_28,P_29,G_29,P_30,G_30,P_31,G_31,P_32,G_32,P_33,G_33,P_34,G_34,P_35,G_35,P_36,G_36,P_37,G_37,P_38,G_38,P_39,G_39,P_40,G_40,P_41,G_41,P_42,G_42,P_43,G_43,P_44,G_44,P_45,G_45,P_46,G_46,P_47,G_47,P_48,G_48,P_49,G_49,P_50,G_50,P_51,G_51,P_52,G_52,P_53,G_53,P_54,G_54,P_55,G_55,P_56,G_56,P_57,G_57,P_58,G_58,P_59,G_59,P_60,G_60,P_61,G_61,P_62,G_62,P_63,G_63,P_64,G_64 );
input A_1;
input B_1;
input A_2;
input B_2;
input A_3;
input B_3;
input A_4;
input B_4;
input A_5;
input B_5;
input A_6;
input B_6;
input A_7;
input B_7;
input A_8;
input B_8;
input A_9;
input B_9;
input A_10;
input B_10;
input A_11;
input B_11;
input A_12;
input B_12;
input A_13;
input B_13;
input A_14;
input B_14;
input A_15;
input B_15;
input A_16;
input B_16;
input A_17;
input B_17;
input A_18;
input B_18;
input A_19;
input B_19;
input A_20;
input B_20;
input A_21;
input B_21;
input A_22;
input B_22;
input A_23;
input B_23;
input A_24;
input B_24;
input A_25;
input B_25;
input A_26;
input B_26;
input A_27;
input B_27;
input A_28;
input B_28;
input A_29;
input B_29;
input A_30;
input B_30;
input A_31;
input B_31;
input A_32;
input B_32;
input A_33;
input B_33;
input A_34;
input B_34;
input A_35;
input B_35;
input A_36;
input B_36;
input A_37;
input B_37;
input A_38;
input B_38;
input A_39;
input B_39;
input A_40;
input B_40;
input A_41;
input B_41;
input A_42;
input B_42;
input A_43;
input B_43;
input A_44;
input B_44;
input A_45;
input B_45;
input A_46;
input B_46;
input A_47;
input B_47;
input A_48;
input B_48;
input A_49;
input B_49;
input A_50;
input B_50;
input A_51;
input B_51;
input A_52;
input B_52;
input A_53;
input B_53;
input A_54;
input B_54;
input A_55;
input B_55;
input A_56;
input B_56;
input A_57;
input B_57;
input A_58;
input B_58;
input A_59;
input B_59;
input A_60;
input B_60;
input A_61;
input B_61;
input A_62;
input B_62;
input A_63;
input B_63;
input A_64;
input B_64;
input C_0;
output P_0;
output G_0;
output P_1;
output G_1;
output P_2;
output G_2;
output P_3;
output G_3;
output P_4;
output G_4;
output P_5;
output G_5;
output P_6;
output G_6;
output P_7;
output G_7;
output P_8;
output G_8;
output P_9;
output G_9;
output P_10;
output G_10;
output P_11;
output G_11;
output P_12;
output G_12;
output P_13;
output G_13;
output P_14;
output G_14;
output P_15;
output G_15;
output P_16;
output G_16;
output P_17;
output G_17;
output P_18;
output G_18;
output P_19;
output G_19;
output P_20;
output G_20;
output P_21;
output G_21;
output P_22;
output G_22;
output P_23;
output G_23;
output P_24;
output G_24;
output P_25;
output G_25;
output P_26;
output G_26;
output P_27;
output G_27;
output P_28;
output G_28;
output P_29;
output G_29;
output P_30;
output G_30;
output P_31;
output G_31;
output P_32;
output G_32;
output P_33;
output G_33;
output P_34;
output G_34;
output P_35;
output G_35;
output P_36;
output G_36;
output P_37;
output G_37;
output P_38;
output G_38;
output P_39;
output G_39;
output P_40;
output G_40;
output P_41;
output G_41;
output P_42;
output G_42;
output P_43;
output G_43;
output P_44;
output G_44;
output P_45;
output G_45;
output P_46;
output G_46;
output P_47;
output G_47;
output P_48;
output G_48;
output P_49;
output G_49;
output P_50;
output G_50;
output P_51;
output G_51;
output P_52;
output G_52;
output P_53;
output G_53;
output P_54;
output G_54;
output P_55;
output G_55;
output P_56;
output G_56;
output P_57;
output G_57;
output P_58;
output G_58;
output P_59;
output G_59;
output P_60;
output G_60;
output P_61;
output G_61;
output P_62;
output G_62;
output P_63;
output G_63;
output P_64;
output G_64;
// Bit 0
assign P_0 = 0 ;
assign G_0 = C_0 ;
// Bit 1
PG PG_Bit_1(.A_i(A_1),.B_i(B_1),.P_i(P_1),.G_i(G_1));
// Bit 2
PG PG_Bit_2(.A_i(A_2),.B_i(B_2),.P_i(P_2),.G_i(G_2));
// Bit 3
PG PG_Bit_3(.A_i(A_3),.B_i(B_3),.P_i(P_3),.G_i(G_3));
// Bit 4
PG PG_Bit_4(.A_i(A_4),.B_i(B_4),.P_i(P_4),.G_i(G_4));
// Bit 5
PG PG_Bit_5(.A_i(A_5),.B_i(B_5),.P_i(P_5),.G_i(G_5));
// Bit 6
PG PG_Bit_6(.A_i(A_6),.B_i(B_6),.P_i(P_6),.G_i(G_6));
// Bit 7
PG PG_Bit_7(.A_i(A_7),.B_i(B_7),.P_i(P_7),.G_i(G_7));
// Bit 8
PG PG_Bit_8(.A_i(A_8),.B_i(B_8),.P_i(P_8),.G_i(G_8));
// Bit 9
PG PG_Bit_9(.A_i(A_9),.B_i(B_9),.P_i(P_9),.G_i(G_9));
// Bit 10
PG PG_Bit_10(.A_i(A_10),.B_i(B_10),.P_i(P_10),.G_i(G_10));
// Bit 11
PG PG_Bit_11(.A_i(A_11),.B_i(B_11),.P_i(P_11),.G_i(G_11));
// Bit 12
PG PG_Bit_12(.A_i(A_12),.B_i(B_12),.P_i(P_12),.G_i(G_12));
// Bit 13
PG PG_Bit_13(.A_i(A_13),.B_i(B_13),.P_i(P_13),.G_i(G_13));
// Bit 14
PG PG_Bit_14(.A_i(A_14),.B_i(B_14),.P_i(P_14),.G_i(G_14));
// Bit 15
PG PG_Bit_15(.A_i(A_15),.B_i(B_15),.P_i(P_15),.G_i(G_15));
// Bit 16
PG PG_Bit_16(.A_i(A_16),.B_i(B_16),.P_i(P_16),.G_i(G_16));
// Bit 17
PG PG_Bit_17(.A_i(A_17),.B_i(B_17),.P_i(P_17),.G_i(G_17));
// Bit 18
PG PG_Bit_18(.A_i(A_18),.B_i(B_18),.P_i(P_18),.G_i(G_18));
// Bit 19
PG PG_Bit_19(.A_i(A_19),.B_i(B_19),.P_i(P_19),.G_i(G_19));
// Bit 20
PG PG_Bit_20(.A_i(A_20),.B_i(B_20),.P_i(P_20),.G_i(G_20));
// Bit 21
PG PG_Bit_21(.A_i(A_21),.B_i(B_21),.P_i(P_21),.G_i(G_21));
// Bit 22
PG PG_Bit_22(.A_i(A_22),.B_i(B_22),.P_i(P_22),.G_i(G_22));
// Bit 23
PG PG_Bit_23(.A_i(A_23),.B_i(B_23),.P_i(P_23),.G_i(G_23));
// Bit 24
PG PG_Bit_24(.A_i(A_24),.B_i(B_24),.P_i(P_24),.G_i(G_24));
// Bit 25
PG PG_Bit_25(.A_i(A_25),.B_i(B_25),.P_i(P_25),.G_i(G_25));
// Bit 26
PG PG_Bit_26(.A_i(A_26),.B_i(B_26),.P_i(P_26),.G_i(G_26));
// Bit 27
PG PG_Bit_27(.A_i(A_27),.B_i(B_27),.P_i(P_27),.G_i(G_27));
// Bit 28
PG PG_Bit_28(.A_i(A_28),.B_i(B_28),.P_i(P_28),.G_i(G_28));
// Bit 29
PG PG_Bit_29(.A_i(A_29),.B_i(B_29),.P_i(P_29),.G_i(G_29));
// Bit 30
PG PG_Bit_30(.A_i(A_30),.B_i(B_30),.P_i(P_30),.G_i(G_30));
// Bit 31
PG PG_Bit_31(.A_i(A_31),.B_i(B_31),.P_i(P_31),.G_i(G_31));
// Bit 32
PG PG_Bit_32(.A_i(A_32),.B_i(B_32),.P_i(P_32),.G_i(G_32));
// Bit 33
PG PG_Bit_33(.A_i(A_33),.B_i(B_33),.P_i(P_33),.G_i(G_33));
// Bit 34
PG PG_Bit_34(.A_i(A_34),.B_i(B_34),.P_i(P_34),.G_i(G_34));
// Bit 35
PG PG_Bit_35(.A_i(A_35),.B_i(B_35),.P_i(P_35),.G_i(G_35));
// Bit 36
PG PG_Bit_36(.A_i(A_36),.B_i(B_36),.P_i(P_36),.G_i(G_36));
// Bit 37
PG PG_Bit_37(.A_i(A_37),.B_i(B_37),.P_i(P_37),.G_i(G_37));
// Bit 38
PG PG_Bit_38(.A_i(A_38),.B_i(B_38),.P_i(P_38),.G_i(G_38));
// Bit 39
PG PG_Bit_39(.A_i(A_39),.B_i(B_39),.P_i(P_39),.G_i(G_39));
// Bit 40
PG PG_Bit_40(.A_i(A_40),.B_i(B_40),.P_i(P_40),.G_i(G_40));
// Bit 41
PG PG_Bit_41(.A_i(A_41),.B_i(B_41),.P_i(P_41),.G_i(G_41));
// Bit 42
PG PG_Bit_42(.A_i(A_42),.B_i(B_42),.P_i(P_42),.G_i(G_42));
// Bit 43
PG PG_Bit_43(.A_i(A_43),.B_i(B_43),.P_i(P_43),.G_i(G_43));
// Bit 44
PG PG_Bit_44(.A_i(A_44),.B_i(B_44),.P_i(P_44),.G_i(G_44));
// Bit 45
PG PG_Bit_45(.A_i(A_45),.B_i(B_45),.P_i(P_45),.G_i(G_45));
// Bit 46
PG PG_Bit_46(.A_i(A_46),.B_i(B_46),.P_i(P_46),.G_i(G_46));
// Bit 47
PG PG_Bit_47(.A_i(A_47),.B_i(B_47),.P_i(P_47),.G_i(G_47));
// Bit 48
PG PG_Bit_48(.A_i(A_48),.B_i(B_48),.P_i(P_48),.G_i(G_48));
// Bit 49
PG PG_Bit_49(.A_i(A_49),.B_i(B_49),.P_i(P_49),.G_i(G_49));
// Bit 50
PG PG_Bit_50(.A_i(A_50),.B_i(B_50),.P_i(P_50),.G_i(G_50));
// Bit 51
PG PG_Bit_51(.A_i(A_51),.B_i(B_51),.P_i(P_51),.G_i(G_51));
// Bit 52
PG PG_Bit_52(.A_i(A_52),.B_i(B_52),.P_i(P_52),.G_i(G_52));
// Bit 53
PG PG_Bit_53(.A_i(A_53),.B_i(B_53),.P_i(P_53),.G_i(G_53));
// Bit 54
PG PG_Bit_54(.A_i(A_54),.B_i(B_54),.P_i(P_54),.G_i(G_54));
// Bit 55
PG PG_Bit_55(.A_i(A_55),.B_i(B_55),.P_i(P_55),.G_i(G_55));
// Bit 56
PG PG_Bit_56(.A_i(A_56),.B_i(B_56),.P_i(P_56),.G_i(G_56));
// Bit 57
PG PG_Bit_57(.A_i(A_57),.B_i(B_57),.P_i(P_57),.G_i(G_57));
// Bit 58
PG PG_Bit_58(.A_i(A_58),.B_i(B_58),.P_i(P_58),.G_i(G_58));
// Bit 59
PG PG_Bit_59(.A_i(A_59),.B_i(B_59),.P_i(P_59),.G_i(G_59));
// Bit 60
PG PG_Bit_60(.A_i(A_60),.B_i(B_60),.P_i(P_60),.G_i(G_60));
// Bit 61
PG PG_Bit_61(.A_i(A_61),.B_i(B_61),.P_i(P_61),.G_i(G_61));
// Bit 62
PG PG_Bit_62(.A_i(A_62),.B_i(B_62),.P_i(P_62),.G_i(G_62));
// Bit 63
PG PG_Bit_63(.A_i(A_63),.B_i(B_63),.P_i(P_63),.G_i(G_63));
// Bit 64
PG PG_Bit_64(.A_i(A_64),.B_i(B_64),.P_i(P_64),.G_i(G_64));
endmodule

module PG ( A_i,B_i,G_i,P_i );
input A_i;
input B_i;
output G_i;
output P_i;
assign G_i = A_i & B_i ;
assign P_i = A_i ^ B_i ;
endmodule





module SumLogic ( P_0,G_0_0,P_1,G_1_0,P_2,G_2_0,P_3,G_3_0,P_4,G_4_0,P_5,G_5_0,P_6,G_6_0,P_7,G_7_0,P_8,G_8_0,P_9,G_9_0,P_10,G_10_0,P_11,G_11_0,P_12,G_12_0,P_13,G_13_0,P_14,G_14_0,P_15,G_15_0,P_16,G_16_0,P_17,G_17_0,P_18,G_18_0,P_19,G_19_0,P_20,G_20_0,P_21,G_21_0,P_22,G_22_0,P_23,G_23_0,P_24,G_24_0,P_25,G_25_0,P_26,G_26_0,P_27,G_27_0,P_28,G_28_0,P_29,G_29_0,P_30,G_30_0,P_31,G_31_0,P_32,G_32_0,P_33,G_33_0,P_34,G_34_0,P_35,G_35_0,P_36,G_36_0,P_37,G_37_0,P_38,G_38_0,P_39,G_39_0,P_40,G_40_0,P_41,G_41_0,P_42,G_42_0,P_43,G_43_0,P_44,G_44_0,P_45,G_45_0,P_46,G_46_0,P_47,G_47_0,P_48,G_48_0,P_49,G_49_0,P_50,G_50_0,P_51,G_51_0,P_52,G_52_0,P_53,G_53_0,P_54,G_54_0,P_55,G_55_0,P_56,G_56_0,P_57,G_57_0,P_58,G_58_0,P_59,G_59_0,P_60,G_60_0,P_61,G_61_0,P_62,G_62_0,P_63,G_63_0,P_64,G_64_0,S_1,S_2,S_3,S_4,S_5,S_6,S_7,S_8,S_9,S_10,S_11,S_12,S_13,S_14,S_15,S_16,S_17,S_18,S_19,S_20,S_21,S_22,S_23,S_24,S_25,S_26,S_27,S_28,S_29,S_30,S_31,S_32,S_33,S_34,S_35,S_36,S_37,S_38,S_39,S_40,S_41,S_42,S_43,S_44,S_45,S_46,S_47,S_48,S_49,S_50,S_51,S_52,S_53,S_54,S_55,S_56,S_57,S_58,S_59,S_60,S_61,S_62,S_63,S_64,C_out );
input P_0;
input G_0_0;
input P_1;
input G_1_0;
input P_2;
input G_2_0;
input P_3;
input G_3_0;
input P_4;
input G_4_0;
input P_5;
input G_5_0;
input P_6;
input G_6_0;
input P_7;
input G_7_0;
input P_8;
input G_8_0;
input P_9;
input G_9_0;
input P_10;
input G_10_0;
input P_11;
input G_11_0;
input P_12;
input G_12_0;
input P_13;
input G_13_0;
input P_14;
input G_14_0;
input P_15;
input G_15_0;
input P_16;
input G_16_0;
input P_17;
input G_17_0;
input P_18;
input G_18_0;
input P_19;
input G_19_0;
input P_20;
input G_20_0;
input P_21;
input G_21_0;
input P_22;
input G_22_0;
input P_23;
input G_23_0;
input P_24;
input G_24_0;
input P_25;
input G_25_0;
input P_26;
input G_26_0;
input P_27;
input G_27_0;
input P_28;
input G_28_0;
input P_29;
input G_29_0;
input P_30;
input G_30_0;
input P_31;
input G_31_0;
input P_32;
input G_32_0;
input P_33;
input G_33_0;
input P_34;
input G_34_0;
input P_35;
input G_35_0;
input P_36;
input G_36_0;
input P_37;
input G_37_0;
input P_38;
input G_38_0;
input P_39;
input G_39_0;
input P_40;
input G_40_0;
input P_41;
input G_41_0;
input P_42;
input G_42_0;
input P_43;
input G_43_0;
input P_44;
input G_44_0;
input P_45;
input G_45_0;
input P_46;
input G_46_0;
input P_47;
input G_47_0;
input P_48;
input G_48_0;
input P_49;
input G_49_0;
input P_50;
input G_50_0;
input P_51;
input G_51_0;
input P_52;
input G_52_0;
input P_53;
input G_53_0;
input P_54;
input G_54_0;
input P_55;
input G_55_0;
input P_56;
input G_56_0;
input P_57;
input G_57_0;
input P_58;
input G_58_0;
input P_59;
input G_59_0;
input P_60;
input G_60_0;
input P_61;
input G_61_0;
input P_62;
input G_62_0;
input P_63;
input G_63_0;
input P_64;
input G_64_0;
output S_1;
output S_2;
output S_3;
output S_4;
output S_5;
output S_6;
output S_7;
output S_8;
output S_9;
output S_10;
output S_11;
output S_12;
output S_13;
output S_14;
output S_15;
output S_16;
output S_17;
output S_18;
output S_19;
output S_20;
output S_21;
output S_22;
output S_23;
output S_24;
output S_25;
output S_26;
output S_27;
output S_28;
output S_29;
output S_30;
output S_31;
output S_32;
output S_33;
output S_34;
output S_35;
output S_36;
output S_37;
output S_38;
output S_39;
output S_40;
output S_41;
output S_42;
output S_43;
output S_44;
output S_45;
output S_46;
output S_47;
output S_48;
output S_49;
output S_50;
output S_51;
output S_52;
output S_53;
output S_54;
output S_55;
output S_56;
output S_57;
output S_58;
output S_59;
output S_60;
output S_61;
output S_62;
output S_63;
output S_64;
output C_out;
assign S_1 = G_0_0 ^ P_1 ;
assign S_2 = G_1_0 ^ P_2 ;
assign S_3 = G_2_0 ^ P_3 ;
assign S_4 = G_3_0 ^ P_4 ;
assign S_5 = G_4_0 ^ P_5 ;
assign S_6 = G_5_0 ^ P_6 ;
assign S_7 = G_6_0 ^ P_7 ;
assign S_8 = G_7_0 ^ P_8 ;
assign S_9 = G_8_0 ^ P_9 ;
assign S_10 = G_9_0 ^ P_10 ;
assign S_11 = G_10_0 ^ P_11 ;
assign S_12 = G_11_0 ^ P_12 ;
assign S_13 = G_12_0 ^ P_13 ;
assign S_14 = G_13_0 ^ P_14 ;
assign S_15 = G_14_0 ^ P_15 ;
assign S_16 = G_15_0 ^ P_16 ;
assign S_17 = G_16_0 ^ P_17 ;
assign S_18 = G_17_0 ^ P_18 ;
assign S_19 = G_18_0 ^ P_19 ;
assign S_20 = G_19_0 ^ P_20 ;
assign S_21 = G_20_0 ^ P_21 ;
assign S_22 = G_21_0 ^ P_22 ;
assign S_23 = G_22_0 ^ P_23 ;
assign S_24 = G_23_0 ^ P_24 ;
assign S_25 = G_24_0 ^ P_25 ;
assign S_26 = G_25_0 ^ P_26 ;
assign S_27 = G_26_0 ^ P_27 ;
assign S_28 = G_27_0 ^ P_28 ;
assign S_29 = G_28_0 ^ P_29 ;
assign S_30 = G_29_0 ^ P_30 ;
assign S_31 = G_30_0 ^ P_31 ;
assign S_32 = G_31_0 ^ P_32 ;
assign S_33 = G_32_0 ^ P_33 ;
assign S_34 = G_33_0 ^ P_34 ;
assign S_35 = G_34_0 ^ P_35 ;
assign S_36 = G_35_0 ^ P_36 ;
assign S_37 = G_36_0 ^ P_37 ;
assign S_38 = G_37_0 ^ P_38 ;
assign S_39 = G_38_0 ^ P_39 ;
assign S_40 = G_39_0 ^ P_40 ;
assign S_41 = G_40_0 ^ P_41 ;
assign S_42 = G_41_0 ^ P_42 ;
assign S_43 = G_42_0 ^ P_43 ;
assign S_44 = G_43_0 ^ P_44 ;
assign S_45 = G_44_0 ^ P_45 ;
assign S_46 = G_45_0 ^ P_46 ;
assign S_47 = G_46_0 ^ P_47 ;
assign S_48 = G_47_0 ^ P_48 ;
assign S_49 = G_48_0 ^ P_49 ;
assign S_50 = G_49_0 ^ P_50 ;
assign S_51 = G_50_0 ^ P_51 ;
assign S_52 = G_51_0 ^ P_52 ;
assign S_53 = G_52_0 ^ P_53 ;
assign S_54 = G_53_0 ^ P_54 ;
assign S_55 = G_54_0 ^ P_55 ;
assign S_56 = G_55_0 ^ P_56 ;
assign S_57 = G_56_0 ^ P_57 ;
assign S_58 = G_57_0 ^ P_58 ;
assign S_59 = G_58_0 ^ P_59 ;
assign S_60 = G_59_0 ^ P_60 ;
assign S_61 = G_60_0 ^ P_61 ;
assign S_62 = G_61_0 ^ P_62 ;
assign S_63 = G_62_0 ^ P_63 ;
assign S_64 = G_63_0 ^ P_64 ;
assign C_out = G_64_0 ;
endmodule


module GroupPGLogic ( P_0_0,G_0_0,P_1_1,G_1_1,P_2_2,G_2_2,P_3_3,G_3_3,P_4_4,G_4_4,P_5_5,G_5_5,P_6_6,G_6_6,P_7_7,G_7_7,P_8_8,G_8_8,P_9_9,G_9_9,P_10_10,G_10_10,P_11_11,G_11_11,P_12_12,G_12_12,P_13_13,G_13_13,P_14_14,G_14_14,P_15_15,G_15_15,P_16_16,G_16_16,P_17_17,G_17_17,P_18_18,G_18_18,P_19_19,G_19_19,P_20_20,G_20_20,P_21_21,G_21_21,P_22_22,G_22_22,P_23_23,G_23_23,P_24_24,G_24_24,P_25_25,G_25_25,P_26_26,G_26_26,P_27_27,G_27_27,P_28_28,G_28_28,P_29_29,G_29_29,P_30_30,G_30_30,P_31_31,G_31_31,P_32_32,G_32_32,P_33_33,G_33_33,P_34_34,G_34_34,P_35_35,G_35_35,P_36_36,G_36_36,P_37_37,G_37_37,P_38_38,G_38_38,P_39_39,G_39_39,P_40_40,G_40_40,P_41_41,G_41_41,P_42_42,G_42_42,P_43_43,G_43_43,P_44_44,G_44_44,P_45_45,G_45_45,P_46_46,G_46_46,P_47_47,G_47_47,P_48_48,G_48_48,P_49_49,G_49_49,P_50_50,G_50_50,P_51_51,G_51_51,P_52_52,G_52_52,P_53_53,G_53_53,P_54_54,G_54_54,P_55_55,G_55_55,P_56_56,G_56_56,P_57_57,G_57_57,P_58_58,G_58_58,P_59_59,G_59_59,P_60_60,G_60_60,P_61_61,G_61_61,P_62_62,G_62_62,P_63_63,G_63_63,P_64_64,G_64_64,_P_0_0,_G_0_0,P_1_0,G_1_0,P_2_0,G_2_0,P_3_0,G_3_0,P_4_0,G_4_0,P_5_0,G_5_0,P_6_0,G_6_0,P_7_0,G_7_0,P_8_0,G_8_0,P_9_0,G_9_0,P_10_0,G_10_0,P_11_0,G_11_0,P_12_0,G_12_0,P_13_0,G_13_0,P_14_0,G_14_0,P_15_0,G_15_0,P_16_0,G_16_0,P_17_0,G_17_0,P_18_0,G_18_0,P_19_0,G_19_0,P_20_0,G_20_0,P_21_0,G_21_0,P_22_0,G_22_0,P_23_0,G_23_0,P_24_0,G_24_0,P_25_0,G_25_0,P_26_0,G_26_0,P_27_0,G_27_0,P_28_0,G_28_0,P_29_0,G_29_0,P_30_0,G_30_0,P_31_0,G_31_0,P_32_0,G_32_0,P_33_0,G_33_0,P_34_0,G_34_0,P_35_0,G_35_0,P_36_0,G_36_0,P_37_0,G_37_0,P_38_0,G_38_0,P_39_0,G_39_0,P_40_0,G_40_0,P_41_0,G_41_0,P_42_0,G_42_0,P_43_0,G_43_0,P_44_0,G_44_0,P_45_0,G_45_0,P_46_0,G_46_0,P_47_0,G_47_0,P_48_0,G_48_0,P_49_0,G_49_0,P_50_0,G_50_0,P_51_0,G_51_0,P_52_0,G_52_0,P_53_0,G_53_0,P_54_0,G_54_0,P_55_0,G_55_0,P_56_0,G_56_0,P_57_0,G_57_0,P_58_0,G_58_0,P_59_0,G_59_0,P_60_0,G_60_0,P_61_0,G_61_0,P_62_0,G_62_0,P_63_0,G_63_0,P_64_0,G_64_0 );
input P_0_0;
input G_0_0;
input P_1_1;
input G_1_1;
input P_2_2;
input G_2_2;
input P_3_3;
input G_3_3;
input P_4_4;
input G_4_4;
input P_5_5;
input G_5_5;
input P_6_6;
input G_6_6;
input P_7_7;
input G_7_7;
input P_8_8;
input G_8_8;
input P_9_9;
input G_9_9;
input P_10_10;
input G_10_10;
input P_11_11;
input G_11_11;
input P_12_12;
input G_12_12;
input P_13_13;
input G_13_13;
input P_14_14;
input G_14_14;
input P_15_15;
input G_15_15;
input P_16_16;
input G_16_16;
input P_17_17;
input G_17_17;
input P_18_18;
input G_18_18;
input P_19_19;
input G_19_19;
input P_20_20;
input G_20_20;
input P_21_21;
input G_21_21;
input P_22_22;
input G_22_22;
input P_23_23;
input G_23_23;
input P_24_24;
input G_24_24;
input P_25_25;
input G_25_25;
input P_26_26;
input G_26_26;
input P_27_27;
input G_27_27;
input P_28_28;
input G_28_28;
input P_29_29;
input G_29_29;
input P_30_30;
input G_30_30;
input P_31_31;
input G_31_31;
input P_32_32;
input G_32_32;
input P_33_33;
input G_33_33;
input P_34_34;
input G_34_34;
input P_35_35;
input G_35_35;
input P_36_36;
input G_36_36;
input P_37_37;
input G_37_37;
input P_38_38;
input G_38_38;
input P_39_39;
input G_39_39;
input P_40_40;
input G_40_40;
input P_41_41;
input G_41_41;
input P_42_42;
input G_42_42;
input P_43_43;
input G_43_43;
input P_44_44;
input G_44_44;
input P_45_45;
input G_45_45;
input P_46_46;
input G_46_46;
input P_47_47;
input G_47_47;
input P_48_48;
input G_48_48;
input P_49_49;
input G_49_49;
input P_50_50;
input G_50_50;
input P_51_51;
input G_51_51;
input P_52_52;
input G_52_52;
input P_53_53;
input G_53_53;
input P_54_54;
input G_54_54;
input P_55_55;
input G_55_55;
input P_56_56;
input G_56_56;
input P_57_57;
input G_57_57;
input P_58_58;
input G_58_58;
input P_59_59;
input G_59_59;
input P_60_60;
input G_60_60;
input P_61_61;
input G_61_61;
input P_62_62;
input G_62_62;
input P_63_63;
input G_63_63;
input P_64_64;
input G_64_64;
output _P_0_0;
output _G_0_0;
output P_1_0;
output G_1_0;
output P_2_0;
output G_2_0;
output P_3_0;
output G_3_0;
output P_4_0;
output G_4_0;
output P_5_0;
output G_5_0;
output P_6_0;
output G_6_0;
output P_7_0;
output G_7_0;
output P_8_0;
output G_8_0;
output P_9_0;
output G_9_0;
output P_10_0;
output G_10_0;
output P_11_0;
output G_11_0;
output P_12_0;
output G_12_0;
output P_13_0;
output G_13_0;
output P_14_0;
output G_14_0;
output P_15_0;
output G_15_0;
output P_16_0;
output G_16_0;
output P_17_0;
output G_17_0;
output P_18_0;
output G_18_0;
output P_19_0;
output G_19_0;
output P_20_0;
output G_20_0;
output P_21_0;
output G_21_0;
output P_22_0;
output G_22_0;
output P_23_0;
output G_23_0;
output P_24_0;
output G_24_0;
output P_25_0;
output G_25_0;
output P_26_0;
output G_26_0;
output P_27_0;
output G_27_0;
output P_28_0;
output G_28_0;
output P_29_0;
output G_29_0;
output P_30_0;
output G_30_0;
output P_31_0;
output G_31_0;
output P_32_0;
output G_32_0;
output P_33_0;
output G_33_0;
output P_34_0;
output G_34_0;
output P_35_0;
output G_35_0;
output P_36_0;
output G_36_0;
output P_37_0;
output G_37_0;
output P_38_0;
output G_38_0;
output P_39_0;
output G_39_0;
output P_40_0;
output G_40_0;
output P_41_0;
output G_41_0;
output P_42_0;
output G_42_0;
output P_43_0;
output G_43_0;
output P_44_0;
output G_44_0;
output P_45_0;
output G_45_0;
output P_46_0;
output G_46_0;
output P_47_0;
output G_47_0;
output P_48_0;
output G_48_0;
output P_49_0;
output G_49_0;
output P_50_0;
output G_50_0;
output P_51_0;
output G_51_0;
output P_52_0;
output G_52_0;
output P_53_0;
output G_53_0;
output P_54_0;
output G_54_0;
output P_55_0;
output G_55_0;
output P_56_0;
output G_56_0;
output P_57_0;
output G_57_0;
output P_58_0;
output G_58_0;
output P_59_0;
output G_59_0;
output P_60_0;
output G_60_0;
output P_61_0;
output G_61_0;
output P_62_0;
output G_62_0;
output P_63_0;
output G_63_0;
output P_64_0;
output G_64_0;
wire G_3_2;
wire P_3_2;
wire G_5_4;
wire P_5_4;
wire G_7_6;
wire P_7_6;
wire G_9_8;
wire P_9_8;
wire G_11_10;
wire P_11_10;
wire G_13_12;
wire P_13_12;
wire G_15_14;
wire P_15_14;
wire G_17_16;
wire P_17_16;
wire G_19_18;
wire P_19_18;
wire G_21_20;
wire P_21_20;
wire G_23_22;
wire P_23_22;
wire G_25_24;
wire P_25_24;
wire G_27_26;
wire P_27_26;
wire G_29_28;
wire P_29_28;
wire G_31_30;
wire P_31_30;
wire G_33_32;
wire P_33_32;
wire G_35_34;
wire P_35_34;
wire G_37_36;
wire P_37_36;
wire G_39_38;
wire P_39_38;
wire G_41_40;
wire P_41_40;
wire G_43_42;
wire P_43_42;
wire G_45_44;
wire P_45_44;
wire G_47_46;
wire P_47_46;
wire G_49_48;
wire P_49_48;
wire G_51_50;
wire P_51_50;
wire G_53_52;
wire P_53_52;
wire G_55_54;
wire P_55_54;
wire G_57_56;
wire P_57_56;
wire G_59_58;
wire P_59_58;
wire G_61_60;
wire P_61_60;
wire G_63_62;
wire P_63_62;
wire G_7_4;
wire P_7_4;
wire G_11_8;
wire P_11_8;
wire G_15_12;
wire P_15_12;
wire G_19_16;
wire P_19_16;
wire G_23_20;
wire P_23_20;
wire G_27_24;
wire P_27_24;
wire G_31_28;
wire P_31_28;
wire G_35_32;
wire P_35_32;
wire G_39_36;
wire P_39_36;
wire G_43_40;
wire P_43_40;
wire G_47_44;
wire P_47_44;
wire G_51_48;
wire P_51_48;
wire G_55_52;
wire P_55_52;
wire G_59_56;
wire P_59_56;
wire G_63_60;
wire P_63_60;
wire G_15_8;
wire P_15_8;
wire G_23_16;
wire P_23_16;
wire G_31_24;
wire P_31_24;
wire G_39_32;
wire P_39_32;
wire G_47_40;
wire P_47_40;
wire G_55_48;
wire P_55_48;
wire G_63_56;
wire P_63_56;
wire G_31_16;
wire P_31_16;
wire G_47_32;
wire P_47_32;
wire G_63_48;
wire P_63_48;
wire G_63_32;
wire P_63_32;
GrayBlock gray_block_1_0(.G_i_k(G_1_1),.P_i_k(P_1_1),.G_km1_j(G_0_0),.G_i_j(G_1_0));
BlackBlock black_block_3_2(.G_i_k(G_3_3),.P_i_k(P_3_3),.G_km1_j(G_2_2),.P_km1_j(P_2_2),.G_i_j(G_3_2),.P_i_j(P_3_2));
BlackBlock black_block_5_4(.G_i_k(G_5_5),.P_i_k(P_5_5),.G_km1_j(G_4_4),.P_km1_j(P_4_4),.G_i_j(G_5_4),.P_i_j(P_5_4));
BlackBlock black_block_7_6(.G_i_k(G_7_7),.P_i_k(P_7_7),.G_km1_j(G_6_6),.P_km1_j(P_6_6),.G_i_j(G_7_6),.P_i_j(P_7_6));
BlackBlock black_block_9_8(.G_i_k(G_9_9),.P_i_k(P_9_9),.G_km1_j(G_8_8),.P_km1_j(P_8_8),.G_i_j(G_9_8),.P_i_j(P_9_8));
BlackBlock black_block_11_10(.G_i_k(G_11_11),.P_i_k(P_11_11),.G_km1_j(G_10_10),.P_km1_j(P_10_10),.G_i_j(G_11_10),.P_i_j(P_11_10));
BlackBlock black_block_13_12(.G_i_k(G_13_13),.P_i_k(P_13_13),.G_km1_j(G_12_12),.P_km1_j(P_12_12),.G_i_j(G_13_12),.P_i_j(P_13_12));
BlackBlock black_block_15_14(.G_i_k(G_15_15),.P_i_k(P_15_15),.G_km1_j(G_14_14),.P_km1_j(P_14_14),.G_i_j(G_15_14),.P_i_j(P_15_14));
BlackBlock black_block_17_16(.G_i_k(G_17_17),.P_i_k(P_17_17),.G_km1_j(G_16_16),.P_km1_j(P_16_16),.G_i_j(G_17_16),.P_i_j(P_17_16));
BlackBlock black_block_19_18(.G_i_k(G_19_19),.P_i_k(P_19_19),.G_km1_j(G_18_18),.P_km1_j(P_18_18),.G_i_j(G_19_18),.P_i_j(P_19_18));
BlackBlock black_block_21_20(.G_i_k(G_21_21),.P_i_k(P_21_21),.G_km1_j(G_20_20),.P_km1_j(P_20_20),.G_i_j(G_21_20),.P_i_j(P_21_20));
BlackBlock black_block_23_22(.G_i_k(G_23_23),.P_i_k(P_23_23),.G_km1_j(G_22_22),.P_km1_j(P_22_22),.G_i_j(G_23_22),.P_i_j(P_23_22));
BlackBlock black_block_25_24(.G_i_k(G_25_25),.P_i_k(P_25_25),.G_km1_j(G_24_24),.P_km1_j(P_24_24),.G_i_j(G_25_24),.P_i_j(P_25_24));
BlackBlock black_block_27_26(.G_i_k(G_27_27),.P_i_k(P_27_27),.G_km1_j(G_26_26),.P_km1_j(P_26_26),.G_i_j(G_27_26),.P_i_j(P_27_26));
BlackBlock black_block_29_28(.G_i_k(G_29_29),.P_i_k(P_29_29),.G_km1_j(G_28_28),.P_km1_j(P_28_28),.G_i_j(G_29_28),.P_i_j(P_29_28));
BlackBlock black_block_31_30(.G_i_k(G_31_31),.P_i_k(P_31_31),.G_km1_j(G_30_30),.P_km1_j(P_30_30),.G_i_j(G_31_30),.P_i_j(P_31_30));
BlackBlock black_block_33_32(.G_i_k(G_33_33),.P_i_k(P_33_33),.G_km1_j(G_32_32),.P_km1_j(P_32_32),.G_i_j(G_33_32),.P_i_j(P_33_32));
BlackBlock black_block_35_34(.G_i_k(G_35_35),.P_i_k(P_35_35),.G_km1_j(G_34_34),.P_km1_j(P_34_34),.G_i_j(G_35_34),.P_i_j(P_35_34));
BlackBlock black_block_37_36(.G_i_k(G_37_37),.P_i_k(P_37_37),.G_km1_j(G_36_36),.P_km1_j(P_36_36),.G_i_j(G_37_36),.P_i_j(P_37_36));
BlackBlock black_block_39_38(.G_i_k(G_39_39),.P_i_k(P_39_39),.G_km1_j(G_38_38),.P_km1_j(P_38_38),.G_i_j(G_39_38),.P_i_j(P_39_38));
BlackBlock black_block_41_40(.G_i_k(G_41_41),.P_i_k(P_41_41),.G_km1_j(G_40_40),.P_km1_j(P_40_40),.G_i_j(G_41_40),.P_i_j(P_41_40));
BlackBlock black_block_43_42(.G_i_k(G_43_43),.P_i_k(P_43_43),.G_km1_j(G_42_42),.P_km1_j(P_42_42),.G_i_j(G_43_42),.P_i_j(P_43_42));
BlackBlock black_block_45_44(.G_i_k(G_45_45),.P_i_k(P_45_45),.G_km1_j(G_44_44),.P_km1_j(P_44_44),.G_i_j(G_45_44),.P_i_j(P_45_44));
BlackBlock black_block_47_46(.G_i_k(G_47_47),.P_i_k(P_47_47),.G_km1_j(G_46_46),.P_km1_j(P_46_46),.G_i_j(G_47_46),.P_i_j(P_47_46));
BlackBlock black_block_49_48(.G_i_k(G_49_49),.P_i_k(P_49_49),.G_km1_j(G_48_48),.P_km1_j(P_48_48),.G_i_j(G_49_48),.P_i_j(P_49_48));
BlackBlock black_block_51_50(.G_i_k(G_51_51),.P_i_k(P_51_51),.G_km1_j(G_50_50),.P_km1_j(P_50_50),.G_i_j(G_51_50),.P_i_j(P_51_50));
BlackBlock black_block_53_52(.G_i_k(G_53_53),.P_i_k(P_53_53),.G_km1_j(G_52_52),.P_km1_j(P_52_52),.G_i_j(G_53_52),.P_i_j(P_53_52));
BlackBlock black_block_55_54(.G_i_k(G_55_55),.P_i_k(P_55_55),.G_km1_j(G_54_54),.P_km1_j(P_54_54),.G_i_j(G_55_54),.P_i_j(P_55_54));
BlackBlock black_block_57_56(.G_i_k(G_57_57),.P_i_k(P_57_57),.G_km1_j(G_56_56),.P_km1_j(P_56_56),.G_i_j(G_57_56),.P_i_j(P_57_56));
BlackBlock black_block_59_58(.G_i_k(G_59_59),.P_i_k(P_59_59),.G_km1_j(G_58_58),.P_km1_j(P_58_58),.G_i_j(G_59_58),.P_i_j(P_59_58));
BlackBlock black_block_61_60(.G_i_k(G_61_61),.P_i_k(P_61_61),.G_km1_j(G_60_60),.P_km1_j(P_60_60),.G_i_j(G_61_60),.P_i_j(P_61_60));
BlackBlock black_block_63_62(.G_i_k(G_63_63),.P_i_k(P_63_63),.G_km1_j(G_62_62),.P_km1_j(P_62_62),.G_i_j(G_63_62),.P_i_j(P_63_62));
GrayBlock gray_block_3_0(.G_i_k(G_3_2),.P_i_k(P_3_2),.G_km1_j(G_1_0),.G_i_j(G_3_0));
BlackBlock black_block_7_4(.G_i_k(G_7_6),.P_i_k(P_7_6),.G_km1_j(G_5_4),.P_km1_j(P_5_4),.G_i_j(G_7_4),.P_i_j(P_7_4));
BlackBlock black_block_11_8(.G_i_k(G_11_10),.P_i_k(P_11_10),.G_km1_j(G_9_8),.P_km1_j(P_9_8),.G_i_j(G_11_8),.P_i_j(P_11_8));
BlackBlock black_block_15_12(.G_i_k(G_15_14),.P_i_k(P_15_14),.G_km1_j(G_13_12),.P_km1_j(P_13_12),.G_i_j(G_15_12),.P_i_j(P_15_12));
BlackBlock black_block_19_16(.G_i_k(G_19_18),.P_i_k(P_19_18),.G_km1_j(G_17_16),.P_km1_j(P_17_16),.G_i_j(G_19_16),.P_i_j(P_19_16));
BlackBlock black_block_23_20(.G_i_k(G_23_22),.P_i_k(P_23_22),.G_km1_j(G_21_20),.P_km1_j(P_21_20),.G_i_j(G_23_20),.P_i_j(P_23_20));
BlackBlock black_block_27_24(.G_i_k(G_27_26),.P_i_k(P_27_26),.G_km1_j(G_25_24),.P_km1_j(P_25_24),.G_i_j(G_27_24),.P_i_j(P_27_24));
BlackBlock black_block_31_28(.G_i_k(G_31_30),.P_i_k(P_31_30),.G_km1_j(G_29_28),.P_km1_j(P_29_28),.G_i_j(G_31_28),.P_i_j(P_31_28));
BlackBlock black_block_35_32(.G_i_k(G_35_34),.P_i_k(P_35_34),.G_km1_j(G_33_32),.P_km1_j(P_33_32),.G_i_j(G_35_32),.P_i_j(P_35_32));
BlackBlock black_block_39_36(.G_i_k(G_39_38),.P_i_k(P_39_38),.G_km1_j(G_37_36),.P_km1_j(P_37_36),.G_i_j(G_39_36),.P_i_j(P_39_36));
BlackBlock black_block_43_40(.G_i_k(G_43_42),.P_i_k(P_43_42),.G_km1_j(G_41_40),.P_km1_j(P_41_40),.G_i_j(G_43_40),.P_i_j(P_43_40));
BlackBlock black_block_47_44(.G_i_k(G_47_46),.P_i_k(P_47_46),.G_km1_j(G_45_44),.P_km1_j(P_45_44),.G_i_j(G_47_44),.P_i_j(P_47_44));
BlackBlock black_block_51_48(.G_i_k(G_51_50),.P_i_k(P_51_50),.G_km1_j(G_49_48),.P_km1_j(P_49_48),.G_i_j(G_51_48),.P_i_j(P_51_48));
BlackBlock black_block_55_52(.G_i_k(G_55_54),.P_i_k(P_55_54),.G_km1_j(G_53_52),.P_km1_j(P_53_52),.G_i_j(G_55_52),.P_i_j(P_55_52));
BlackBlock black_block_59_56(.G_i_k(G_59_58),.P_i_k(P_59_58),.G_km1_j(G_57_56),.P_km1_j(P_57_56),.G_i_j(G_59_56),.P_i_j(P_59_56));
BlackBlock black_block_63_60(.G_i_k(G_63_62),.P_i_k(P_63_62),.G_km1_j(G_61_60),.P_km1_j(P_61_60),.G_i_j(G_63_60),.P_i_j(P_63_60));
GrayBlock gray_block_7_0(.G_i_k(G_7_4),.P_i_k(P_7_4),.G_km1_j(G_3_0),.G_i_j(G_7_0));
BlackBlock black_block_15_8(.G_i_k(G_15_12),.P_i_k(P_15_12),.G_km1_j(G_11_8),.P_km1_j(P_11_8),.G_i_j(G_15_8),.P_i_j(P_15_8));
BlackBlock black_block_23_16(.G_i_k(G_23_20),.P_i_k(P_23_20),.G_km1_j(G_19_16),.P_km1_j(P_19_16),.G_i_j(G_23_16),.P_i_j(P_23_16));
BlackBlock black_block_31_24(.G_i_k(G_31_28),.P_i_k(P_31_28),.G_km1_j(G_27_24),.P_km1_j(P_27_24),.G_i_j(G_31_24),.P_i_j(P_31_24));
BlackBlock black_block_39_32(.G_i_k(G_39_36),.P_i_k(P_39_36),.G_km1_j(G_35_32),.P_km1_j(P_35_32),.G_i_j(G_39_32),.P_i_j(P_39_32));
BlackBlock black_block_47_40(.G_i_k(G_47_44),.P_i_k(P_47_44),.G_km1_j(G_43_40),.P_km1_j(P_43_40),.G_i_j(G_47_40),.P_i_j(P_47_40));
BlackBlock black_block_55_48(.G_i_k(G_55_52),.P_i_k(P_55_52),.G_km1_j(G_51_48),.P_km1_j(P_51_48),.G_i_j(G_55_48),.P_i_j(P_55_48));
BlackBlock black_block_63_56(.G_i_k(G_63_60),.P_i_k(P_63_60),.G_km1_j(G_59_56),.P_km1_j(P_59_56),.G_i_j(G_63_56),.P_i_j(P_63_56));
GrayBlock gray_block_15_0(.G_i_k(G_15_8),.P_i_k(P_15_8),.G_km1_j(G_7_0),.G_i_j(G_15_0));
BlackBlock black_block_31_16(.G_i_k(G_31_24),.P_i_k(P_31_24),.G_km1_j(G_23_16),.P_km1_j(P_23_16),.G_i_j(G_31_16),.P_i_j(P_31_16));
BlackBlock black_block_47_32(.G_i_k(G_47_40),.P_i_k(P_47_40),.G_km1_j(G_39_32),.P_km1_j(P_39_32),.G_i_j(G_47_32),.P_i_j(P_47_32));
BlackBlock black_block_63_48(.G_i_k(G_63_56),.P_i_k(P_63_56),.G_km1_j(G_55_48),.P_km1_j(P_55_48),.G_i_j(G_63_48),.P_i_j(P_63_48));
GrayBlock gray_block_31_0(.G_i_k(G_31_16),.P_i_k(P_31_16),.G_km1_j(G_15_0),.G_i_j(G_31_0));
BlackBlock black_block_63_32(.G_i_k(G_63_48),.P_i_k(P_63_48),.G_km1_j(G_47_32),.P_km1_j(P_47_32),.G_i_j(G_63_32),.P_i_j(P_63_32));
GrayBlock gray_block_63_0(.G_i_k(G_63_32),.P_i_k(P_63_32),.G_km1_j(G_31_0),.G_i_j(G_63_0));
GrayBlock gray_block_47_31(.G_i_k(G_47_32),.P_i_k(P_47_32),.G_km1_j(G_31_0),.G_i_j(G_47_0));
GrayBlock gray_block_23_15(.G_i_k(G_23_16),.P_i_k(P_23_16),.G_km1_j(G_15_0),.G_i_j(G_23_0));
GrayBlock gray_block_39_31(.G_i_k(G_39_32),.P_i_k(P_39_32),.G_km1_j(G_31_0),.G_i_j(G_39_0));
GrayBlock gray_block_55_47(.G_i_k(G_55_48),.P_i_k(P_55_48),.G_km1_j(G_47_0),.G_i_j(G_55_0));
GrayBlock gray_block_11_7(.G_i_k(G_11_8),.P_i_k(P_11_8),.G_km1_j(G_7_0),.G_i_j(G_11_0));
GrayBlock gray_block_19_15(.G_i_k(G_19_16),.P_i_k(P_19_16),.G_km1_j(G_15_0),.G_i_j(G_19_0));
GrayBlock gray_block_27_23(.G_i_k(G_27_24),.P_i_k(P_27_24),.G_km1_j(G_23_0),.G_i_j(G_27_0));
GrayBlock gray_block_35_31(.G_i_k(G_35_32),.P_i_k(P_35_32),.G_km1_j(G_31_0),.G_i_j(G_35_0));
GrayBlock gray_block_43_39(.G_i_k(G_43_40),.P_i_k(P_43_40),.G_km1_j(G_39_0),.G_i_j(G_43_0));
GrayBlock gray_block_51_47(.G_i_k(G_51_48),.P_i_k(P_51_48),.G_km1_j(G_47_0),.G_i_j(G_51_0));
GrayBlock gray_block_59_55(.G_i_k(G_59_56),.P_i_k(P_59_56),.G_km1_j(G_55_0),.G_i_j(G_59_0));
GrayBlock gray_block_5_3(.G_i_k(G_5_4),.P_i_k(P_5_4),.G_km1_j(G_3_0),.G_i_j(G_5_0));
GrayBlock gray_block_9_7(.G_i_k(G_9_8),.P_i_k(P_9_8),.G_km1_j(G_7_0),.G_i_j(G_9_0));
GrayBlock gray_block_13_11(.G_i_k(G_13_12),.P_i_k(P_13_12),.G_km1_j(G_11_0),.G_i_j(G_13_0));
GrayBlock gray_block_17_15(.G_i_k(G_17_16),.P_i_k(P_17_16),.G_km1_j(G_15_0),.G_i_j(G_17_0));
GrayBlock gray_block_21_19(.G_i_k(G_21_20),.P_i_k(P_21_20),.G_km1_j(G_19_0),.G_i_j(G_21_0));
GrayBlock gray_block_25_23(.G_i_k(G_25_24),.P_i_k(P_25_24),.G_km1_j(G_23_0),.G_i_j(G_25_0));
GrayBlock gray_block_29_27(.G_i_k(G_29_28),.P_i_k(P_29_28),.G_km1_j(G_27_0),.G_i_j(G_29_0));
GrayBlock gray_block_33_31(.G_i_k(G_33_32),.P_i_k(P_33_32),.G_km1_j(G_31_0),.G_i_j(G_33_0));
GrayBlock gray_block_37_35(.G_i_k(G_37_36),.P_i_k(P_37_36),.G_km1_j(G_35_0),.G_i_j(G_37_0));
GrayBlock gray_block_41_39(.G_i_k(G_41_40),.P_i_k(P_41_40),.G_km1_j(G_39_0),.G_i_j(G_41_0));
GrayBlock gray_block_45_43(.G_i_k(G_45_44),.P_i_k(P_45_44),.G_km1_j(G_43_0),.G_i_j(G_45_0));
GrayBlock gray_block_49_47(.G_i_k(G_49_48),.P_i_k(P_49_48),.G_km1_j(G_47_0),.G_i_j(G_49_0));
GrayBlock gray_block_53_51(.G_i_k(G_53_52),.P_i_k(P_53_52),.G_km1_j(G_51_0),.G_i_j(G_53_0));
GrayBlock gray_block_57_55(.G_i_k(G_57_56),.P_i_k(P_57_56),.G_km1_j(G_55_0),.G_i_j(G_57_0));
GrayBlock gray_block_61_59(.G_i_k(G_61_60),.P_i_k(P_61_60),.G_km1_j(G_59_0),.G_i_j(G_61_0));
GrayBlock gray_block_2_1(.G_i_k(G_2_2),.P_i_k(P_2_2),.G_km1_j(G_1_0),.G_i_j(G_2_0));
GrayBlock gray_block_4_3(.G_i_k(G_4_4),.P_i_k(P_4_4),.G_km1_j(G_3_0),.G_i_j(G_4_0));
GrayBlock gray_block_6_5(.G_i_k(G_6_6),.P_i_k(P_6_6),.G_km1_j(G_5_0),.G_i_j(G_6_0));
GrayBlock gray_block_8_7(.G_i_k(G_8_8),.P_i_k(P_8_8),.G_km1_j(G_7_0),.G_i_j(G_8_0));
GrayBlock gray_block_10_9(.G_i_k(G_10_10),.P_i_k(P_10_10),.G_km1_j(G_9_0),.G_i_j(G_10_0));
GrayBlock gray_block_12_11(.G_i_k(G_12_12),.P_i_k(P_12_12),.G_km1_j(G_11_0),.G_i_j(G_12_0));
GrayBlock gray_block_14_13(.G_i_k(G_14_14),.P_i_k(P_14_14),.G_km1_j(G_13_0),.G_i_j(G_14_0));
GrayBlock gray_block_16_15(.G_i_k(G_16_16),.P_i_k(P_16_16),.G_km1_j(G_15_0),.G_i_j(G_16_0));
GrayBlock gray_block_18_17(.G_i_k(G_18_18),.P_i_k(P_18_18),.G_km1_j(G_17_0),.G_i_j(G_18_0));
GrayBlock gray_block_20_19(.G_i_k(G_20_20),.P_i_k(P_20_20),.G_km1_j(G_19_0),.G_i_j(G_20_0));
GrayBlock gray_block_22_21(.G_i_k(G_22_22),.P_i_k(P_22_22),.G_km1_j(G_21_0),.G_i_j(G_22_0));
GrayBlock gray_block_24_23(.G_i_k(G_24_24),.P_i_k(P_24_24),.G_km1_j(G_23_0),.G_i_j(G_24_0));
GrayBlock gray_block_26_25(.G_i_k(G_26_26),.P_i_k(P_26_26),.G_km1_j(G_25_0),.G_i_j(G_26_0));
GrayBlock gray_block_28_27(.G_i_k(G_28_28),.P_i_k(P_28_28),.G_km1_j(G_27_0),.G_i_j(G_28_0));
GrayBlock gray_block_30_29(.G_i_k(G_30_30),.P_i_k(P_30_30),.G_km1_j(G_29_0),.G_i_j(G_30_0));
GrayBlock gray_block_32_31(.G_i_k(G_32_32),.P_i_k(P_32_32),.G_km1_j(G_31_0),.G_i_j(G_32_0));
GrayBlock gray_block_34_33(.G_i_k(G_34_34),.P_i_k(P_34_34),.G_km1_j(G_33_0),.G_i_j(G_34_0));
GrayBlock gray_block_36_35(.G_i_k(G_36_36),.P_i_k(P_36_36),.G_km1_j(G_35_0),.G_i_j(G_36_0));
GrayBlock gray_block_38_37(.G_i_k(G_38_38),.P_i_k(P_38_38),.G_km1_j(G_37_0),.G_i_j(G_38_0));
GrayBlock gray_block_40_39(.G_i_k(G_40_40),.P_i_k(P_40_40),.G_km1_j(G_39_0),.G_i_j(G_40_0));
GrayBlock gray_block_42_41(.G_i_k(G_42_42),.P_i_k(P_42_42),.G_km1_j(G_41_0),.G_i_j(G_42_0));
GrayBlock gray_block_44_43(.G_i_k(G_44_44),.P_i_k(P_44_44),.G_km1_j(G_43_0),.G_i_j(G_44_0));
GrayBlock gray_block_46_45(.G_i_k(G_46_46),.P_i_k(P_46_46),.G_km1_j(G_45_0),.G_i_j(G_46_0));
GrayBlock gray_block_48_47(.G_i_k(G_48_48),.P_i_k(P_48_48),.G_km1_j(G_47_0),.G_i_j(G_48_0));
GrayBlock gray_block_50_49(.G_i_k(G_50_50),.P_i_k(P_50_50),.G_km1_j(G_49_0),.G_i_j(G_50_0));
GrayBlock gray_block_52_51(.G_i_k(G_52_52),.P_i_k(P_52_52),.G_km1_j(G_51_0),.G_i_j(G_52_0));
GrayBlock gray_block_54_53(.G_i_k(G_54_54),.P_i_k(P_54_54),.G_km1_j(G_53_0),.G_i_j(G_54_0));
GrayBlock gray_block_56_55(.G_i_k(G_56_56),.P_i_k(P_56_56),.G_km1_j(G_55_0),.G_i_j(G_56_0));
GrayBlock gray_block_58_57(.G_i_k(G_58_58),.P_i_k(P_58_58),.G_km1_j(G_57_0),.G_i_j(G_58_0));
GrayBlock gray_block_60_59(.G_i_k(G_60_60),.P_i_k(P_60_60),.G_km1_j(G_59_0),.G_i_j(G_60_0));
GrayBlock gray_block_62_61(.G_i_k(G_62_62),.P_i_k(P_62_62),.G_km1_j(G_61_0),.G_i_j(G_62_0));
GrayBlock gray_block_64_63(.G_i_k(G_64_64),.P_i_k(P_64_64),.G_km1_j(G_63_0),.G_i_j(G_64_0));
assign _P_0_0 = P_0_0 ;
assign _G_0_0 = G_0_0 ;
endmodule

module GrayBlock ( G_i_k,P_i_k,G_km1_j,G_i_j );
input G_i_k;
input P_i_k;
input G_km1_j;
output G_i_j;
assign G_i_j = G_i_k | ( P_i_k & G_km1_j ) ;
endmodule

module BlackBlock ( G_i_k,P_i_k,G_km1_j,P_km1_j,G_i_j,P_i_j );
input G_i_k;
input P_i_k;
input G_km1_j;
input P_km1_j;
output G_i_j;
output P_i_j;
assign G_i_j = G_i_k | ( P_i_k & G_km1_j ) ;
assign P_i_j = P_i_k & P_km1_j ;
endmodule
