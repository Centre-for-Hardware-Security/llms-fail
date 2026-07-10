package pkg_keccak;
    parameter int NUM_PLANE             = 5;
    parameter int NUM_SHEET             = 5;
    parameter int unsigned N            = 64;
    parameter int unsigned IN_BUF_SIZE  = 64;
    parameter int unsigned OUT_BUF_SIZE = 64;

    typedef logic   [N-1:0]             k_lane;
    typedef k_lane  [NUM_SHEET-1:0]     k_plane;
    typedef k_plane [NUM_PLANE-1:0]     k_state;

    function int ABS (int numberIn);
        ABS = (numberIn < 0) ? -numberIn : numberIn;
    endfunction
endpackage

import pkg_keccak::k_state;
import pkg_keccak::N;
import pkg_keccak::IN_BUF_SIZE;
import pkg_keccak::OUT_BUF_SIZE;

module keccak (
    input                      clk,
    input                      Reset,
    input                      Start,
    input   [IN_BUF_SIZE-1:0]  Din,
    input                      Din_valid,
    input                      Last_block,

    output                     Buffer_full,
    output                     Ready,
    output  [OUT_BUF_SIZE-1:0] Dout,
    output                     Dout_valid);


k_state         reg_data, Round_in, Round_out;
logic [255:0]   reg_data_vector;
logic [4:0]     counter_nr_rounds;
logic           din_buffer_full;
logic [N-1:0]   Round_constant_signal;
logic [1023:0]  din_buffer_out;
logic           permutation_computed;

genvar x,i,col,row;

keccak_round keccak_round_i(
    .Round_in,
    .Round_constant_signal,
    .Round_out);

keccak_round_constants_gen keccak_round_constants_gen_i(
    .round_number(counter_nr_rounds),
    .round_constant_signal_out(Round_constant_signal));

keccak_buffer keccak_buffer_i(
    .clk(clk),
    .Reset(Reset),
    .Din_buffer_in(Din),
    .Din_buffer_in_valid(Din_valid),
    .Last_block(Last_block),
    .Dout_buffer_in(reg_data_vector),
    .Ready(permutation_computed),

    .Din_buffer_full(din_buffer_full),
    .Din_buffer_out(din_buffer_out),
    .Dout_buffer_out(Dout),
    .Dout_buffer_out_valid(Dout_valid));

assign Ready       = permutation_computed;
assign Buffer_full = din_buffer_full;

generate
    for(x = 0; x <= 3; x++)
        for(i = 0; i <= 63; i++)
            assign reg_data_vector[64*x+i] = reg_data[0][x][i];
endgenerate

always_ff @ (posedge clk or posedge Reset) begin
    if(Reset) begin
        reg_data                            <= '0;
        counter_nr_rounds                   <= '0;
        permutation_computed                <= '1;
    end else begin
        if(Start) begin
            reg_data                        <= '0;
            counter_nr_rounds               <= '0;
            permutation_computed            <= '1;
        end else begin
            if(din_buffer_full && permutation_computed) begin
                counter_nr_rounds           <= 1;
                permutation_computed        <= '0;
                reg_data                    <= Round_out;
            end else begin
                if(counter_nr_rounds < 24 && ~permutation_computed) begin
                    counter_nr_rounds       <= counter_nr_rounds + 1;
                    reg_data                <= Round_out;
                end 
                if(counter_nr_rounds == 23) begin
                    permutation_computed    <= '1;
                    counter_nr_rounds       <= '0;
                end       
             end 
     end
    end 
end 

generate
    for (col = 1; col <= 4; col++)
        for(i = 0; i<= 63; i++)
            assign Round_in[3][col][i] = reg_data[3][col][i];
endgenerate

generate
    for(col = 0; col <= 4; col++)
        for(i = 0; i <= 63; i++)
            assign Round_in[4][col][i] = reg_data[4][col][i];
endgenerate

generate
    for(row = 0; row <= 2; row++)
        for(col = 0; col <= 4; col++)
            for(i = 0; i <= 63; i++)
                assign Round_in[row][col][i] = reg_data[row][col][i] ^ (din_buffer_out[(row*64*5) + (col*64) + i] & (din_buffer_full & permutation_computed));
