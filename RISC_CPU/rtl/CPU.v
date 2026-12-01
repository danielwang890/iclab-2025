//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//   (C) Copyright Laboratory System Integration and Silicon Implementation
//   All Right Reserved
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   ICLAB 2021 Final Project: Customized ISA Processor 
//   Author              : Hsi-Hao Huang
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   File Name   : CPU.v
//   Module Name : CPU.v
//   Release version : V1.0 (Release Date: 2021-May)
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################

module CPU(

				clk,
			  rst_n,
  
		   IO_stall,

         awid_m_inf,
       awaddr_m_inf,
       awsize_m_inf,
      awburst_m_inf,
        awlen_m_inf,
      awvalid_m_inf,
      awready_m_inf,
                    
        wdata_m_inf,
        wlast_m_inf,
       wvalid_m_inf,
       wready_m_inf,
                    
          bid_m_inf,
        bresp_m_inf,
       bvalid_m_inf,
       bready_m_inf,
                    
         arid_m_inf,
       araddr_m_inf,
        arlen_m_inf,
       arsize_m_inf,
      arburst_m_inf,
      arvalid_m_inf,
                    
      arready_m_inf, 
          rid_m_inf,
        rdata_m_inf,
        rresp_m_inf,
        rlast_m_inf,
       rvalid_m_inf,
       rready_m_inf 

);
// Input port
input  wire clk, rst_n;
// Output port
output reg  IO_stall;

parameter ID_WIDTH = 4 , ADDR_WIDTH = 32, DATA_WIDTH = 16, DRAM_NUMBER=2, WRIT_NUMBER=1;

// AXI Interface wire connecttion for pseudo DRAM read/write
/* Hint:
  your AXI-4 interface could be designed as convertor in submodule(which used reg for output signal),
  therefore I declared output of AXI as wire in CPU
*/

// axi write address channel 
output  wire [WRIT_NUMBER * ID_WIDTH-1:0]        awid_m_inf;
output  wire [WRIT_NUMBER * ADDR_WIDTH-1:0]    awaddr_m_inf;
output  wire [WRIT_NUMBER * 3 -1:0]            awsize_m_inf;
output  wire [WRIT_NUMBER * 2 -1:0]           awburst_m_inf;
output  wire [WRIT_NUMBER * 7 -1:0]             awlen_m_inf;
output  wire [WRIT_NUMBER-1:0]                awvalid_m_inf;
input   wire [WRIT_NUMBER-1:0]                awready_m_inf;
// axi write data channel 
output  wire [WRIT_NUMBER * DATA_WIDTH-1:0]     wdata_m_inf;
output  wire [WRIT_NUMBER-1:0]                  wlast_m_inf;
output  wire [WRIT_NUMBER-1:0]                 wvalid_m_inf;
input   wire [WRIT_NUMBER-1:0]                 wready_m_inf;
// axi write response channel
input   wire [WRIT_NUMBER * ID_WIDTH-1:0]         bid_m_inf;
input   wire [WRIT_NUMBER * 2 -1:0]             bresp_m_inf;
input   wire [WRIT_NUMBER-1:0]             	   bvalid_m_inf;
output  wire [WRIT_NUMBER-1:0]                 bready_m_inf;
// -----------------------------
// axi read address channel 
output  wire [DRAM_NUMBER * ID_WIDTH-1:0]       arid_m_inf;
output  wire [DRAM_NUMBER * ADDR_WIDTH-1:0]   araddr_m_inf;
output  wire [DRAM_NUMBER * 7 -1:0]            arlen_m_inf;
output  wire [DRAM_NUMBER * 3 -1:0]           arsize_m_inf;
output  wire [DRAM_NUMBER * 2 -1:0]          arburst_m_inf;
output  wire [DRAM_NUMBER-1:0]               arvalid_m_inf;
input   wire [DRAM_NUMBER-1:0]               arready_m_inf;
// -----------------------------
// axi read data channel 
input   wire [DRAM_NUMBER * ID_WIDTH-1:0]         rid_m_inf;
input   wire [DRAM_NUMBER * DATA_WIDTH-1:0]     rdata_m_inf;
input   wire [DRAM_NUMBER * 2 -1:0]             rresp_m_inf;
input   wire [DRAM_NUMBER-1:0]                  rlast_m_inf;
input   wire [DRAM_NUMBER-1:0]                 rvalid_m_inf;
output  wire [DRAM_NUMBER-1:0]                 rready_m_inf;
// -----------------------------

