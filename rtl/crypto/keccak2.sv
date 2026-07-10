
module keccak_top #(      
   parameter b = 200,      	
   parameter W = 8,       	
   parameter d = 1,       	   
     	parameter Sin = d+1,        	
	parameter Sout = Sin**2			
)(
    input  wire clk,
    input  wire Reset,
	 input  wire [Sin*b-1:0] InData, 
	 input  wire [((Sin * Sin)- Sin)/2 * b - 1:0] FreshRand,		
    output wire Ready,
    output wire [Sin*b-1:0] OutData
);


wire[Sout*b-1:0] StateOut;
wire[Sin*b-1:0]  SlicesFromCompression; 
wire[Sin*b-1:0]  StateFromRhoPi;
wire[Sout*b-1:0] SlicesFromChi;

wire [b-1:0] InputShares [Sout-1:0];
wire enable_lambda;
wire[W-1:0] IotaRC;
wire Lastround;


//---------------------------------------------------------------------

genvar i, j, k;
	
	for (i=0; i < Sin; i=i+1) begin: Make_InShares1
		for (k=0; k <b ; k=k+1) begin: Make_InShares2
			for (j=0; j < Sin; j=j+1) begin: Make_InShares3
				if (i == j)
					assign InputShares[i*Sin+j][k] = InData[i*b+k];
				else
					assign InputShares[i*Sin+j][k] = 1'b0;
			end
		end
	end


	genvar m;
	generate 
		for (m=0; m < Sout; m=m+1) 
		begin: all_mux_linear

			Keccak_MUX_theta_state #(.W(W), .b(b)) MUX_theta_state_inst (
			 .Reset(Reset),
			 .Lastround(Lastround), 
          .EnableLambda(enable_lambda),        
			 .Clock(clk),
			 .SlicesFromChi(SlicesFromChi[(m+1)*b-1 : m*b]), 
			 .InputShares(InputShares[m]), 
          .StateOut(StateOut[m*b +: b]));

		end
	endgenerate;

		compression #(
			.SHARES(Sin),
			.W(W)
			) COMPRESSION(
			.sharesPOW2(StateOut),
			.sharesOrig(SlicesFromCompression)
		);
		
	generate
		 for(m = 0; m < Sin; m=m+1) begin : RHOPI

			keccak_rhopi #(.W(W)) RHOPI(
				.In(SlicesFromCompression[m*b +: b]),
				.Out(StateFromRhoPi[m*b +: b]));
		 end
	endgenerate	

		keccak_chi_iota #(
			.SHARES(Sin),
			.W(W)
			) CHI(
			.In(StateFromRhoPi),
			.IotaRCI(IotaRC),
			.FreshRand(FreshRand),
			.Out(SlicesFromChi)
		);

	assign OutData = SlicesFromCompression;		

keccak_control #(
	.W(W)	
) KECCAK_CONTROL (	
	.Clock(clk),
	.Reset(Reset),
	.StateCtrl(enable_lambda),
	.IotaRCO(IotaRC),
	.Ready(Ready),
	.Lastround(Lastround)
);

endmodule  