endgenerate

generate
    for(i = 0; i<= 63; i++)
        assign Round_in[3][0][i] = reg_data[3][0][i] ^ (din_buffer_out[(3*64*5)+(0*64)+i] & (din_buffer_full & permutation_computed));
endgenerate

initial begin
    $display("[%0t] Model running...", $time);
end

endmodule

import pkg_keccak::IN_BUF_SIZE;
import pkg_keccak::OUT_BUF_SIZE;
parameter int unsigned IN_BUF_WORD_SIZE  = (1024/IN_BUF_SIZE)-1;
parameter int unsigned IN_BUF_DATA = 1023-(IN_BUF_SIZE-1);
parameter int unsigned COUNT_OUT_WORD_SIZE = 256/OUT_BUF_SIZE;

module keccak_buffer(
    input                         clk,
    input                         Reset,
    input   [IN_BUF_SIZE-1:0]     Din_buffer_in,
    input                         Din_buffer_in_valid,
    input                         Last_block,
    input   [255:0]               Dout_buffer_in,
    input                         Ready,

    output                        Din_buffer_full,
    output  [1023:0]              Din_buffer_out,
    output  [OUT_BUF_SIZE-1:0]    Dout_buffer_out,
    output  logic                 Dout_buffer_out_valid);


    logic               mode;             
    logic               buffer_full;

    logic   [31:0]       count_in_words;
    logic   [1023:0]    buffer_data;

    logic   [31:0]       count_out_words;  


    assign  Din_buffer_out                      = buffer_data;
    assign  Dout_buffer_out                     = buffer_data[OUT_BUF_SIZE-1:0];
    assign  Din_buffer_full                     = buffer_full;

    always_ff @(posedge clk or posedge Reset)
    begin
        if(Reset) begin
            buffer_data                         <= '0;
            count_in_words                      <= '0;
            count_out_words                     <= 0;
            buffer_full                         <= '0;
            mode                                <= '0;
            Dout_buffer_out_valid               <= '0;
        end else begin

            if(Last_block && Ready) begin
                mode                            <= '1;
            end

            if(~mode)
            begin
                if(buffer_full && Ready) begin
                    buffer_full                 <= '0;
                    count_in_words              <= '0;
                end else begin
                    if(Din_buffer_in_valid & ~buffer_full) begin

                        buffer_data             <= (buffer_data >> IN_BUF_SIZE);

                         buffer_data[1023:IN_BUF_DATA]   <= Din_buffer_in;

                        if(count_in_words == IN_BUF_WORD_SIZE) begin
                            buffer_full         <= '1;
                            count_in_words      <= '0;
                        end else begin
                            count_in_words      <= count_in_words + 1;
                        end 
                    end 
	    end 
            end else begin

                if(count_out_words == 0) begin
                    buffer_data[255:0]          <= Dout_buffer_in;
                    count_out_words             <= count_out_words + 1;
                    Dout_buffer_out_valid       <= '1;
                end else begin
                    if(count_out_words < COUNT_OUT_WORD_SIZE) begin
                        count_out_words         <= count_out_words + 1;
                        Dout_buffer_out_valid   <= '1;

                        buffer_data             <= (buffer_data >> OUT_BUF_SIZE);

                      
                    end else begin
                        Dout_buffer_out_valid   <= '0;
                        count_out_words         <= '0;
                        mode                    <= '0;
                    end 
                end 
            end 
        end 
    end
endmodule


import pkg_keccak::k_plane;
import pkg_keccak::k_state;
import pkg_keccak::N;
import pkg_keccak::ABS;

module keccak_round (
    input   k_state         Round_in,
    input   [N-1:0]         Round_constant_signal,
    output  k_state         Round_out);


k_state theta_in, theta_out, pi_in, pi_out, rho_in, rho_out,
        chi_in, chi_out, iota_in, iota_out;

k_plane sum_sheet;


assign  theta_in    = Round_in;
assign  pi_in       = rho_out;
assign  rho_in      = theta_out;
assign  chi_in      = pi_out;
assign  iota_in     = chi_out;
assign  Round_out   = iota_out;