//
//
// 
/* Register in each core:
  There are sixteen registers in your CPU. You should not change the name of those registers.
  TA will check the value in each register when your core is not busy.
  If you change the name of registers below, you must get the fail in this lab.
*/

reg signed [15:0] core_r0 , core_r1 , core_r2 , core_r3 ;
reg signed [15:0] core_r4 , core_r5 , core_r6 , core_r7 ;
reg signed [15:0] core_r8 , core_r9 , core_r10, core_r11;
reg signed [15:0] core_r12, core_r13, core_r14, core_r15;


//###########################################
//
// Wrtie down your design below
//
//###########################################

//####################################################
//               reg & wire
//####################################################
/*
typedef enum reg [4:0] {
    IF0       = 5'd0,
    IF1       = 5'd1,
    ID        = 5'd2,
    //instruction miss
    WAIT_AR_READY_inst  = 5'd3,
    DRAM_READ_inst      = 5'd4,
    //data miss
    WAIT_AR_READY_data = 5'd5,
    DRAM_READ_data     = 5'd6,
    //store
    WAIT_AW_READY = 5'd7,
    DRAM_WRITE    = 5'd8,
    //load
    LOAD       = 5'd9,
    LOAD_CD0    = 5'd10,
    STORE      = 5'd11,
    EXE        = 5'd12,
    SAVE       = 5'd13,
    BRANCH     = 5'd14,
    LOAD_CD1   = 5'd15,

    CALC_STORE = 5'd16,
    CALC_LOAD  = 5'd17
} top_state_t;
*/
//top_state_t state, state_nx;
reg [4:0] state, state_nx;
parameter
    IF0       = 5'd0,
    IF1       = 5'd1,
    ID        = 5'd2,
    //instruction miss
    WAIT_AR_READY_inst  = 5'd3,
    DRAM_READ_inst      = 5'd4,
    //data miss
    WAIT_AR_READY_data = 5'd5,
    DRAM_READ_data     = 5'd6,
    //store
    WAIT_AW_READY = 5'd7,
    DRAM_WRITE    = 5'd8,
    //load
    LOAD       = 5'd9,
    LOAD_CD0    = 5'd10,
    STORE      = 5'd11,
    EXE        = 5'd12,
    SAVE       = 5'd13,
    BRANCH     = 5'd14,
    LOAD_CD1   = 5'd15,

    CALC_STORE = 5'd16,
    CALC_LOAD  = 5'd17;

//register
reg signed [15:0] core_r0_nx , core_r1_nx , core_r2_nx , core_r3_nx ;
reg signed [15:0] core_r4_nx , core_r5_nx , core_r6_nx , core_r7_nx ;
reg signed [15:0] core_r8_nx , core_r9_nx , core_r10_nx, core_r11_nx;
reg signed [15:0] core_r12_nx, core_r13_nx, core_r14_nx, core_r15_nx;

//---instruction fetch---//
reg [13:0] pc, pc_nx; //13bit is enough
wire [31:0] pc_2_addr;

reg [6:0] read_count, read_count_nx; //total 128
reg [15:0] inst_curr, inst_curr_nx;

//cache
reg [5:0] cache_addr_inst, cache_addr_inst_nx;
reg [5:0] cache_addr_data, cache_addr_data_nx;

//---instruction decode---//
reg signed [15:0] rs, rt, rs_nx, rt_nx;
//---load store---//
reg [31:0] load_store_addr;
wire [31:0] load_store_addr_nx;
//---exe---//
reg signed [15:0] exe_result, exe_result_nx;

//IO_stall
reg IO_stall_nx;

//---SRAM---//
reg [7:0] SRAM_addr;
reg [15:0] SRAM_din;
wire [15:0] SRAM_dout;
reg [15:0] SRAM_dout_q;
reg SRAM_web, SRAM_web_nx;

