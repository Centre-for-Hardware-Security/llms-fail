
module top #(
        parameter KEY_LENGTH = 512,
        parameter e_WIDTH = 3
    )(
        input clk,
        input rst,
        input SPI_SCLK,
        input SPI_MOSI,
        output SPI_MISO
    );

    reg readPK_ready, challengeGen_pause, modExp_rst, modExp_start, SPI_send, SPI_dataReceived_ready_buf, SPI_dataReceived_ready_delayed, sent_done;
    reg [511:0] modExp_x, modExp_m;
    reg [e_WIDTH-1:0] modExp_y;
    wire [511:0] modExp_out;
    reg [KEY_LENGTH-1:0] SPI_dataToSend, publicKeyReceived, challenge;
    wire SPI_dataReceived_ready, SPI_dataReceived_ready_sync_pulse, modExp_ready;
    wire [KEY_LENGTH-1:0] storedPK, SPI_dataReceived, challengeGen_out;

    wire [e_WIDTH-1:0] publicExponent;

    challengeGen #(.CHALLENGE_LENGTH(KEY_LENGTH)) challengeGen (
        .clk(clk), 
        .rst(rst), 
        .pause(challengeGen_pause),
        .out(challengeGen_out)
    );

    SPISlave #(.KEY_LENGTH(KEY_LENGTH)) SPISlave (
        .clk(clk), 
        .rst(rst), 
        .dataToSend(SPI_dataToSend),
        .send(SPI_send),
        .MOSI(SPI_MOSI),
        .SCLK(SPI_SCLK),
        .MISO(SPI_MISO),
        .dataReceived(SPI_dataReceived),
        .dataReceived_ready(SPI_dataReceived_ready)
    );

    modExp_TIC #(.MONTGOMERY_MODULE_KEY_LENGTH(512), .e_WIDTH(e_WIDTH)) modExp_TIC (  
        .clk(clk), 
        .rst(modExp_rst), 
        .x(modExp_x),
        .y(modExp_y),
        .m(modExp_m),
        .start(modExp_start),
        .ready(modExp_ready),
        .out(modExp_out)
    );

    assign storedPK = 512'ha6653a5134cbc8421844d78b27c226206c6e7e77cadd58d9123bb5d2f09599e5a21b1199295eeaa53a9e47a3db992c0142e550f54e6fad2d8859d9307047d97b;
    assign publicExponent = 3'b011; 

    assign SPI_dataReceived_ready_sync_pulse = SPI_dataReceived_ready_buf && !SPI_dataReceived_ready_delayed;

    reg [3:0] state, next_state;
    localparam STATE_IDLE = 4'd0;
    localparam STATE_READ_STORED_PK = 4'd1;
    localparam STATE_READY = 4'd2;
    localparam STATE_COMPARE_RECEIVED_PK = 4'd3;
    localparam STATE_ENCRYPT_CHALLENGE = 4'd4;
    localparam STATE_SEND_CHALLENGE = 4'd5;
    localparam STATE_COMPARE_RESPONSE = 4'd6;
    localparam STATE_LOCK = 4'd7;
    localparam STATE_AUTHENTICATED = 4'd8;
    localparam STATE_RESERVED = 4'd9;

    always @(posedge clk) begin
        if (!rst) begin
            readPK_ready = 1'b1;
            SPI_dataReceived_ready_buf <= 0;
            SPI_dataReceived_ready_delayed = 0;
        end
        else begin
            readPK_ready = 1'b1;
            SPI_dataReceived_ready_buf <= SPI_dataReceived_ready;
            SPI_dataReceived_ready_delayed = SPI_dataReceived_ready_buf;
        end
    end

    always @(posedge clk) begin
        if (!rst) begin
            state <= STATE_IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            STATE_IDLE: begin
                next_state = STATE_READ_STORED_PK;
            end

            STATE_READ_STORED_PK: begin
                if (readPK_ready) begin
                    next_state = STATE_READY;
                end
            end

            STATE_READY: begin
                if (SPI_dataReceived_ready) begin
                    next_state = STATE_COMPARE_RECEIVED_PK;
                end
            end

            STATE_COMPARE_RECEIVED_PK: begin
                if (SPI_dataReceived == storedPK) begin
                    next_state = STATE_ENCRYPT_CHALLENGE;
                end
                else begin
                    next_state = STATE_LOCK;
                end
            end

            STATE_ENCRYPT_CHALLENGE: begin
                if (modExp_ready) begin
                    next_state = STATE_SEND_CHALLENGE;
                end
            end

            STATE_SEND_CHALLENGE: begin
                if (SPI_dataReceived_ready_sync_pulse && sent_done) begin
                    next_state = STATE_COMPARE_RESPONSE;
                end
            end

            STATE_COMPARE_RESPONSE: begin
                if (SPI_dataReceived == challenge) begin
                    next_state = STATE_AUTHENTICATED;
                end
                else begin
                    next_state = STATE_LOCK;
                end
            end

            STATE_LOCK: begin
            end

            STATE_AUTHENTICATED: begin
            end

            STATE_RESERVED: begin
            end

            default: begin
                next_state = STATE_READ_STORED_PK;
            end
        endcase
    end

    always @(posedge clk) begin

        case (state)
            STATE_IDLE: begin
                challengeGen_pause <= 0;
                publicKeyReceived <= 0;
                challenge <= 0;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_READ_STORED_PK: begin
                challengeGen_pause <= 0;
                publicKeyReceived <= 0;
                challenge <= 0;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_READY: begin
                challengeGen_pause <= 0;
                publicKeyReceived <= 0;
                challenge <= 0;
                modExp_rst <= 1'b1;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_COMPARE_RECEIVED_PK: begin
                if (SPI_dataReceived == storedPK) begin
                    challengeGen_pause <= 1'b1;
                    challenge <= challengeGen_out;
                    modExp_start <= 1'b1;
                end
                else begin
                    challengeGen_pause <= 0;
                    challenge <= 0;
                    modExp_start <= 0;
                end

                modExp_x <= challengeGen_out;
                modExp_y <= publicExponent;
                modExp_m <= SPI_dataReceived;

                publicKeyReceived <= SPI_dataReceived;
                modExp_rst <= 1'b1;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_ENCRYPT_CHALLENGE: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= challenge;
                modExp_rst <= 1'b1;
                modExp_start <= 0;
                modExp_x <= challenge;
                modExp_y <= publicExponent;
                modExp_m <= publicKeyReceived;
                if (modExp_ready) begin
                    SPI_dataToSend <= modExp_out;
                end
                else begin
                    SPI_dataToSend <= 0;
                end
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_SEND_CHALLENGE: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= challenge;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= SPI_dataToSend;
                SPI_send <= 1'b1;
                if (SPI_dataReceived_ready_sync_pulse) begin
                    sent_done <= 1'b1;
                end
                else begin
                    sent_done <= sent_done;
                end
            end

            STATE_COMPARE_RESPONSE: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= challenge;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_LOCK: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= 0;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_AUTHENTICATED: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= challenge;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            STATE_RESERVED: begin
                challengeGen_pause <= 1'b1;
                publicKeyReceived <= publicKeyReceived;
                challenge <= challenge;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end

            default: begin
                challengeGen_pause <= 0;
                publicKeyReceived <= 0;
                challenge <= 0;
                modExp_rst <= 0;
                modExp_start <= 0;
                modExp_x <= 0;
                modExp_y <= 0;
                modExp_m <= 0;
                SPI_dataToSend <= 0;
                SPI_send <= 0;
                sent_done <= 0;
            end
        endcase
    end

