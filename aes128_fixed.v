`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01.12.2025 12:08:24
// Design Name: 
// Module Name: aes128_fixed
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

// aes128_fixed.v
// Iterative AES-128 encryption (Verilog-2001)
// Fixed: key scheduling timing (use combinational next_key_wire for AddRoundKey)
// Ready to run with the testbench (tb_aes128.v)

`timescale 1ns/1ps

module aes128(
    input  clk,
    input  rst,        // synchronous active-high reset
    input  start,      // pulse to start encryption (1 cycle)
    input  [127:0] din,
    input  [127:0] key,
    output reg [127:0] dout,
    output reg done
);

// internal
reg [127:0] state;
reg [127:0] round_key; // current round key (for visibility)
reg [127:0] key_reg;   // key register used by key schedule
reg [3:0]   round;     // 0..11 used internally (0 initial, 1..10 rounds, 11 done)
reg         busy;

// temp regs declared at module scope (no procedural declarations inside always)
reg [127:0] temp_t;
reg [127:0] temp_t2;

//---------------------------------------------------------------------
// S-box: function returning 8-bit substitution
//---------------------------------------------------------------------
function [7:0] sbox;
    input [7:0] in;
    reg [7:0] out;
    begin
        case (in)
            8'h00: out=8'h63; 8'h01: out=8'h7c; 8'h02: out=8'h77; 8'h03: out=8'h7b;
            8'h04: out=8'hf2; 8'h05: out=8'h6b; 8'h06: out=8'h6f; 8'h07: out=8'hc5;
            8'h08: out=8'h30; 8'h09: out=8'h01; 8'h0a: out=8'h67; 8'h0b: out=8'h2b;
            8'h0c: out=8'hfe; 8'h0d: out=8'hd7; 8'h0e: out=8'hab; 8'h0f: out=8'h76;
            8'h10: out=8'hca; 8'h11: out=8'h82; 8'h12: out=8'hc9; 8'h13: out=8'h7d;
            8'h14: out=8'hfa; 8'h15: out=8'h59; 8'h16: out=8'h47; 8'h17: out=8'hf0;
            8'h18: out=8'had; 8'h19: out=8'hd4; 8'h1a: out=8'ha2; 8'h1b: out=8'haf;
            8'h1c: out=8'h9c; 8'h1d: out=8'ha4; 8'h1e: out=8'h72; 8'h1f: out=8'hc0;
            8'h20: out=8'hb7; 8'h21: out=8'hfd; 8'h22: out=8'h93; 8'h23: out=8'h26;
            8'h24: out=8'h36; 8'h25: out=8'h3f; 8'h26: out=8'hf7; 8'h27: out=8'hcc;
            8'h28: out=8'h34; 8'h29: out=8'ha5; 8'h2a: out=8'he5; 8'h2b: out=8'hf1;
            8'h2c: out=8'h71; 8'h2d: out=8'hd8; 8'h2e: out=8'h31; 8'h2f: out=8'h15;
            8'h30: out=8'h04; 8'h31: out=8'hc7; 8'h32: out=8'h23; 8'h33: out=8'hc3;
            8'h34: out=8'h18; 8'h35: out=8'h96; 8'h36: out=8'h05; 8'h37: out=8'h9a;
            8'h38: out=8'h07; 8'h39: out=8'h12; 8'h3a: out=8'h80; 8'h3b: out=8'he2;
            8'h3c: out=8'heb; 8'h3d: out=8'h27; 8'h3e: out=8'hb2; 8'h3f: out=8'h75;
            8'h40: out=8'h09; 8'h41: out=8'h83; 8'h42: out=8'h2c; 8'h43: out=8'h1a;
            8'h44: out=8'h1b; 8'h45: out=8'h6e; 8'h46: out=8'h5a; 8'h47: out=8'ha0;
            8'h48: out=8'h52; 8'h49: out=8'h3b; 8'h4a: out=8'hd6; 8'h4b: out=8'hb3;
            8'h4c: out=8'h29; 8'h4d: out=8'he3; 8'h4e: out=8'h2f; 8'h4f: out=8'h84;
            8'h50: out=8'h53; 8'h51: out=8'hd1; 8'h52: out=8'h00; 8'h53: out=8'hed;
            8'h54: out=8'h20; 8'h55: out=8'hfc; 8'h56: out=8'hb1; 8'h57: out=8'h5b;
            8'h58: out=8'h6a; 8'h59: out=8'hcb; 8'h5a: out=8'hbe; 8'h5b: out=8'h39;
            8'h5c: out=8'h4a; 8'h5d: out=8'h4c; 8'h5e: out=8'h58; 8'h5f: out=8'hcf;
            8'h60: out=8'hd0; 8'h61: out=8'hef; 8'h62: out=8'haa; 8'h63: out=8'hfb;
            8'h64: out=8'h43; 8'h65: out=8'h4d; 8'h66: out=8'h33; 8'h67: out=8'h85;
            8'h68: out=8'h45; 8'h69: out=8'hf9; 8'h6a: out=8'h02; 8'h6b: out=8'h7f;
            8'h6c: out=8'h50; 8'h6d: out=8'h3c; 8'h6e: out=8'h9f; 8'h6f: out=8'ha8;
            8'h70: out=8'h51; 8'h71: out=8'ha3; 8'h72: out=8'h40; 8'h73: out=8'h8f;
            8'h74: out=8'h92; 8'h75: out=8'h9d; 8'h76: out=8'h38; 8'h77: out=8'hf5;
            8'h78: out=8'hbc; 8'h79: out=8'hb6; 8'h7a: out=8'hda; 8'h7b: out=8'h21;
            8'h7c: out=8'h10; 8'h7d: out=8'hff; 8'h7e: out=8'hf3; 8'h7f: out=8'hd2;
            8'h80: out=8'hcd; 8'h81: out=8'h0c; 8'h82: out=8'h13; 8'h83: out=8'hec;
            8'h84: out=8'h5f; 8'h85: out=8'h97; 8'h86: out=8'h44; 8'h87: out=8'h17;
            8'h88: out=8'hc4; 8'h89: out=8'ha7; 8'h8a: out=8'h7e; 8'h8b: out=8'h3d;
            8'h8c: out=8'h64; 8'h8d: out=8'h5d; 8'h8e: out=8'h19; 8'h8f: out=8'h73;
            8'h90: out=8'h60; 8'h91: out=8'h81; 8'h92: out=8'h4f; 8'h93: out=8'hdc;
            8'h94: out=8'h22; 8'h95: out=8'h2a; 8'h96: out=8'h90; 8'h97: out=8'h88;
            8'h98: out=8'h46; 8'h99: out=8'hee; 8'h9a: out=8'hb8; 8'h9b: out=8'h14;
            8'h9c: out=8'hde; 8'h9d: out=8'h5e; 8'h9e: out=8'h0b; 8'h9f: out=8'hdb;
            8'ha0: out=8'he0; 8'ha1: out=8'h32; 8'ha2: out=8'h3a; 8'ha3: out=8'h0a;
            8'ha4: out=8'h49; 8'ha5: out=8'h06; 8'ha6: out=8'h24; 8'ha7: out=8'h5c;
            8'ha8: out=8'hc2; 8'ha9: out=8'hd3; 8'haa: out=8'hac; 8'hab: out=8'h62;
            8'hac: out=8'h91; 8'had: out=8'h95; 8'hae: out=8'he4; 8'haf: out=8'h79;
            8'hb0: out=8'he7; 8'hb1: out=8'hc8; 8'hb2: out=8'h37; 8'hb3: out=8'h6d;
            8'hb4: out=8'h8d; 8'hb5: out=8'hd5; 8'hb6: out=8'h4e; 8'hb7: out=8'ha9;
            8'hb8: out=8'h6c; 8'hb9: out=8'h56; 8'hba: out=8'hf4; 8'hbb: out=8'hea;
            8'hbc: out=8'h65; 8'hbd: out=8'h7a; 8'hbe: out=8'hae; 8'hbf: out=8'h08;
            8'hc0: out=8'hba; 8'hc1: out=8'h78; 8'hc2: out=8'h25; 8'hc3: out=8'h2e;
            8'hc4: out=8'h1c; 8'hc5: out=8'ha6; 8'hc6: out=8'hb4; 8'hc7: out=8'hc6;
            8'hc8: out=8'he8; 8'hc9: out=8'hdd; 8'hca: out=8'h74; 8'hcb: out=8'h1f;
            8'hcc: out=8'h4b; 8'hcd: out=8'hbd; 8'hce: out=8'h8b; 8'hcf: out=8'h8a;
            8'hd0: out=8'h70; 8'hd1: out=8'h3e; 8'hd2: out=8'hb5; 8'hd3: out=8'h66;
            8'hd4: out=8'h48; 8'hd5: out=8'h03; 8'hd6: out=8'hf6; 8'hd7: out=8'h0e;
            8'hd8: out=8'h61; 8'hd9: out=8'h35; 8'hda: out=8'h57; 8'hdb: out=8'hb9;
            8'hdc: out=8'h86; 8'hdd: out=8'hc1; 8'hde: out=8'h1d; 8'hdf: out=8'h9e;
            8'he0: out=8'he1; 8'he1: out=8'hf8; 8'he2: out=8'h98; 8'he3: out=8'h11;
            8'he4: out=8'h69; 8'he5: out=8'hd9; 8'he6: out=8'h8e; 8'he7: out=8'h94;
            8'he8: out=8'h9b; 8'he9: out=8'h1e; 8'hea: out=8'h87; 8'heb: out=8'he9;
            8'hec: out=8'hce; 8'hed: out=8'h55; 8'hee: out=8'h28; 8'hef: out=8'hdf;
            8'hf0: out=8'h8c; 8'hf1: out=8'ha1; 8'hf2: out=8'h89; 8'hf3: out=8'h0d;
            8'hf4: out=8'hbf; 8'hf5: out=8'he6; 8'hf6: out=8'h42; 8'hf7: out=8'h68;
            8'hf8: out=8'h41; 8'hf9: out=8'h99; 8'hfa: out=8'h2d; 8'hfb: out=8'h0f;
            8'hfc: out=8'hb0; 8'hfd: out=8'h54; 8'hfe: out=8'hbb; 8'hff: out=8'h16;
            default: out = 8'h00;
        endcase
        sbox = out;
    end