module keccak_sbox
  #(parameter integer d = 1)

   (input  [d:0] aa,
    input  [d:0] bb,
    input  [d:0] cc,
    input  [d:0] dd,
    input  [d:0] ee,
    input  [5*d*(d+1)/2-1:0] r,
    output [(d+1)**2-1:0] ap,
    output [(d+1)**2-1:0] bp,
    output [(d+1)**2-1:0] cp,
    output [(d+1)**2-1:0] dp,
    output [(d+1)**2-1:0] ep);

    wire [(d+1)**2-1:0] fm [4:0];
    
    genvar i, j, k;
   
    for (i=0; i <= d; i=i+1)
    begin : FreshMaskGenerate1
        for (j=0; j <= d; j=j+1)    
        begin : FreshMaskGenerate2
            for (k=0; k < 5; k=k+1)    
            begin : FreshMaskGenerate3
                if (i == j)    
                    assign fm[k][i*(d+1) + j] = 1'b0;    
                else if (i < j)    
                    assign fm[k][i*(d+1) + j] = r[k*d*(d+1)/2 + i + j*(j-1)/2];    
                else if (i > j)    
                    assign fm[k][i*(d+1) + j] = r[k*d*(d+1)/2 + j + i*(i-1)/2];    
            end            
        end    
     end    
       
    for (i=0; i <= d; i=i+1)
    begin : ComponentFunctionGen1
        for (j=0; j <= d; j=j+1)    
        begin : ComponentFunctionGen1
            AND_XOR #(i == 0, j == 0)               and_xor_inst_a (.x(bb[i]),             .y(cc[j]),             .z(aa[(i+j) % (d+1)]), .r(fm[0][i*(d+1) + j]),               .q(ap[i*(d+1) + j]));
            AND_XOR #(j == 0, j == 0)               and_xor_inst_b (.x(cc[j]),             .y(dd[i]),             .z(bb[i]),             .r(fm[1][i*(d+1) + j]),               .q(bp[i*(d+1) + j]));
            AND_XOR #(i == 0, i == 0)               and_xor_inst_c (.x(dd[i]),             .y(ee[j]),             .z(cc[j]),             .r(fm[2][i*(d+1) + j]),               .q(cp[i*(d+1) + j]));

            AND_XOR #(j == 0, j == 0)               and_xor_inst_d (.x(ee[j]),             .y(aa[(i+j) % (d+1)]), .z(dd[i]),             .r(fm[3][j*(d+1) + ((i+j) % (d+1))]), .q(dp[i*(d+1) + j]));
            AND_XOR #(((i+j) % (d+1)) == 0, i == 0) and_xor_inst_e (.x(aa[(i+j) % (d+1)]), .y(bb[i]),             .z(ee[j]),             .r(fm[4][i*(d+1) + ((i+j) % (d+1))]), .q(ep[i*(d+1) + j]));
        end
    end

endmodule


module keccak_roundconstant #(
    parameter W = 8
   ) 
   
   (input wire[4:0] RoundNrxDI,
    output reg[W-1:0] RCxDO
    );

    wire[0:18*8-1] RC = {
		8'h01, 8'h82, 8'h8A, 8'h00, 8'h8B, 8'h01,
        8'h81, 8'h09, 8'h8A, 8'h88, 8'h09, 8'h0A,
		8'h8B, 8'h8B, 8'h89, 8'h03, 8'h02, 8'h80
    };

    always @(*) begin : SELECT_ROUND_CONSTANT
    
        RCxDO = RC[RoundNrxDI*8 +: 8];
		
    end
endmodule


module keccak_rhopi #(
    parameter W = 8
)(
    input wire[25*W-1:0] In,
    output reg[25*W-1:0] Out
);

function integer Idx(input integer x, input integer y);
    Idx = (5*x+y)*W;
endfunction

localparam [0:25*4-1] ROTATION_OFFSETS = {
    4'd0, 4'd4, 4'd3, 4'd1, 4'd2,
    4'd1, 4'd4, 4'd2, 4'd5, 4'd2,
    4'd6, 4'd6, 4'd3, 4'd7, 4'd5,
    4'd4, 4'd7, 4'd1, 4'd5, 4'd0,
    4'd3, 4'd4, 4'd7, 4'd0, 4'd6
};

reg[25*W-1:0] RHO;
always @(*) begin : RHO_PI_COMB
    reg[25*W-1:0] A;
    reg[25*W-1:0] B;
    integer x, y;

    A = In;
    for(x=0; x < 5; x=x+1) begin
        for(y=0; y < 5; y=y+1) begin
            RHO[Idx(x,y) +: W] = {2{A[Idx(x,y) +: W]}} >> (W - (ROTATION_OFFSETS[(5*x+y)*4 +: 4] % W));
            B[Idx(y,(2*x+3*y)%5) +: W] = RHO[Idx(x,y) +: W];
        end
    end
    Out = B;
end

endmodule


module keccak_control #(
    parameter W = 8
)(
    input wire Clock,
    input wire Reset,
    output wire StateCtrl,
	output wire [W-1:0]IotaRCO,
    output reg Ready,
	output wire Lastround
);


localparam ROUNDS = 18;
localparam   
	START					    = 3'h01,
   CHI_IOTA_NextLAMDA    = 3'h02,
   FINISH                = 3'h04;


reg[2:0]  CtrlStatexDP, CtrlStatexDN;
reg[4:0]  RoundCountxDP;
wire[4:0] RoundCountxDN;
reg       RoundCountLastxDP;

reg enableRoundCountxS;
reg enable_lambda;

assign StateCtrl = enable_lambda;
assign Lastround = RoundCountLastxDP & (~Reset);