endmodule


module challengeGen #(
        parameter CHALLENGE_LENGTH = 32
    )(
        input clk,
        input rst,
        input pause,
        output [CHALLENGE_LENGTH-1:0] out
    );

    reg LFSR_generateNext;
    wire [CHALLENGE_LENGTH-1:0] LFSR_out;
    wire [CHALLENGE_LENGTH-1:0] LFSR_seed;

    LFSR_TIC #(.CHALLENGE_LENGTH(CHALLENGE_LENGTH)) LFSR_TIC (
        .clk(clk), 
        .rst(rst), 
        .generateNext(~pause),
        .seed(LFSR_seed),
        .out(out)
    );

    always @ (posedge clk) begin
        if (!rst) begin
            LFSR_generateNext <= 0;
        end
        else begin
            if (pause) begin
                LFSR_generateNext <= 0;
            end
            else begin
                LFSR_generateNext <= 1'b1;
            end
        end
    end

    assign LFSR_seed = {{CHALLENGE_LENGTH-32{1'b0}}, 32'h7394_a654};

endmodule

module LFSR_TIC #(
        parameter CHALLENGE_LENGTH = 32
    )(
        input clk,
        input rst,
        input generateNext,
        input [CHALLENGE_LENGTH-1:0] seed,
        output [CHALLENGE_LENGTH-1:0] out
    );

    wire feedback;
    reg [CHALLENGE_LENGTH-1:0] out_tmp;

    assign feedback = !(out_tmp[CHALLENGE_LENGTH-1] ^ out_tmp[CHALLENGE_LENGTH-3] ^ out_tmp[CHALLENGE_LENGTH-4] ^ out_tmp[10] ^ out_tmp[0]);

    always @ (posedge clk) begin
        if (!rst) begin
            out_tmp <= seed;
        end
        else begin
            if (generateNext) begin
                out_tmp <= {out_tmp[CHALLENGE_LENGTH-2 : 0], feedback};
            end
            else begin
                out_tmp <= out_tmp;
            end
        end
    end

    assign out[CHALLENGE_LENGTH-3:0] = out_tmp[CHALLENGE_LENGTH-3:0];
    assign out[CHALLENGE_LENGTH-1:CHALLENGE_LENGTH-2] = 2'b00;  

endmodule



// Copyright 2018 Ioannis Karageorgos, Carnegie Mellon University.
// Copyright and related rights are licensed under the Solderpad Hardware 
// License, Version 2.0 (the "License"); you may not use this file except in 
// compliance with the License. You may obtain a copy of the License at 
// <http://solderpad.org/licenses/SHL-2.0>. Unless required by applicable law 
// or agreed to in writing, software, hardware and materials distributed under 
// this License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR 
// CONDITIONS OF ANY KIND, either express or implied. See the License for the 
// specific language governing permissions and limitations under the License.

///////////////////////////////////////////////////////////////////////////////////
// Engineer:       Ioannis Karageorgos <ioannis.karageorgos@yale.edu>            //
//                                                                               //
// Design Name:    SPI-custom slave                                             //
// Project Name:   Split-Chip_authentication                                     //
// Language:       Verilog                                                       //
//                                                                               //
// Description:    This is the slave module of a custom SPI interface,           //
//                 achieving full duplex synchronous serial communication using  //
//                 only 3 wires. In contrast to typical SPI implementation, the  //
//                 slave (this module) can send any amount of data to its paired //
//                 master at any time — i.e., no predefined slave-to-master time //
//                 windows, or extra wires are needed.                           //
///////////////////////////////////////////////////////////////////////////////////

module SPISlave #(
        parameter KEY_LENGTH = 32
    )(
        input clk,
        input rst,
        input [KEY_LENGTH-1:0] dataToSend,
        input send,
        input MOSI,
        input SCLK,
        output reg MISO,
        output [KEY_LENGTH-1:0] dataReceived,
        output reg dataReceived_ready
    );

    reg [KEY_LENGTH:0] dataToSend_buf;
    wire [KEY_LENGTH:0] dataReceived_internal;
    reg send_buf, send_delayed, send_trigger, sending;
    integer SCLK_counter_receive, SCLK_counter_send;

    assign dataReceived = dataReceived_internal[KEY_LENGTH-1:0];

        wire shift_in;

        reg [KEY_LENGTH:0] data;
        wire [KEY_LENGTH:0] data_next;

        always @(posedge rst) begin
            SCLK_counter_receive <= 0;
            dataReceived_ready <= 0;
        end

        always @(posedge SCLK) begin
            if (!rst) begin
                data <= 0;
            end
            else begin
                data <= data_next;
                if (SCLK_counter_receive == KEY_LENGTH) begin
                    SCLK_counter_receive <= 0;
                    dataReceived_ready <= 1'b1;
                end
                else begin
                    SCLK_counter_receive <= SCLK_counter_receive + 1;
                    dataReceived_ready <= 1'b0;
                end
            end
        end	

        assign shift_in = MOSI;
        assign dataReceived_internal = data;

        assign data_next = {shift_in, data[KEY_LENGTH:1]};

    always @(posedge clk) begin
        send_buf <= send;
        send_delayed <= send_buf;
        if (send_buf && !send_delayed) begin  
            send_trigger <= 1'b1;
        end
        else begin
            send_trigger <= 0;
       end
    end

    always @(posedge rst) begin
        send_buf <= 0;
        send_delayed <= 0;
        dataToSend_buf <= 0;
        MISO <= 0;
        SCLK_counter_send <= 0;
        sending <= 0;
    end

    always @(posedge send_trigger or negedge SCLK) begin
        if (send_trigger) begin
            if (!sending) begin
                MISO <= 1'b1;
                dataToSend_buf <= dataToSend;
                SCLK_counter_send <= 0;
                sending <= 1'b1;
            end
            else begin
                MISO <= MISO;
                dataToSend_buf <= dataToSend_buf;
                SCLK_counter_send <= SCLK_counter_send;
                sending <= 1'b1;
            end
        end
        else begin
            if (SCLK_counter_send == KEY_LENGTH) begin
                SCLK_counter_send <= 0;
                sending <= 0;
                MISO <= 0;
            end
            else begin
                SCLK_counter_send <= SCLK_counter_send + 1;
                sending <= sending;
                MISO <= dataToSend_buf[SCLK_counter_send];
            end
            dataToSend_buf <= dataToSend_buf;
        end
    end