endfunction

//---------------------------------------------------------------------
// small helper functions for GF multiplication used in MixColumns
//---------------------------------------------------------------------
function [7:0] xtime;
    input [7:0] x;
    begin
        xtime = ({x[6:0],1'b0}) ^ (8'h1B & {8{x[7]}});
    end
endfunction

function [7:0] mul3;
    input [7:0] x;
    begin
        mul3 = xtime(x) ^ x;
    end
endfunction

//---------------------------------------------------------------------
// byte extraction and insertion helpers (pure Verilog friendly)
// byte 0 is MSB (bits 127:120), byte 15 is LSB (bits 7:0)
//---------------------------------------------------------------------
function [7:0] state_byte;
    input [127:0] st;
    input integer idx;
    integer shift;
    begin
        shift = (15 - idx) * 8;
        state_byte = (st >> shift) & 8'hFF;
    end
endfunction

function [127:0] set_state_byte;
    input [127:0] st;
    input integer idx;
    input [7:0] val;
    reg [127:0] tmp;
    integer shift;
    begin
        shift = (15 - idx) * 8;
        tmp = st & ~(128'hFF << shift);
        tmp = tmp | ( {120'd0, val} << shift );
        set_state_byte = tmp;
    end
endfunction

//---------------------------------------------------------------------
// SubBytes, ShiftRows, MixColumns, AddRoundKey (pure functions)
//---------------------------------------------------------------------
function [127:0] sub_bytes;
    input [127:0] st;
    integer i;
    reg [127:0] out;
    reg [7:0] b;
    begin
        out = 128'd0;
        for (i=0; i<16; i=i+1) begin
            b = state_byte(st, i);
            out = set_state_byte(out, i, sbox(b));
        end
        sub_bytes = out;
    end
endfunction

function [127:0] shift_rows;
    input [127:0] st;
    reg [7:0] b[0:15];
    reg [7:0] r[0:15];
    reg [127:0] out;
    integer i;
    begin
        for (i=0;i<16;i=i+1) b[i] = state_byte(st,i);
        // row 0
        r[0]=b[0]; r[4]=b[4]; r[8]=b[8]; r[12]=b[12];
        // row1 left rotate 1
        r[1]=b[5]; r[5]=b[9]; r[9]=b[13]; r[13]=b[1];
        // row2 left rotate 2
        r[2]=b[10]; r[6]=b[14]; r[10]=b[2]; r[14]=b[6];
        // row3 left rotate 3
        r[3]=b[15]; r[7]=b[3]; r[11]=b[7]; r[15]=b[11];
        out = 128'd0;
        for (i=0;i<16;i=i+1) out = set_state_byte(out, i, r[i]);
        shift_rows = out;
    end
endfunction

function [127:0] mix_columns;
    input [127:0] st;
    reg [127:0] out;
    reg [7:0] a0,a1,a2,a3;
    integer c;
    begin
        out = 128'd0;
        for (c=0; c<4; c=c+1) begin
            a0 = state_byte(st, c*4+0);
            a1 = state_byte(st, c*4+1);
            a2 = state_byte(st, c*4+2);
            a3 = state_byte(st, c*4+3);
            out = set_state_byte(out, c*4+0, xtime(a0) ^ mul3(a1) ^ a2       ^ a3);
            out = set_state_byte(out, c*4+1, a0       ^ xtime(a1) ^ mul3(a2) ^ a3);
            out = set_state_byte(out, c*4+2, a0       ^ a1       ^ xtime(a2) ^ mul3(a3));
            out = set_state_byte(out, c*4+3, mul3(a0) ^ a1       ^ a2       ^ xtime(a3));
        end
        mix_columns = out;
    end
endfunction

function [127:0] add_round_key;
    input [127:0] st;
    input [127:0] rk;
    begin
        add_round_key = st ^ rk;
    end
endfunction

//---------------------------------------------------------------------
// Key schedule helpers: rotword, subword, rcon, next_round_key
//---------------------------------------------------------------------
function [31:0] rotword;
    input [31:0] w;
    begin
        rotword = {w[23:0], w[31:24]};
    end
endfunction

function [31:0] subword;
    input [31:0] w;
    reg [7:0] b0,b1,b2,b3;
    begin
        b3 = w[31:24]; b2 = w[23:16]; b1 = w[15:8]; b0 = w[7:0];
        subword = { sbox(b3), sbox(b2), sbox(b1), sbox(b0) };
    end
endfunction

function [31:0] rcon;
    input [3:0] i;
    reg [7:0] rc;
    begin
        case (i)
            4'd1: rc = 8'h01; 4'd2: rc = 8'h02; 4'd3: rc = 8'h04; 4'd4: rc = 8'h08;
            4'd5: rc = 8'h10; 4'd6: rc = 8'h20; 4'd7: rc = 8'h40; 4'd8: rc = 8'h80;
            4'd9: rc = 8'h1B; 4'd10: rc = 8'h36;
            default: rc = 8'h00;
        endcase
        rcon = {rc,8'h00,8'h00,8'h00};
    end
endfunction

function [127:0] next_round_key;
    input [127:0] k_in;
    input [3:0] r_idx;
    reg [31:0] w0,w1,w2,w3;
    reg [31:0] t0,t1,t2,t3;
    begin
        w0 = k_in[127:96];
        w1 = k_in[95:64];
        w2 = k_in[63:32];
        w3 = k_in[31:0];
        t0 = w0 ^ ( subword(rotword(w3)) ^ rcon(r_idx) );
        t1 = w1 ^ t0;
        t2 = w2 ^ t1;
        t3 = w3 ^ t2;
        next_round_key = {t0,t1,t2,t3};
    end
endfunction

//---------------------------------------------------------------------
// Combinational helper: compute next_key from current key_reg and round
//---------------------------------------------------------------------
wire [127:0] next_key_wire;
assign next_key_wire = next_round_key(key_reg, round);

//---------------------------------------------------------------------
// Main FSM - iterative AES one round per clock
// NOTE: use next_key_wire directly for AddRoundKey so correct key applies
//---------------------------------------------------------------------
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state     <= 128'd0;
        key_reg   <= 128'd0;
        round_key <= 128'd0;
        round     <= 4'd0;
        busy      <= 1'b0;
        dout      <= 128'd0;
        done      <= 1'b0;
    end else begin
        done <= 1'b0;
        if (!busy) begin
            if (start) begin
                // load inputs
                state     <= din;
                key_reg   <= key;
                round_key <= key;
                round     <= 4'd0;
                busy      <= 1'b1;
            end
        end else begin
            if (round == 4'd0) begin
                // initial AddRoundKey (round 0 uses original key)
                state <= add_round_key(state, round_key);
                round <= 4'd1;
            end
            else if (round >= 4'd1 && round <= 4'd9) begin
                // main rounds: SubBytes -> ShiftRows -> MixColumns -> AddRoundKey
                temp_t = sub_bytes(state);
                temp_t = shift_rows(temp_t);
                temp_t = mix_columns(temp_t);

                // Use next_key_wire directly for the AddRoundKey in the same cycle
                state     <= add_round_key(temp_t, next_key_wire);
                // update key registers for next cycles
                key_reg   <= next_key_wire;
                round_key <= next_key_wire;

                round <= round + 1;
            end
            else if (round == 4'd10) begin
                // final round: SubBytes -> ShiftRows -> AddRoundKey (no MixColumns)
                temp_t2 = sub_bytes(state);
                temp_t2 = shift_rows(temp_t2);

                // Use next_key_wire for final addroundkey
                state     <= add_round_key(temp_t2, next_key_wire);
                key_reg   <= next_key_wire;
                round_key <= next_key_wire;

                round <= 4'd11;
            end
            else begin
                // finished -> output
                dout <= state;
                done <= 1'b1;
                busy <= 1'b0;
            end
        end
    end
end

endmodule
