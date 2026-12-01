//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//   (C) Copyright Laboratory System Integration and Silicon Implementation
//   All Right Reserved
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   ICLAB 2025 Fall
//   Lab04 Exercise		: Convolution Neural Network 
//   Author     		: Chung-Shuo Lee
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   File Name   : CNN.v
//   Module Name : CNN
//   Release version : V 1.0
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################

module CNN(
    // Input Port
    clk,
    rst_n,
    in_valid,
    Image,
    Kernel_ch1,
    Kernel_ch2,
	Weight_Bias,
    task_number,
    mode,
    capacity_cost,
    // Output Port
    out_valid,
    out
    );

//---------------------------------------------------------------------
//   PARAMETER
//---------------------------------------------------------------------

// IEEE floating point parameter (You can't modify these parameters)
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

input           clk, rst_n, in_valid;
input   [31:0]  Image;
input   [31:0]  Kernel_ch1;
input   [31:0]  Kernel_ch2;
input   [31:0]  Weight_Bias;
input           task_number;
input   [1:0]   mode;
input   [3:0]   capacity_cost;
output  reg         out_valid;
output  reg [31:0]  out;

parameter
        IDLE        = 4'd0,
        PO_CH11     = 4'd1,
        PO_CH12     = 4'd2,
        PO_CH21     = 4'd3,
        PO_CH22     = 4'd4,
        CD1         = 4'd5,
        ACTIVATION  = 4'd6,
        FC1         = 4'd7,
        FC2         = 4'd8,
        SOFTMAX0    = 4'd9,
        SOFTMAX1    = 4'd10,
        OUT         = 4'd11,
        
        COST        = 4'd12,
        CD2         = 4'd13,
        CD3         = 4'd14;
//---------------------------------------------------------------------
//   REG & WIRE DECLARATION
//---------------------------------------------------------------------
reg [3:0] state, state_nx;

//----INPUT----//
reg [6:0] input_count, input_count_nx;
reg [2:0] input_rowidx, input_colidx;

reg task_number_reg;
reg [1:0] mode_reg;

reg [31:0] image0reg [0:7][0:7]; reg [31:0] image0reg_nx [0:7][0:7];
reg [31:0] image1reg [0:7][0:7]; reg [31:0] image1reg_nx [0:7][0:7];

reg [31:0] kernel_ch11[0:8]; reg [31:0] kernel_ch11_nx[0:8];
reg [31:0] kernel_ch12[0:8]; reg [31:0] kernel_ch12_nx[0:8];
reg [31:0] kernel_ch21[0:8]; reg [31:0] kernel_ch21_nx[0:8];
reg [31:0] kernel_ch22[0:8]; reg [31:0] kernel_ch22_nx[0:8];
reg [3:0] kernel_idx;

reg [31:0] weight_1 [0:4][0:7]; reg [31:0] weight_1_nx [0:4][0:7];
reg [31:0] bias_1, bias_1_nx;
reg [31:0] weight_2 [0:2][0:4]; reg [31:0] weight_2_nx [0:2][0:4];
reg [31:0] bias_2, bias_2_nx;
reg [2:0] weight_rowidx, weight_colidx;

reg [5:0] capacity_reg; reg [5:0] capacity_reg_nx;
reg [5:0] cost_reg [0:3]; reg [5:0] cost_reg_nx [0:3];

//---CONVOLUTION---//
reg [2:0] ab_rowidx, ab_colidx, ab_rowidx_nx, ab_colidx_nx;
reg [2:0] mult_rowidx, mult_colidx, mult_rowidx_nx, mult_colidx_nx;
reg [2:0] add_rowidx, add_colidx, add_rowidx_nx, add_colidx_nx;

reg [31:0] out_conv [0:5][0:5]; reg [31:0] out_conv_nx [0:5][0:5];
reg [2:0] out_conv_rowidx, out_conv_colidx, out_conv_rowidx_nx, out_conv_colidx_nx;

reg [31:0] mult_a[0:8]; reg [31:0] mult_a_nx[0:8];
reg [31:0] mult_b[0:8]; reg [31:0] mult_b_nx[0:8];
reg [31:0] add_a[0:8]; reg [31:0] add_a_nx[0:8];
wire [31:0] z[0:8];
wire [31:0] sum3_0, sum3_1, sum3_2;
reg [31:0] out_add; 
wire [31:0] out_add_nx;

reg [31:0] max_pooling [0:7]; reg [31:0] max_pooling_nx [0:7];

//--two input adder/subtractor--//
reg [31:0] addsub_a, addsub_b; reg [31:0] addsub_a_nx, addsub_b_nx;
reg addsub_op, addsub_op_nx; // 0:add 1:sub
wire [31:0] addsub_out;

//--comparator--//
reg [31:0] cmp_a, cmp_b;
wire [31:0] cmp_greater;
wire curmax_less_than_add;

//--activation--//
reg [31:0] exp_saver_epos, exp_saver_epos_nx;
reg [31:0] exp_saver_eneg, exp_saver_eneg_nx;
reg [31:0] exp_saver_sum, exp_saver_sum_nx;

reg [2:0] act_get_idx, act_get_idx_nx;
reg [2:0] act_exp_idx, act_exp_idx_nx;
reg [2:0] act_addsub_idx, act_addsub_idx_nx;
reg [2:0] act_div_idx, act_div_idx_nx;
reg [2:0] act_save_idx, act_save_idx_nx;

reg [31:0] exp_a, exp_a_nx;
wire [31:0] exp_out, exp_out_nx;

reg [31:0] dividend, divisor, dividend_nx, divisor_nx;
wire [31:0] div_out;

//--fully connected layer 1--//
reg [31:0] fc1[0:4]; reg [31:0] fc1_nx[0:4];
reg [2:0] fc1_get_idx;
reg [2:0] fc1_mult_idx;
reg [2:0] fc1_add_idx;
reg [2:0] fc1_relu_idx;

//--fully connected layer 2--//
reg [31:0] fc2[0:2]; reg [31:0] fc2_nx[0:2];

//--cost capacity--//
reg [3:0] cost_choose_arr [0:14]; reg [3:0] cost_choose_arr_nx[0:14];
reg [3:0] cost_choose_ptr; reg [3:0] cost_choose_ptr_nx;

reg [3:0] add_ptr; reg [3:0] add_ptr_nx;
reg [3:0] comp_ptr; reg [3:0] comp_ptr_nx;

