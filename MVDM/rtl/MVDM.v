module MVDM(
    // input signals
    clk,
    rst_n,
    in_valid, 
    in_valid2,
    in_data,
    // output signals
    out_valid,
    out_sad
    );

input clk;
input rst_n;
input in_valid;
input in_valid2;
input [8:0] in_data;

output reg out_valid;
output reg out_sad;

//=======================================================
//                   Reg/Wire
//=======================================================
/*
typedef enum reg [3:0] {
    IDLE_NEWIMG    = 4'd0,
    INPUT_L0       = 4'd1,
    INPUT_L1       = 4'd2,
    IDLE_NEWPT     = 4'd3,
    FIR_FILTER_PT1 = 4'd4,
    SATD_PT1       = 4'd5,
    FIR_FILTER_PT2 = 4'd6,
    SATD_PT2       = 4'd7,
    OUTPUT         = 4'd8
} state_t;

state_t state, state_nx;
*/
parameter IDLE_NEWIMG    = 4'd0,
          INPUT_L0       = 4'd1,
          INPUT_L1       = 4'd2,
          IDLE_NEWPT     = 4'd3,
          FIR_FILTER_PT1 = 4'd4,
          SATD_PT1       = 4'd5,
          FIR_FILTER_PT2 = 4'd6,
          SATD_PT2       = 4'd7,
          OUTPUT         = 4'd8;

reg [3:0] state, state_nx;

reg [13:0] L0_MEM_addr, L1_MEM_addr;
reg [13:0] L0_MEM_addr_nx, L1_MEM_addr_nx;
wire [7:0]  L0_MEM_dout, L1_MEM_dout;
reg [7:0]  L0_MEM_din,  L1_MEM_din;
reg [7:0]  L0_MEM_din_nx, L1_MEM_din_nx;
reg L0_MEM_web, L1_MEM_web;
reg L0_MEM_web_nx, L1_MEM_web_nx;

//---input---//
reg [13:0] input_counter, input_counter_nx, input_counter_q, input_counter_qq;
reg [7:0]  input_reg, input_reg_nx;

// FIR FILTER 
    //count to 225 at most
    reg [7:0] fir_counter, fir_counter_nx, fir_counter_q, fir_counter_qq, fir_counter_qqq;
    //sram_addr -> sram_dout ((q)) -> 6pts_shift_register ((qq)) -> add(finish sum4) ((qqq)) -> shift, add, shift, clip, save to BI_mtx 
    reg [7:0] fir_counter_qqqq, fir_counter_qqqqq, fir_counter_qqqqqq; //for SATD last step

//////////---  L0 ---//////////
    reg [7:0] L0_pt [0:1][0:1]; reg [7:0] L0_pt_nx [0:1][0:1];

    reg signed [8:0] L0_BI_x, L0_BI_y;
    wire [6:0] L0_BI_x_clip, L0_BI_y_clip;
    //--- HOR ---//
        reg  [7:0] L0_hor_6pts    [0:5]; 
        wire [7:0] L0_hor_6pts_nx [0:5];
        wire [8:0] L0_hor_AF, L0_hor_CD, L0_hor_BE;

        reg  signed [10:0] L0_hor_shift4,    L0_hor_shift2,    L0_hor_shift1; //sum2 + sign : 9 + 1 + 1
        wire signed [10:0] L0_hor_shift4_nx, L0_hor_shift2_nx, L0_hor_shift1_nx;

        wire signed [16:0] L0_hor_Val; //shift4 + shift2*4 + shift1: 11+4 + 2 //15
        wire signed [17:0] L0_hor_pre_clip; //L0_Val +16 : 17+1
        wire signed [12:0] L0_hor_clip; //>>>5
        reg  signed [16:0] L0_hor_save;
    //--- VER ---//
        reg signed [16:0] L0_ver_6pts    [0:5]; 
        reg signed [16:0] L0_ver_6pts_nx [0:5];

        wire signed [17:0] L0_ver_AF, L0_ver_CD, L0_ver_BE;

        reg signed  [18:0] L0_ver_shift4, L0_ver_shift2, L0_ver_shift1; //sum2 : 14 + 1
        wire signed [18:0] L0_ver_shift4_nx, L0_ver_shift2_nx, L0_ver_shift1_nx;

        wire signed [24:0] L0_ver_Val; //shift4 + shift2*4 + shift1: 15+4 + 2
        reg  signed [25:0] L0_ver_pre_clip; //L0_Val + 512 : 17+1
        reg         [7:0] L0_ver_save;

    reg signed [16:0] L0_BI_mtx    [0:14][0:9]; 
    reg signed [16:0] L0_BI_mtx_nx [0:14][0:9];

    reg L0_filter_done, L0_filter_done_nx;

//////////---  L1 ---//////////
    reg [7:0] L1_pt [0:1][0:1]; reg [7:0] L1_pt_nx [0:1][0:1];

    reg signed [8:0] L1_BI_x, L1_BI_y;
    wire [6:0] L1_BI_x_clip, L1_BI_y_clip;
    //--- HOR ---//
        reg  [7:0] L1_hor_6pts    [0:5]; 
        wire [7:0] L1_hor_6pts_nx [0:5];
        wire [8:0] L1_hor_AF, L1_hor_CD, L1_hor_BE;

        reg  signed [10:0] L1_hor_shift4,    L1_hor_shift2,    L1_hor_shift1; //sum2 + sign : 9 + 1 + 1
        wire signed [10:0] L1_hor_shift4_nx, L1_hor_shift2_nx, L1_hor_shift1_nx;

        wire signed [16:0] L1_hor_Val; //shift4 + shift2*4 + shift1: 11+4 + 2
        wire signed [17:0] L1_hor_pre_clip; //L1_Val +16 : 17+1
        wire signed [12:0] L1_hor_clip; //>>>5
        reg  signed [16:0] L1_hor_save;
    //--- VER ---//
        reg signed [16:0] L1_ver_6pts    [0:5]; 
        reg signed [16:0] L1_ver_6pts_nx [0:5];

        wire signed [17:0] L1_ver_AF, L1_ver_CD, L1_ver_BE;

        reg signed  [18:0] L1_ver_shift4, L1_ver_shift2, L1_ver_shift1; //sum2 : 14 + 1
        wire signed [18:0] L1_ver_shift4_nx, L1_ver_shift2_nx, L1_ver_shift1_nx;

        wire signed [24:0] L1_ver_Val; //shift4 + shift2*4 + shift1: 15+4 + 2
        reg  signed [25:0] L1_ver_pre_clip; //L1_Val + 512 : 17+1
        reg         [7:0] L1_ver_save;

    reg signed [16:0] L1_BI_mtx    [0:14][0:9]; 
    reg signed [16:0] L1_BI_mtx_nx [0:14][0:9];

    reg L1_filter_done, L1_filter_done_nx;

// SATD
    reg signed [8:0] res_sub [0:3][0:3];
    wire signed [8:0] res_sub_nx [0:3][0:3];

    wire [2:0] L0_res_p0_row, L0_res_p0_col;
    wire [2:0] L1_res_p0_row, L1_res_p0_col;


    reg signed [10:0] had_1st [0:3][0:3];
    wire signed [10:0] had_1st_nx [0:3][0:3];

    reg signed [12:0] had_2nd [0:3][0:3];
    wire signed [12:0] had_2nd_nx [0:3][0:3];

    wire [11:0] abs_Y_mtx [0:3][0:3];

    reg  [13:0] sum4_row [0:3];
    wire [13:0] sum4_row_nx [0:3];

    reg [17:0] SATD_out, SATD_out_nx;

// OUTPUT
    reg [27:0] out_reg [0:1];
    reg [27:0] out_reg_nx [0:1];

    reg out_valid_nx;
    reg out_sad_nx;

reg [5:0] pt_counter, pt_counter_nx;

//=======================================================
//                   Design
//=======================================================
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             STATE                                   //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IDLE_NEWIMG;
    else       state <= state_nx;