genvar y,x,i;


generate
    for(y = 0; y <= 4; y++)
        for(x = 0; x <= 2; x++)
            for(i = 0; i <= N-1; i++)
                assign chi_out[y][x][i] = chi_in[y][x][i] ^ ( ~(chi_in[y][x+1][i]) & chi_in[y][x+2][i]);
endgenerate

generate
    for(y = 0; y <= 4; y++)
        for(i = 0; i <= N-1; i++)
            assign chi_out[y][3][i] = chi_in[y][3][i] ^ ( ~(chi_in[y][4][i]) & chi_in[y][0][i]);
endgenerate

generate
    for(y = 0; y <= 4; y++)
        for(i = 0; i <= N-1; i++)
            assign chi_out[y][4][i] = chi_in[y][4][i] ^ ( ~(chi_in[y][0][i]) & chi_in[y][1][i]);
endgenerate


generate
    for(x = 0; x <= 4; x++)
        for(i = 0; i <= N-1; i++)
            assign sum_sheet[x][i] = theta_in[0][x][i] ^ theta_in[1][x][i] ^ theta_in[2][x][i] ^ theta_in[3][x][i] ^ theta_in[4][x][i];
endgenerate

generate
    for(y = 0; y <= 4; y++)
        for(x = 1; x <= 3; x++) begin

            assign theta_out[y][x][0] = theta_in[y][x][0] ^ sum_sheet[x-1][0] ^ sum_sheet[x+1][N-1];

            for(i = 1; i <= N-1; i++)
                assign theta_out[y][x][i] = theta_in[y][x][i] ^ sum_sheet[x-1][i] ^ sum_sheet[x+1][i-1];
        end
endgenerate

generate
    for(y = 0; y <= 4; y++) begin
        assign theta_out[y][0][0] = theta_in[y][0][0] ^ sum_sheet[4][0] ^ sum_sheet[1][N-1];

        for(i = 1; i <= N-1; i++)
            assign theta_out[y][0][i] = theta_in[y][0][i] ^ sum_sheet[4][i] ^ sum_sheet[1][i-1];
    end
endgenerate

generate
    for(y = 0; y <= 4; y++) begin
        assign theta_out[y][4][0] = theta_in[y][4][0] ^ sum_sheet[3][0] ^ sum_sheet[0][N-1];

        for(i = 1; i <= N-1; i++)
            assign theta_out[y][4][i] = theta_in[y][4][i] ^ sum_sheet[3][i] ^ sum_sheet[0][i-1];
    end
endgenerate

generate
    for(y = 0; y <= 4; y++)
        for(x = 0; x <= 4; x++)
            for(i = 0; i <= N-1; i++)
                assign pi_out[(2*x+3*y) % 5][0*x+1*y][i] = pi_in[y][x][i];
endgenerate

always_comb begin
    for(int ri = 0; ri < N; ri++) begin
        rho_out[0][0][ri] = rho_in[0][0][ri];
        rho_out[0][1][ri] = rho_in[0][1][ABS((ri-1)  % N)];
        rho_out[0][2][ri] = rho_in[0][2][ABS((ri-62) % N)];
        rho_out[0][3][ri] = rho_in[0][3][ABS((ri-28) % N)];
        rho_out[0][4][ri] = rho_in[0][4][ABS((ri-27) % N)];

        rho_out[1][0][ri] = rho_in[1][0][ABS((ri-36) % N)];
        rho_out[1][1][ri] = rho_in[1][1][ABS((ri-44) % N)];
        rho_out[1][2][ri] = rho_in[1][2][ABS((ri-6)  % N)];
        rho_out[1][3][ri] = rho_in[1][3][ABS((ri-55) % N)];
        rho_out[1][4][ri] = rho_in[1][4][ABS((ri-20) % N)];

        rho_out[2][0][ri] = rho_in[2][0][ABS((ri-3)  % N)];
        rho_out[2][1][ri] = rho_in[2][1][ABS((ri-10) % N)];
        rho_out[2][2][ri] = rho_in[2][2][ABS((ri-43) % N)];
        rho_out[2][3][ri] = rho_in[2][3][ABS((ri-25) % N)];
        rho_out[2][4][ri] = rho_in[2][4][ABS((ri-39) % N)];

        rho_out[3][0][ri] = rho_in[3][0][ABS((ri-41) % N)];
        rho_out[3][1][ri] = rho_in[3][1][ABS((ri-45) % N)];
        rho_out[3][2][ri] = rho_in[3][2][ABS((ri-15) % N)];
        rho_out[3][3][ri] = rho_in[3][3][ABS((ri-21) % N)];
        rho_out[3][4][ri] = rho_in[3][4][ABS((ri-8)  % N)];

        rho_out[4][0][ri] = rho_in[4][0][ABS((ri-18) % N)];
        rho_out[4][1][ri] = rho_in[4][1][ABS((ri-2)  % N)];
        rho_out[4][2][ri] = rho_in[4][2][ABS((ri-61) % N)];
        rho_out[4][3][ri] = rho_in[4][3][ABS((ri-56) % N)];
        rho_out[4][4][ri] = rho_in[4][4][ABS((ri-14) % N)];
    end