reg [31:0] max_sum; reg [31:0] max_sum_nx;
reg [3:0] out_choose; reg [3:0] out_choose_nx;

//----OUTPUT----//
reg out_valid_nx;
reg [31:0] out_nx;

//---------------------------------------------------------------------
//   DESIGN
//---------------------------------------------------------------------
/////////////////////////////////////////////////////////////////////////
//                              FSM                                    //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IDLE;
    else state <= state_nx;
end
always @(*) begin
    case(state)
        /*0*/IDLE:           state_nx = (in_valid && input_count=='d8)? PO_CH11 : IDLE; 
        /*1*/PO_CH11:        state_nx = (ab_rowidx=='d5 && ab_colidx=='d5)? PO_CH12 : PO_CH11;
        /*2*/PO_CH12:        state_nx = (ab_rowidx=='d5 && ab_colidx=='d5)? PO_CH21 : PO_CH12;
        /*3*/PO_CH21:        state_nx = (ab_rowidx=='d5 && ab_colidx=='d5)? PO_CH22 : PO_CH21;
        /*4*/PO_CH22:        state_nx = (ab_rowidx=='d5 && ab_colidx=='d5)? CD1 : PO_CH22;
        /*5*/CD1:            begin
                                if(!task_number_reg) state_nx = ACTIVATION; //task0
                                else state_nx = (input_count=='d2)? COST : CD1;
                             end 
        /*6*/ACTIVATION:     begin
                                if(mode_reg[0]) state_nx = (input_count==10)? FC1 : ACTIVATION; //swish
                                else state_nx = (input_count==19)? FC1 : ACTIVATION; //tanh
                             end
        /*7*/FC1:            state_nx = (input_count==7)? FC2 : FC1;
        /*8*/FC2:            state_nx = (input_count==5)? SOFTMAX0 : FC2;
        /*9*/SOFTMAX0:       state_nx = SOFTMAX1;
        /*10*/SOFTMAX1:      state_nx = OUT;
        /*11*/OUT:           begin
                                if(!task_number_reg) state_nx = (input_count==2)? IDLE : OUT;
                                else state_nx = IDLE;
                             end
        /*12*/COST:          state_nx = ((cost_choose_ptr=='d0 && add_ptr=='d0 && comp_ptr=='d0) || cost_choose_ptr=='d1)? CD2 : COST;
        /*13*/CD2:           state_nx = CD3;
        /*14*/CD3:           state_nx = OUT;
        default:             state_nx = IDLE;
    endcase
end
//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                             INPUT                                   //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                             COUNT                                   //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) input_count <= 0;
    else input_count <= input_count_nx; 
end
always @(*) begin
    if(state==ACTIVATION) begin
        input_count_nx = input_count+1;
        if(mode_reg[0] && input_count==10) input_count_nx = 0;
        else if(!mode_reg[0] && input_count==19) input_count_nx = 0;
    end
    else if(state==CD1 && task_number_reg) input_count_nx = (input_count==2)? 0 : input_count + 1;
    else if(state==FC1) input_count_nx = (input_count==7)? 0 : input_count + 1;
    else if(state==FC2) input_count_nx = (input_count==5)? 0 : input_count + 1;
    else if(state==OUT) input_count_nx = (input_count==2)? 0 : input_count + 1;
    else if(in_valid) input_count_nx = (input_count==71)? 0 : input_count + 1;
    else input_count_nx = 0;
end

/////////////////////////////////////////////////////////////////////////
//                     TASK_NUMBER   MODE                              //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk) begin
    task_number_reg <= (in_valid && input_count==0)? task_number : task_number_reg;
    mode_reg        <= (in_valid && input_count==0)? mode : mode_reg;
end

/////////////////////////////////////////////////////////////////////////
//                           IMAGE 0 1                                 //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk) begin
        for(integer i=0; i<8; i=i+1) begin
            for(integer j=0; j<8; j=j+1) begin
                image0reg[i][j] <= image0reg_nx[i][j];
                image1reg[i][j] <= image1reg_nx[i][j];
            end
        end
end
//image0_reg
always @(*) begin
    for(integer i=1; i<7; i=i+1) begin
        for(integer j=1; j<7; j=j+1) begin
            image0reg_nx[i][j] = image0reg[i][j];
        end
    end

    if(in_valid && (input_count==0 || input_count<36)) begin
        image0reg_nx[input_rowidx][input_colidx] = Image;
    end

    //padding
    image0reg_nx[0][0] = (mode_reg[1])? image0reg[2][2] : image0reg[1][1];
    image0reg_nx[0][1] = (mode_reg[1])? image0reg[2][1] : image0reg[1][1];
    image0reg_nx[0][2] = (mode_reg[1])? image0reg[2][2] : image0reg[1][2];
    image0reg_nx[0][3] = (mode_reg[1])? image0reg[2][3] : image0reg[1][3];
    image0reg_nx[0][4] = (mode_reg[1])? image0reg[2][4] : image0reg[1][4];
    image0reg_nx[0][5] = (mode_reg[1])? image0reg[2][5] : image0reg[1][5];
    image0reg_nx[0][6] = (mode_reg[1])? image0reg[2][6] : image0reg[1][6];
    image0reg_nx[0][7] = (mode_reg[1])? image0reg[2][5] : image0reg[1][6];

    image0reg_nx[1][0] = (mode_reg[1])? image0reg[1][2] : image0reg[1][1];
    image0reg_nx[2][0] = (mode_reg[1])? image0reg[2][2] : image0reg[2][1];
    image0reg_nx[3][0] = (mode_reg[1])? image0reg[3][2] : image0reg[3][1];
    image0reg_nx[4][0] = (mode_reg[1])? image0reg[4][2] : image0reg[4][1];
    image0reg_nx[5][0] = (mode_reg[1])? image0reg[5][2] : image0reg[5][1];
    image0reg_nx[6][0] = (mode_reg[1])? image0reg[6][2] : image0reg[6][1];

    image0reg_nx[1][7] = (mode_reg[1])? image0reg[1][5] : image0reg[1][6];
    image0reg_nx[2][7] = (mode_reg[1])? image0reg[2][5] : image0reg[2][6];
    image0reg_nx[3][7] = (mode_reg[1])? image0reg[3][5] : image0reg[3][6];
    image0reg_nx[4][7] = (mode_reg[1])? image0reg[4][5] : image0reg[4][6];
    image0reg_nx[5][7] = (mode_reg[1])? image0reg[5][5] : image0reg[5][6];
    image0reg_nx[6][7] = (mode_reg[1])? image0reg[6][5] : image0reg[6][6];

    image0reg_nx[7][0] = (mode_reg[1])? image0reg[5][2] : image0reg[6][1];
    image0reg_nx[7][1] = (mode_reg[1])? image0reg[5][1] : image0reg[6][1];
    image0reg_nx[7][2] = (mode_reg[1])? image0reg[5][2] : image0reg[6][2];
    image0reg_nx[7][3] = (mode_reg[1])? image0reg[5][3] : image0reg[6][3];
    image0reg_nx[7][4] = (mode_reg[1])? image0reg[5][4] : image0reg[6][4];
    image0reg_nx[7][5] = (mode_reg[1])? image0reg[5][5] : image0reg[6][5];
    image0reg_nx[7][6] = (mode_reg[1])? image0reg[5][6] : image0reg[6][6];
    image0reg_nx[7][7] = (mode_reg[1])? image0reg[5][5] : image0reg[6][6];
end
//image1_reg
always @(*) begin
    for(integer i=1; i<7; i=i+1) begin
        for(integer j=1; j<7; j=j+1) begin
            image1reg_nx[i][j] = image1reg[i][j];
        end
    end
    if(in_valid && input_count>=36) begin
        image1reg_nx[input_rowidx][input_colidx] = Image;
    end
    image1reg_nx[0][0] = (mode_reg[1])? image1reg[2][2] : image1reg[1][1];
    image1reg_nx[0][1] = (mode_reg[1])? image1reg[2][1] : image1reg[1][1];
    image1reg_nx[0][2] = (mode_reg[1])? image1reg[2][2] : image1reg[1][2];
    image1reg_nx[0][3] = (mode_reg[1])? image1reg[2][3] : image1reg[1][3];
    image1reg_nx[0][4] = (mode_reg[1])? image1reg[2][4] : image1reg[1][4];
    image1reg_nx[0][5] = (mode_reg[1])? image1reg[2][5] : image1reg[1][5];
    image1reg_nx[0][6] = (mode_reg[1])? image1reg[2][6] : image1reg[1][6];
    image1reg_nx[0][7] = (mode_reg[1])? image1reg[2][5] : image1reg[1][6];

    image1reg_nx[1][0] = (mode_reg[1])? image1reg[1][2] : image1reg[1][1];
    image1reg_nx[2][0] = (mode_reg[1])? image1reg[2][2] : image1reg[2][1];
    image1reg_nx[3][0] = (mode_reg[1])? image1reg[3][2] : image1reg[3][1];
    image1reg_nx[4][0] = (mode_reg[1])? image1reg[4][2] : image1reg[4][1];
    image1reg_nx[5][0] = (mode_reg[1])? image1reg[5][2] : image1reg[5][1];
    image1reg_nx[6][0] = (mode_reg[1])? image1reg[6][2] : image1reg[6][1];

    image1reg_nx[1][7] = (mode_reg[1])? image1reg[1][5] : image1reg[1][6];
    image1reg_nx[2][7] = (mode_reg[1])? image1reg[2][5] : image1reg[2][6];
    image1reg_nx[3][7] = (mode_reg[1])? image1reg[3][5] : image1reg[3][6];
    image1reg_nx[4][7] = (mode_reg[1])? image1reg[4][5] : image1reg[4][6];
    image1reg_nx[5][7] = (mode_reg[1])? image1reg[5][5] : image1reg[5][6];
    image1reg_nx[6][7] = (mode_reg[1])? image1reg[6][5] : image1reg[6][6];

    image1reg_nx[7][0] = (mode_reg[1])? image1reg[5][2] : image1reg[6][1];
    image1reg_nx[7][1] = (mode_reg[1])? image1reg[5][1] : image1reg[6][1];
    image1reg_nx[7][2] = (mode_reg[1])? image1reg[5][2] : image1reg[6][2];
    image1reg_nx[7][3] = (mode_reg[1])? image1reg[5][3] : image1reg[6][3];
    image1reg_nx[7][4] = (mode_reg[1])? image1reg[5][4] : image1reg[6][4];
    image1reg_nx[7][5] = (mode_reg[1])? image1reg[5][5] : image1reg[6][5];
    image1reg_nx[7][6] = (mode_reg[1])? image1reg[5][6] : image1reg[6][6];
    image1reg_nx[7][7] = (mode_reg[1])? image1reg[5][5] : image1reg[6][6];
end

//input_rowidx, input_colidx
always @(*) begin
    input_rowidx = (input_count<36)? input_count/6 + 1: input_count/6 - 5;
    
    input_colidx = input_count%6 + 1;
end

/////////////////////////////////////////////////////////////////////////
//                    kernel_ch1   kernel_ch2                          //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk) begin
        for(integer i=0; i<9; i=i+1) begin
            kernel_ch11[i] <= kernel_ch11_nx[i];
            kernel_ch12[i] <= kernel_ch12_nx[i];
            kernel_ch21[i] <= kernel_ch21_nx[i];
            kernel_ch22[i] <= kernel_ch22_nx[i];
        end
end
//kernel_ch11, kernel_ch12, kernel_ch21, kernel_ch22
always @(*) begin
    for(integer i=0; i<9; i=i+1) begin
        kernel_ch11_nx[i] = kernel_ch11[i];
        kernel_ch12_nx[i] = kernel_ch12[i];
        kernel_ch21_nx[i] = kernel_ch21[i];
        kernel_ch22_nx[i] = kernel_ch22[i];
    end
    if(input_count < 9 && in_valid) begin
        kernel_ch11_nx[kernel_idx] = Kernel_ch1;
        kernel_ch21_nx[kernel_idx] = Kernel_ch2;
    end
    else if(input_count < 18 && in_valid) begin
        kernel_ch12_nx[kernel_idx] = Kernel_ch1;
        kernel_ch22_nx[kernel_idx] = Kernel_ch2;
    end
end
//kernel_idx
always @(*) begin
    kernel_idx = (input_count<9)? input_count : (input_count-9);
end

/////////////////////////////////////////////////////////////////////////
//                      weight_12   bias_12                            //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk) begin
        for(integer i=0; i<5; i=i+1) begin
            for(integer j=0; j<8; j=j+1) begin
                weight_1[i][j] <= weight_1_nx[i][j];
            end
        end
        bias_1 <= bias_1_nx;
        for(integer i=0; i<3; i=i+1) begin
            for(integer j=0; j<5; j=j+1) begin
                weight_2[i][j] <= weight_2_nx[i][j];
            end
        end
        bias_2 <= bias_2_nx;
end
//bias_12
always @(*) begin
    bias_1_nx = (input_count==40)? Weight_Bias : bias_1;
    bias_2_nx = (input_count==56)? Weight_Bias : bias_2;
end
//weight_12
always @(*) begin
    for(integer i=0; i<5; i=i+1) begin
        for(integer j=0; j<8; j=j+1) begin
            weight_1_nx = weight_1;
        end
    end
    for(integer i=0; i<3; i=i+1) begin
        for(integer j=0; j<5; j=j+1) begin
            weight_2_nx = weight_2;
        end
    end

    if(input_count<40 && in_valid) weight_1_nx[weight_rowidx][weight_colidx] = Weight_Bias;
    else if(input_count<56 && input_count!=40 && in_valid) weight_2_nx[weight_rowidx][weight_colidx] = Weight_Bias;  
end
//weight_rowidx, weight_colidx
always @(*) begin
    weight_rowidx = (input_count<40)? input_count/8 : (input_count-1)/5 - 8;
    weight_colidx = (input_count<40)? input_count%8 : (input_count-1)%5;
end

/////////////////////////////////////////////////////////////////////////
//                         CAPACITY    COST                            //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk) begin
    capacity_reg <= capacity_reg_nx;
    for(integer i=0; i<4; i=i+1) begin
        cost_reg[i] <= cost_reg_nx[i];
    end
end
always @(*) begin
    capacity_reg_nx = capacity_reg;
    for(integer i=0; i<4; i=i+1) begin
        cost_reg_nx[i] = cost_reg[i];
    end

    if(in_valid && input_count==0) capacity_reg_nx = capacity_cost;
    else if(in_valid && input_count==1) cost_reg_nx[0] = capacity_cost;
    else if(in_valid && input_count==2) cost_reg_nx[1] = capacity_cost;
    else if(in_valid && input_count==3) cost_reg_nx[2] = capacity_cost;
    else if(in_valid && input_count==4) cost_reg_nx[3] = capacity_cost;
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                         CONVOLUTION                                 //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
//---index---//
always @(posedge clk) begin
    ab_rowidx <= ab_rowidx_nx; 
    ab_colidx <= ab_colidx_nx;
    mult_rowidx <= mult_rowidx_nx;  mult_colidx <= mult_colidx_nx;
    add_rowidx  <= add_rowidx_nx;   add_colidx  <= add_colidx_nx;
    out_conv_rowidx <= out_conv_rowidx_nx;
    out_conv_colidx <= out_conv_colidx_nx;
end
always @(*) begin
    if(state==PO_CH11 || state==PO_CH12 || state==PO_CH21 || state==PO_CH22) begin
        ab_rowidx_nx = ab_rowidx;
        ab_colidx_nx = ab_colidx + 1;

        if(ab_colidx=='d5) begin
            ab_rowidx_nx = (ab_rowidx=='d5)? 0 : ab_rowidx + 1;
            ab_colidx_nx = 0;
        end
    end
    else begin
        ab_rowidx_nx = 0; 
        ab_colidx_nx = 0;
    end

    mult_rowidx_nx = ab_rowidx; mult_colidx_nx = ab_colidx;
    add_rowidx_nx = mult_rowidx; add_colidx_nx = mult_colidx;
    out_conv_rowidx_nx = add_rowidx; out_conv_colidx_nx = add_colidx;
end

//---mult_a, mult_b---//
always @(posedge clk) begin
        for(integer i=0; i<9; i=i+1) begin
            mult_a[i] <= mult_a_nx[i];
            mult_b[i] <= mult_b_nx[i];
        end
end
//mult_a_nx (image, (max_pooling,0.1), fc1)
always @(*) begin
    case(state)
        PO_CH11, PO_CH21: begin
            mult_a_nx[0] = image0reg[ab_rowidx  ][ab_colidx  ];
            mult_a_nx[1] = image0reg[ab_rowidx  ][ab_colidx+1];
            mult_a_nx[2] = image0reg[ab_rowidx  ][ab_colidx+2];

            mult_a_nx[3] = image0reg[ab_rowidx+1][ab_colidx  ];
            mult_a_nx[4] = image0reg[ab_rowidx+1][ab_colidx+1];
            mult_a_nx[5] = image0reg[ab_rowidx+1][ab_colidx+2];

            mult_a_nx[6] = image0reg[ab_rowidx+2][ab_colidx  ];
            mult_a_nx[7] = image0reg[ab_rowidx+2][ab_colidx+1];
            mult_a_nx[8] = image0reg[ab_rowidx+2][ab_colidx+2];
        end
        PO_CH12, PO_CH22: begin
            mult_a_nx[0] = (task_number_reg)? image0reg[ab_rowidx  ][ab_colidx  ] : image1reg[ab_rowidx  ][ab_colidx  ];
            mult_a_nx[1] = (task_number_reg)? image0reg[ab_rowidx  ][ab_colidx+1] : image1reg[ab_rowidx  ][ab_colidx+1];
            mult_a_nx[2] = (task_number_reg)? image0reg[ab_rowidx  ][ab_colidx+2] : image1reg[ab_rowidx  ][ab_colidx+2];

            mult_a_nx[3] = (task_number_reg)? image0reg[ab_rowidx+1][ab_colidx  ] : image1reg[ab_rowidx+1][ab_colidx  ];
            mult_a_nx[4] = (task_number_reg)? image0reg[ab_rowidx+1][ab_colidx+1] : image1reg[ab_rowidx+1][ab_colidx+1];
            mult_a_nx[5] = (task_number_reg)? image0reg[ab_rowidx+1][ab_colidx+2] : image1reg[ab_rowidx+1][ab_colidx+2];

            mult_a_nx[6] = (task_number_reg)? image0reg[ab_rowidx+2][ab_colidx  ] : image1reg[ab_rowidx+2][ab_colidx  ];
            mult_a_nx[7] = (task_number_reg)? image0reg[ab_rowidx+2][ab_colidx+1] : image1reg[ab_rowidx+2][ab_colidx+1];
            mult_a_nx[8] = (task_number_reg)? image0reg[ab_rowidx+2][ab_colidx+2] : image1reg[ab_rowidx+2][ab_colidx+2];
        end
        FC1: begin
            for(integer i=0; i<8; i=i+1) begin
                mult_a_nx[i] = max_pooling[i];
            end
            mult_a_nx[8] = 32'b00111100001000111101011100001010; //0.01
        end
        FC2: begin
            for(integer i=0; i<5; i=i+1) begin
                mult_a_nx[i] = fc1[i];
            end
            mult_a_nx[5] = 'd0;
            mult_a_nx[6] = 'd0;
            mult_a_nx[7] = 'd0;
            mult_a_nx[8] = 'd0;
        end
        default: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_a_nx[i] = 'd0;
            end
        end
    endcase
end
//mult_b_nx (kernel, weight_1, weight_2)
always @(*) begin
    case(state)
        PO_CH11: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_b_nx[i] = kernel_ch11[i];
            end
        end
        PO_CH12: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_b_nx[i] = kernel_ch12[i];
            end
        end
        PO_CH21: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_b_nx[i] = kernel_ch21[i];
            end
        end
        PO_CH22: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_b_nx[i] = kernel_ch22[i];
            end
        end
        FC1: begin
            for(integer i=0; i<8; i=i+1) begin
                mult_b_nx[i] = weight_1[fc1_get_idx][i];
            end
            mult_b_nx[8] = out_add_nx;
        end
        FC2: begin
            for(integer i=0; i<5; i=i+1) begin
                mult_b_nx[i] = weight_2[fc1_get_idx][i];
            end
            mult_b_nx[5] = 'd0;
            mult_b_nx[6] = 'd0;
            mult_b_nx[7] = 'd0;
            mult_b_nx[8] = 'd0;
        end
        default: begin
            for(integer i=0; i<9; i=i+1) begin
                mult_b_nx[i] = 'd0;
            end
        end
    endcase
end

//---add_a[0:8]---//
always @(posedge clk) begin
        for(integer i=0; i<9; i=i+1) begin
            add_a[i] <= add_a_nx[i];
        end
end
//add_a_nx (connected directly to the mult output)
always @(*) begin
    for(integer i=0; i<9; i=i+1) begin
        add_a_nx[i] = 'd0;
    end
    case(state)
        FC1: begin
            for(integer i=0; i<8; i=i+1) begin
                add_a_nx[i] = z[i];
            end
            add_a_nx[8] = bias_1;
        end
        FC2: begin
            if(input_count==5) begin
                add_a_nx[0] = exp_saver_epos;
                add_a_nx[1] = exp_saver_eneg;
                add_a_nx[2] = exp_out;
            end
            else begin
                for(integer i=0; i<5; i=i+1) begin
                    add_a_nx[i] = z[i];
                end
                add_a_nx[5] = bias_2;
            end
        end
        COST, CD2, CD3: begin
            case(cost_choose_arr[cost_choose_ptr-1])
                4'b1111: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[1];
                    add_a_nx[2] = fc1[2]; add_a_nx[3] = fc1[3];
                end
                4'b1110: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[1];
                    add_a_nx[2] = fc1[2];
                end
                4'b1101: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[1];
                    add_a_nx[2] = fc1[3];
                end
                4'b1011: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[2];
                    add_a_nx[2] = fc1[3];
                end
                4'b0111: begin
                    add_a_nx[0] = fc1[1]; add_a_nx[1] = fc1[2];
                    add_a_nx[2] = fc1[3];
                end
                4'b1100: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[1];
                end
                4'b1010: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[2];
                end
                4'b1001: begin
                    add_a_nx[0] = fc1[0]; add_a_nx[1] = fc1[3];
                end
                4'b0110: begin
                    add_a_nx[0] = fc1[1]; add_a_nx[1] = fc1[2];
                end
                4'b0101: begin
                    add_a_nx[0] = fc1[1]; add_a_nx[1] = fc1[3];
                end
                4'b0011: begin
                    add_a_nx[0] = fc1[2]; add_a_nx[1] = fc1[3];
                end
                4'b1000: begin
                    add_a_nx[0] = fc1[0];
                end
                4'b0100: begin
                    add_a_nx[0] = fc1[1];
                end
                4'b0010: begin
                    add_a_nx[0] = fc1[2];
                end
                4'b0001: begin
                    add_a_nx[0] = fc1[3];
                end
            endcase
        end
        default: begin
            for(integer i=0; i<9; i=i+1) begin
                add_a_nx[i] = z[i];
            end
        end
    endcase
end
//out_add
always @(posedge clk) begin
        out_add <= out_add_nx;
end

//---out_conv---//
always @(posedge clk) begin
        for(integer i=0; i<6; i=i+1) begin
            for(integer j=0; j<6; j=j+1) begin
                out_conv[i][j] <= out_conv_nx[i][j];
            end
        end
end
//out_conv_nx
always @(*) begin
    if(state==PO_CH11 || (state==PO_CH21 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) || 
       ((state==PO_CH12 || state==PO_CH22) && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
        for(integer i=0; i<6; i=i+1) begin
            for(integer j=0; j<6; j=j+1) begin
                out_conv_nx[i][j] = out_conv[i][j];
            end
        end
        out_conv_nx[out_conv_rowidx][out_conv_colidx] = out_add;    
    end
    else if(state==IDLE) begin
        for(integer i=0; i<6; i=i+1) begin
            for(integer j=0; j<6; j=j+1) begin
                out_conv_nx[i][j] = 'd0;
            end
        end
    end
    else begin
        for(integer i=0; i<6; i=i+1) begin
            for(integer j=0; j<6; j=j+1) begin
                out_conv_nx[i][j] = out_conv[i][j];
            end
        end
    end
end

//---max_pooling---//
always @(posedge clk) begin
        for(integer i=0; i<8; i=i+1) begin
            max_pooling[i] <= max_pooling_nx[i];
        end
end
//max_pooling_nx
always @(*) begin
    for(integer i=0; i<8; i=i+1) begin
        max_pooling_nx[i] = max_pooling[i];
    end
    if((state==PO_CH12 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
       (state==PO_CH21 && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
        if(out_conv_rowidx/3==1) begin
            if(out_conv_colidx/3==1) max_pooling_nx[3] = cmp_greater; 
            else max_pooling_nx[2] = cmp_greater;
        end
        else begin
            if(out_conv_colidx/3==1) max_pooling_nx[1] = cmp_greater;
            else max_pooling_nx[0] = cmp_greater;
        end
    end
    else if((state==PO_CH22 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
            ((state==ACTIVATION||state==CD1) && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
        if(out_conv_rowidx/3==1) begin
            if(out_conv_colidx/3==1) max_pooling_nx[7] = cmp_greater; 
            else max_pooling_nx[6] = cmp_greater;
        end
        else begin
            if(out_conv_colidx/3==1) max_pooling_nx[5] = cmp_greater;
            else max_pooling_nx[4] = cmp_greater;
        end
    end
    else if(state==ACTIVATION && !mode_reg[0] && input_count[0] && input_count>=5) begin
        max_pooling_nx[act_div_idx] = div_out;
    end
    else if(state==ACTIVATION && mode_reg[0] && input_count>=3) begin
        max_pooling_nx[act_div_idx] = div_out;
    end
    else if(state==IDLE) begin
        for(integer i=0; i<8; i=i+1) begin
            max_pooling_nx[i] = 32'b10111111100000000000000000000000;
            //max_pooling_nx[i] = 32'h00000001; //smallest number
        end
    end
end

/////////////////////////////////////////////////////////////////////////
//                        adder/subtractor                             //
/////////////////////////////////////////////////////////////////////////
//addsub_a, addsub_b, addsub_op
always @(posedge clk) begin
        addsub_a <= addsub_a_nx;
        addsub_b <= addsub_b_nx;
        addsub_op <= addsub_op_nx;
end
always @(*) begin
    addsub_a_nx = 'd0; addsub_b_nx = 'd0; addsub_op_nx = 0;
    //task1
    if(task_number_reg) begin
        if(state==PO_CH11 || (state==PO_CH12 && (add_rowidx==5 && add_colidx>=4))) begin
            addsub_a_nx = fc1_nx[0];
            addsub_b_nx = out_add_nx;
            addsub_op_nx = 0;
        end
        else if((state==PO_CH12) && !(add_rowidx==5 && add_colidx>=4) ||
                (state==PO_CH21 && (add_rowidx==5 && add_colidx>=4))) begin
            addsub_a_nx = fc1_nx[1];
            addsub_b_nx = out_add_nx;
            addsub_op_nx = 0;
        end
        else if((state==PO_CH21) && !(add_rowidx==5 && add_colidx>=4) ||
                (state==PO_CH22 && (add_rowidx==5 && add_colidx>=4))) begin
            addsub_a_nx = fc1_nx[2];
            addsub_b_nx = out_add_nx;
            addsub_op_nx = 0;
        end
        else if((state==PO_CH22) && !(add_rowidx==5 && add_colidx>=4) || state==CD1) begin
            addsub_a_nx = fc1_nx[3];
            addsub_b_nx = out_add_nx;
            addsub_op_nx = 0;
        end
    end
    //task0
    else begin
        if(((state==PO_CH12 || state==PO_CH22) && !(add_rowidx==5 && add_colidx>=4)) ||
        ((state==PO_CH21 || state==ACTIVATION || state==CD1) && (add_rowidx==5 && add_colidx>=4))) begin
            addsub_a_nx = out_conv[add_rowidx][add_colidx];
            addsub_b_nx = out_add_nx;
            addsub_op_nx = 0; //add
        end
        else if(state==ACTIVATION && !mode_reg[0]) begin //tanh
            if(!input_count[0]) begin //even
                addsub_a_nx = exp_saver_epos;
                addsub_b_nx = exp_out;
                addsub_op_nx = 0; //add
            end
            else begin //odd
                addsub_a_nx = exp_saver_epos;
                addsub_b_nx = exp_saver_eneg;
                addsub_op_nx = 1; //sub
            end
        end
        else if(state==ACTIVATION && mode_reg[0]) begin //swish
            //addsub_a_nx = 32'h3F800000;
            addsub_a_nx = 32'b00111111100000000000000000000000; //1.0
            addsub_b_nx = exp_out;
            addsub_op_nx = 0;
        end
    end
end

/////////////////////////////////////////////////////////////////////////
//                          comparator                                 //
/////////////////////////////////////////////////////////////////////////
//cmp_a, cmp_b
always @(*) begin
    cmp_a = 'd0; cmp_b = 'd0;
    if((state==PO_CH12 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
       (state==PO_CH21 && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
        cmp_a = addsub_out; //addsub_out = addsub_a + addsub_b

        if(out_conv_rowidx/3==1) begin
            if(out_conv_colidx/3==1) cmp_b = max_pooling[3]; 
            else cmp_b = max_pooling[2];
        end
        else begin
            if(out_conv_colidx/3==1) cmp_b= max_pooling[1];
            else cmp_b = max_pooling[0];
        end
    end
    else if((state==PO_CH22 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
            ((state==ACTIVATION||state==CD1) && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
        cmp_a = addsub_out;
        if(out_conv_rowidx/3==1) begin
            if(out_conv_colidx/3==1) cmp_b = max_pooling[7]; 
            else cmp_b = max_pooling[6];
        end
        else begin
            if(out_conv_colidx/3==1) cmp_b= max_pooling[5];
            else cmp_b = max_pooling[4];
        end
    end
    else if(state==COST || state==CD2 || state==CD3) begin
        cmp_a = max_sum;
        cmp_b = out_add;
    end
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                          ACTIVATION                                 //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
//idx
always @(*) begin
    act_get_idx = 'd0; act_exp_idx = 'd0; act_addsub_idx = 'd0; act_div_idx = 'd0; //act_save_idx = 'd0;
    if(!mode_reg[0] && state==ACTIVATION) begin //tanh
        act_get_idx = input_count / 2;
        act_exp_idx = (input_count-1) / 2;
        act_addsub_idx = (input_count-3) / 2;
        act_div_idx = (input_count-5) / 2;
        //act_save_idx = (input_count-6) / 2;
    end
    else if(mode_reg[0] && state==ACTIVATION) begin //swish
        act_get_idx = input_count;
        act_exp_idx = input_count-1;
        act_addsub_idx = input_count-2;
        act_div_idx = input_count-3;
        //act_save_idx = (input_count-6) / 2 + 4;
    end
end

//exp_saver
always @(posedge clk) begin
        exp_saver_epos <= exp_saver_epos_nx;
        exp_saver_eneg <= exp_saver_eneg_nx;
        exp_saver_sum  <= exp_saver_sum_nx;

end
always @(*) begin
    exp_saver_epos_nx = exp_saver_epos;
    exp_saver_eneg_nx = exp_saver_eneg;
    exp_saver_sum_nx  = exp_saver_sum;
    if(state==ACTIVATION) begin
        exp_saver_epos_nx = (input_count[0])? /*odd*/ exp_out        : /*even*/ exp_saver_epos;
        exp_saver_eneg_nx = (input_count[0])? /*odd*/ exp_saver_eneg : /*even*/ exp_out;
        exp_saver_sum_nx  = (input_count[0])? /*odd*/ addsub_out     : /*even*/ exp_saver_sum;
    end
    else if(state==FC2) begin
        if(input_count==3) exp_saver_epos_nx = exp_out;
        else if(input_count==4) exp_saver_eneg_nx = exp_out;
        else if(input_count==5) exp_saver_sum_nx  = exp_out;
    end
    else if(state==SOFTMAX0) exp_saver_epos_nx = out_add_nx;
end

//exp_a
always @(posedge clk) begin
        exp_a <= exp_a_nx;
end
always @(*) begin
    exp_a_nx = 'd0;
    if(state==ACTIVATION && !mode_reg[0]) begin //tanh
        if(!input_count[0]) begin //even
            exp_a_nx = max_pooling[act_get_idx];
        end
        else begin //odd
            exp_a_nx = max_pooling[act_get_idx] ^ 32'h80000000;
        end
    end
    else if(state==ACTIVATION && mode_reg[0]) begin
        exp_a_nx = max_pooling[act_get_idx] ^ 32'h80000000;
    end
    else if(state==FC2) begin
        exp_a_nx = out_add_nx;
    end
end

//dividend, divisor
always @(posedge clk) begin
        dividend <= dividend_nx;
        divisor <= divisor_nx;
end
always @(*) begin
    //default 1.0
    dividend_nx = 32'b00111111100000000000000000000000; divisor_nx = 32'b00111111100000000000000000000000;
    if(state==ACTIVATION && !mode_reg[0]) begin //tanh
        dividend_nx = addsub_out;
        divisor_nx = exp_saver_sum;
    end
    else if(state==ACTIVATION && mode_reg[0]) begin
        dividend_nx = max_pooling[act_addsub_idx];
        divisor_nx = addsub_out;
    end
    else if(state==SOFTMAX0) begin
        dividend_nx = exp_saver_epos;
        divisor_nx  = out_add_nx;
    end
    else if(state==SOFTMAX1) begin
        dividend_nx = exp_saver_eneg;
        divisor_nx  = exp_saver_epos;
    end
    else if(state==OUT && input_count==0) begin
        dividend_nx = exp_saver_sum;
        divisor_nx  = exp_saver_epos;
    end
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                               FC1                                   //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
//index
always @(*) begin
    fc1_get_idx = 'd0; fc1_mult_idx = 'd0; fc1_add_idx = 'd0; fc1_relu_idx = 'd0;
    if(state == FC1 || state==FC2) begin
        fc1_get_idx  = input_count;
        fc1_mult_idx = input_count-1;
        fc1_add_idx  = input_count-2;
        fc1_relu_idx = input_count-3;
    end
end
//fc1
always @(posedge clk) begin
        for(integer i=0; i<5; i=i+1) begin
            fc1[i] <= fc1_nx[i];
        end
end
always @(*) begin
    for(integer i=0; i<5; i=i+1) begin
        fc1_nx[i] = fc1[i];
    end
    //tasl1
    if(state==IDLE) begin
        for(integer i=0; i<5; i=i+1) begin
            fc1_nx[i] = 'd0;
        end
    end
    else if(task_number_reg) begin
        if(state==PO_CH11 || (state==PO_CH12 && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
            fc1_nx[0] = addsub_out;
        end
        else if((state==PO_CH12 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
                (state==PO_CH21 && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
            fc1_nx[1] = addsub_out;
        end
        else if((state==PO_CH21 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) ||
                (state==PO_CH22 && (out_conv_rowidx==5 && out_conv_colidx>=3))) begin
            fc1_nx[2] = addsub_out;
        end
        else if((state==PO_CH22 && !(out_conv_rowidx==5 && out_conv_colidx>=3)) || state==CD1) begin
            fc1_nx[3] = addsub_out;
        end
    end
    //task0
    else begin
        if(state==FC1 && input_count>=3) begin
            if(out_add[31]) /*negative*/ fc1_nx[fc1_relu_idx] = z[8];
            else            /*positive*/ fc1_nx[fc1_relu_idx] = out_add;
        end
        else if(state==IDLE) begin
            for(integer i=0; i<5; i=i+1) begin
                fc1_nx[i] = 'd0;
            end
        end
    end
end
//fc2
always @(posedge clk) begin
    for(integer i=0; i<3; i=i+1) begin
        fc2[i] <= fc2_nx[i];
    end
end
always @(*) begin
    for(integer i=0; i<3; i=i+1) begin
        fc2_nx[i] = fc2[i];
    end
    if(state==FC2 && input_count>=3) begin
        fc2_nx[fc1_relu_idx] = out_add;
    end
    else if(state==IDLE) begin
        for(integer i=0; i<3; i=i+1) begin
            fc2_nx[i] = 'd0;
        end
    end
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                         COST     CAPACITY                           //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
//cost_choose_arr
always @(posedge clk) begin
    for(integer i=0; i<15; i=i+1) begin
        cost_choose_arr[i] <= cost_choose_arr_nx[i];
    end
    cost_choose_ptr <= cost_choose_ptr_nx;
end
always @(*) begin
    if(state==IDLE && input_count == 'd4) begin
        for(integer i=0; i<15; i=i+1) begin
            cost_choose_arr_nx[i] = 'd0;
        end
        cost_choose_ptr_nx = 'd0;
    end
    else if(state==IDLE || state==PO_CH11) begin
    //else if(in_valid) begin
        for(integer i=0; i<15; i=i+1) begin
            cost_choose_arr_nx[i] = cost_choose_arr[i];
        end
        cost_choose_ptr_nx = cost_choose_ptr;
        case(input_count)
            'd5: begin
                if((cost_reg[0]+cost_reg[1]+cost_reg[2]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1111;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd6: begin
                if((cost_reg[0]+cost_reg[1]+cost_reg[2]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1110;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd7: begin
                if((cost_reg[0]+cost_reg[1]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1101;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd8: begin
                if((cost_reg[0]+cost_reg[2]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1011;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd9: begin
                if((cost_reg[1]+cost_reg[2]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0111;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd10: begin
                if((cost_reg[0]+cost_reg[1]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1100;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd11: begin
                if((cost_reg[0]+cost_reg[2]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1010;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd12: begin
                if((cost_reg[0]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1001;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd13: begin
                if((cost_reg[1]+cost_reg[2]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0110;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd14: begin
                if((cost_reg[1]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0101;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd15: begin
                if((cost_reg[2]+cost_reg[3]) <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0011;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd16: begin
                if(cost_reg[0] <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b1000;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd17: begin
                if(cost_reg[1] <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0100;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd18: begin
                if(cost_reg[2] <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0010;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            'd19: begin
                if(cost_reg[3] <= capacity_reg) begin
                    cost_choose_arr_nx[cost_choose_ptr] = 4'b0001;
                    cost_choose_ptr_nx = cost_choose_ptr + 1;
                end
            end
            default: begin
                cost_choose_arr_nx = cost_choose_arr;
                cost_choose_ptr_nx = cost_choose_ptr;
            end
        endcase
    end
    else if(state==COST) begin
        for(integer i=0; i<15; i=i+1) begin
            cost_choose_arr_nx[i] = cost_choose_arr[i];
        end
        cost_choose_ptr_nx = cost_choose_ptr-1;
    end
    else begin
        for(integer i=0; i<15; i=i+1) begin
            cost_choose_arr_nx[i] = cost_choose_arr[i];
        end
        cost_choose_ptr_nx = cost_choose_ptr;
    end
end

//index pointer
always @(posedge clk) begin
    add_ptr <= add_ptr_nx;
    comp_ptr <= comp_ptr_nx;
end
always @(*) begin
    add_ptr_nx = 'd0; comp_ptr_nx = 'd0;
    if(state==COST || state==CD2 || state==CD3) begin
        add_ptr_nx = cost_choose_ptr;
        comp_ptr_nx = add_ptr;
    end
end

always @(posedge clk) begin
    max_sum <= max_sum_nx;
    out_choose <= out_choose_nx;
end
always @(*) begin
    max_sum_nx = max_sum;
    out_choose_nx = out_choose;
    if(state==IDLE) begin
        max_sum_nx = 'd0;
        out_choose_nx = 4'b0000;
    end
    else if(state==COST || state==CD2 || state==CD3) begin
        if(curmax_less_than_add) begin
            max_sum_nx = out_add;
            out_choose_nx = cost_choose_arr[comp_ptr-1];
        end
    end
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                             OUTPUT                                  //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
//out_valid
always @(*) begin
    out_valid = 0;
    if(state==OUT) out_valid = 1;
end
//out
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) out <= 'd0;
    else out <= out_nx;
end

always @(*) begin
    out_nx = 'd0;
    if(!task_number_reg && (state==SOFTMAX1 || (state==OUT && input_count!=2))) out_nx = div_out;
    else if(task_number_reg && (state==COST && (cost_choose_ptr=='d0 && add_ptr=='d0 && comp_ptr=='d0))) out_nx = {28'b0, 4'b0000};
    else if(task_number_reg && state==CD3) out_nx = {28'b0, out_choose_nx};
end

//---------------------------------------------------------------------//
/////////////////////////////////////////////////////////////////////////
//                            FP MODULES                               //
/////////////////////////////////////////////////////////////////////////
//---------------------------------------------------------------------//
DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT0 (.a(mult_a[0]), .b(mult_b[0]), .rnd(3'b000), .z(z[0]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT1 (.a(mult_a[1]), .b(mult_b[1]), .rnd(3'b000), .z(z[1]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT2 (.a(mult_a[2]), .b(mult_b[2]), .rnd(3'b000), .z(z[2]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT3 (.a(mult_a[3]), .b(mult_b[3]), .rnd(3'b000), .z(z[3]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT4 (.a(mult_a[4]), .b(mult_b[4]), .rnd(3'b000), .z(z[4]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT5 (.a(mult_a[5]), .b(mult_b[5]), .rnd(3'b000), .z(z[5]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT6 (.a(mult_a[6]), .b(mult_b[6]), .rnd(3'b000), .z(z[6]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT7 (.a(mult_a[7]), .b(mult_b[7]), .rnd(3'b000), .z(z[7]), .status());

DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MULT8 (.a(mult_a[8]), .b(mult_b[8]), .rnd(3'b000), .z(z[8]), .status());
//---------------------------------------------------------------------//
DW_fp_sum3 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    ADD30 (.a(add_a[0]), .b(add_a[1]), .c(add_a[2]), .rnd(3'b000), .z(sum3_0), .status());

DW_fp_sum3 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    ADD31 (.a(add_a[3]), .b(add_a[4]), .c(add_a[5]), .rnd(3'b000), .z(sum3_1), .status());

DW_fp_sum3 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    ADD32 (.a(add_a[6]), .b(add_a[7]), .c(add_a[8]), .rnd(3'b000), .z(sum3_2), .status());

DW_fp_sum3 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    ADD33 (.a(sum3_0), .b(sum3_1), .c(sum3_2), .rnd(3'b000), .z(out_add_nx), .status());
//---------------------------------------------------------------------//
DW_fp_addsub #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    ADDSUB0 (.a(addsub_a), .b(addsub_b), .op(addsub_op), .rnd(3'b000), .z(addsub_out), .status());
//---------------------------------------------------------------------//
DW_fp_cmp #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    MAX0 (.a(cmp_a), .b(cmp_b), .zctr(1'b0), .aeqb(), .altb(curmax_less_than_add), .agtb(), .unordered(), .z0(), .z1(cmp_greater), .status0(), .status1());
//---------------------------------------------------------------------//
DW_fp_exp #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch)
    EXP0 (.a(exp_a), .z(exp_out), .status());
//---------------------------------------------------------------------//
DW_fp_div #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_faithful_round)
    DIV0 (.a(dividend), .b(divisor), .rnd(3'b000), .z(div_out), .status());

endmodule