always @(*) begin : FSM
    CtrlStatexDN = CtrlStatexDP;

	 Ready = 1'b0;
    enable_lambda = Reset;
    enableRoundCountxS = 1'b0;

    case(CtrlStatexDP)

	START: begin
 		enable_lambda = 1'b1;

		 if(~Reset) 
		 begin
			enableRoundCountxS = 1'b1;
			CtrlStatexDN = CHI_IOTA_NextLAMDA;
		 end
		 else
			CtrlStatexDN = START;
	end
   
   CHI_IOTA_NextLAMDA: begin
		enable_lambda = 1'b1;
		enableRoundCountxS = 1'b1;
		if(RoundCountLastxDP) 
            CtrlStatexDN = FINISH;   
        else
            CtrlStatexDN = CHI_IOTA_NextLAMDA;
	end
		
	FINISH: begin
	    Ready = 1;
	end		
		
		
    endcase
end

always @(posedge Clock) begin
    if(Reset) begin
        CtrlStatexDP <= START;
        RoundCountxDP <= 0;
        RoundCountLastxDP <= 0;		
	end
    else begin
	     CtrlStatexDP <= CtrlStatexDN;
        RoundCountLastxDP <= (RoundCountxDN >= (ROUNDS - 1));
  		  if (enableRoundCountxS)
				RoundCountxDP <= RoundCountxDN;
	end
end


assign RoundCountxDN	= RoundCountxDP + 1;

wire[W-1:0] RCxD;

keccak_roundconstant #(
    .W(W)
    ) RC_GEN (
    .RoundNrxDI(RoundCountxDP),
    .RCxDO(RCxD)
    );

assign IotaRCO = RCxD ;

endmodule

module keccak_chi_iota #(
        parameter SHARES = 2,
        parameter W = 8
    )(
        input wire[SHARES*25*W-1:0] In,
        input wire[W-1:0] IotaRCI,
		input wire [((SHARES * SHARES)- SHARES)/2 * (25 * W) - 1:0] FreshRand,
        output reg[(SHARES**2)*25*W-1:0] Out
    );

localparam FreshSize = (SHARES*SHARES - SHARES)/2;
reg[(SHARES**2)*25*W-1:0] ChiOut;


generate

  genvar y, z;


  function integer RowIdx(input integer share_nr, input integer idx_x, input integer idx_y);
      RowIdx = share_nr*25*W + (5*idx_x + idx_y)*W;
  endfunction

  for(z = 0; z < W; z=z+1) begin : GEN_SLICES
    for (y = 0; y < 5; y=y+1) begin : GEN_ROWS
      reg[SHARES*5-1 : 0] RowsInxD;
      wire[(SHARES**2)*5-1 : 0] RowsOutxD;
      reg[5*(SHARES*SHARES-SHARES)/2-1 : 0] RowsRand;


      always @(*) begin : ROW_SEL_IN
        integer i,x;
        for (x = 0; x < 5 ; x=x+1) begin          
         for (i = 0; i < SHARES; i=i+1) begin
          RowsInxD[(SHARES*x)+i] = In[RowIdx(i,x,y) + z];
		 end
        end
        RowsRand = FreshRand[(5*z + y)*5*FreshSize +: 5*FreshSize];
      end

      always @(*) begin : ROW_SEL_OUT
        integer t,x;
		for (x = 0; x < 5 ; x=x+1) begin  
         for (t = 0; t < SHARES**2; t=t+1) begin
          ChiOut[RowIdx(t,x,y) + z] = RowsOutxD[((SHARES**2)*x)+t];
         end
		end

      end
	  
        keccak_sbox
          #(.d(SHARES-1)
          ) sbox
          ( 

			.aa(RowsInxD[SHARES*0 +:SHARES]),
			.bb(RowsInxD[SHARES*1 +:SHARES]),
			.cc(RowsInxD[SHARES*2 +:SHARES]),
			.dd(RowsInxD[SHARES*3 +:SHARES]),
			.ee(RowsInxD[SHARES*4 +:SHARES]),
			.r(RowsRand),
			.ap(RowsOutxD[(SHARES**2)*0 +:SHARES**2]),
			.bp(RowsOutxD[(SHARES**2)*1 +:SHARES**2]),
			.cp(RowsOutxD[(SHARES**2)*2 +:SHARES**2]),
			.dp(RowsOutxD[(SHARES**2)*3 +:SHARES**2]),
			.ep(RowsOutxD[(SHARES**2)*4 +:SHARES**2]) );
    end
  end

endgenerate

always@(*) begin
Out = ChiOut ^ IotaRCI;
end

endmodule