//-----AXI-----//
//----------------- AXI read address channel ----------------//
reg [63:0] dram_r_addr, dram_r_addr_nx;
//----------------- AXI write address channel ----------------//
reg [31:0] dram_w_addr, dram_w_addr_nx;
// ===============================================================
// Design
// ===============================================================
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             STATE                                   //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) state <= IF0;
    else       state <= state_nx;
end
always @(*) begin
    case(state)
        IF0: begin
            if(pc_2_addr[13:8] != cache_addr_inst) state_nx = WAIT_AR_READY_inst;
            else                                   state_nx = IF1;
        end
        IF1: begin
            if(pc_2_addr[13:8] != cache_addr_inst) state_nx = WAIT_AR_READY_inst;
            else                                   state_nx = ID;
        end
        ID: begin
            if(inst_curr[15:14] == 2'b00)       state_nx = EXE; //R-type 
            else if(inst_curr[15:13] == 3'b011) state_nx = CALC_LOAD; //load
            else if(inst_curr[15:13] == 3'b010) state_nx = CALC_STORE; //store
            else if(inst_curr[15:13] == 3'b101)  state_nx = BRANCH; //branch
            else if(inst_curr[15:13] == 3'b100)  state_nx = IF0; //jump
            else state_nx = ID;
        end
        WAIT_AR_READY_inst: begin
            if(arready_m_inf[1]) state_nx = DRAM_READ_inst;
            else                 state_nx = WAIT_AR_READY_inst;
        end
        DRAM_READ_inst: begin
            if(rlast_m_inf[1]) state_nx = IF0;
            else               state_nx = DRAM_READ_inst;
        end
        WAIT_AR_READY_data: begin
            if(arready_m_inf[0]) state_nx = DRAM_READ_data;
            else                 state_nx = WAIT_AR_READY_data;
        end
        DRAM_READ_data: begin
            if(rlast_m_inf[0]) state_nx = LOAD;
            else               state_nx = DRAM_READ_data;
        end
        WAIT_AW_READY: begin
            if(awready_m_inf) state_nx = DRAM_WRITE;
            else              state_nx = WAIT_AW_READY;
        end
        DRAM_WRITE: begin
            if(bvalid_m_inf && bresp_m_inf==2'b00) state_nx = IF0;
            else state_nx = DRAM_WRITE;
        end
        LOAD: begin
            if(load_store_addr[13:8] != cache_addr_data) state_nx = WAIT_AR_READY_data;
            else                                         state_nx = LOAD_CD0;
        end
        LOAD_CD0: state_nx = LOAD_CD1;
        LOAD_CD1: state_nx = IF1;
        SAVE:    state_nx = IF1;
        STORE:   state_nx = WAIT_AW_READY;
        EXE:     state_nx = SAVE;
        BRANCH:  state_nx = IF0;
        CALC_STORE: state_nx = STORE;
        CALC_LOAD:  state_nx = LOAD;    
        default: state_nx = IF0;
    endcase
end

wire add = (inst_curr[15:13]==3'b000 && inst_curr[0]==1'b1);
wire sub = (inst_curr[15:13]==3'b000 && inst_curr[0]==1'b0);
wire slt = (inst_curr[15:13]==3'b001 && inst_curr[0]==1'b1);
wire mult = (inst_curr[15:13]==3'b001 && inst_curr[0]==1'b0);
wire load = (inst_curr[15:13]==3'b011);
wire store = (inst_curr[15:13]==3'b010);
wire branch = (inst_curr[15:13]==3'b101);
wire jump = (inst_curr[15:13]==3'b100);

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                        INSTRUCTION FETCH                            //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---program counter---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) pc <= 13'b0;
    else       pc <= pc_nx;
end
always @(*) begin
    if(state == ID) begin
        if(inst_curr[15:13]==3'b100) begin
            pc_nx = inst_curr[12:1] - 12'b100000000000;
        end
        else pc_nx = pc + 1;
    end
    else if(state == BRANCH) begin
        if(rs==rt) begin
            pc_nx = $signed(pc) + $signed(inst_curr[4:0]);
        end
        else pc_nx = pc;
    end
    else pc_nx = pc;
end
assign pc_2_addr = {18'b0, pc + 12'b100000000000, 1'b0};

//---current cache addr---//
//instruction
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) cache_addr_inst <= 6'b0;
    else       cache_addr_inst <= cache_addr_inst_nx;
end
always @(*) begin
    //default
    cache_addr_inst_nx = cache_addr_inst;
    if(state==DRAM_READ_inst && rlast_m_inf[1]) cache_addr_inst_nx = pc_2_addr[13:8];
end
//data
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) cache_addr_data <= 6'b0;
    else       cache_addr_data <= cache_addr_data_nx;
end
always @(*) begin
    //default
    cache_addr_data_nx = cache_addr_data;
    if(state==DRAM_READ_data && rlast_m_inf[0]) cache_addr_data_nx = load_store_addr[13:8];
end


//---read count---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) read_count <= 7'b0;
    else       read_count <= read_count_nx;
end
always @(*) begin
    if(state == DRAM_READ_inst) read_count_nx = (rvalid_m_inf[1])? read_count + 1 : read_count;
    else if(state == DRAM_READ_data) read_count_nx = (rvalid_m_inf[0])? read_count + 1 : read_count;
    else                        read_count_nx = 7'b0;
end

//---inst curr---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) inst_curr <= 16'b0;
    else       inst_curr <= inst_curr_nx;
end
always @(*) begin
    if(state == IF1) inst_curr_nx = SRAM_dout;
    //to prevent instuction miss loop back to IF0 and IO_stall once again
    else if(state == WAIT_AR_READY_inst) inst_curr_nx = 'd0; 
    else             inst_curr_nx = inst_curr;
end
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                        INSTRUCTION DECODE                           //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---rs---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        rs <= 16'b0;
        rt <= 16'b0;
    end
    else begin
        rs <= rs_nx;
        rt <= rt_nx;
    end
end
always @(*) begin
    case(inst_curr[12:9])
        4'd0 : rs_nx = core_r0;
        4'd1 : rs_nx = core_r1;
        4'd2 : rs_nx = core_r2;
        4'd3 : rs_nx = core_r3;
        4'd4 : rs_nx = core_r4;
        4'd5 : rs_nx = core_r5;
        4'd6 : rs_nx = core_r6;
        4'd7 : rs_nx = core_r7;
        4'd8 : rs_nx = core_r8;
        4'd9 : rs_nx = core_r9;
        4'd10: rs_nx = core_r10;
        4'd11: rs_nx = core_r11;
        4'd12: rs_nx = core_r12;
        4'd13: rs_nx = core_r13;
        4'd14: rs_nx = core_r14;
        4'd15: rs_nx = core_r15;
        default: rs_nx = 16'b0;
    endcase
end
//---rt---//
always @(*) begin
    case(inst_curr[8:5])
        4'd0 : rt_nx = core_r0;
        4'd1 : rt_nx = core_r1;
        4'd2 : rt_nx = core_r2;
        4'd3 : rt_nx = core_r3;
        4'd4 : rt_nx = core_r4;
        4'd5 : rt_nx = core_r5;
        4'd6 : rt_nx = core_r6;
        4'd7 : rt_nx = core_r7;
        4'd8 : rt_nx = core_r8;
        4'd9 : rt_nx = core_r9;
        4'd10: rt_nx = core_r10;
        4'd11: rt_nx = core_r11;
        4'd12: rt_nx = core_r12;
        4'd13: rt_nx = core_r13;
        4'd14: rt_nx = core_r14;
        4'd15: rt_nx = core_r15;
        default: rt_nx = 16'b0;
    endcase
end

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                          LOAD   STORE                               //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) load_store_addr <= 32'b0;
    else       load_store_addr <= load_store_addr_nx;
end
assign load_store_addr_nx = ((rs + $signed(inst_curr[4:0])) <<< 1) + $signed(14'b01000000000000);

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                             EXE                                     //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) exe_result <= 16'b0;
    else       exe_result <= exe_result_nx;
end
always @(*) begin
    if(state == EXE) begin
        case({inst_curr[13],inst_curr[0]})
            2'b00: exe_result_nx = rs - rt; //sub
            2'b01: exe_result_nx = rs + rt; //add
            2'b10: exe_result_nx = rs * rt; //mult
            2'b11: exe_result_nx = (rs<rt); //slt
            default: exe_result_nx = 32'b0;
        endcase
    end
    else exe_result_nx = 'd0;
end


/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                            REGISTER                                 //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        core_r0  <= 16'b0; core_r1  <= 16'b0; core_r2  <= 16'b0; core_r3  <= 16'b0;
        core_r4  <= 16'b0; core_r5  <= 16'b0; core_r6  <= 16'b0; core_r7  <= 16'b0;
        core_r8  <= 16'b0; core_r9  <= 16'b0; core_r10 <= 16'b0; core_r11 <= 16'b0;
        core_r12 <= 16'b0; core_r13 <= 16'b0; core_r14 <= 16'b0; core_r15 <= 16'b0;
    end
    else begin
        core_r0  <= core_r0_nx ; core_r1  <= core_r1_nx ; core_r2  <= core_r2_nx ; core_r3  <= core_r3_nx ;
        core_r4  <= core_r4_nx ; core_r5  <= core_r5_nx ; core_r6  <= core_r6_nx ; core_r7  <= core_r7_nx ;
        core_r8  <= core_r8_nx ; core_r9  <= core_r9_nx ; core_r10 <= core_r10_nx; core_r11 <= core_r11_nx;
        core_r12 <= core_r12_nx; core_r13 <= core_r13_nx; core_r14 <= core_r14_nx; core_r15 <= core_r15_nx;
    end
end
always @(*) begin
    //default
        core_r0_nx  = core_r0 ; core_r1_nx  = core_r1 ; core_r2_nx  = core_r2 ; core_r3_nx  = core_r3 ;
        core_r4_nx  = core_r4 ; core_r5_nx  = core_r5 ; core_r6_nx  = core_r6 ; core_r7_nx  = core_r7 ;
        core_r8_nx  = core_r8 ; core_r9_nx  = core_r9 ; core_r10_nx = core_r10; core_r11_nx = core_r11;
        core_r12_nx = core_r12; core_r13_nx = core_r13; core_r14_nx = core_r14; core_r15_nx = core_r15;
    if(state == LOAD_CD1) begin
        case(inst_curr[8:5])
            4'd0 : core_r0_nx  = SRAM_dout_q;
            4'd1 : core_r1_nx  = SRAM_dout_q;
            4'd2 : core_r2_nx  = SRAM_dout_q;
            4'd3 : core_r3_nx  = SRAM_dout_q;
            4'd4 : core_r4_nx  = SRAM_dout_q;
            4'd5 : core_r5_nx  = SRAM_dout_q;
            4'd6 : core_r6_nx  = SRAM_dout_q;
            4'd7 : core_r7_nx  = SRAM_dout_q;
            4'd8 : core_r8_nx  = SRAM_dout_q;
            4'd9 : core_r9_nx  = SRAM_dout_q;
            4'd10: core_r10_nx = SRAM_dout_q;
            4'd11: core_r11_nx = SRAM_dout_q;
            4'd12: core_r12_nx = SRAM_dout_q;
            4'd13: core_r13_nx = SRAM_dout_q;
            4'd14: core_r14_nx = SRAM_dout_q;
            4'd15: core_r15_nx = SRAM_dout_q;
            default: core_r0_nx  = core_r0 ;
        endcase 
    end
    else if(state == SAVE && inst_curr[15:14]==2'b00) begin
        case(inst_curr[4:1])
            4'd0 : core_r0_nx  = exe_result;
            4'd1 : core_r1_nx  = exe_result;
            4'd2 : core_r2_nx  = exe_result;
            4'd3 : core_r3_nx  = exe_result;
            4'd4 : core_r4_nx  = exe_result;
            4'd5 : core_r5_nx  = exe_result;
            4'd6 : core_r6_nx  = exe_result;
            4'd7 : core_r7_nx  = exe_result;
            4'd8 : core_r8_nx  = exe_result;
            4'd9 : core_r9_nx  = exe_result;
            4'd10: core_r10_nx = exe_result;
            4'd11: core_r11_nx = exe_result;
            4'd12: core_r12_nx = exe_result;
            4'd13: core_r13_nx = exe_result;
            4'd14: core_r14_nx = exe_result;
            4'd15: core_r15_nx = exe_result;
            default: core_r0_nx  = core_r0 ;
        endcase
    end
end

//---output---//
//IO_stall
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) IO_stall <= 1'b1;
    else       IO_stall <= IO_stall_nx;
end
always @(*) begin
    if((state==IF0 && (inst_curr[15:14]==2'b10/*branch/jump*/ || inst_curr[15:13]==3'b010/*store*/)) || state==SAVE || state==LOAD_CD1) IO_stall_nx = 1'b0;
    else IO_stall_nx = 1'b1;
end
/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                              AXI                                    //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//----------------- AXI read address channel ----------------//
//---dram_r_addr---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) dram_r_addr <= 32'b0;
    else       dram_r_addr <= dram_r_addr_nx;
end
always @(*) begin
    //instruction miss
    if((state==IF0 || state==IF1) && (pc_2_addr[13:8] != cache_addr_inst)) begin
        dram_r_addr_nx = {18'b0, pc_2_addr[13:8], 8'b0, 32'b0};
    end
    //data miss
    else if(state==LOAD && inst_curr[15:13]==3'b011 && (load_store_addr[13:8] != cache_addr_data)) begin
        dram_r_addr_nx = {32'b0, 18'b0, load_store_addr[13:8], 8'b0};
    end
    else begin
        dram_r_addr_nx = dram_r_addr;
    end
end
assign araddr_m_inf = dram_r_addr;
//instruction
assign arvalid_m_inf[1]  = (state == WAIT_AR_READY_inst) ? 1'b1 : 1'b0;
assign arlen_m_inf[13:7] = 'd127;
//data
assign arvalid_m_inf[0]  = (state == WAIT_AR_READY_data) ? 1'b1 : 1'b0;
assign arlen_m_inf[6:0]  = 'd127;
//---fixed signal by spec---//
assign arid_m_inf = 'b0;
assign arsize_m_inf = 6'b100100;
assign arburst_m_inf = 4'b0101;
//----------------- AXI read data channel ----------------//
//instruction
assign rready_m_inf[1] = (state==DRAM_READ_inst) ? 'd1 : 'd0;
//data
assign rready_m_inf[0] = (state==DRAM_READ_data) ? 'd1 : 'd0;
//----------------- AXI write address channel ----------------//
//reg [31:0] dram_w_addr, dram_w_addr_nx;
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) dram_w_addr <= 32'b0;
    else       dram_w_addr <= dram_w_addr_nx;
end
always @(*) begin
    //store miss
    if(state==STORE) begin
        dram_w_addr_nx = {32'b0, load_store_addr};
    end
    else begin
        dram_w_addr_nx = dram_w_addr;
    end
end
assign awaddr_m_inf = dram_w_addr;
assign awvalid_m_inf = (state==WAIT_AW_READY) ? 1'b1 : 1'b0;
assign awlen_m_inf = 'd0;
//---fixed signal by spec---//
assign awid_m_inf = 'b0;
assign awsize_m_inf = 3'b100;
assign awburst_m_inf = 2'b01;
//----------------- AXI write data channel ----------------//
assign wdata_m_inf = (state==DRAM_WRITE) ? rt : 16'b0;
assign wvalid_m_inf = (state==DRAM_WRITE) ? 1'b1 : 1'b0;
assign wlast_m_inf = (state==DRAM_WRITE) ? 1'b1 : 1'b0;
//----------------- AXI write response channel ----------------//
assign bready_m_inf = (state==DRAM_WRITE) ? 1'b1 : 1'b0;

/////////////////////////////////////////////////////////////////////////
//                                                                     //
//                              SRAM                                   //
//                                                                     //
/////////////////////////////////////////////////////////////////////////
//---SRAM_dout_q---//
always @(posedge clk, negedge rst_n) begin
    if(!rst_n) SRAM_dout_q <= 16'b0;
    else       SRAM_dout_q <= SRAM_dout;
end
//---SRAM_addr---//
always @(*) begin
    //instruction miss
    if(state == DRAM_READ_inst && rvalid_m_inf[1]) begin
        SRAM_addr = {1'b1, read_count};
    end
    //data miss
    else if(state == DRAM_READ_data && rvalid_m_inf[0]) begin
        SRAM_addr = {1'b0, read_count};
    end

    //load hit
    else if(state==LOAD) begin
        SRAM_addr = {1'b0, load_store_addr[7:1]};
    end
    //store hit (Reg -> SRAM)
    else if(state==STORE && (load_store_addr[13:8] == cache_addr_data)) begin
        SRAM_addr = {1'b0, load_store_addr[7:1]};
    end

    //instruction fetch
    else if(state==IF0 || state==IF1 || state==SAVE || state==LOAD_CD1) begin
        SRAM_addr = {1'b1, pc_2_addr[7:1]};
    end

    else SRAM_addr = 'd0;
end
//---SRAM_din---//
always @(*) begin
    if(state == DRAM_READ_inst && rvalid_m_inf[1]) begin
        SRAM_din = rdata_m_inf[31:16];
    end
    else if(state == DRAM_READ_data && rvalid_m_inf[0]) begin
        SRAM_din = rdata_m_inf[15:0];
    end
    //store hit (Reg -> SRAM)   
    else if(state==STORE && (load_store_addr[13:8] == cache_addr_data)) begin
        SRAM_din = rt;
    end
    else SRAM_din = 'd0;
end
//---SRAM_web---//
always @(*) begin
    if((state == DRAM_READ_inst && rvalid_m_inf[1]) || 
       (state == DRAM_READ_data && rvalid_m_inf[0]) ||
       (state==STORE && (load_store_addr[13:8] == cache_addr_data))) begin
        SRAM_web = 1'b0; //write
    end

    else SRAM_web = 1'b1; //read
end

SRAM256X16 CACHE0 (/*address*/
                   .A0(SRAM_addr[0]), .A1(SRAM_addr[1]), .A2(SRAM_addr[2]), .A3(SRAM_addr[3]),
                   .A4(SRAM_addr[4]), .A5(SRAM_addr[5]), .A6(SRAM_addr[6]), .A7(SRAM_addr[7]), 
                   /*data_out*/
                   .DO0(SRAM_dout[0]),   .DO1(SRAM_dout[1]),   .DO2(SRAM_dout[2]),   .DO3(SRAM_dout[3]),
                   .DO4(SRAM_dout[4]),   .DO5(SRAM_dout[5]),   .DO6(SRAM_dout[6]),   .DO7(SRAM_dout[7]),
                   .DO8(SRAM_dout[8]),   .DO9(SRAM_dout[9]),   .DO10(SRAM_dout[10]), .DO11(SRAM_dout[11]),
                   .DO12(SRAM_dout[12]), .DO13(SRAM_dout[13]), .DO14(SRAM_dout[14]), .DO15(SRAM_dout[15]),
                   /*data in*/
                   .DI0(SRAM_din[0]),   .DI1(SRAM_din[1]),   .DI2(SRAM_din[2]),   .DI3(SRAM_din[3]),
                   .DI4(SRAM_din[4]),   .DI5(SRAM_din[5]),   .DI6(SRAM_din[6]),   .DI7(SRAM_din[7]),
                   .DI8(SRAM_din[8]),   .DI9(SRAM_din[9]),   .DI10(SRAM_din[10]), .DI11(SRAM_din[11]),
                   .DI12(SRAM_din[12]), .DI13(SRAM_din[13]), .DI14(SRAM_din[14]), .DI15(SRAM_din[15]),
                   /*control signal*/
                   .CK(clk), .WEB(SRAM_web), .OE(1'b1), .CS(1'b1));
endmodule