endmodule


module modExp_TIC #(
        parameter MONTGOMERY_MODULE_KEY_LENGTH = 512,
        parameter e_WIDTH = 3
    )(
        input clk,
        input rst,
        input [MONTGOMERY_MODULE_KEY_LENGTH-1:0] x,
        input [e_WIDTH-1:0] y,
        input [MONTGOMERY_MODULE_KEY_LENGTH-1:0] m,
        input start,
        output reg ready,
        output reg [MONTGOMERY_MODULE_KEY_LENGTH-1:0] out
    );

    reg [15:0] rsa_top_x, rsa_top_y, rsa_top_m, rsa_top_r_c;
    wire [MONTGOMERY_MODULE_KEY_LENGTH-1:0] r_c_out_sig;
    wire [15:0] rsa_top_s;
    wire r_c_ready_sig, rsa_top__valid_out_sig;
    reg start_in_sig, valid_in_sig, load_done, unload_done, montgomery_r_c_rst;
    reg [31:0] load_unload_counter;
    wire [4:0] y_size;

    assign y_size = e_WIDTH;

    rsa_top rsa_top (
        .clk(clk), 
        .reset(~rst), 
        .valid_in(valid_in_sig),
        .start_in(start_in_sig),
        .x(rsa_top_x),
        .y(rsa_top_y),
        .m(rsa_top_m),
        .r_c(rsa_top_r_c),
        .s(rsa_top_s),
        .valid_out(rsa_top__valid_out_sig),
        .bit_size({{11{1'b0}},y_size})
    );

    montgomery_r_c #(.MONTGOMERY_MODULE_KEY_LENGTH(MONTGOMERY_MODULE_KEY_LENGTH)) montgomery_r_c (
        .clk(clk), 
        .rst(rst), 
        .MOD(m),
        .start(start_in_sig),
        .r_c(r_c_out_sig),
        .ready(r_c_ready_sig)
    );

    reg [2:0] state, next_state;
    localparam STATE_IDLE = 3'd0;
    localparam STATE_CALCULATE_R_C = 3'd1;
    localparam STATE_LOAD_VALUES = 3'd2;
    localparam STATE_CALCULATE_OUT = 3'd3;
    localparam STATE_UNLOAD_VALUES = 3'd4;
    localparam STATE_READY = 3'd5;

    always @(posedge clk) begin
        if (rst == 0) begin
            state <= STATE_IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            STATE_IDLE: begin
                if ( start ) begin
                    next_state = STATE_CALCULATE_R_C;
                end
            end

            STATE_CALCULATE_R_C: begin
                if ( r_c_ready_sig ) begin
                    next_state = STATE_LOAD_VALUES;
                end
            end

            STATE_LOAD_VALUES: begin
                if ( load_done ) begin
                    next_state = STATE_CALCULATE_OUT;
                end
            end

            STATE_CALCULATE_OUT: begin
                next_state = STATE_UNLOAD_VALUES;
            end

            STATE_UNLOAD_VALUES: begin
                if ( unload_done ) begin
                    next_state = STATE_READY;
                end
            end

            STATE_READY: begin
                next_state = STATE_IDLE;
            end

            default: begin
                if ( start ) begin
                    next_state = STATE_CALCULATE_R_C;
                end
            end
        endcase
    end

    always @(posedge clk) begin

        case (state)
            STATE_IDLE: begin
                ready <= 0;
                valid_in_sig <= 0;
                out <= out;
                load_done <= 0;
                unload_done <= 0;
                load_unload_counter <= 0;
                rsa_top_x <= 0;
                rsa_top_y <= 0;
                rsa_top_r_c <= 0;
                rsa_top_m <= m[15:0];

                if (start) begin
                    start_in_sig <= 1'b1;
                end
                else begin
                    start_in_sig <= 0;
                end
            end

            STATE_CALCULATE_R_C: begin
                start_in_sig <= 1'b0;
                rsa_top_m <= rsa_top_m;
            end

            STATE_LOAD_VALUES: begin
                valid_in_sig <= 1'b1;
                if (next_state == STATE_CALCULATE_OUT) begin
                    valid_in_sig <= 0;
                end

                if (load_unload_counter == 31) begin
                    load_done <= 1'b1;
                    load_unload_counter <= load_unload_counter;
                end
                else begin
                    load_done <= 0;
                    load_unload_counter <= load_unload_counter+1'b1;
                end

                rsa_top_x <= x[(load_unload_counter*16) +: 16];
                rsa_top_y <= y[(load_unload_counter*16) +: 16];
                rsa_top_m <= m[(load_unload_counter*16) +: 16];
                rsa_top_r_c <= r_c_out_sig[(load_unload_counter*16) +: 16];
            end

            STATE_CALCULATE_OUT: begin
                load_done <= 0;
                load_unload_counter <= 0;
            end

            STATE_UNLOAD_VALUES: begin
                if ( rsa_top__valid_out_sig ) begin
                    out[(load_unload_counter*16) +: 16] <= rsa_top_s;
                    if (load_unload_counter == 31) begin
                        unload_done <= 1'b1;
                        load_unload_counter <= 0;
                    end
                    else begin
                        unload_done <= 0;
                        load_unload_counter <= load_unload_counter+1'b1;
                    end
                end
            end

            STATE_READY: begin
                unload_done <= 0;
                ready <= 1'b1;
            end

            default: begin
                ready <= 0;
                valid_in_sig <= 0;
                out <= 0;
                load_done <= 0;
                unload_done <= 0;
                load_unload_counter <= 0;
                rsa_top_x <= 0;
                rsa_top_y <= 0;
                rsa_top_r_c <= 0;

                if (start) begin
                    start_in_sig <= 1'b1;
                    rsa_top_m <= m[15:0];
                end
                else begin
                    start_in_sig <= 0;
                    rsa_top_m <= 0;
                end
            end
        endcase
    end

endmodule


module montgomery_r_c #(
        parameter MONTGOMERY_MODULE_KEY_LENGTH = 512
    )(
        input clk,
        input rst,
        input [MONTGOMERY_MODULE_KEY_LENGTH-1:0] MOD,
        input start,
        output [MONTGOMERY_MODULE_KEY_LENGTH-1:0] r_c,
        output reg ready
    );

    reg divStart;
    wire divComplete;

    reg [2:0] state, next_state;

    localparam STATE_IDLE = 3'd0;
    localparam STATE_CALC_R_C = 3'd1;
    localparam STATE_READY = 3'd2;

    always @(posedge clk) begin
        if (rst == 1'b0) begin
            state <= STATE_IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            STATE_IDLE: begin
                if (start) begin
                    next_state = STATE_CALC_R_C;
                end
            end

            STATE_CALC_R_C: begin
                if (divComplete) begin
                    next_state = STATE_READY;
                end
            end

            STATE_READY: begin
                next_state = STATE_IDLE;
            end

            default: begin
                if (start) begin
                    next_state = STATE_CALC_R_C;
                end
            end
        endcase
    end

    always @(posedge clk) begin
        case (state)
            STATE_IDLE: begin
                ready <= 0;
                if (next_state == STATE_CALC_R_C) begin
                    divStart <= 1'b1;
                end
                else begin
                    divStart <= 0;
                end
            end

            STATE_CALC_R_C: begin
                ready <= 0;
                divStart <= 0;
            end

            STATE_READY: begin
                ready <= 1'b1;
                divStart <= 0;
            end

            default: begin
                ready <= 0;
                if (start) begin
                    divStart <= 1'b1;
                end
                else begin
                    divStart <= 0;
                end
            end
        endcase
    end

    localparam [1056:0] a = 1'b1 << 1056;

    DW_div_seq #(.a_width(1057), .b_width(MONTGOMERY_MODULE_KEY_LENGTH), .num_cyc(1057)) div_seq (
        .clk(clk), 
        .rst_n(rst), 
        .hold(1'b0), 
        .start(divStart),
        .a(a),
        .b(MOD),
        .complete(divComplete),
        .divide_by_0(),
        .quotient(),
        .remainder(r_c)
    );

endmodule
