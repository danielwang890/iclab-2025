/**************************************************************************
 * Copyright (c) 2025, OASIS Lab
 * MODULE: CLK_1_MODULE, CLK_2_MODULE, CLK_3_MODULE
 * FILE NAME: DESIGN_module.v
 * VERSRION: 1.0
 * DATE: Oct 29, 2025
 * AUTHOR: Chao-En Kuo, NYCU IAIS
 * DESCRIPTION: ICLAB2025FALL / LAB7 / DESIGN_module
 * MODIFICATION HISTORY:
 * Date                 Description
 * 
 *************************************************************************/
module CLK_1_MODULE (
    clk,
    rst_n,
    in_valid,
    in_data,
    out_idle,
    out_valid,
    out_data,

    flag_handshake_to_clk1,
    flag_clk1_to_handshake
);

//---------------------------------------------------------------------
//   PORT DECLARATION          
//---------------------------------------------------------------------
input             clk;
input             rst_n;
input             in_valid;
input      [31:0] in_data;
input             out_idle;

output reg        out_valid;
output reg [31:0] out_data;

// You can use the the custom flag ports for your design
input  flag_handshake_to_clk1;
output flag_clk1_to_handshake;

//------------------------------------------------------//
//                   REGISTER & WIRE                    //
//------------------------------------------------------//
parameter IDLE = 2'd0, WAIT = 2'd1, SEND = 2'd2;
reg [1:0] state, state_nx;
reg [3:0] out_count, out_count_nx;

reg [31:0] in_data_reg [0:15];
reg [31:0] in_data_reg_nx [0:15];

reg [3:0] count, count_nx;
//------------------------------------------------------//
//                        DESIGN                        //
//------------------------------------------------------//
//---count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) count <= 'd0;
    else       count <= count_nx;
end
always @(*) begin
    if(in_valid) count_nx = count + 1;
    else count_nx = 'd0;
end

//---in_data_reg---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<16; i=i+1) begin
            in_data_reg[i] <= 'd0;
        end
    end
    else begin
        for(integer i=0; i<16; i=i+1) begin
            in_data_reg[i] <= in_data_reg_nx[i];
        end
    end
end
always @(*) begin
    for(integer i=0; i<16; i=i+1) begin
        in_data_reg_nx[i]= in_data_reg[i];
    end

    if(in_valid) begin
        in_data_reg_nx[count] = in_data;
    end
end

//---state---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IDLE;
    else       state <= state_nx;