end

generate
    for(y = 1; y <= 4; y++)
        for(x = 0; x <= 4; x++)
            for(i = 0; i <= N-1; i++)
                assign iota_out[y][x][i] = iota_in[y][x][i];
endgenerate

generate
    for(x = 1; x <= 4; x++)
        for(i = 0; i <= N-1; i++)
            assign iota_out[0][x][i] = iota_in[0][x][i];
endgenerate

generate
    for(i = 0; i <= N-1; i++)
        assign iota_out[0][0][i] = iota_in[0][0][i] ^ Round_constant_signal[i];
endgenerate

endmodule


module keccak_round_constants_gen(
        input   [4:0]          round_number,
        output  logic [63:0]  round_constant_signal_out);

    always_comb
    begin
        case(round_number)
            5'b00000 : round_constant_signal_out = 64'h0000_0000_0000_0001;
            5'b00001 : round_constant_signal_out = 64'h0000_0000_0000_8082;
            5'b00010 : round_constant_signal_out = 64'h8000_0000_0000_808A;
            5'b00011 : round_constant_signal_out = 64'h8000_0000_8000_8000;
            5'b00100 : round_constant_signal_out = 64'h0000_0000_0000_808B;
            5'b00101 : round_constant_signal_out = 64'h0000_0000_8000_0001;
            5'b00110 : round_constant_signal_out = 64'h8000_0000_8000_8081;
            5'b00111 : round_constant_signal_out = 64'h8000_0000_0000_8009;
            5'b01000 : round_constant_signal_out = 64'h0000_0000_0000_008A;
            5'b01001 : round_constant_signal_out = 64'h0000_0000_0000_0088;
            5'b01010 : round_constant_signal_out = 64'h0000_0000_8000_8009;
            5'b01011 : round_constant_signal_out = 64'h0000_0000_8000_000A;
            5'b01100 : round_constant_signal_out = 64'h0000_0000_8000_808B;
            5'b01101 : round_constant_signal_out = 64'h8000_0000_0000_008B;
            5'b01110 : round_constant_signal_out = 64'h8000_0000_0000_8089;
            5'b01111 : round_constant_signal_out = 64'h8000_0000_0000_8003;
            5'b10000 : round_constant_signal_out = 64'h8000_0000_0000_8002;
            5'b10001 : round_constant_signal_out = 64'h8000_0000_0000_0080;
            5'b10010 : round_constant_signal_out = 64'h0000_0000_0000_800A;
            5'b10011 : round_constant_signal_out = 64'h8000_0000_8000_000A;
            5'b10100 : round_constant_signal_out = 64'h8000_0000_8000_8081;
            5'b10101 : round_constant_signal_out = 64'h8000_0000_0000_8080;
            5'b10110 : round_constant_signal_out = 64'h0000_0000_8000_0001;
            5'b10111 : round_constant_signal_out = 64'h8000_0000_8000_8008;
            default : round_constant_signal_out = '0;
        endcase
    end
endmodule
