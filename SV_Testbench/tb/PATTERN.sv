// `include "../00_TESTBED/pseudo_DRAM.sv"
`include "Usertype.sv"

program automatic PATTERN(input clk, INF.PATTERN inf);
import usertype::*;
//================================================================
// parameters & integer
//================================================================
parameter DRAM_p_r = "../00_TESTBED/DRAM/dram.dat";
parameter MAX_CYCLE=1000;
parameter PATNUM = 6406;
parameter RAND_ACT_SEED = 87;

integer delay_to_nx_input;
integer rand_delay;
integer patcount;
//================================================================
// wire & registers 
//================================================================
//---DRAM---//
logic [7:0] golden_DRAM [((65536+12*256)-1):(65536+0)]; 
Player_Info player; //from DRAM
logic [17:0] dram_base_addr;

//---pattern output (Input Task)---//
Action action_out;
Training_Type type_out;
Mode mode_out;
Date date_out;
Player_No player_no_out;
Attribute monster_out [0:2];
Attribute MP_out [0:3];

//---golden---//
Warn_Msg golden_warn_msg;
logic golden_complete;
Player_Info golden_player;

//---calculation---//
logic [15:0] BS_min, BS_mid1, BS_mid2, BS_max;
logic [1:0]  BS_idx_min, BS_idx_mid1;

//================================================================
// class random
//================================================================

/**
 * Class representing a random action.
 */
class random_act;
    randc Action act_id;
    constraint range{
        act_id inside{Login, Level_Up, Battle, Use_Skill, Check_Inactive};
    }
    function void set_seed(int seed);
        this.srandom(seed);
    endfunction
endclass

//================================================================
// initial
//================================================================
initial $readmemh(DRAM_p_r, golden_DRAM);
initial begin
    Reset_Task;
    repeat(1) @(negedge clk);

    for(patcount=1; patcount<=PATNUM; patcount=patcount+1) begin
        Generate_Input_Task;
        Get_DRAM_Player_Task;

        Calculate_Golden_Task;

        Input_Task;
        Wait_Out_Valid_Task;

        Check_Ans_Task;

        delay_to_nx_input = $urandom_range(1,4);
        repeat(delay_to_nx_input) @(negedge clk);
    end
    $display("Congratulations");
    $finish;
end

//================================================================
// task
//================================================================

task Reset_Task;
    inf.rst_n = 1;
    force clk = 0;

    #(10);
    //---reset signals---//
    inf.rst_n = 0;

    inf.sel_action_valid = 0;
    inf.type_valid = 0;
    inf.mode_valid = 0;
    inf.date_valid = 0;
    inf.player_no_valid = 0;
    inf.monster_valid = 0;
    inf.MP_valid = 0;
    inf.D = 'bx;
    #(100);
    //--check signal reset in assertion---//
    inf.rst_n = 1;
    #(50);
    release clk;
endtask

task Generate_Input_Task;
    //---generate random action---//
    random_act rand_action = new();
    rand_action.set_seed(patcount + RAND_ACT_SEED);
    if(!rand_action.randomize()) begin
        $display("Error: random action generation failed");
        $finish;
    end
    //action_out = rand_action.act_id;
    if(patcount <= 201)       action_out = Login;
    else if(patcount <= 601)  action_out = (patcount%2==1)? Login : Level_Up;
    else if(patcount <= 1001) action_out = (patcount%2==1)? Login : Battle;
    else if(patcount <= 1401) action_out = (patcount%2==1)? Login : Use_Skill;
    else if(patcount <= 1801) action_out = (patcount%2==1)? Login : Check_Inactive;

    else if(patcount <= 2002) action_out = Level_Up;
    else if(patcount <= 2402) action_out = (patcount%2==1)? Level_Up : Battle;
    else if(patcount <= 2802) action_out = (patcount%2==1)? Level_Up : Use_Skill;
    else if(patcount <= 3202) action_out = (patcount%2==1)? Level_Up : Check_Inactive;

    else if(patcount <= 3403) action_out = Battle;
    else if(patcount <= 3803) action_out = (patcount%2==1)? Battle : Use_Skill;
    else if(patcount <= 4203) action_out = (patcount%2==1)? Battle : Check_Inactive;

    else if(patcount <= 4404) action_out = Use_Skill;
    else if(patcount <= 4805) action_out = (patcount%2==1)? Use_Skill : Check_Inactive;

    else if(patcount <= 5006) action_out = Check_Inactive;
    else                      action_out = Level_Up;

    //---generate other inputs---//
    case(action_out)
        Login, Check_Inactive: begin
            date_out.M = $urandom_range(1,12);
            case(date_out.M)
                2:        date_out.D = $urandom_range(1,28);
                4,6,9,11: date_out.D = $urandom_range(1,30);
                default:  date_out.D = $urandom_range(1,31);
            endcase
        end
        Level_Up: begin
            //type_out = Training_Type'($urandom_range(0,3));
            //mode_out = Mode'($urandom_range(0,2));
            if(patcount < 602) begin type_out = Type_A; mode_out = Easy; end
            else if(patcount <= 2002) begin type_out = Type_A; mode_out = Normal; end
            else if(patcount <= 2402) begin type_out = Type_A; mode_out = Hard; end
            else if(patcount <= 2802) begin type_out = Type_B; mode_out = Easy; end
            else if(patcount <= 3202) begin type_out = Type_B; mode_out = Normal; end
            else if(patcount <= 5206) begin type_out = Type_B; mode_out = Hard; end
            else if(patcount <= 5406) begin type_out = Type_C; mode_out = Easy; end
            else if(patcount <= 5606) begin type_out = Type_C; mode_out = Normal; end
            else if(patcount <= 5806) begin type_out = Type_C; mode_out = Hard; end
            else if(patcount <= 6006) begin type_out = Type_D; mode_out = Easy; end
            else if(patcount <= 6206) begin type_out = Type_D; mode_out = Normal; end
            else                      begin type_out = Type_D; mode_out = Hard; end

        end
        Battle: begin
            monster_out[0] = $urandom_range(0,65535);
            monster_out[1] = $urandom_range(0,65535);
            monster_out[2] = $urandom_range(0,65535);
        end
        Use_Skill: begin
            MP_out[0] = $urandom_range(0,65535);
            MP_out[1] = $urandom_range(0,65535);
            MP_out[2] = $urandom_range(0,65535);
            MP_out[3] = $urandom_range(0,65535);
        end
    endcase
    player_no_out = $urandom_range(0,255);
endtask

task Get_DRAM_Player_Task;
    dram_base_addr = 65536 + player_no_out * 12;
    player.MP      = {golden_DRAM[dram_base_addr + 1], golden_DRAM[dram_base_addr + 0]};
    player.Exp     = {golden_DRAM[dram_base_addr + 3], golden_DRAM[dram_base_addr + 2]};
    player.Defense = {golden_DRAM[dram_base_addr + 5], golden_DRAM[dram_base_addr + 4]};
    player.Attack  = {golden_DRAM[dram_base_addr + 7], golden_DRAM[dram_base_addr + 6]};
    player.D       =  golden_DRAM[dram_base_addr + 8];
    player.M       =  golden_DRAM[dram_base_addr + 9];
    player.HP      = {golden_DRAM[dram_base_addr + 11], golden_DRAM[dram_base_addr + 10]};
endtask

task Calculate_Golden_Task;
    golden_complete = 1;
    golden_warn_msg = No_Warn;
    golden_player = player;

    case(action_out)
        Login: Calculate_Login_Task;
        Level_Up: Calculate_Level_Up_Task;
        Battle: Calculate_Battle_Task;
        Use_Skill: Calculate_Use_Skill_Task;
        Check_Inactive: Calculate_Check_Inactive_Task;
    endcase

    Update_Golden_DRAM_Task;
endtask

task Input_Task;
    //---initialize signals---//
    inf.sel_action_valid = 0;
    inf.type_valid = 0;
    inf.mode_valid = 0;
    inf.date_valid = 0;
    inf.player_no_valid = 0;
    inf.monster_valid = 0;
    inf.MP_valid = 0;
    inf.D = 'bx;

    //---action---//
    inf.sel_action_valid = 1;
    inf.D.d_act[0] = action_out;
    @(negedge clk);
    inf.sel_action_valid = 0;
    inf.D = 'bx;

    rand_delay = $urandom_range(0,3);
    repeat(rand_delay) @(negedge clk);

    //---other inputs---//
    case(action_out)
        Login, Check_Inactive: begin
            inf.date_valid = 1;
            inf.D.d_date = date_out;
            @(negedge clk);
            inf.date_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.player_no_valid = 1;
            inf.D.d_player_no = player_no_out;
            @(negedge clk);
            inf.player_no_valid = 0;
            inf.D = 'bx;
        end
        Level_Up: begin
            inf.type_valid = 1;
            inf.D.d_type = type_out;
            @(negedge clk);
            inf.type_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.mode_valid = 1;
            inf.D.d_mode = mode_out;
            @(negedge clk);
            inf.mode_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.player_no_valid = 1;
            inf.D.d_player_no = player_no_out;
            @(negedge clk);
            inf.player_no_valid = 0;
            inf.D = 'bx;
        end
        Use_Skill: begin
            inf.player_no_valid = 1;
            inf.D.d_player_no = player_no_out;
            @(negedge clk);
            inf.player_no_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.MP_valid = 1;
            inf.D.d_attribute = MP_out[0];
            @(negedge clk);
            inf.MP_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.MP_valid = 1;
            inf.D.d_attribute = MP_out[1];
            @(negedge clk);
            inf.MP_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);
            
            inf.MP_valid = 1;
            inf.D.d_attribute = MP_out[2];
            @(negedge clk);
            inf.MP_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.MP_valid = 1;
            inf.D.d_attribute = MP_out[3];
            @(negedge clk);
            inf.MP_valid = 0;
            inf.D = 'bx;
        end
        Battle: begin
            inf.player_no_valid = 1;
            inf.D.d_player_no = player_no_out;
            @(negedge clk);
            inf.player_no_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.monster_valid = 1;
            inf.D.d_attribute = monster_out[0];
            @(negedge clk);
            inf.monster_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.monster_valid = 1;
            inf.D.d_attribute = monster_out[1];
            @(negedge clk);
            inf.monster_valid = 0;
            inf.D = 'bx;

            rand_delay = $urandom_range(0,3);
            repeat(rand_delay) @(negedge clk);

            inf.monster_valid = 1;
            inf.D.d_attribute = monster_out[2];
            @(negedge clk);
            inf.monster_valid = 0;
            inf.D = 'bx;
        end
    endcase
endtask

task Wait_Out_Valid_Task;
    while(inf.out_valid !== 1) begin
        @(negedge clk);
    end
endtask

task Check_Ans_Task;
    if(inf.warn_msg !== golden_warn_msg) begin
        $display("Wrong Answer");
        //$display("             Expected warn_msg: %s", golden_warn_msg.name());
        //$display("             Your warn_msg    : %s", inf.warn_msg.name());
        //dis_og_player;
        //dis_golden_player;
        $finish;
    end
    if(inf.complete !== golden_complete) begin
        $display("Wrong Answer");
        //$display("             Expected complete: %0b", golden_complete);
        //$display("             Your complete    : %0b", inf.complete);
        $finish;
    end
endtask

//================================================================
// Calculate_Golden_Task --- Sub Tasks
//================================================================
task Calculate_Login_Task;
    int current_login_days = date_2_days(date_out.M, date_out.D);
    int last_login_days = date_2_days(player.M, player.D);

    if((current_login_days==last_login_days+1) || (last_login_days==365&&current_login_days==1)) begin
        if(player.Exp > 65023) begin
            golden_player.Exp = 65535;
            golden_warn_msg = Saturation_Warn;
            golden_complete = 0;
        end
        else golden_player.Exp = player.Exp + 512;

        if(player.MP > 64511) begin
            golden_player.MP = 65535;
            golden_warn_msg = Saturation_Warn;
            golden_complete = 0;
        end
        else golden_player.MP = player.MP + 1024;
    end
    golden_player.M = date_out.M;
    golden_player.D = date_out.D;
endtask

task Calculate_Level_Up_Task;
    int deltai_MP, deltai_HP, deltai_Attack, deltai_Defense;
    int deltaf_MP, deltaf_HP, deltaf_Attack, deltaf_Defense;
    int MP_final, HP_final, Attack_final, Defense_final;
    //---type A---//
    int delta_type_A = (player.MP + player.HP + player.Attack + player.Defense) /8;
    //---type D---//
    int delta_type_D_MP = 3000 + ((65535 - player.MP)>>4);
    int delta_type_D_HP = 3000 + ((65535 - player.HP)>>4);
    int delta_type_D_Attack = 3000 + ((65535 - player.Attack)>>4);
    int delta_type_D_Defense = 3000 + ((65535 - player.Defense)>>4);

    //get delta i
    case(type_out)
        Type_A: begin
            deltai_MP      = delta_type_A;
            deltai_HP      = delta_type_A;
            deltai_Attack  = delta_type_A;
            deltai_Defense = delta_type_A;
        end
        Type_B: begin
            Bitonic_Sort_Task(
                //input
                player.MP, player.HP, player.Attack, player.Defense,
                //output
                BS_min, BS_mid1, BS_mid2, BS_max,
                BS_idx_min, BS_idx_mid1
            );
            deltai_MP=0; deltai_HP=0; deltai_Attack=0; deltai_Defense=0;
            case(BS_idx_min)
                0: deltai_MP      = BS_mid2 - BS_min;
                1: deltai_HP      = BS_mid2 - BS_min;
                2: deltai_Attack  = BS_mid2 - BS_min;
                3: deltai_Defense = BS_mid2 - BS_min;
            endcase
            case(BS_idx_mid1)
                0: deltai_MP      = BS_max - BS_mid1;
                1: deltai_HP      = BS_max - BS_mid1;
                2: deltai_Attack  = BS_max - BS_mid1;
                3: deltai_Defense = BS_max - BS_mid1;
            endcase
        end
        Type_C: begin
            deltai_MP      = (player.MP < 16383)? 16383-player.MP : 0;
            deltai_HP      = (player.HP < 16383)? 16383-player.HP : 0;
            deltai_Attack  = (player.Attack < 16383)? 16383-player.Attack : 0;
            deltai_Defense = (player.Defense < 16383)? 16383-player.Defense : 0;
        end
        Type_D: begin
            deltai_MP      = (delta_type_D_MP < 5047)? delta_type_D_MP : 5047;
            deltai_HP      = (delta_type_D_HP < 5047)? delta_type_D_HP : 5047;
            deltai_Attack  = (delta_type_D_Attack < 5047)? delta_type_D_Attack : 5047;
            deltai_Defense = (delta_type_D_Defense < 5047)? delta_type_D_Defense : 5047;
        end
    endcase

    //get delta f
    case(mode_out)
        Easy: begin
            deltaf_MP      = deltai_MP - (deltai_MP/4);
            deltaf_HP      = deltai_HP - (deltai_HP/4);
            deltaf_Attack  = deltai_Attack - (deltai_Attack/4);
            deltaf_Defense = deltai_Defense - (deltai_Defense/4);
        end
        Normal: begin
            deltaf_MP      = deltai_MP;
            deltaf_HP      = deltai_HP;
            deltaf_Attack  = deltai_Attack;
            deltaf_Defense = deltai_Defense;
        end
        Hard: begin
            deltaf_MP      = deltai_MP + (deltai_MP/4);
            deltaf_HP      = deltai_HP + (deltai_HP/4);
            deltaf_Attack  = deltai_Attack + (deltai_Attack/4);
            deltaf_Defense = deltai_Defense + (deltai_Defense/4);
        end
    endcase

    MP_final = player.MP + deltaf_MP;
    HP_final = player.HP + deltaf_HP;
    Attack_final = player.Attack + deltaf_Attack;
    Defense_final = player.Defense + deltaf_Defense;

    if(MP_final > 65535) begin
        golden_player.MP = 65535;
        golden_warn_msg = Saturation_Warn;
        golden_complete = 0;
    end
    else golden_player.MP = MP_final;

    if(HP_final > 65535) begin
        golden_player.HP = 65535;
        golden_warn_msg = Saturation_Warn;
        golden_complete = 0;
    end
    else golden_player.HP = HP_final;

    if(Attack_final > 65535) begin
        golden_player.Attack = 65535;
        golden_warn_msg = Saturation_Warn;
        golden_complete = 0;
    end
    else golden_player.Attack = Attack_final;

    if(Defense_final > 65535) begin
        golden_player.Defense = 65535;
        golden_warn_msg = Saturation_Warn;
        golden_complete = 0;
    end
    else golden_player.Defense = Defense_final;

    if((mode_out==Easy   && player.Exp < 4095) || 
        (mode_out==Normal && player.Exp < 16383) ||
        (mode_out==Hard   && player.Exp < 32767)) begin
        golden_warn_msg = Exp_Warn;
        golden_complete = 0;
        golden_player = player;
    end
endtask

task Calculate_Battle_Task;
    int player_HP_temp, monster_HP_temp;
    if(monster_out[0] > player.Defense) begin
        if(player.HP > (monster_out[0] - player.Defense)) begin
            player_HP_temp = player.HP - (monster_out[0] - player.Defense);
        end
        else player_HP_temp = 16'd0;
    end
    else player_HP_temp = player.HP;
    if(player.Attack > monster_out[1]) begin
        if(monster_out[2] > (player.Attack - monster_out[1])) begin
            monster_HP_temp = monster_out[2] - (player.Attack - monster_out[1]);
        end
        else monster_HP_temp = 16'd0;
    end
    else monster_HP_temp = monster_out[2];

    if(player_HP_temp > 0 && monster_HP_temp<=0) begin
        if(player.Exp > 63487) begin
            golden_player.Exp = 65535;
            golden_warn_msg = Saturation_Warn;
            golden_complete = 0;
        end
        else begin
            golden_player.Exp = player.Exp + 2048;
        end

        if(player.MP > 63487) begin
            golden_player.MP = 65535;
            golden_warn_msg = Saturation_Warn;
            golden_complete = 0;
        end
        else begin
            golden_player.MP = player.MP + 2048;
        end
        golden_player.HP  = player_HP_temp;
    end
    else if(player_HP_temp <= 0) begin
        if(player.Exp < 2048) begin
            golden_player.Exp = 0;
            golden_complete = 0;
            golden_warn_msg = Saturation_Warn;
        end
        else begin
            golden_player.Exp = player.Exp - 2048;
        end
        if(player.Attack < 2048) begin
            golden_player.Attack = 0;
            golden_complete = 0;
            golden_warn_msg = Saturation_Warn;
        end
        else begin
            golden_player.Attack = player.Attack - 2048;
        end
        if(player.Defense < 2048) begin
            golden_player.Defense = 0;
            golden_complete = 0;
            golden_warn_msg = Saturation_Warn;
        end
        else begin
            golden_player.Defense = player.Defense - 2048;
        end
        golden_player.HP = 0;
    end
    else if(player_HP_temp > 0 && monster_HP_temp > 0) begin
        golden_player.HP = player_HP_temp;
    end

    if(player.HP == 0) begin
        golden_warn_msg = HP_Warn;
        golden_complete = 0;
        golden_player = player;
    end
endtask

task Calculate_Use_Skill_Task;
    int BS_sum4, BS_sum3, BS_sum2;
    Bitonic_Sort_Task(
        //input
        MP_out[0], MP_out[1], MP_out[2], MP_out[3],
        //output
        BS_min, BS_mid1, BS_mid2, BS_max,
        BS_idx_min, BS_idx_mid1
    );
    BS_sum4 = BS_min + BS_mid1 + BS_mid2 + BS_max;
    BS_sum3 = BS_min + BS_mid1 + BS_mid2;
    BS_sum2 = BS_min + BS_mid1;
    if(player.MP < BS_min) begin
        golden_warn_msg = MP_Warn;
        golden_complete = 0;
    end
    else begin
        if(player.MP >= BS_sum4) begin
            golden_player.MP = player.MP - BS_sum4;
        end
        else if(player.MP >= BS_sum3) begin
            golden_player.MP = player.MP - BS_sum3;
        end
        else if(player.MP >= BS_sum2) begin
            golden_player.MP = player.MP - BS_sum2;
        end
        else if(player.MP >= BS_min) begin
            golden_player.MP = player.MP - BS_min;
        end
    end
endtask

task Calculate_Check_Inactive_Task;
    int current_login_days = date_2_days(date_out.M, date_out.D);
    int last_login_days = date_2_days(player.M, player.D);
    if(current_login_days >= last_login_days) begin
        if((current_login_days-last_login_days) > 90) begin
            golden_warn_msg = Date_Warn;
            golden_complete = 0;
        end
    end
    else begin
        if((current_login_days + 365 - last_login_days) > 90) begin
            golden_warn_msg = Date_Warn;
            golden_complete = 0;
        end
    end
endtask

task Update_Golden_DRAM_Task;
    dram_base_addr = 65536 + player_no_out * 12;
    golden_DRAM[dram_base_addr+0] = golden_player.MP[7:0];
    golden_DRAM[dram_base_addr+1] = golden_player.MP[15:8];

    golden_DRAM[dram_base_addr+2] = golden_player.Exp[7:0];
    golden_DRAM[dram_base_addr+3] = golden_player.Exp[15:8];
    golden_DRAM[dram_base_addr+4] = golden_player.Defense[7:0];
    golden_DRAM[dram_base_addr+5] = golden_player.Defense[15:8];

    golden_DRAM[dram_base_addr+6] = golden_player.Attack[7:0];
    golden_DRAM[dram_base_addr+7] = golden_player.Attack[15:8];

    golden_DRAM[dram_base_addr+8] = {3'b0, golden_player.D};
    golden_DRAM[dram_base_addr+9] = {4'b0, golden_player.M};

    golden_DRAM[dram_base_addr+10] = golden_player.HP[7:0];
    golden_DRAM[dram_base_addr+11] = golden_player.HP[15:8];
endtask
//================================================================
// functions, functional tasks
//================================================================
function int date_2_days(Month M, Day D);
    int days;
    case(M)
        1: days = D;
        2: days = 31 + D;
        3: days = 59 + D;
        4: days = 90 + D;
        5: days = 120 + D;
        6: days = 151 + D;
        7: days = 181 + D;
        8: days = 212 + D;
        9: days = 243 + D;
        10: days = 273 + D;
        11: days = 304 + D;
        12: days = 334 + D;
    endcase
    return days;
endfunction
//================================================================
task Bitonic_Sort_Task (
    //input
    input logic [15:0] A, B, C, D,
    //output
    output logic [15:0] sort_min, sort_mid1, sort_mid2, sort_max,
    output logic [1:0]  idx_min, idx_mid1
);
    //==============================================//
    //              logic declaration               //
    // ============================================ //
    //---value---//
    logic [15:0] A_s0, B_s0, C_s0, D_s0;
    logic [15:0] A_s1, B_s1, C_s1, D_s1;
    logic [15:0] A_s2, B_s2, C_s2, D_s2;

    //---index---//
    logic [1:0] A_idx_s0, B_idx_s0, C_idx_s0, D_idx_s0;
    logic [1:0] A_idx_s1, B_idx_s1, C_idx_s1, D_idx_s1;
    logic [1:0] A_idx_s2, B_idx_s2;

    logic comp_s00, comp_s01;
    logic comp_s10, comp_s11;
    logic comp_s20, comp_s21;
    //==============================================//
    //                   DESIGN                     //
    // ============================================ //
    //---stage 0---//
    comp_s00 = (B >= A);
    comp_s01 = (C > D);

    {A_s0, B_s0} = (comp_s00)? {B, A} : {A, B};
    {C_s0, D_s0} = (comp_s01)? {D, C} : {C, D};

    {A_idx_s0, B_idx_s0} = (comp_s00)? {2'd1, 2'd0} : {2'd0, 2'd1};
    {C_idx_s0, D_idx_s0} = (comp_s01)? {2'd3, 2'd2} : {2'd2, 2'd3};

    //---stage 1---//
    comp_s10 = ({A_s0, A_idx_s0} > {C_s0, C_idx_s0});
    comp_s11 = ({B_s0, B_idx_s0} > {D_s0, D_idx_s0});
    {A_s1, C_s1} = (comp_s10)? {C_s0, A_s0} : {A_s0, C_s0};
    {B_s1, D_s1} = (comp_s11)? {D_s0, B_s0} : {B_s0, D_s0};

    {A_idx_s1, C_idx_s1} = (comp_s10)? {C_idx_s0, A_idx_s0} : {A_idx_s0, C_idx_s0};
    {B_idx_s1, D_idx_s1} = (comp_s11)? {D_idx_s0, B_idx_s0} : {B_idx_s0, D_idx_s0};

    //---stage 2---//
    comp_s20 = ({A_s1, A_idx_s1} > {B_s1, B_idx_s1});
    comp_s21 = ({C_s1, C_idx_s1} > {D_s1, D_idx_s1});
    {A_s2, B_s2} = (comp_s20)? {B_s1, A_s1} : {A_s1, B_s1};
    {C_s2, D_s2} = (comp_s21)? {D_s1, C_s1} : {C_s1, D_s1};

    {A_idx_s2, B_idx_s2} = (comp_s20)? {B_idx_s1, A_idx_s1} : {A_idx_s1, B_idx_s1};
    //---output---//
    sort_min  = A_s2;
    sort_mid1 = B_s2;
    sort_mid2 = C_s2;
    sort_max  = D_s2;

    idx_min  = A_idx_s2;
    idx_mid1 = B_idx_s2;
endtask

endprogram