end
always @(*) begin
    case(state)
        IDLE: state_nx = (in_valid)? WAIT : IDLE;
        WAIT: state_nx = (out_idle)? SEND : WAIT;
        SEND: state_nx = (out_count == 'd15)? IDLE : WAIT;
        default: state_nx = IDLE;
    endcase
end

//---out_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_count <= 'd0;
    else       out_count <= out_count_nx;
end
always @(*) begin
    case(state)
        IDLE:    out_count_nx = 'd0;
        SEND:    out_count_nx = out_count + 1;
        default: out_count_nx = out_count;
    endcase
end

//---out_valid & out_data---//
always @(*) out_valid = (state==SEND)? 1'b1 : 1'b0;
always @(*) out_data  = (state==SEND)? in_data_reg[out_count] : 'd0;
endmodule

module CLK_2_MODULE (
    clk,
    rst_n,
    in_valid,
    in_data,
    fifo_full,
    out_valid,
    out_data,
    busy,
    
    flag_handshake_to_clk2,
    flag_clk2_to_handshake,

    flag_fifo_to_clk2,
    flag_clk2_to_fifo
);

//---------------------------------------------------------------------
//   PORT DECLARATION          
//---------------------------------------------------------------------
input             clk;
input             rst_n;
input             in_valid;
input             fifo_full;
input      [31:0] in_data;

output reg        out_valid;
output reg [15:0] out_data;
output            busy;

// You can use the the custom flag ports for your design
input  flag_handshake_to_clk2;
output flag_clk2_to_handshake;

input  flag_fifo_to_clk2;
output flag_clk2_to_fifo;
//------------------------------------------------------//
//                   REGISTER & WIRE                    //
//------------------------------------------------------//
parameter 
    IDLE    = 4'd0, 
    INPUT   = 4'd1, 
    CALC_0  = 4'd2,
    CALC_1  = 4'd3,
    CALC_2  = 4'd4,
    CALC_3  = 4'd5,
    CALC_4  = 4'd6,
    CALC_5  = 4'd7,
    CALC_6  = 4'd8,
    OUTPUT  = 4'd9,
    WAIT_FIFO = 4'd10;

reg [3:0] state, state_nx;

reg [15:0] in_data_reg [0:127];
reg [15:0] in_data_reg_nx [0:127];
wire [15:0] in_data_debug [0:15][0:7];
reg [3:0] in_count, in_count_nx;
reg [2:0] count_invalid, count_invalid_nx;

wire [13:0] GMb [0:127];
wire [13:0] Q_int; wire [13:0] Q0I_int;

reg [5:0] calc_count, calc_count_nx;
reg [5:0] mult_count, save_count;
reg [15:0] Montmult_a, Montmult_a_nx; reg [6:0] Mm_a_idx;
reg [15:0] Montmult_b, Montmult_b_nx; reg [6:0] Mm_b_idx;

wire [31:0] Montmult_x_nx;
reg  [31:0] Montmult_x;

reg [15:0] u;
wire [31:0] v, y, z;
reg [15:0] result_0, result_1;

reg [6:0] out_count, out_count_nx;
reg [15:0] out_data_nx;

//------------------------------------------------------//
//                        DESIGN                        //
//------------------------------------------------------//
//--state---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IDLE;
    else       state <= state_nx;
end
always @(*) begin
    case(state)
        IDLE: state_nx = (in_valid)? INPUT : IDLE;
        INPUT: state_nx = (in_count=='d15 && in_valid && count_invalid==3'd0)? CALC_0 : INPUT;
        CALC_0: state_nx = (calc_count=='d63)? CALC_1 : CALC_0;
        CALC_1: state_nx = (calc_count=='d63)? CALC_2 : CALC_1;
        CALC_2: state_nx = (calc_count=='d63)? CALC_3 : CALC_2;
        CALC_3: state_nx = (calc_count=='d63)? CALC_4 : CALC_3;
        CALC_4: state_nx = (calc_count=='d63)? CALC_5 : CALC_4;
        CALC_5: state_nx = (calc_count=='d63)? CALC_6 : CALC_5;
        CALC_6: state_nx = (calc_count=='d63)? OUTPUT : CALC_6;
        OUTPUT: begin
            if(fifo_full) state_nx = WAIT_FIFO;
            else if (out_count=='d0) state_nx = IDLE;
            else state_nx = OUTPUT;
        end
        WAIT_FIFO: begin
            if(out_count=='d0 && !fifo_full) state_nx = IDLE;
            else if(fifo_full) state_nx = WAIT_FIFO;
            else state_nx = OUTPUT;
        end
        default: state_nx = IDLE;
    endcase
end

//---count_invalid---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) count_invalid <= 'd0;
    else       count_invalid <= count_invalid_nx;
end
always @(*) begin
    if(in_valid) count_invalid_nx = count_invalid + 1;
    else count_invalid_nx = 0;
end

//---in_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) in_count <= 'd0;
    else       in_count <= in_count_nx;
end
always @(*) begin
    if(in_valid && count_invalid==3'd0) in_count_nx = in_count + 1;
    else if(state==IDLE) in_count_nx = 'd0;
    else in_count_nx = in_count;
end

//---in_data_reg---//
wire [6:0] in_countX8;
assign in_countX8 = in_count << 3;
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<128; i=i+1) begin
            in_data_reg[i] <= 'd0;
        end
    end
    else begin
        for(integer i=0; i<128; i=i+1) begin
            in_data_reg[i] <= in_data_reg_nx[i];
        end
    end
end

always @(*) begin
    for(integer i=0; i<128; i=i+1) begin
        in_data_reg_nx[i]= in_data_reg[i];
    end

    if(in_valid && (state==INPUT || state==IDLE)) begin //out_valid from 
        in_data_reg_nx[in_countX8 + 0] = in_data[3:0];
        in_data_reg_nx[in_countX8 + 1] = in_data[7:4];
        in_data_reg_nx[in_countX8 + 2] = in_data[11:8];
        in_data_reg_nx[in_countX8 + 3] = in_data[15:12];
        in_data_reg_nx[in_countX8 + 4] = in_data[19:16];
        in_data_reg_nx[in_countX8 + 5] = in_data[23:20];
        in_data_reg_nx[in_countX8 + 6] = in_data[27:24];
        in_data_reg_nx[in_countX8 + 7] = in_data[31:28];
    end
    else if((state==CALC_0&&calc_count>=2) || (state==CALC_1&&calc_count<2)) begin
        in_data_reg_nx[save_count     ] = result_0;
        in_data_reg_nx[save_count + 64] = result_1;
    end
    else if((state==CALC_1&&calc_count>=2) || (state==CALC_2&&calc_count<2)) begin
        in_data_reg_nx[save_count[4:0] + (({1'b0, save_count>>5}) <<6)     ] = result_0;
        in_data_reg_nx[save_count[4:0] + (({1'b0, save_count>>5}) <<6) + 32] = result_1;
    end
    else if((state==CALC_2&&calc_count>=2) || (state==CALC_3&&calc_count<2)) begin
        in_data_reg_nx[save_count[3:0] + (({1'b0, save_count>>4}) <<5)     ] = result_0;
        in_data_reg_nx[save_count[3:0] + (({1'b0, save_count>>4}) <<5) + 16] = result_1;
    end
    else if((state==CALC_3&&calc_count>=2) || (state==CALC_4&&calc_count<2)) begin
        in_data_reg_nx[save_count[2:0] + (({1'b0, save_count>>3}) <<4)    ] = result_0;
        in_data_reg_nx[save_count[2:0] + (({1'b0, save_count>>3}) <<4) + 8] = result_1;
    end
    else if((state==CALC_4&&calc_count>=2) || (state==CALC_5&&calc_count<2)) begin
        in_data_reg_nx[save_count[1:0] + (({1'b0, save_count>>2}) <<3)    ] = result_0;
        in_data_reg_nx[save_count[1:0] + (({1'b0, save_count>>2}) <<3) + 4] = result_1;
    end
    else if((state==CALC_5&&calc_count>=2) || (state==CALC_6&&calc_count<2)) begin
        in_data_reg_nx[save_count[0] + (({1'b0, save_count>>1}) <<2)    ] = result_0;
        in_data_reg_nx[save_count[0] + (({1'b0, save_count>>1}) <<2) + 2] = result_1;
    end
    else if((state==CALC_6&&calc_count>=2) || (state==OUTPUT&&out_count<3)) begin
        in_data_reg_nx[({1'b0, save_count}<<1)    ] = result_0;
        in_data_reg_nx[({1'b0, save_count}<<1) + 1] = result_1;
    end
end

//-------------------------CALCULATION-------------------------//
//---calc_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) calc_count <= 'd0;
    else       calc_count <= calc_count_nx;
end
always @(*) begin
    case(state)
        CALC_0, CALC_1, CALC_2, CALC_3, CALC_4, CALC_5, CALC_6: begin
            calc_count_nx = calc_count + 1;
        end
        default: calc_count_nx = 'd0;
    endcase
end
//mult_count
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) mult_count <= 'd0;
    else       mult_count <= calc_count;
end
//save_count
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) save_count <= 'd0;
    else       save_count <= mult_count;
end

//---Parameters---//
//GMB [0~127]
assign GMb[0]  = 14'd4091;  assign GMb[1]  = 14'd7888;  assign GMb[2]  = 14'd11060; assign GMb[3]  = 14'd11208;
assign GMb[4]  = 14'd6960;  assign GMb[5]  = 14'd4342;  assign GMb[6]  = 14'd6275;  assign GMb[7]  = 14'd9759;
assign GMb[8]  = 14'd1591;  assign GMb[9]  = 14'd6399;  assign GMb[10] = 14'd9477;  assign GMb[11] = 14'd5266;
assign GMb[12] = 14'd586;   assign GMb[13] = 14'd5825;  assign GMb[14] = 14'd7538;  assign GMb[15] = 14'd9710;
assign GMb[16] = 14'd1134;  assign GMb[17] = 14'd6407;  assign GMb[18] = 14'd1711;  assign GMb[19] = 14'd965;
assign GMb[20] = 14'd7099;  assign GMb[21] = 14'd7674;  assign GMb[22] = 14'd3743;  assign GMb[23] = 14'd6442;
assign GMb[24] = 14'd10414; assign GMb[25] = 14'd8100;  assign GMb[26] = 14'd1885;  assign GMb[27] = 14'd1688;
assign GMb[28] = 14'd1364;  assign GMb[29] = 14'd10329; assign GMb[30] = 14'd10164; assign GMb[31] = 14'd9180;
assign GMb[32] = 14'd12210; assign GMb[33] = 14'd6240;  assign GMb[34] = 14'd997;   assign GMb[35] = 14'd117;
assign GMb[36] = 14'd4783;  assign GMb[37] = 14'd4407;  assign GMb[38] = 14'd1549;  assign GMb[39] = 14'd7072;
assign GMb[40] = 14'd2829;  assign GMb[41] = 14'd6458;  assign GMb[42] = 14'd4431;  assign GMb[43] = 14'd8877;
assign GMb[44] = 14'd7144;  assign GMb[45] = 14'd2564;  assign GMb[46] = 14'd5664;  assign GMb[47] = 14'd4042;
assign GMb[48] = 14'd12189; assign GMb[49] = 14'd432;   assign GMb[50] = 14'd10751; assign GMb[51] = 14'd1237;
assign GMb[52] = 14'd7610;  assign GMb[53] = 14'd1534;  assign GMb[54] = 14'd3983;  assign GMb[55] = 14'd7863;
assign GMb[56] = 14'd2181;  assign GMb[57] = 14'd6308;  assign GMb[58] = 14'd8720;  assign GMb[59] = 14'd6570;
assign GMb[60] = 14'd4843;  assign GMb[61] = 14'd1690;  assign GMb[62] = 14'd14;    assign GMb[63] = 14'd3872;
assign GMb[64] = 14'd5569;  assign GMb[65] = 14'd9368;  assign GMb[66] = 14'd12163; assign GMb[67] = 14'd2019;
assign GMb[68] = 14'd7543;  assign GMb[69] = 14'd2315;  assign GMb[70] = 14'd4673;  assign GMb[71] = 14'd7340;
assign GMb[72] = 14'd1553;  assign GMb[73] = 14'd1156;  assign GMb[74] = 14'd8401;  assign GMb[75] = 14'd11389;
assign GMb[76] = 14'd1020;  assign GMb[77] = 14'd2967;  assign GMb[78] = 14'd10772; assign GMb[79] = 14'd7045;
assign GMb[80] = 14'd3316;  assign GMb[81] = 14'd11236; assign GMb[82] = 14'd5285;  assign GMb[83] = 14'd11578;
assign GMb[84] = 14'd10637; assign GMb[85] = 14'd10086; assign GMb[86] = 14'd9493;  assign GMb[87] = 14'd6180;
assign GMb[88] = 14'd9277;  assign GMb[89] = 14'd6130;  assign GMb[90] = 14'd3323;  assign GMb[91] = 14'd883;
assign GMb[92] = 14'd10469; assign GMb[93] = 14'd489;   assign GMb[94] = 14'd1502;  assign GMb[95] = 14'd2851;
assign GMb[96] = 14'd11061; assign GMb[97] = 14'd9729;  assign GMb[98] = 14'd2742;  assign GMb[99] = 14'd12241;
assign GMb[100] = 14'd4970; assign GMb[101] = 14'd10481; assign GMb[102] = 14'd10078; assign GMb[103] = 14'd1195;
assign GMb[104] = 14'd730;  assign GMb[105] = 14'd1762; assign GMb[106] = 14'd3854; assign GMb[107] = 14'd2030;
assign GMb[108] = 14'd5892; assign GMb[109] = 14'd10922; assign GMb[110] = 14'd9020; assign GMb[111] = 14'd5274;
assign GMb[112] = 14'd9179; assign GMb[113] = 14'd3604; assign GMb[114] = 14'd3782; assign GMb[115] = 14'd10206;
assign GMb[116] = 14'd3180; assign GMb[117] = 14'd3467; assign GMb[118] = 14'd4668; assign GMb[119] = 14'd2446;
assign GMb[120] = 14'd7613; assign GMb[121] = 14'd9386; assign GMb[122] = 14'd834;  assign GMb[123] = 14'd7703;
assign GMb[124] = 14'd6836; assign GMb[125] = 14'd3403; assign GMb[126] = 14'd5351; assign GMb[127] = 14'd12276;
assign Q_int = 14'd12289;
assign Q0I_int = 14'd12287;

//---Montmult_a & Montmult_b---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        Montmult_a <= 'd0;
        Montmult_b <= 'd0;
    end
    else begin
        Montmult_a <= Montmult_a_nx;
        Montmult_b <= Montmult_b_nx;
    end
end
always @(*) begin
    case(state)
        CALC_0, CALC_1, CALC_2, CALC_3, CALC_4, CALC_5, CALC_6: begin
            Montmult_a_nx = in_data_reg[Mm_a_idx];
        end
        default: Montmult_a_nx = 'd0;
    endcase
end
//Mm_a_idx
always @(*) begin
    case(state)
        CALC_0: Mm_a_idx = 64 + calc_count;
        CALC_1: Mm_a_idx = 32 + (({1'b0, calc_count>>5}) <<6) + calc_count[4:0]; //32 + (calc_count/32)*64
        CALC_2: Mm_a_idx = 16 + (({1'b0, calc_count>>4}) <<5) + calc_count[3:0]; //16 + (calc_count/16)*32
        CALC_3: Mm_a_idx = 8  + (({1'b0, calc_count>>3}) <<4) + calc_count[2:0]; //8  + (calc_count/8)*16
        CALC_4: Mm_a_idx = 4  + (({1'b0, calc_count>>2}) <<3) + calc_count[1:0]; //4  + (calc_count/4)*8
        CALC_5: Mm_a_idx = 2  + (({1'b0, calc_count>>1}) <<2) + calc_count[0];   //2  + (calc_count/2)*4
        CALC_6: Mm_a_idx = 1  + ({1'b0, calc_count} <<1);                   //1  + calc_count*2
        default: Mm_a_idx = 7'd0;
    endcase
end
//Montmult_b
always @(*) begin
    case(state)
        CALC_0, CALC_1, CALC_2, CALC_3, CALC_4, CALC_5, CALC_6: begin
            Montmult_b_nx = GMb[Mm_b_idx];
        end
        default: Montmult_b_nx = 'd0;
    endcase
end
//Mm_b_idx
always @(*) begin
    case(state)
        CALC_0: Mm_b_idx = 7'd1;                    //calc_count count to 64
        CALC_1: Mm_b_idx = 7'd2  + (calc_count>>5); //2+calc_count/32
        CALC_2: Mm_b_idx = 7'd4  + (calc_count>>4); //4+calc_count/16
        CALC_3: Mm_b_idx = 7'd8  + (calc_count>>3); //8+calc_count/8
        CALC_4: Mm_b_idx = 7'd16 + (calc_count>>2); //16+calc_count/4
        CALC_5: Mm_b_idx = 7'd32 + (calc_count>>1); //32+calc_count/2
        CALC_6: Mm_b_idx = 7'd64 +      calc_count; //64+calc_count
        default: Mm_b_idx = 7'd0;
    endcase
end

always @(posedge clk, negedge rst_n) begin
    if(!rst_n) Montmult_x <= 'd0;
    else       Montmult_x <= Montmult_x_nx;
end
assign Montmult_x_nx = Montmult_a * Montmult_b;
assign y = (Montmult_x * Q0I_int) % (1<<16);
assign z = (Montmult_x + y*Q_int) >> 16;
assign v = (z >= Q_int) ? (z - Q_int) : z;
always @(*) begin
    if((state==CALC_0 && calc_count>=2) || (state==CALC_1 && calc_count<2)) begin
        u = in_data_reg[save_count];
    end
    else if(state==CALC_1 && calc_count>=2 || (state==CALC_2 && calc_count<2)) begin
        u = in_data_reg[(({1'b0,save_count>>5}) <<6) + save_count[4:0]];
    end
    else if(state==CALC_2 && calc_count>=2 || (state==CALC_3 && calc_count<2)) begin
        u = in_data_reg[(({1'b0,save_count>>4}) <<5) + save_count[3:0]];
    end
    else if(state==CALC_3 && calc_count>=2 || (state==CALC_4 && calc_count<2)) begin
        u = in_data_reg[(({1'b0,save_count>>3}) <<4) + save_count[2:0]];
    end
    else if(state==CALC_4 && calc_count>=2 || (state==CALC_5 && calc_count<2)) begin
        u = in_data_reg[(({1'b0,save_count>>2}) <<3) + save_count[1:0]];
    end
    else if(state==CALC_5 && calc_count>=2 || (state==CALC_6 && calc_count<2)) begin
        u = in_data_reg[(({1'b0,save_count>>1}) <<2) + save_count[0]];
    end
    else if(state==CALC_6 && calc_count>=2 || (state==OUTPUT && out_count<3)) begin
        u = in_data_reg[({1'b0, save_count}<<1)];
    end
    else begin
        u = 'd0;
    end
end

//---result_0 & result_1---//
always @(*) begin
    case(state)
        CALC_0, CALC_1, CALC_2, CALC_3, CALC_4, CALC_5, CALC_6, OUTPUT: begin
            result_0 = (u+v) % Q_int;
            result_1 = (u>=v)? (u-v)%Q_int : (u+Q_int - v)%Q_int;   
        end
        default: begin
            result_0 = 'd0;
            result_1 = 'd0;
        end
    endcase
end

//----------------------------OUTPUT----------------------------//
assign busy = (state==CALC_0 || state==CALC_1 || state==CALC_2 || state==CALC_3 || state==CALC_4 || state==CALC_5 || state==CALC_6 || state==OUTPUT) ? 1 : 0;
//---out_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_count <= 'd0;
    else       out_count <= out_count_nx;
end
always @(*) begin
    if(state==OUTPUT&& out_count=='d0 || state==IDLE) out_count_nx = 'd0;
    else if((state==CALC_6&&calc_count=='d63) || ((state==OUTPUT||state==WAIT_FIFO) && !fifo_full)) out_count_nx = out_count + 1;
    else out_count_nx = out_count;
end

//---out_valid & out_data---//
always @(*) out_valid = ((state==OUTPUT || state==WAIT_FIFO) && !fifo_full) ? 1'b1 : 1'b0;

always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_data <= 'd0;
    else       out_data <= out_data_nx;
end

always @(*) begin
    if(state==CALC_6&&calc_count=='d63) out_data_nx = in_data_reg[out_count];
    else if(state==WAIT_FIFO || state==OUTPUT) out_data_nx = (fifo_full)? out_data : in_data_reg[out_count];
    else out_data_nx = 'd0;
end

//debug
assign in_data_debug[0][0] = in_data_reg[0]; assign in_data_debug[0][1] = in_data_reg[1]; assign in_data_debug[0][2] = in_data_reg[2]; assign in_data_debug[0][3] = in_data_reg[3];
assign in_data_debug[0][4] = in_data_reg[4]; assign in_data_debug[0][5] = in_data_reg[5]; assign in_data_debug[0][6] = in_data_reg[6]; assign in_data_debug[0][7] = in_data_reg[7];
assign in_data_debug[1][0] = in_data_reg[8]; assign in_data_debug[1][1] = in_data_reg[9]; assign in_data_debug[1][2] = in_data_reg[10]; assign in_data_debug[1][3] = in_data_reg[11];
assign in_data_debug[1][4] = in_data_reg[12]; assign in_data_debug[1][5] = in_data_reg[13]; assign in_data_debug[1][6] = in_data_reg[14]; assign in_data_debug[1][7] = in_data_reg[15];
assign in_data_debug[2][0] = in_data_reg[16]; assign in_data_debug[2][1] = in_data_reg[17]; assign in_data_debug[2][2] = in_data_reg[18]; assign in_data_debug[2][3] = in_data_reg[19];
assign in_data_debug[2][4] = in_data_reg[20]; assign in_data_debug[2][5] = in_data_reg[21]; assign in_data_debug[2][6] = in_data_reg[22]; assign in_data_debug[2][7] = in_data_reg[23];
assign in_data_debug[3][0] = in_data_reg[24]; assign in_data_debug[3][1] = in_data_reg[25]; assign in_data_debug[3][2] = in_data_reg[26]; assign in_data_debug[3][3] = in_data_reg[27];
assign in_data_debug[3][4] = in_data_reg[28]; assign in_data_debug[3][5] = in_data_reg[29]; assign in_data_debug[3][6] = in_data_reg[30]; assign in_data_debug[3][7] = in_data_reg[31];
assign in_data_debug[4][0] = in_data_reg[32]; assign in_data_debug[4][1] = in_data_reg[33]; assign in_data_debug[4][2] = in_data_reg[34]; assign in_data_debug[4][3] = in_data_reg[35];
assign in_data_debug[4][4] = in_data_reg[36]; assign in_data_debug[4][5] = in_data_reg[37]; assign in_data_debug[4][6] = in_data_reg[38]; assign in_data_debug[4][7] = in_data_reg[39];
assign in_data_debug[5][0] = in_data_reg[40]; assign in_data_debug[5][1] = in_data_reg[41]; assign in_data_debug[5][2] = in_data_reg[42]; assign in_data_debug[5][3] = in_data_reg[43];
assign in_data_debug[5][4] = in_data_reg[44]; assign in_data_debug[5][5] = in_data_reg[45]; assign in_data_debug[5][6] = in_data_reg[46]; assign in_data_debug[5][7] = in_data_reg[47];
assign in_data_debug[6][0] = in_data_reg[48]; assign in_data_debug[6][1] = in_data_reg[49]; assign in_data_debug[6][2] = in_data_reg[50]; assign in_data_debug[6][3] = in_data_reg[51];
assign in_data_debug[6][4] = in_data_reg[52]; assign in_data_debug[6][5] = in_data_reg[53]; assign in_data_debug[6][6] = in_data_reg[54]; assign in_data_debug[6][7] = in_data_reg[55];
assign in_data_debug[7][0] = in_data_reg[56]; assign in_data_debug[7][1] = in_data_reg[57]; assign in_data_debug[7][2] = in_data_reg[58]; assign in_data_debug[7][3] = in_data_reg[59];
assign in_data_debug[7][4] = in_data_reg[60]; assign in_data_debug[7][5] = in_data_reg[61]; assign in_data_debug[7][6] = in_data_reg[62]; assign in_data_debug[7][7] = in_data_reg[63];
assign in_data_debug[8][0] = in_data_reg[64]; assign in_data_debug[8][1] = in_data_reg[65]; assign in_data_debug[8][2] = in_data_reg[66]; assign in_data_debug[8][3] = in_data_reg[67];
assign in_data_debug[8][4] = in_data_reg[68]; assign in_data_debug[8][5] = in_data_reg[69]; assign in_data_debug[8][6] = in_data_reg[70]; assign in_data_debug[8][7] = in_data_reg[71];
assign in_data_debug[9][0] = in_data_reg[72]; assign in_data_debug[9][1] = in_data_reg[73]; assign in_data_debug[9][2] = in_data_reg[74]; assign in_data_debug[9][3] = in_data_reg[75];
assign in_data_debug[9][4] = in_data_reg[76]; assign in_data_debug[9][5] = in_data_reg[77]; assign in_data_debug[9][6] = in_data_reg[78]; assign in_data_debug[9][7] = in_data_reg[79];
assign in_data_debug[10][0] = in_data_reg[80]; assign in_data_debug[10][1] = in_data_reg[81]; assign in_data_debug[10][2] = in_data_reg[82]; assign in_data_debug[10][3] = in_data_reg[83];
assign in_data_debug[10][4] = in_data_reg[84]; assign in_data_debug[10][5] = in_data_reg[85]; assign in_data_debug[10][6] = in_data_reg[86]; assign in_data_debug[10][7] = in_data_reg[87];
assign in_data_debug[11][0] = in_data_reg[88]; assign in_data_debug[11][1] = in_data_reg[89]; assign in_data_debug[11][2] = in_data_reg[90]; assign in_data_debug[11][3] = in_data_reg[91];
assign in_data_debug[11][4] = in_data_reg[92]; assign in_data_debug[11][5] = in_data_reg[93]; assign in_data_debug[11][6] = in_data_reg[94]; assign in_data_debug[11][7] = in_data_reg[95];
assign in_data_debug[12][0] = in_data_reg[96]; assign in_data_debug[12][1] = in_data_reg[97]; assign in_data_debug[12][2] = in_data_reg[98]; assign in_data_debug[12][3] = in_data_reg[99];
assign in_data_debug[12][4] = in_data_reg[100]; assign in_data_debug[12][5] = in_data_reg[101]; assign in_data_debug[12][6] = in_data_reg[102]; assign in_data_debug[12][7] = in_data_reg[103];
assign in_data_debug[13][0] = in_data_reg[104]; assign in_data_debug[13][1] = in_data_reg[105]; assign in_data_debug[13][2] = in_data_reg[106]; assign in_data_debug[13][3] = in_data_reg[107];
assign in_data_debug[13][4] = in_data_reg[108]; assign in_data_debug[13][5] = in_data_reg[109]; assign in_data_debug[13][6] = in_data_reg[110]; assign in_data_debug[13][7] = in_data_reg[111];
assign in_data_debug[14][0] = in_data_reg[112]; assign in_data_debug[14][1] = in_data_reg[113]; assign in_data_debug[14][2] = in_data_reg[114]; assign in_data_debug[14][3] = in_data_reg[115];
assign in_data_debug[14][4] = in_data_reg[116]; assign in_data_debug[14][5] = in_data_reg[117]; assign in_data_debug[14][6] = in_data_reg[118]; assign in_data_debug[14][7] = in_data_reg[119];
assign in_data_debug[15][0] = in_data_reg[120]; assign in_data_debug[15][1] = in_data_reg[121]; assign in_data_debug[15][2] = in_data_reg[122]; assign in_data_debug[15][3] = in_data_reg[123];
assign in_data_debug[15][4] = in_data_reg[124]; assign in_data_debug[15][5] = in_data_reg[125]; assign in_data_debug[15][6] = in_data_reg[126]; assign in_data_debug[15][7] = in_data_reg[127];

endmodule

module CLK_3_MODULE (
    clk,
    rst_n,
    fifo_empty,
    fifo_rdata,
    fifo_rinc,
    out_valid,
    out_data,

    flag_fifo_to_clk3,
    flag_clk3_to_fifo
);

//---------------------------------------------------------------------
//   PORT DECLARATION          
//---------------------------------------------------------------------
input             clk;
input             rst_n;
input             fifo_empty;
input      [15:0] fifo_rdata;

output reg        fifo_rinc;
output reg        out_valid;
output reg [15:0] out_data;

// You can change the input / output of the custom flag ports
input  flag_fifo_to_clk3;
output flag_clk3_to_fifo;

//------------------------------------------------------//
//                   REGISTER & WIRE                    //
//------------------------------------------------------//
parameter
    IDLE = 2'd0, 
    READ = 2'd1,
    WAIT_N_EMPTY = 2'd2;

reg [1:0] state, state_nx;
reg [6:0] state_count, state_count_nx;
reg [6:0] out_count, out_count_nx;

reg out_valid_nx;
reg fifo_empty_q, fifo_empty_qq;
reg [15:0] out_data_nx;
//------------------------------------------------------//
//                        DESIGN                        //
//------------------------------------------------------//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IDLE;
    else       state <= state_nx;
end
always @(*) begin
    case(state)
        IDLE: state_nx = (!fifo_empty)? READ : IDLE;
        READ: state_nx = (fifo_empty)? WAIT_N_EMPTY : READ;
        WAIT_N_EMPTY: state_nx = (!fifo_empty)? READ : (out_count=='d127)? IDLE : WAIT_N_EMPTY;
        default: state_nx = IDLE;
    endcase
end

//---state_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state_count <= 'd0;
    else       state_count <= state_count_nx;
end
always @(*) begin
    case(state)
        READ: state_count_nx = (fifo_empty)? 'd0 : state_count + 1;
        WAIT_N_EMPTY: state_count_nx = (!fifo_empty || out_count=='d127)? 'd0 : state_count + 1;
        default: state_count_nx = 'd0;
    endcase
end

//---out_count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_count <= 'd0;
    else       out_count <= out_count_nx;
end
always @(*) begin
    if(out_valid) out_count_nx = out_count + 1;
    else if(state==IDLE) out_count_nx = 'd0;
    else out_count_nx = out_count;
end

//---fifo_empty_q & fifo_empty_qq---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) fifo_empty_q <= 1'b1;
    else       fifo_empty_q <= fifo_empty;
end
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) fifo_empty_qq <= 1'b1;
    else       fifo_empty_qq <= fifo_empty_q;
end

//---out_valid & out_data---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_valid <= 1'b0;
    else       out_valid <= out_valid_nx;
end
always @(*) begin
    if(state==IDLE) out_valid_nx = 1'b0;
    else out_valid_nx = !fifo_empty_qq;
end

always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_data <= 'd0;
    else       out_data <= out_data_nx;
end
always @(*) begin
    if(!fifo_empty_qq) out_data_nx = fifo_rdata;
    else out_data_nx = 'd0; 
end

assign fifo_rinc = ~fifo_empty;
endmodule