module compression
  #(parameter SHARES = 2
  , parameter W = 8
  )
  ( input  wire[(SHARES**2)*25*W-1:0] sharesPOW2
  , output  [SHARES*25*W-1:0] sharesOrig
  );


    wire [(SHARES)**2-1:0] bitshare [(25*W)-1:0];
	
	
    genvar i, j, k, m;
	
    for (i=0; i < 25*W; i=i+1) begin: Loop_w
		for (j=0; j <SHARES ; j=j+1) begin: Loop_shares1
			for (k=0; k <SHARES ; k=k+1) begin: Loop_shares2
				if ((i < 15*W) || (i >= 20*W))
					assign bitshare[i][j*SHARES+k] = sharesPOW2[i+(j*SHARES+k)*25*W];
				else
					assign bitshare[i][j*SHARES+k] = sharesPOW2[i+(j+k*SHARES)*25*W];
			end
		end		
	end
	

   generate
	
		for (k=0; k < 25*W; k=k+1) begin: BITS
			for (m=0; m < SHARES; m=m+1) begin: BIT_SHARES
				XOR_n #(.WIDTH(SHARES)) Copression  ( .x(bitshare[k][(SHARES)*(m+1)-1 : m*(SHARES)]), .q(sharesOrig[k+m*25*W]) );
			end
		end
   endgenerate

endmodule

module XOR_n 
	#(parameter WIDTH     = 5) 
	(
    input [WIDTH-1 : 0] x,
    output q
    );

	assign q = ^x;
endmodule


module Keccak_MUX_theta_state #(
    parameter W = 8,
	 parameter b = 200)(

	input Reset,
	input Lastround,
   input EnableLambda,
	input Clock,
	input  [b-1:0] SlicesFromChi,
	input  [b-1:0] InputShares,
   output [b-1:0] StateOut);

	function integer Idx(input integer x, input integer y);
		Idx = (5*x+y)*W;
	endfunction

	localparam [0:25*4-1] ROTATION_OFFSETS = {
		 4'd0, 4'd4, 4'd3, 4'd1, 4'd2,
		 4'd1, 4'd4, 4'd2, 4'd5, 4'd2,
		 4'd6, 4'd6, 4'd3, 4'd7, 4'd5,
		 4'd4, 4'd7, 4'd1, 4'd5, 4'd0,
		 4'd3, 4'd4, 4'd7, 4'd0, 4'd6
	};

	localparam STATE_SIZE = 5*5*W;

	wire [b-1:0] SlicesToTheta;
	reg  [b-1:0] StateToReg;
	wire [b-1:0] StateIn;

	assign SlicesToTheta = Reset ? InputShares : SlicesFromChi;

	reg[5*W-1:0] C, C_rot;
	reg[25*W-1:0] A, D;

		 always @(*) begin : THETA_PARALLEL
			  integer x, y;
			  A = SlicesToTheta;
			  for(x=0; x < 5; x=x+1) begin
					C[x*W +: W] = A[Idx(x,0) +: W] ^ A[Idx(x,1) +: W] ^ A[Idx(x,2) +: W]
										 ^ A[Idx(x,3) +: W] ^ A[Idx(x,4) +: W];
					C_rot[x*W +: W] = {2{C[x*W +: W]}} >> (W-1);
			  end
			  for(x=0; x < 5; x=x+1) begin
					for(y=0; y < 5; y=y+1) begin
						 D[Idx(x,y) +: W] = A[Idx(x,y) +: W]
							  ^ C[(((x-1)+5) % 5)*W +: W] ^ C_rot[((x+1) % 5)*W +: W];
					end
			  end

			  StateToReg = D;
		 end
		
	assign StateIn = Lastround ? SlicesFromChi : StateToReg;
	
	reg[STATE_SIZE-1:0] StatexDP;
	 always @(posedge Clock) begin : STATE
		if (EnableLambda) begin
			StatexDP <= StateIn;
		end
	 end

	assign StateOut = StatexDP;

endmodule

module AND_XOR #(
	parameter integer invert     = 1, 
	parameter integer add_linear = 1
)
    (input  x,
    input  y,
    input  z,
    input  r,
    output q);

    if ((invert == 0) && (add_linear == 1))
        assign q = (x & y) ^ z ^ r;
    else 
    if ((invert == 0) && (add_linear == 0))
        assign q = (x & y) ^ r;
    else
    if ((invert == 1) && (add_linear == 0))
        assign q = ((~x) & y) ^ r;
    else
    if ((invert == 1) && (add_linear == 1))
        assign q = ((~x) & y) ^ z ^ r;
               
endmodule














































