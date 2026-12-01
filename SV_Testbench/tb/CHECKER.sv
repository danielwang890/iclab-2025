`include "Usertype.sv"
module Checker(input clk, INF.CHECKER inf);
import usertype::*;


class Type_and_mode;
    Training_Type f_type;
    Mode f_mode;
endclass

Type_and_mode fm_info = new();

//================================================================
// Coverage
//================================================================
Training_Type train_type_reg;
always @(posedge clk iff inf.type_valid) begin
    train_type_reg = inf.D.d_type[0]; 
end

covergroup Spec1_Spec2_Spec3_cg @(posedge clk iff inf.mode_valid);
    option.name = "Spec1_Spec2_Spec3_cg";
    option.at_least = 200;
    //option.goal = 200;
    Spec1_cp: coverpoint train_type_reg {
        //option.at_least = 200;
        bins train_type_b [] = {Type_A, Type_B, Type_C, Type_D};
    }
    Spec2_cp: coverpoint inf.D.d_mode[0] {
        //option.at_least = 200;
        bins mode_b [] = {Easy, Normal, Hard};
    }
    Spec3_cross: cross Spec1_cp, Spec2_cp;
endgroup

covergroup Spec4_cg @(posedge clk iff inf.player_no_valid);
    option.name = "Spec4_cg";
    Spec4_cp: coverpoint inf.D.d_player_no[0] {
        option.auto_bin_max = 256;
        option.at_least = 2;
    }
endgroup

covergroup Spec5_cg @(posedge clk iff inf.sel_action_valid);
    option.name = "Spec5_cg";
    Spec5_cp: coverpoint inf.D.d_act[0] {
        option.at_least = 200;
        bins action_b [] = ([Login:Check_Inactive] => [Login:Check_Inactive]);
    }
endgroup

covergroup Spec6_cg @(posedge clk iff inf.MP_valid);
    option.name = "Spec6_cg";
    Spec6_cp: coverpoint inf.D.d_attribute[0] {
        option.auto_bin_max = 32;
        option.at_least = 1;
    }
endgroup

covergroup Spec7_cg @(posedge clk iff inf.out_valid);
    option.name = "Spec7_cg";
    Spec7_cp: coverpoint inf.warn_msg {
        option.at_least = 20;
        bins warn_msg_b [] = {No_Warn, Date_Warn, Exp_Warn, HP_Warn, MP_Warn, Saturation_Warn};
    }
endgroup

Spec1_Spec2_Spec3_cg Spec1_Spec2_Spec3_cg_inst = new();
Spec4_cg Spec4_cg_inst = new();
Spec5_cg Spec5_cg_inst = new();
Spec6_cg Spec6_cg_inst = new();
Spec7_cg Spec7_cg_inst = new();

//================================================================
// Assertions
//================================================================

property Spec1_rst;
    @(posedge inf.rst_n) 1 |-> @(posedge clk) 
    (inf.out_valid === 0 && inf.warn_msg  === 0 && inf.complete  === 0 &&
     inf.AR_VALID  === 0 && inf.AR_ADDR   === 0 && inf.R_READY   === 0 &&
     inf.AW_VALID  === 0 && inf.AW_ADDR   === 0 && inf.W_VALID   === 0 &&
     inf.W_DATA    === 0 && inf.B_READY   === 0);
endproperty

sequence Login_seq;
    (inf.sel_action_valid && inf.D.d_act[0] == Login);
endsequence: Login_seq
sequence Login_input_seq;
    (##[0:3] inf.date_valid ##[1:4] inf.player_no_valid);
endsequence: Login_input_seq

sequence Level_Up_seq;
    (inf.sel_action_valid && inf.D.d_act[0] == Level_Up);
endsequence: Level_Up_seq
sequence Level_Up_input_seq;
    (##[0:3] inf.type_valid ##[1:4] inf.mode_valid ##[1:4] inf.player_no_valid);
endsequence: Level_Up_input_seq

sequence Battle_seq;
    (inf.sel_action_valid && inf.D.d_act[0] == Battle);
endsequence: Battle_seq
sequence Battle_input_seq;
    (##[0:3] inf.player_no_valid ##[1:4] inf.monster_valid ##[1:4] inf.monster_valid ##[1:4] inf.monster_valid);
endsequence: Battle_input_seq

sequence Use_Skill_seq;
    (inf.sel_action_valid && inf.D.d_act[0] == Use_Skill);
endsequence: Use_Skill_seq
sequence Use_Skill_input_seq;
    (##[0:3] inf.player_no_valid ##[1:4] inf.MP_valid ##[1:4] inf.MP_valid ##[1:4] inf.MP_valid ##[1:4] inf.MP_valid);
endsequence: Use_Skill_input_seq

sequence Check_Inactive_seq;
    (inf.sel_action_valid && inf.D.d_act[0] == Check_Inactive);
endsequence: Check_Inactive_seq
sequence Check_Inactive_input_seq;
    (##[0:3] inf.date_valid ##[1:4] inf.player_no_valid);
endsequence: Check_Inactive_input_seq

property Spec2_Login;
    @(posedge clk) (Login_seq) ##1 (Login_input_seq) |-> ##[1:999] inf.out_valid;
endproperty
property Spec2_Level_Up;
    @(posedge clk) (Level_Up_seq) ##1 (Level_Up_input_seq) |-> ##[1:999] inf.out_valid;
endproperty
property Spec2_Battle;
    @(posedge clk) (Battle_seq) ##1 (Battle_input_seq) |-> ##[1:999] inf.out_valid;
endproperty
property Spec2_Use_Skill;
    @(posedge clk) (Use_Skill_seq) ##1 (Use_Skill_input_seq) |-> ##[1:999] inf.out_valid;
endproperty
property Spec2_Check_Inactive;
    @(posedge clk) (Check_Inactive_seq) ##1 (Check_Inactive_input_seq) |-> ##[1:999] inf.out_valid;
endproperty

property Spec3_wrn_msg;
    @(negedge clk) ((inf.out_valid===1) && (inf.complete===1)) |-> inf.warn_msg===No_Warn; 
endproperty

property Spec4_Login;
    @(posedge clk) (Login_seq) |=> (Login_input_seq);
endproperty
property Spec4_Level_Up;
    @(posedge clk) (Level_Up_seq) |=> (Level_Up_input_seq);
endproperty
property Spec4_Battle;
    @(posedge clk) (Battle_seq) |=> (Battle_input_seq);
endproperty
property Spec4_Use_Skill;
    @(posedge clk) (Use_Skill_seq) |=> (Use_Skill_input_seq);
endproperty
property Spec4_Check_Inactive;
    @(posedge clk) (Check_Inactive_seq) |=> (Check_Inactive_input_seq);
endproperty

property Spec5_sel_action;
    @(posedge clk) (inf.sel_action_valid===1) |-> (inf.type_valid===0 && inf.mode_valid===0 && inf.date_valid===0 && 
                                                   inf.player_no_valid===0 && inf.monster_valid===0 && inf.MP_valid===0);
endproperty
property Spec5_type;
    @(posedge clk) (inf.type_valid===1) |-> (inf.sel_action_valid===0 && inf.mode_valid===0 && inf.date_valid===0 && 
                                             inf.player_no_valid===0 && inf.monster_valid===0 && inf.MP_valid===0);
endproperty
property Spec5_date;
    @(posedge clk) (inf.date_valid===1) |-> (inf.sel_action_valid===0 && inf.type_valid===0 && inf.mode_valid===0 && 
                                             inf.player_no_valid===0 && inf.monster_valid===0 && inf.MP_valid===0);
endproperty
property Spec5_player_no;
    @(posedge clk) (inf.player_no_valid===1) |-> (inf.sel_action_valid===0 && inf.type_valid===0 && inf.mode_valid===0 && 
                                                 inf.date_valid===0 && inf.monster_valid===0 && inf.MP_valid===0);
endproperty
property Spec5_monster;
    @(posedge clk) (inf.monster_valid===1) |-> (inf.sel_action_valid===0 && inf.type_valid===0 && inf.mode_valid===0 && 
                                                inf.date_valid===0 && inf.player_no_valid===0 && inf.MP_valid===0);
endproperty
property Spec5_MP;
    @(posedge clk) (inf.MP_valid===1) |-> (inf.sel_action_valid===0 && inf.type_valid===0 && inf.mode_valid===0 && 
                                           inf.date_valid===0 && inf.player_no_valid===0 && inf.monster_valid===0);
endproperty

property Spec6_out_valid;
    @(posedge clk) (inf.out_valid===1) |=> (inf.out_valid===0);
endproperty

property Spec7_nx_operation;
    @(posedge clk) (inf.out_valid===1) |-> ##[1:4] inf.sel_action_valid;
endproperty

property Spec8_month;
    @(posedge clk) (inf.date_valid===1) |-> inf.D.d_date[0].M inside {[1:12]}; 
endproperty

property Spec8_day31;
    @(posedge clk) ((inf.date_valid===1) && 
                    (inf.D.d_date[0].M===1 || inf.D.d_date[0].M===3 ||
                     inf.D.d_date[0].M===5 || inf.D.d_date[0].M===7 ||
                     inf.D.d_date[0].M===8 || inf.D.d_date[0].M===10 ||
                     inf.D.d_date[0].M===12)) |-> inf.D.d_date[0].D inside {[1:31]}; 
endproperty

property Spec8_day30;
    @(posedge clk) ((inf.date_valid===1) && 
                    (inf.D.d_date[0].M===4 || inf.D.d_date[0].M===6 ||
                     inf.D.d_date[0].M===9 || inf.D.d_date[0].M===11)) |-> inf.D.d_date[0].D inside {[1:30]}; 
endproperty

property Spec8_day28;
    @(posedge clk) ((inf.date_valid===1) && (inf.D.d_date[0].M===2)) |-> inf.D.d_date[0].D inside {[1:28]}; 
endproperty

property Spec9_AR;
    @(posedge clk) (inf.AR_VALID===1) |-> (inf.AW_VALID===0);
endproperty
property Spec9_AW;
    @(posedge clk) (inf.AW_VALID===1) |-> (inf.AR_VALID===0);
endproperty

assert property(Spec1_rst)               else $fatal(1, "Assertion 1 is violated");

assert property(Spec2_Login)             else $fatal(1, "Assertion 2 is violated");
assert property(Spec2_Level_Up)          else $fatal(1, "Assertion 2 is violated");
assert property(Spec2_Battle)            else $fatal(1, "Assertion 2 is violated");
assert property(Spec2_Use_Skill)         else $fatal(1, "Assertion 2 is violated");
assert property(Spec2_Check_Inactive)    else $fatal(1, "Assertion 2 is violated");
assert property(Spec3_wrn_msg)           else $fatal(1, "Assertion 3 is violated");

assert property(Spec4_Login)             else $fatal(1, "Assertion 4 is violated");
assert property(Spec4_Level_Up)          else $fatal(1, "Assertion 4 is violated");
assert property(Spec4_Battle)            else $fatal(1, "Assertion 4 is violated");
assert property(Spec4_Use_Skill)         else $fatal(1, "Assertion 4 is violated");
assert property(Spec4_Check_Inactive)    else $fatal(1, "Assertion 4 is violated");

assert property(Spec5_sel_action)        else $fatal(1, "Assertion 5 is violated");
assert property(Spec5_type)              else $fatal(1, "Assertion 5 is violated");
assert property(Spec5_date)              else $fatal(1, "Assertion 5 is violated");
assert property(Spec5_player_no)         else $fatal(1, "Assertion 5 is violated");
assert property(Spec5_monster)           else $fatal(1, "Assertion 5 is violated");
assert property(Spec5_MP)                else $fatal(1, "Assertion 5 is violated");
assert property(Spec6_out_valid)         else $fatal(1, "Assertion 6 is violated");

assert property(Spec7_nx_operation)      else $fatal(1, "Assertion 7 is violated");

assert property(Spec8_month)             else $fatal(1, "Assertion 8 is violated");
assert property(Spec8_day31)             else $fatal(1, "Assertion 8 is violated");
assert property(Spec8_day30)             else $fatal(1, "Assertion 8 is violated");
assert property(Spec8_day28)             else $fatal(1, "Assertion 8 is violated");

assert property(Spec9_AR)                else $fatal(1, "Assertion 9 is violated");
assert property(Spec9_AW)                else $fatal(1, "Assertion 9 is violated");
endmodule