end
always @(*) begin
    case(state)
        IDLE_NEWIMG: begin
            if(in_valid) state_nx = INPUT_L0;
            else         state_nx = IDLE_NEWIMG;
        end
        INPUT_L0: begin
            if(input_counter_q==14'd16383) state_nx = INPUT_L1;
            else state_nx = INPUT_L0;
        end
        INPUT_L1: begin
            if(input_counter_q==14'd16383) state_nx = IDLE_NEWPT;
            else state_nx = INPUT_L1;
        end
        IDLE_NEWPT: begin
            if(input_counter==14'd7) state_nx = FIR_FILTER_PT1;
            else state_nx = IDLE_NEWPT;
        end
        FIR_FILTER_PT1: begin
            if(L0_filter_done && L1_filter_done) state_nx = SATD_PT1;
            else state_nx = FIR_FILTER_PT1;
        end
        SATD_PT1: begin
            if(fir_counter_qqqqq==8'd35) state_nx = FIR_FILTER_PT2;
            else state_nx = SATD_PT1;
        end
        FIR_FILTER_PT2: begin
            if(L0_filter_done && L1_filter_done) state_nx = SATD_PT2;
            else state_nx = FIR_FILTER_PT2;
        end
        SATD_PT2: begin
            if(fir_counter_qqqqq==8'd35) state_nx = OUTPUT;
            else state_nx = SATD_PT2;
        end
        OUTPUT: begin
            if(input_counter=='d55 && pt_counter=='d63) state_nx = IDLE_NEWIMG;
            else if(input_counter == 'd55) state_nx = IDLE_NEWPT;
            else state_nx = OUTPUT;
        end
        default: state_nx = IDLE_NEWIMG;
    endcase
end

//---pt_counter---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) pt_counter <= 6'd0;
    else       pt_counter <= pt_counter_nx;
end
always @(*) begin
    pt_counter_nx = pt_counter;
    if(state==OUTPUT && input_counter=='d55) pt_counter_nx = pt_counter + 6'd1;
    else if(state==IDLE_NEWIMG) pt_counter_nx = 6'd0; 
end
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             INPUT                                   //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---input_counter---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) input_counter <= 14'd0;
        else       input_counter <= input_counter_nx;
    end
    always @(*) begin
        case(state)
            INPUT_L0, INPUT_L1: begin
                if(input_counter==14'd16383) input_counter_nx = 14'd0;
                else input_counter_nx = input_counter + 14'd1;
            end
            IDLE_NEWPT: begin
                if(in_valid2) input_counter_nx = input_counter + 14'd1;
                else input_counter_nx = 14'd0;
            end
            SATD_PT2: input_counter_nx = (fir_counter_qqqqq >= 7 && fir_counter_qqqqq < 36)? input_counter + 14'd1 : 'd0;
            OUTPUT: input_counter_nx = input_counter + 14'd1;
            default: input_counter_nx = (in_valid) ? 14'd1 : 14'd0; //include IDLE_NEWIMG
        endcase
    end
//---input_counter_q---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) input_counter_q <= 14'd0;
        else       input_counter_q <= input_counter;
    end
//---input_counter_qq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) input_counter_qq <= 'd0;
        else input_counter_qq <= input_counter_q;
    end
//---input_reg---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) input_reg <= 8'd0;
        else       input_reg <= input_reg_nx;
    end
    always @(*) begin
        if(in_valid) input_reg_nx = in_data[8:1];
        else         input_reg_nx = input_reg;
    end

//---L0_pt---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            L0_pt[0][0] <= 8'd0; L0_pt[0][1] <= 8'd0;
            L0_pt[1][0] <= 8'd0; L0_pt[1][1] <= 8'd0;
        end
        else begin
            L0_pt[0][0] <= L0_pt_nx[0][0]; L0_pt[0][1] <= L0_pt_nx[0][1];
            L0_pt[1][0] <= L0_pt_nx[1][0]; L0_pt[1][1] <= L0_pt_nx[1][1];
        end
    end
    always @(*) begin
        L0_pt_nx[0][0] = L0_pt[0][0]; L0_pt_nx[0][1] = L0_pt[0][1];
        L0_pt_nx[1][0] = L0_pt[1][0]; L0_pt_nx[1][1] = L0_pt[1][1];
        if(state==IDLE_NEWPT) begin
            case(input_counter)
                'd0: L0_pt_nx[0][0] = in_data[7:0];
                'd1: L0_pt_nx[0][1] = in_data[7:0];
                'd4: L0_pt_nx[1][0] = in_data[7:0];
                'd5: L0_pt_nx[1][1] = in_data[7:0];
            endcase
        end
    end
//---L1_pt---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            L1_pt[0][0] <= 8'd0; L1_pt[0][1] <= 8'd0;
            L1_pt[1][0] <= 8'd0; L1_pt[1][1] <= 8'd0;
        end
        else begin
            L1_pt[0][0] <= L1_pt_nx[0][0]; L1_pt[0][1] <= L1_pt_nx[0][1];
            L1_pt[1][0] <= L1_pt_nx[1][0]; L1_pt[1][1] <= L1_pt_nx[1][1];
        end
    end
    always @(*) begin
        L1_pt_nx[0][0] = L1_pt[0][0]; L1_pt_nx[0][1] = L1_pt[0][1];
        L1_pt_nx[1][0] = L1_pt[1][0]; L1_pt_nx[1][1] = L1_pt[1][1];
        if(state==IDLE_NEWPT) begin
            case(input_counter)
                'd2: L1_pt_nx[0][0] = in_data[7:0];
                'd3: L1_pt_nx[0][1] = in_data[7:0];
                'd6: L1_pt_nx[1][0] = in_data[7:0];
                'd7: L1_pt_nx[1][1] = in_data[7:0];
            endcase
        end
    end

/*
//debug
wire debug_L0_mode [0:1][0:1];
wire debug_L1_mode [0:1][0:1];
wire [6:0] debug_L0_pt   [0:1][0:1];
wire [6:0] debug_L1_pt   [0:1][0:1];
assign debug_L0_mode[0][0] = L0_pt[0][0][0]; assign debug_L0_mode[0][1] = L0_pt[0][1][0];
assign debug_L0_mode[1][0] = L0_pt[1][0][0]; assign debug_L0_mode[1][1] = L0_pt[1][1][0];
assign debug_L1_mode[0][0] = L1_pt[0][0][0]; assign debug_L1_mode[0][1] = L1_pt[0][1][0];
assign debug_L1_mode[1][0] = L1_pt[1][0][0]; assign debug_L1_mode[1][1] = L1_pt[1][1][0];
assign debug_L0_pt[0][0] = L0_pt[0][0][7:1]; assign debug_L0_pt[0][1] = L0_pt[0][1][7:1];
assign debug_L0_pt[1][0] = L0_pt[1][0][7:1]; assign debug_L0_pt[1][1] = L0_pt[1][1][7:1];
assign debug_L1_pt[0][0] = L1_pt[0][0][7:1]; assign debug_L1_pt[0][1] = L1_pt[0][1][7:1];
assign debug_L1_pt[1][0] = L1_pt[1][0][7:1]; assign debug_L1_pt[1][1] = L1_pt[1][1][7:1];
*/
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                           FIR_FILTER                                //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---fir_counter---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter <= 8'd0;
        else       fir_counter <= fir_counter_nx;
    end
    always @(*) begin
        if(L0_filter_done && L1_filter_done && (state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2)) fir_counter_nx = 8'd0;
        else if((state==SATD_PT1 || state==SATD_PT2) && fir_counter_qqqqq=='d35) fir_counter_nx = 8'd0;
        else if(state==FIR_FILTER_PT1 || state==SATD_PT1 || state==FIR_FILTER_PT2 || state==SATD_PT2) begin
           fir_counter_nx = fir_counter + 8'd1;
        end
        else fir_counter_nx = 8'd0;
    end
//---fir_counter_q---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_q <= 8'd0;
        else       fir_counter_q <= fir_counter;
    end
//---fir_counter_qq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_qq <= 8'd0;
        else       fir_counter_qq <= fir_counter_q;
    end
//---fir_counter_qqq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_qqq <= 8'd0;
        else       fir_counter_qqq <= fir_counter_qq;
    end
//---fir_counter_qqqq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_qqqq <= 8'd0;
        else       fir_counter_qqqq <= fir_counter_qqq;
    end
//---fir_counter_qqqqq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_qqqqq <= 8'd0;
        else       fir_counter_qqqqq <= fir_counter_qqqq;
    end
//---fir_counter_qqqqqq---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) fir_counter_qqqqqq <= 8'd0;
        else       fir_counter_qqqqqq <= fir_counter_qqqqq;
    end

//-------L0_filter_done-------//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L0_filter_done <= 1'b0;
        else       L0_filter_done <= L0_filter_done_nx;
    end
    always @(*) begin
        if((state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) && L0_filter_done) begin
            L0_filter_done_nx = 1'b1;
        end
        else if((state==FIR_FILTER_PT1 && (L0_pt[0][0][0] ^ L0_pt[0][1][0])) ||
                (state==FIR_FILTER_PT2 && (L0_pt[1][0][0] ^ L0_pt[1][1][0]))) begin //horizontal or vertical
            L0_filter_done_nx = (fir_counter_qqqq==8'd149) ? 1'b1 : 1'b0;
        end
        else if((state==FIR_FILTER_PT1 && (L0_pt[0][0][0] && L0_pt[0][1][0])) ||
                (state==FIR_FILTER_PT2 && (L0_pt[1][0][0] && L0_pt[1][1][0]))) begin //2D
            L0_filter_done_nx = (fir_counter_qqqqqq==8'd224) ? 1'b1 : 1'b0;
        end
        else if(state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) begin //none
            L0_filter_done_nx = (fir_counter_qq==8'd99)? 1'b1 : 1'b0;
        end
        else begin
            L0_filter_done_nx = 1'b0;
        end
    end

//--------L1_filter_done-------//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L1_filter_done <= 1'b0;
        else       L1_filter_done <= L1_filter_done_nx;
    end
    always @(*) begin
        if((state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) && L1_filter_done) begin
            L1_filter_done_nx = 1'b1;
        end
        else if((state==FIR_FILTER_PT1 && (L1_pt[0][0][0] ^ L1_pt[0][1][0])) ||
                (state==FIR_FILTER_PT2 && (L1_pt[1][0][0] ^ L1_pt[1][1][0]))) begin //horizontal or vertical
            L1_filter_done_nx = (fir_counter_qqqq==8'd149) ? 1'b1 : 1'b0;
        end
        else if((state==FIR_FILTER_PT1 && (L1_pt[0][0][0] && L1_pt[0][1][0])) ||
                (state==FIR_FILTER_PT2 && (L1_pt[1][0][0] && L1_pt[1][1][0]))) begin //2D
            L1_filter_done_nx = (fir_counter_qqqqqq==8'd224) ? 1'b1 : 1'b0;
        end
        else if(state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) begin //none
            L1_filter_done_nx = (fir_counter_qq==8'd99)? 1'b1 : 1'b0;
        end
        else begin
            L1_filter_done_nx = 1'b0;
        end
    end

wire [7:0] fir_counter_qqqq_mod15;
assign fir_counter_qqqq_mod15 = fir_counter_qqqq%15;

wire [7:0] fir_counter_qqqqqq_mod15;
assign fir_counter_qqqqqq_mod15 = fir_counter_qqqqqq%15;

//////////---  L0  ---//////////
    //---L0_hor_6pts---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<6; i=i+1) begin
                    L0_hor_6pts[i] <= 8'd0;
                end
            end
            else begin
                for(integer i=0; i<6; i=i+1) begin
                    L0_hor_6pts[i] <= L0_hor_6pts_nx[i];
                end
            end
        end
        assign L0_hor_6pts_nx[0] = L0_MEM_dout;
        assign L0_hor_6pts_nx[1] = L0_hor_6pts[0];
        assign L0_hor_6pts_nx[2] = L0_hor_6pts[1];
        assign L0_hor_6pts_nx[3] = L0_hor_6pts[2];
        assign L0_hor_6pts_nx[4] = L0_hor_6pts[3];
        assign L0_hor_6pts_nx[5] = L0_hor_6pts[4];
        
    //---Horizontal Interpolation Logic, input: 6pts, output: L0_clip---//
        assign L0_hor_AF = L0_hor_6pts[0] + L0_hor_6pts[5];
        assign L0_hor_BE = L0_hor_6pts[1] + L0_hor_6pts[4];
        assign L0_hor_CD = L0_hor_6pts[2] + L0_hor_6pts[3];
        //---L0_shift 4/2/1 (not shifted yet)---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                L0_hor_shift4 <= 10'd0;
                L0_hor_shift2 <= 10'd0;
                L0_hor_shift1 <= 10'd0;
            end
            else begin
                L0_hor_shift4 <= L0_hor_shift4_nx;
                L0_hor_shift2 <= L0_hor_shift2_nx;
                L0_hor_shift1 <= L0_hor_shift1_nx;
            end
        end
        assign L0_hor_shift1_nx = $signed({1'b0, L0_hor_AF}) - $signed({1'b0, L0_hor_BE});
        assign L0_hor_shift2_nx = $signed({1'b0, L0_hor_CD}) - $signed({1'b0, L0_hor_BE});
        assign L0_hor_shift4_nx = $signed({1'b0, L0_hor_CD});
        //---L0_Val---//
        assign L0_hor_Val = L0_hor_shift1 + (L0_hor_shift2 <<< 2) + (L0_hor_shift4 <<< 4);
        //---L0_pre_clip---//
        assign L0_hor_pre_clip = L0_hor_Val + 16;
        //---L0_hor_clip---//
        assign L0_hor_clip = L0_hor_pre_clip >>> 5;
        //---L0_clip---//
        always @(*) begin
            if((state==FIR_FILTER_PT1 && L0_pt[0][0][0] && !L0_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && L0_pt[1][0][0] && !L0_pt[1][1][0])) begin //horizontal interpolation
                if(L0_hor_clip<0)        L0_hor_save = 8'd0;
                else if(L0_hor_clip>255) L0_hor_save = 8'd255;
                else                     L0_hor_save = L0_hor_clip[7:0];
            end
            else L0_hor_save = L0_hor_Val; //2D
        end

    //---L0_ver_6pts---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<6; i=i+1) begin
                    L0_ver_6pts[i] <= 8'd0;
                end
            end
            else begin
                for(integer i=0; i<6; i=i+1) begin
                    L0_ver_6pts[i] <= L0_ver_6pts_nx[i];
                end
            end
        end
        always @(*) begin
            if((state==FIR_FILTER_PT1 && !L0_pt[0][0][0] && L0_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && !L0_pt[1][0][0] && L0_pt[1][1][0])) begin //vertical interpolation
                L0_ver_6pts_nx[0] = $signed({1'b0, L0_MEM_dout});
                L0_ver_6pts_nx[1] = L0_ver_6pts[0];
                L0_ver_6pts_nx[2] = L0_ver_6pts[1];
                L0_ver_6pts_nx[3] = L0_ver_6pts[2];
                L0_ver_6pts_nx[4] = L0_ver_6pts[3];
                L0_ver_6pts_nx[5] = L0_ver_6pts[4];
            end
            else begin
                L0_ver_6pts_nx[0] = L0_BI_mtx[10][0];
                L0_ver_6pts_nx[1] = L0_BI_mtx[11][0];
                L0_ver_6pts_nx[2] = L0_BI_mtx[12][0];
                L0_ver_6pts_nx[3] = L0_BI_mtx[13][0];
                L0_ver_6pts_nx[4] = L0_BI_mtx[14][0];
                L0_ver_6pts_nx[5] = L0_hor_save;
            end
        end

    //---Vertical Interpolation Logic, input: 6pts, output: L0_clip---//
        assign L0_ver_AF = L0_ver_6pts[0] + L0_ver_6pts[5];
        assign L0_ver_BE = L0_ver_6pts[1] + L0_ver_6pts[4];
        assign L0_ver_CD = L0_ver_6pts[2] + L0_ver_6pts[3];
        //---L0_shift 4/2/1 (not shifted yet)---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                L0_ver_shift4 <= 'd0;
                L0_ver_shift2 <= 'd0;
                L0_ver_shift1 <= 'd0;
            end
            else begin
                L0_ver_shift4 <= L0_ver_shift4_nx;
                L0_ver_shift2 <= L0_ver_shift2_nx;
                L0_ver_shift1 <= L0_ver_shift1_nx;
            end
        end
        assign L0_ver_shift1_nx = L0_ver_AF - L0_ver_BE;
        assign L0_ver_shift2_nx = L0_ver_CD - L0_ver_BE;
        assign L0_ver_shift4_nx = L0_ver_CD;
        //---L0_Val---//
        assign L0_ver_Val = L0_ver_shift1 + (L0_ver_shift2 <<< 2) + (L0_ver_shift4 <<< 4);
        //---L0_pre_clip---//
        always @(*) begin
            if((state==FIR_FILTER_PT1 && !L0_pt[0][0][0] && L0_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && !L0_pt[1][0][0] && L0_pt[1][1][0])) begin //vertical interpolation
                L0_ver_pre_clip = (L0_ver_Val + 16) >>> 5;
            end
            else begin
                L0_ver_pre_clip = (L0_ver_Val + 512) >>> 10;
            end
        end
        //---L0_clip---//
        always @(*) begin
            if(L0_ver_pre_clip<0)        L0_ver_save = 8'd0;
            else if(L0_ver_pre_clip>255) L0_ver_save = 8'd255;
            else                         L0_ver_save = L0_ver_pre_clip[7:0];
        end

    //---L0_BI_mtx---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        L0_BI_mtx[i][j] <= 'd0;
                    end
                end
            end
            else begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        L0_BI_mtx[i][j] <= L0_BI_mtx_nx[i][j];
                    end
                end
            end
        end
        always @(*) begin
            for(integer i=0; i<15; i=i+1) begin
                for(integer j=0; j<10; j=j+1) begin
                    L0_BI_mtx_nx[i][j] = L0_BI_mtx[i][j];
                end
            end

            //horizontal
            if(((state==FIR_FILTER_PT1 && L0_pt[0][0][0] && !L0_pt[0][1][0]) ||
                (state==FIR_FILTER_PT2 && L0_pt[1][0][0] && !L0_pt[1][1][0])) && 
                (fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<150) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L0_BI_mtx_nx[i][j] = {9'b0, L0_hor_save[7:0]};
                        else if(i==14 && j==9) L0_BI_mtx_nx[i][j] = 'd0;
                        else if(j==9)          L0_BI_mtx_nx[i][j] = L0_BI_mtx[i+1][0];
                        else                   L0_BI_mtx_nx[i][j] = L0_BI_mtx[i][j+1];
                    end
                end
            end
            //vertical
            else if(((state==FIR_FILTER_PT1 && !L0_pt[0][0][0] && L0_pt[0][1][0]) ||
                     (state==FIR_FILTER_PT2 && !L0_pt[1][0][0] && L0_pt[1][1][0])) && 
                    (fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<150) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L0_BI_mtx_nx[i][j] = $signed({1'b0, L0_ver_save});
                        else if(i==14 && j==9) L0_BI_mtx_nx[i][j] = 'd0;
                        else if(i==9)          L0_BI_mtx_nx[i][j] = L0_BI_mtx[0][j+1];
                        else                   L0_BI_mtx_nx[i][j] = L0_BI_mtx[i+1][j];
                    end
                end
            end
            //2D
            else if((state==FIR_FILTER_PT1 && L0_pt[0][0][0] && L0_pt[0][1][0]) ||
                    (state==FIR_FILTER_PT2 && L0_pt[1][0][0] && L0_pt[1][1][0])) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i<=9) begin
                            if(i==9 && j==9) L0_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? $signed({1'b0, L0_ver_save}) : L0_BI_mtx[i][j];
                            else if(j==9)    L0_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? L0_BI_mtx[i+1][0] : L0_BI_mtx[i][j];
                            else             L0_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? L0_BI_mtx[i][j+1] : L0_BI_mtx[i][j];
                        end
                        else begin
                            if(i==14 && j==9) L0_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L0_hor_save       : L0_BI_mtx[i][j];
                            else if(j==9)     L0_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L0_BI_mtx[i+1][0] : L0_BI_mtx[i][j];
                            else              L0_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L0_BI_mtx[i][j+1] : L0_BI_mtx[i][j];
                        end
                    end
                end
            end
            //none
            else if(((state==FIR_FILTER_PT1 && !L0_pt[0][0][0] && !L0_pt[0][1][0]) ||
                     (state==FIR_FILTER_PT2 && !L0_pt[1][0][0] && !L0_pt[1][1][0])) &&
                    fir_counter_qq < 100)begin 
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L0_BI_mtx_nx[i][j] = $signed({1'b0, L0_MEM_dout});
                        else if(i==14 && j==9) L0_BI_mtx_nx[i][j] = 'd0;
                        else if(j==9)          L0_BI_mtx_nx[i][j] = L0_BI_mtx[i+1][0];
                        else                   L0_BI_mtx_nx[i][j] = L0_BI_mtx[i][j+1];
                    end
                end
            end
    end

//////////---  L1  ---//////////
    //---L1_hor_6pts---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<6; i=i+1) begin
                    L1_hor_6pts[i] <= 8'd0;
                end
            end
            else begin
                for(integer i=0; i<6; i=i+1) begin
                    L1_hor_6pts[i] <= L1_hor_6pts_nx[i];
                end
            end
        end
        assign L1_hor_6pts_nx[0] = L1_MEM_dout;
        assign L1_hor_6pts_nx[1] = L1_hor_6pts[0];
        assign L1_hor_6pts_nx[2] = L1_hor_6pts[1];
        assign L1_hor_6pts_nx[3] = L1_hor_6pts[2];
        assign L1_hor_6pts_nx[4] = L1_hor_6pts[3];
        assign L1_hor_6pts_nx[5] = L1_hor_6pts[4];
        
    //---Horizontal Interpolation Logic, input: 6pts, output: L1_clip---//
        assign L1_hor_AF = L1_hor_6pts[0] + L1_hor_6pts[5];
        assign L1_hor_BE = L1_hor_6pts[1] + L1_hor_6pts[4];
        assign L1_hor_CD = L1_hor_6pts[2] + L1_hor_6pts[3];
        //---L1_shift 4/2/1 (not shifted yet)---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                L1_hor_shift4 <= 10'd0;
                L1_hor_shift2 <= 10'd0;
                L1_hor_shift1 <= 10'd0;
            end
            else begin
                L1_hor_shift4 <= L1_hor_shift4_nx;
                L1_hor_shift2 <= L1_hor_shift2_nx;
                L1_hor_shift1 <= L1_hor_shift1_nx;
            end
        end
        assign L1_hor_shift1_nx = $signed({1'b0, L1_hor_AF}) - $signed({1'b0, L1_hor_BE});
        assign L1_hor_shift2_nx = $signed({1'b0, L1_hor_CD}) - $signed({1'b0, L1_hor_BE});
        assign L1_hor_shift4_nx = $signed({1'b0, L1_hor_CD});
        //---L1_Val---//
        assign L1_hor_Val = L1_hor_shift1 + (L1_hor_shift2 <<< 2) + (L1_hor_shift4 <<< 4);
        //---L1_pre_clip---//
        assign L1_hor_pre_clip = L1_hor_Val + 16;
        //---L1_hor_clip---//
        assign L1_hor_clip = L1_hor_pre_clip >>> 5;
        //---L1_clip---//
        always @(*) begin
            if((state==FIR_FILTER_PT1 && L1_pt[0][0][0] && !L1_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && L1_pt[1][0][0] && !L1_pt[1][1][0])) begin //horizontal interpolation
                if(L1_hor_clip<0)        L1_hor_save = 8'd0;
                else if(L1_hor_clip>255) L1_hor_save = 8'd255;
                else                     L1_hor_save = L1_hor_clip[7:0];
            end
            else L1_hor_save = L1_hor_Val; //2D
        end

    //---L1_ver_6pts---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<6; i=i+1) begin
                    L1_ver_6pts[i] <= 8'd0;
                end
            end
            else begin
                for(integer i=0; i<6; i=i+1) begin
                    L1_ver_6pts[i] <= L1_ver_6pts_nx[i];
                end
            end
        end
        always @(*) begin
            if((state==FIR_FILTER_PT1 && !L1_pt[0][0][0] && L1_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && !L1_pt[1][0][0] && L1_pt[1][1][0])) begin //vertical interpolation
                L1_ver_6pts_nx[0] = $signed({1'b0, L1_MEM_dout});
                L1_ver_6pts_nx[1] = L1_ver_6pts[0];
                L1_ver_6pts_nx[2] = L1_ver_6pts[1];
                L1_ver_6pts_nx[3] = L1_ver_6pts[2];
                L1_ver_6pts_nx[4] = L1_ver_6pts[3];
                L1_ver_6pts_nx[5] = L1_ver_6pts[4];
            end
            else begin
                L1_ver_6pts_nx[0] = L1_BI_mtx[10][0];
                L1_ver_6pts_nx[1] = L1_BI_mtx[11][0];
                L1_ver_6pts_nx[2] = L1_BI_mtx[12][0];
                L1_ver_6pts_nx[3] = L1_BI_mtx[13][0];
                L1_ver_6pts_nx[4] = L1_BI_mtx[14][0];
                L1_ver_6pts_nx[5] = L1_hor_save;
            end
        end

    //---Vertical Interpolation Logic, input: 6pts, output: L1_clip---//
        assign L1_ver_AF = L1_ver_6pts[0] + L1_ver_6pts[5];
        assign L1_ver_BE = L1_ver_6pts[1] + L1_ver_6pts[4];
        assign L1_ver_CD = L1_ver_6pts[2] + L1_ver_6pts[3];
        //---L1_shift 4/2/1 (not shifted yet)---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                L1_ver_shift4 <= 'd0;
                L1_ver_shift2 <= 'd0;
                L1_ver_shift1 <= 'd0;
            end
            else begin
                L1_ver_shift4 <= L1_ver_shift4_nx;
                L1_ver_shift2 <= L1_ver_shift2_nx;
                L1_ver_shift1 <= L1_ver_shift1_nx;
            end
        end
        assign L1_ver_shift1_nx = L1_ver_AF - L1_ver_BE;
        assign L1_ver_shift2_nx = L1_ver_CD - L1_ver_BE;
        assign L1_ver_shift4_nx = L1_ver_CD;
        //---L1_Val---//
        assign L1_ver_Val = L1_ver_shift1 + (L1_ver_shift2 <<< 2) + (L1_ver_shift4 <<< 4);
        //---L1_pre_clip---//
        always @(*) begin
            if((state==FIR_FILTER_PT1 && !L1_pt[0][0][0] && L1_pt[0][1][0]) ||
               (state==FIR_FILTER_PT2 && !L1_pt[1][0][0] && L1_pt[1][1][0])) begin //vertical interpolation
                L1_ver_pre_clip = (L1_ver_Val + 16) >>> 5;
            end
            else begin
                L1_ver_pre_clip = (L1_ver_Val + 512) >>> 10;
            end
        end
        //---L1_clip---//
        always @(*) begin
            if(L1_ver_pre_clip<0)        L1_ver_save = 8'd0;
            else if(L1_ver_pre_clip>255) L1_ver_save = 8'd255;
            else                         L1_ver_save = L1_ver_pre_clip[7:0];
        end

    //---L1_BI_mtx---//
        always @(posedge clk, negedge rst_n) begin
            if(!rst_n) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        L1_BI_mtx[i][j] <= 'd0;
                    end
                end
            end
            else begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        L1_BI_mtx[i][j] <= L1_BI_mtx_nx[i][j];
                    end
                end
            end
        end
        always @(*) begin
            for(integer i=0; i<15; i=i+1) begin
                for(integer j=0; j<10; j=j+1) begin
                    L1_BI_mtx_nx[i][j] = L1_BI_mtx[i][j];
                end
            end

            //horizontal
            if(((state==FIR_FILTER_PT1 && L1_pt[0][0][0] && !L1_pt[0][1][0]) ||
                (state==FIR_FILTER_PT2 && L1_pt[1][0][0] && !L1_pt[1][1][0])) && 
                (fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<150) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L1_BI_mtx_nx[i][j] = {9'b0, L1_hor_save[7:0]};
                        else if(i==14 && j==9) L1_BI_mtx_nx[i][j] = 'd0;
                        else if(j==9)          L1_BI_mtx_nx[i][j] = L1_BI_mtx[i+1][0];
                        else                   L1_BI_mtx_nx[i][j] = L1_BI_mtx[i][j+1];
                    end
                end
            end
            //vertical
            else if(((state==FIR_FILTER_PT1 && !L1_pt[0][0][0] && L1_pt[0][1][0]) ||
                     (state==FIR_FILTER_PT2 && !L1_pt[1][0][0] && L1_pt[1][1][0])) && 
                    (fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<150) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L1_BI_mtx_nx[i][j] = $signed({1'b0, L1_ver_save});
                        else if(i==14 && j==9) L1_BI_mtx_nx[i][j] = 'd0;
                        else if(i==9)          L1_BI_mtx_nx[i][j] = L1_BI_mtx[0][j+1];
                        else                   L1_BI_mtx_nx[i][j] = L1_BI_mtx[i+1][j];
                    end
                end
            end
            //2D
            else if((state==FIR_FILTER_PT1 && L1_pt[0][0][0] && L1_pt[0][1][0]) ||
                    (state==FIR_FILTER_PT2 && L1_pt[1][0][0] && L1_pt[1][1][0])) begin
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i<=9) begin
                            if(i==9 && j==9) L1_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? $signed({1'b0, L1_ver_save}) : L1_BI_mtx[i][j];
                            else if(j==9)    L1_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? L1_BI_mtx[i+1][0] : L1_BI_mtx[i][j];
                            else             L1_BI_mtx_nx[i][j] = ((fir_counter_qqqqqq_mod15)>=5 && fir_counter_qqqqqq<225)? L1_BI_mtx[i][j+1] : L1_BI_mtx[i][j];
                        end
                        else begin
                            if(i==14 && j==9) L1_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L1_hor_save       : L1_BI_mtx[i][j];
                            else if(j==9)     L1_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L1_BI_mtx[i+1][0] : L1_BI_mtx[i][j];
                            else              L1_BI_mtx_nx[i][j] = ((fir_counter_qqqq_mod15)>=5 && fir_counter_qqqq<225)? L1_BI_mtx[i][j+1] : L1_BI_mtx[i][j];
                        end
                    end
                end
            end
            //none
            else if(((state==FIR_FILTER_PT1 && !L1_pt[0][0][0] && !L1_pt[0][1][0]) ||
                     (state==FIR_FILTER_PT2 && !L1_pt[1][0][0] && !L1_pt[1][1][0])) &&
                    fir_counter_qq < 100)begin 
                for(integer i=0; i<15; i=i+1) begin
                    for(integer j=0; j<10; j=j+1) begin
                        if(i==9 && j==9)       L1_BI_mtx_nx[i][j] = $signed({1'b0, L1_MEM_dout});
                        else if(i==14 && j==9) L1_BI_mtx_nx[i][j] = 'd0;
                        else if(j==9)          L1_BI_mtx_nx[i][j] = L1_BI_mtx[i+1][0];
                        else                   L1_BI_mtx_nx[i][j] = L1_BI_mtx[i][j+1];
                    end
                end
            end
    end
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                            SATD                                     //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
assign L0_res_p0_row = (fir_counter[1] <<2) + (fir_counter[7:2] %3);
assign L0_res_p0_col = (fir_counter[0] <<2) + (fir_counter/12);

assign L1_res_p0_row = 2 + (fir_counter[1] <<2) - (fir_counter[7:2]%3);
assign L1_res_p0_col = 2 + (fir_counter[0] <<2) - (fir_counter/12);

//---res_sub---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    res_sub[i][j] <= 8'd0;
                end
            end
        end
        else begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    res_sub[i][j] <= res_sub_nx[i][j];
                end
            end
        end
    end
    assign res_sub_nx[0][0] = L0_BI_mtx[L0_res_p0_row][L0_res_p0_col]     - L1_BI_mtx[L1_res_p0_row][L1_res_p0_col];
    assign res_sub_nx[0][1] = L0_BI_mtx[L0_res_p0_row][L0_res_p0_col+1]   - L1_BI_mtx[L1_res_p0_row][L1_res_p0_col+1];
    assign res_sub_nx[0][2] = L0_BI_mtx[L0_res_p0_row][L0_res_p0_col+2]   - L1_BI_mtx[L1_res_p0_row][L1_res_p0_col+2];
    assign res_sub_nx[0][3] = L0_BI_mtx[L0_res_p0_row][L0_res_p0_col+3]   - L1_BI_mtx[L1_res_p0_row][L1_res_p0_col+3];
    assign res_sub_nx[1][0] = L0_BI_mtx[L0_res_p0_row+1][L0_res_p0_col]   - L1_BI_mtx[L1_res_p0_row+1][L1_res_p0_col];
    assign res_sub_nx[1][1] = L0_BI_mtx[L0_res_p0_row+1][L0_res_p0_col+1] - L1_BI_mtx[L1_res_p0_row+1][L1_res_p0_col+1];
    assign res_sub_nx[1][2] = L0_BI_mtx[L0_res_p0_row+1][L0_res_p0_col+2] - L1_BI_mtx[L1_res_p0_row+1][L1_res_p0_col+2];
    assign res_sub_nx[1][3] = L0_BI_mtx[L0_res_p0_row+1][L0_res_p0_col+3] - L1_BI_mtx[L1_res_p0_row+1][L1_res_p0_col+3];
    assign res_sub_nx[2][0] = L0_BI_mtx[L0_res_p0_row+2][L0_res_p0_col]   - L1_BI_mtx[L1_res_p0_row+2][L1_res_p0_col];
    assign res_sub_nx[2][1] = L0_BI_mtx[L0_res_p0_row+2][L0_res_p0_col+1] - L1_BI_mtx[L1_res_p0_row+2][L1_res_p0_col+1];
    assign res_sub_nx[2][2] = L0_BI_mtx[L0_res_p0_row+2][L0_res_p0_col+2] - L1_BI_mtx[L1_res_p0_row+2][L1_res_p0_col+2];
    assign res_sub_nx[2][3] = L0_BI_mtx[L0_res_p0_row+2][L0_res_p0_col+3] - L1_BI_mtx[L1_res_p0_row+2][L1_res_p0_col+3];
    assign res_sub_nx[3][0] = L0_BI_mtx[L0_res_p0_row+3][L0_res_p0_col]   - L1_BI_mtx[L1_res_p0_row+3][L1_res_p0_col];
    assign res_sub_nx[3][1] = L0_BI_mtx[L0_res_p0_row+3][L0_res_p0_col+1] - L1_BI_mtx[L1_res_p0_row+3][L1_res_p0_col+1];
    assign res_sub_nx[3][2] = L0_BI_mtx[L0_res_p0_row+3][L0_res_p0_col+2] - L1_BI_mtx[L1_res_p0_row+3][L1_res_p0_col+2];
    assign res_sub_nx[3][3] = L0_BI_mtx[L0_res_p0_row+3][L0_res_p0_col+3] - L1_BI_mtx[L1_res_p0_row+3][L1_res_p0_col+3];

//---had_1st---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    had_1st[i][j] <= 16'd0;
                end
            end
        end
        else begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    had_1st[i][j] <= had_1st_nx[i][j];
                end
            end
        end
    end
    assign had_1st_nx[0][0] = res_sub[0][0] + res_sub[1][0] + res_sub[2][0] + res_sub[3][0];
    assign had_1st_nx[0][1] = res_sub[0][1] + res_sub[1][1] + res_sub[2][1] + res_sub[3][1];
    assign had_1st_nx[0][2] = res_sub[0][2] + res_sub[1][2] + res_sub[2][2] + res_sub[3][2];
    assign had_1st_nx[0][3] = res_sub[0][3] + res_sub[1][3] + res_sub[2][3] + res_sub[3][3];

    assign had_1st_nx[1][0] = res_sub[0][0] - res_sub[1][0] + res_sub[2][0] - res_sub[3][0];
    assign had_1st_nx[1][1] = res_sub[0][1] - res_sub[1][1] + res_sub[2][1] - res_sub[3][1];
    assign had_1st_nx[1][2] = res_sub[0][2] - res_sub[1][2] + res_sub[2][2] - res_sub[3][2];
    assign had_1st_nx[1][3] = res_sub[0][3] - res_sub[1][3] + res_sub[2][3] - res_sub[3][3];

    assign had_1st_nx[2][0] = res_sub[0][0] + res_sub[1][0] - res_sub[2][0] - res_sub[3][0];
    assign had_1st_nx[2][1] = res_sub[0][1] + res_sub[1][1] - res_sub[2][1] - res_sub[3][1];
    assign had_1st_nx[2][2] = res_sub[0][2] + res_sub[1][2] - res_sub[2][2] - res_sub[3][2];
    assign had_1st_nx[2][3] = res_sub[0][3] + res_sub[1][3] - res_sub[2][3] - res_sub[3][3];

    assign had_1st_nx[3][0] = res_sub[0][0] - res_sub[1][0] - res_sub[2][0] + res_sub[3][0];
    assign had_1st_nx[3][1] = res_sub[0][1] - res_sub[1][1] - res_sub[2][1] + res_sub[3][1];
    assign had_1st_nx[3][2] = res_sub[0][2] - res_sub[1][2] - res_sub[2][2] + res_sub[3][2];
    assign had_1st_nx[3][3] = res_sub[0][3] - res_sub[1][3] - res_sub[2][3] + res_sub[3][3];

//---had_2nd---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    had_2nd[i][j] <= 16'd0;
                end
            end
        end
        else begin
            for(integer i=0; i<4; i=i+1) begin
                for(integer j=0; j<4; j=j+1) begin
                    had_2nd[i][j] <= had_2nd_nx[i][j];
                end
            end
        end
    end
    assign had_2nd_nx[0][0] = had_1st[0][0] + had_1st[0][1] + had_1st[0][2] + had_1st[0][3];
    assign had_2nd_nx[0][1] = had_1st[0][0] - had_1st[0][1] + had_1st[0][2] - had_1st[0][3];
    assign had_2nd_nx[0][2] = had_1st[0][0] + had_1st[0][1] - had_1st[0][2] - had_1st[0][3];
    assign had_2nd_nx[0][3] = had_1st[0][0] - had_1st[0][1] - had_1st[0][2] + had_1st[0][3];

    assign had_2nd_nx[1][0] = had_1st[1][0] + had_1st[1][1] + had_1st[1][2] + had_1st[1][3];
    assign had_2nd_nx[1][1] = had_1st[1][0] - had_1st[1][1] + had_1st[1][2] - had_1st[1][3];
    assign had_2nd_nx[1][2] = had_1st[1][0] + had_1st[1][1] - had_1st[1][2] - had_1st[1][3];
    assign had_2nd_nx[1][3] = had_1st[1][0] - had_1st[1][1] - had_1st[1][2] + had_1st[1][3];

    assign had_2nd_nx[2][0] = had_1st[2][0] + had_1st[2][1] + had_1st[2][2] + had_1st[2][3];
    assign had_2nd_nx[2][1] = had_1st[2][0] - had_1st[2][1] + had_1st[2][2] - had_1st[2][3];
    assign had_2nd_nx[2][2] = had_1st[2][0] + had_1st[2][1] - had_1st[2][2] - had_1st[2][3];
    assign had_2nd_nx[2][3] = had_1st[2][0] - had_1st[2][1] - had_1st[2][2] + had_1st[2][3];

    assign had_2nd_nx[3][0] = had_1st[3][0] + had_1st[3][1] + had_1st[3][2] + had_1st[3][3];
    assign had_2nd_nx[3][1] = had_1st[3][0] - had_1st[3][1] + had_1st[3][2] - had_1st[3][3];
    assign had_2nd_nx[3][2] = had_1st[3][0] + had_1st[3][1] - had_1st[3][2] - had_1st[3][3];
    assign had_2nd_nx[3][3] = had_1st[3][0] - had_1st[3][1] - had_1st[3][2] + had_1st[3][3];

//---abs_Y_mtx---//
    assign abs_Y_mtx[0][0] = (had_2nd[0][0]<0) ? -had_2nd[0][0] : had_2nd[0][0];
    assign abs_Y_mtx[0][1] = (had_2nd[0][1]<0) ? -had_2nd[0][1] : had_2nd[0][1];
    assign abs_Y_mtx[0][2] = (had_2nd[0][2]<0) ? -had_2nd[0][2] : had_2nd[0][2];
    assign abs_Y_mtx[0][3] = (had_2nd[0][3]<0) ? -had_2nd[0][3] : had_2nd[0][3];

    assign abs_Y_mtx[1][0] = (had_2nd[1][0]<0) ? -had_2nd[1][0] : had_2nd[1][0];
    assign abs_Y_mtx[1][1] = (had_2nd[1][1]<0) ? -had_2nd[1][1] : had_2nd[1][1];
    assign abs_Y_mtx[1][2] = (had_2nd[1][2]<0) ? -had_2nd[1][2] : had_2nd[1][2];
    assign abs_Y_mtx[1][3] = (had_2nd[1][3]<0) ? -had_2nd[1][3] : had_2nd[1][3];

    assign abs_Y_mtx[2][0] = (had_2nd[2][0]<0) ? -had_2nd[2][0] : had_2nd[2][0];
    assign abs_Y_mtx[2][1] = (had_2nd[2][1]<0) ? -had_2nd[2][1] : had_2nd[2][1];
    assign abs_Y_mtx[2][2] = (had_2nd[2][2]<0) ? -had_2nd[2][2] : had_2nd[2][2];
    assign abs_Y_mtx[2][3] = (had_2nd[2][3]<0) ? -had_2nd[2][3] : had_2nd[2][3];

    assign abs_Y_mtx[3][0] = (had_2nd[3][0]<0) ? -had_2nd[3][0] : had_2nd[3][0];
    assign abs_Y_mtx[3][1] = (had_2nd[3][1]<0) ? -had_2nd[3][1] : had_2nd[3][1];
    assign abs_Y_mtx[3][2] = (had_2nd[3][2]<0) ? -had_2nd[3][2] : had_2nd[3][2];
    assign abs_Y_mtx[3][3] = (had_2nd[3][3]<0) ? -had_2nd[3][3] : had_2nd[3][3];

//---sum4_row---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            for(integer i=0; i<4; i=i+1) begin
                sum4_row[i] <= 'd0;
            end
        end
        else begin
            for(integer i=0; i<4; i=i+1) begin
                sum4_row[i] <= sum4_row_nx[i];
            end
        end
    end
    assign sum4_row_nx[0] = abs_Y_mtx[0][0] + abs_Y_mtx[0][1] + abs_Y_mtx[0][2] + abs_Y_mtx[0][3];
    assign sum4_row_nx[1] = abs_Y_mtx[1][0] + abs_Y_mtx[1][1] + abs_Y_mtx[1][2] + abs_Y_mtx[1][3];
    assign sum4_row_nx[2] = abs_Y_mtx[2][0] + abs_Y_mtx[2][1] + abs_Y_mtx[2][2] + abs_Y_mtx[2][3];
    assign sum4_row_nx[3] = abs_Y_mtx[3][0] + abs_Y_mtx[3][1] + abs_Y_mtx[3][2] + abs_Y_mtx[3][3];

//---SATD_out---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) SATD_out <= 'd0;
        else       SATD_out <= SATD_out_nx;
    end
    always @(*) begin
        if(fir_counter_qqqq[1:0]==2'b00) SATD_out_nx = sum4_row[0] + sum4_row[1] + sum4_row[2] + sum4_row[3];
        else SATD_out_nx = SATD_out + sum4_row[0] + sum4_row[1] + sum4_row[2] + sum4_row[3];
    end

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             OUTPUT                                  //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
/*
wire [17:0] out_SATD_debug [0:1];
wire [3:0]  out_pt_debug  [0:1];
assign out_SATD_debug[0] = out_reg[0][17:0];
assign out_SATD_debug[1] = out_reg[1][17:0];
assign out_pt_debug[0]   = out_reg[0][27:24];
assign out_pt_debug[1]   = out_reg[1][27:24];
*/
//---out_reg---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            out_reg[0] <= 'd0;
            out_reg[1] <= 'd0;
        end
        else begin
            out_reg[0] <= out_reg_nx[0];
            out_reg[1] <= out_reg_nx[1];
        end
    end
    always @(*) begin
        out_reg_nx[0] = out_reg[0];
        out_reg_nx[1] = out_reg[1];
        if(state==SATD_PT1 && (fir_counter_qqqqq>=0 && fir_counter_qqqqq<=35) && (fir_counter_qqqqq[1:0]==2'b11) && (out_reg[0][17:0] > SATD_out)) begin
            out_reg_nx[0] = {fir_counter_qqqqq[5:2], 6'd0, SATD_out};
        end
        else if(state==SATD_PT2 && (fir_counter_qqqqq>=0 && fir_counter_qqqqq<=35) && (fir_counter_qqqqq[1:0]==2'b11) && (out_reg[1][17:0] > SATD_out)) begin
            out_reg_nx[1] = {fir_counter_qqqqq[5:2], 6'd0, SATD_out};
        end
        else if(state==IDLE_NEWPT) begin
            out_reg_nx[1] = 18'd262143; //max value
            out_reg_nx[0] = 18'd262143; //max value
        end
    end

//---out_valid---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_valid <= 1'b0;
    else       out_valid <= out_valid_nx;
end
always @(*) begin
    if((state==SATD_PT2 && fir_counter_qqqqq>=7 && fir_counter_qqqqq<36) || state==OUTPUT) begin
        out_valid_nx = 1'b1;
    end
    else out_valid_nx = 1'b0;
end

//---out_sad---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out_sad <= 1'b0;
    else       out_sad <= out_sad_nx;
end
always @(*) begin
    if((state==SATD_PT2 && fir_counter_qqqqq>=7 && fir_counter_qqqqq<36) || state==OUTPUT) begin
        out_sad_nx = out_reg[input_counter/28][input_counter%28];
    end
    else out_sad_nx = 1'b0;
end

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             MEMORY                                  //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---L0_MEM_din---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L0_MEM_din <= 'd0;
        else L0_MEM_din <= L0_MEM_din_nx;
    end
    always @(*) begin
        if(state==INPUT_L0) L0_MEM_din_nx = input_reg;
        else                L0_MEM_din_nx = 8'd0;
    end

//---L0_MEM_addr---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L0_MEM_addr <= 'd0;
        else L0_MEM_addr <= L0_MEM_addr_nx;
    end
    always @(*) begin
        if(state==INPUT_L0) L0_MEM_addr_nx = input_counter_q;
        else if(state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) begin
            L0_MEM_addr_nx = {L0_BI_y_clip, L0_BI_x_clip};
        end
        else L0_MEM_addr_nx = 14'd0;
    end
//---L0_BI_x, L0_BI_y---//
    always @(*) begin
        if(state==FIR_FILTER_PT1) begin
            //horizontal
            if(L0_pt[0][0][0] && !L0_pt[0][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L0_BI_y = $signed({1'b0,L0_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/15});
            end
            //vertical
            else if(!L0_pt[0][0][0] && L0_pt[0][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[0][0][7:1]}) + $signed({1'b0,fir_counter/15});
                L0_BI_y = $signed({1'b0,L0_pt[0][1][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
            end
            //2D
            else if(L0_pt[0][0][0] && L0_pt[0][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L0_BI_y = $signed({1'b0,L0_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/15}) -2;
            end
            //none
            else begin
                L0_BI_x = $signed({1'b0,L0_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%10});
                L0_BI_y = $signed({1'b0,L0_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/10});
            end
        end
        else begin
            //horizontal
            if(L0_pt[1][0][0] && !L0_pt[1][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L0_BI_y = $signed({1'b0,L0_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/15});
            end
            //vertical
            else if(!L0_pt[1][0][0] && L0_pt[1][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[1][0][7:1]}) + $signed({1'b0,fir_counter/15});
                L0_BI_y = $signed({1'b0,L0_pt[1][1][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
            end
            //2D
            else if(L0_pt[1][0][0] && L0_pt[1][1][0]) begin
                L0_BI_x = $signed({1'b0,L0_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L0_BI_y = $signed({1'b0,L0_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/15}) -2;
            end
            //none
            else begin
                L0_BI_x = $signed({1'b0,L0_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%10});
                L0_BI_y = $signed({1'b0,L0_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/10});
            end
        end
    end
//---L0_BI_x_clip, L0_BI_y_clip---//
    assign L0_BI_x_clip = (L0_BI_x<0) ? 7'd0 : (L0_BI_x>127) ? 7'd127 : L0_BI_x[6:0];
    assign L0_BI_y_clip = (L0_BI_y<0) ? 7'd0 : (L0_BI_y>127) ? 7'd127 : L0_BI_y[6:0];

//---L0_MEM_web---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L0_MEM_web <= 'd0;
        else L0_MEM_web <= L0_MEM_web_nx;
    end
    always @(*) begin
        if(state==INPUT_L0) L0_MEM_web_nx = 1'b0;
        else                L0_MEM_web_nx = 1'b1;
    end
//---L1_MEM_din---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L1_MEM_din <= 'd0;
        else L1_MEM_din <= L1_MEM_din_nx;
    end
    always @(*) begin
        if(state==INPUT_L1) L1_MEM_din_nx = input_reg;
        else                L1_MEM_din_nx = 8'd0;
    end

//---L1_MEM_addr---//
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) L1_MEM_addr <= 'd0;
        else L1_MEM_addr <= L1_MEM_addr_nx;
    end
    always @(*) begin
        if(state==INPUT_L1) L1_MEM_addr_nx = input_counter_q;
        else if(state==FIR_FILTER_PT1 || state==FIR_FILTER_PT2) begin
            L1_MEM_addr_nx = {L1_BI_y_clip, L1_BI_x_clip};
        end
        else L1_MEM_addr_nx = 14'd0;
    end
//---L1_BI_x, L1_BI_y---//`
    always @(*) begin
        if(state==FIR_FILTER_PT1) begin
            //horizontal
            if(L1_pt[0][0][0] && !L1_pt[0][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L1_BI_y = $signed({1'b0,L1_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/15});
            end
            //vertical
            else if(!L1_pt[0][0][0] && L1_pt[0][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[0][0][7:1]}) + $signed({1'b0,fir_counter/15});
                L1_BI_y = $signed({1'b0,L1_pt[0][1][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
            end
            //2D
            else if(L1_pt[0][0][0] && L1_pt[0][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L1_BI_y = $signed({1'b0,L1_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/15}) -2;
            end
            //none
            else begin
                L1_BI_x = $signed({1'b0,L1_pt[0][0][7:1]}) + $signed({1'b0,fir_counter%10});
                L1_BI_y = $signed({1'b0,L1_pt[0][1][7:1]}) + $signed({1'b0,fir_counter/10});
            end
        end
        else begin
            //horizontal
            if(L1_pt[1][0][0] && !L1_pt[1][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L1_BI_y = $signed({1'b0,L1_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/15});
            end
            //vertical
            else if(!L1_pt[1][0][0] && L1_pt[1][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[1][0][7:1]}) + $signed({1'b0,fir_counter/15});
                L1_BI_y = $signed({1'b0,L1_pt[1][1][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
            end
            //2D
            else if(L1_pt[1][0][0] && L1_pt[1][1][0]) begin
                L1_BI_x = $signed({1'b0,L1_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%15}) -2;
                L1_BI_y = $signed({1'b0,L1_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/15}) -2;
            end
            //none
            else begin
                L1_BI_x = $signed({1'b0,L1_pt[1][0][7:1]}) + $signed({1'b0,fir_counter%10});
                L1_BI_y = $signed({1'b0,L1_pt[1][1][7:1]}) + $signed({1'b0,fir_counter/10});
            end
        end
    end
//---L1_BI_x_clip, L1_BI_y_clip---//
    assign L1_BI_x_clip = (L1_BI_x<0) ? 7'd0 : (L1_BI_x>127) ? 7'd127 : L1_BI_x[6:0];
    assign L1_BI_y_clip = (L1_BI_y<0) ? 7'd0 : (L1_BI_y>127) ? 7'd127 : L1_BI_y[6:0];
//---L1_MEM_web---//
    always@(posedge clk, negedge rst_n) begin
        if(!rst_n) L1_MEM_web <= 'd0;
        else L1_MEM_web <= L1_MEM_web_nx;
    end
    always @(*) begin
        if(state==INPUT_L1) L1_MEM_web_nx = 1'b0;
        else                L1_MEM_web_nx = 1'b1;
    end

//=======================================================
//                   MEM
//=======================================================
L0_16384X8 L0_MEM (/*address*/
                   .A0(L0_MEM_addr[0]), .A1(L0_MEM_addr[1]), .A2(L0_MEM_addr[2]), .A3(L0_MEM_addr[3]),
                   .A4(L0_MEM_addr[4]), .A5(L0_MEM_addr[5]), .A6(L0_MEM_addr[6]), .A7(L0_MEM_addr[7]),
                   .A8(L0_MEM_addr[8]), .A9(L0_MEM_addr[9]), .A10(L0_MEM_addr[10]), .A11(L0_MEM_addr[11]),
                   .A12(L0_MEM_addr[12]), .A13(L0_MEM_addr[13]),
                   /*data out*/
                   .DO0(L0_MEM_dout[0]), .DO1(L0_MEM_dout[1]), .DO2(L0_MEM_dout[2]), .DO3(L0_MEM_dout[3]),
                   .DO4(L0_MEM_dout[4]), .DO5(L0_MEM_dout[5]), .DO6(L0_MEM_dout[6]), .DO7(L0_MEM_dout[7]),
                   /*data in*/
                   .DI0(L0_MEM_din[0]), .DI1(L0_MEM_din[1]), .DI2(L0_MEM_din[2]), .DI3(L0_MEM_din[3]),
                   .DI4(L0_MEM_din[4]), .DI5(L0_MEM_din[5]), .DI6(L0_MEM_din[6]), .DI7(L0_MEM_din[7]),
                   /*control signal*/
                   .CK(clk), .WEB(L0_MEM_web), .OE(1'b1), .CS(1'b1));

L1_16384X8 L1_MEM (/*address*/
                   .A0(L1_MEM_addr[0]), .A1(L1_MEM_addr[1]), .A2(L1_MEM_addr[2]), .A3(L1_MEM_addr[3]),
                   .A4(L1_MEM_addr[4]), .A5(L1_MEM_addr[5]), .A6(L1_MEM_addr[6]), .A7(L1_MEM_addr[7]),
                   .A8(L1_MEM_addr[8]), .A9(L1_MEM_addr[9]), .A10(L1_MEM_addr[10]), .A11(L1_MEM_addr[11]),
                   .A12(L1_MEM_addr[12]), .A13(L1_MEM_addr[13]),
                   /*data out*/
                   .DO0(L1_MEM_dout[0]), .DO1(L1_MEM_dout[1]), .DO2(L1_MEM_dout[2]), .DO3(L1_MEM_dout[3]),
                   .DO4(L1_MEM_dout[4]), .DO5(L1_MEM_dout[5]), .DO6(L1_MEM_dout[6]), .DO7(L1_MEM_dout[7]),
                   /*data in*/
                   .DI0(L1_MEM_din[0]), .DI1(L1_MEM_din[1]), .DI2(L1_MEM_din[2]), .DI3(L1_MEM_din[3]),
                   .DI4(L1_MEM_din[4]), .DI5(L1_MEM_din[5]), .DI6(L1_MEM_din[6]), .DI7(L1_MEM_din[7]),
                   /*control signal*/
                   .CK(clk), .WEB(L1_MEM_web), .OE(1'b1), .CS(1'b1));
endmodule