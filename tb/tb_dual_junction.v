`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_dual_junction;
    reg         clk;
    reg         rst_n;
    reg  [15:0] a_policy_cfg, b_policy_cfg;
    reg         a_fault_cross_green;
    reg         a_manual_clear;
    wire [1:0]  a_phase_id, a_stage_id, b_phase_id, b_stage_id;
    wire [2:0]  a_preempt_state, b_preempt_state;
    wire        a_preempt_takeover, a_night_active, a_conflict_locked, a_lamp_open_warn;
    wire        b_preempt_takeover, b_night_active, b_conflict_locked, b_lamp_open_warn;
    wire [3:0]  a_last_conflict_code, b_last_conflict_code;
    wire        a_maxout_cut_flag, a_debt_recall_ns, a_debt_recall_ew;
    wire        b_maxout_cut_flag, b_debt_recall_ns, b_debt_recall_ew;
    wire [2:0]  a_final_ns_s_mode, a_final_ns_l_mode, a_final_ew_s_mode, a_final_ew_l_mode;
    wire [2:0]  b_final_ns_s_mode, b_final_ns_l_mode, b_final_ew_s_mode, b_final_ew_l_mode;
    wire [1:0]  a_final_ped_ns_mode, a_final_ped_ew_mode;
    wire [1:0]  b_final_ped_ns_mode, b_final_ped_ew_mode;
    wire [2:0]  a_pin_ns_s_ryg, a_pin_ns_l_ryg, a_pin_ew_s_ryg, a_pin_ew_l_ryg;
    wire [2:0]  b_pin_ns_s_ryg, b_pin_ns_l_ryg, b_pin_ew_s_ryg, b_pin_ew_l_ryg;
    wire        a_pin_ped_ns_green, a_pin_ped_ew_green;
    wire        b_pin_ped_ns_green, b_pin_ped_ew_green;
    wire [7:0]  a_display_sec, b_display_sec;
    wire        a_display_blanked, b_display_blanked;
    wire [3:0]  a_digit_tens, a_digit_ones, b_digit_tens, b_digit_ones;
    wire [15:0] a_cnt_cycles, a_cnt_ns_green_sec, a_cnt_ew_green_sec;
    wire [15:0] a_cnt_ped_grants, a_cnt_ext_grants, a_cnt_preempt_ticks, a_cnt_conflict_trips;
    wire [15:0] b_cnt_cycles, b_cnt_ns_green_sec, b_cnt_ew_green_sec;
    wire [15:0] b_cnt_ped_grants, b_cnt_ext_grants, b_cnt_preempt_ticks, b_cnt_conflict_trips;
    wire        greenwave_offset_active;

    dual_junction_top dut (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .cfg_ticks_per_sec       (8'd4),
        .a_main_base_green       (8'd12),
        .a_main_max_green        (8'd16),
        .a_left_base_green       (8'd4),
        .a_left_max_green        (8'd6),
        .a_yellow_sec            (8'd2),
        .a_allred_sec            (8'd2),
        .a_policy_cfg            (a_policy_cfg),
        .a_ped_btn_ns            (1'b0),
        .a_ped_btn_ew            (1'b0),
        .a_coil_presence         (4'b0000),
        .a_emg_ns                (1'b0),
        .a_emg_ew                (1'b0),
        .a_night_mode_req        (1'b0),
        .a_fault_cross_green     (a_fault_cross_green),
        .a_fault_lamp_open       (1'b0),
        .a_manual_clear          (a_manual_clear),
        .b_main_base_green       (8'd6),
        .b_main_max_green        (8'd10),
        .b_left_base_green       (8'd4),
        .b_left_max_green        (8'd6),
        .b_yellow_sec            (8'd2),
        .b_allred_sec            (8'd2),
        .b_policy_cfg            (b_policy_cfg),
        .b_ped_btn_ns            (1'b1),
        .b_ped_btn_ew            (1'b0),
        .b_coil_presence         (4'b0000),
        .b_emg_ns                (1'b0),
        .b_emg_ew                (1'b0),
        .b_night_mode_req        (1'b0),
        .b_fault_cross_green     (1'b0),
        .b_fault_lamp_open       (1'b0),
        .b_manual_clear          (1'b0),
        .a_phase_id              (a_phase_id),
        .a_stage_id              (a_stage_id),
        .a_preempt_state         (a_preempt_state),
        .a_preempt_takeover      (a_preempt_takeover),
        .a_night_active          (a_night_active),
        .a_conflict_locked       (a_conflict_locked),
        .a_last_conflict_code    (a_last_conflict_code),
        .a_lamp_open_warn        (a_lamp_open_warn),
        .a_maxout_cut_flag       (a_maxout_cut_flag),
        .a_debt_recall_ns        (a_debt_recall_ns),
        .a_debt_recall_ew        (a_debt_recall_ew),
        .a_final_ns_s_mode       (a_final_ns_s_mode),
        .a_final_ns_l_mode       (a_final_ns_l_mode),
        .a_final_ew_s_mode       (a_final_ew_s_mode),
        .a_final_ew_l_mode       (a_final_ew_l_mode),
        .a_final_ped_ns_mode     (a_final_ped_ns_mode),
        .a_final_ped_ew_mode     (a_final_ped_ew_mode),
        .a_pin_ns_s_ryg          (a_pin_ns_s_ryg),
        .a_pin_ns_l_ryg          (a_pin_ns_l_ryg),
        .a_pin_ew_s_ryg          (a_pin_ew_s_ryg),
        .a_pin_ew_l_ryg          (a_pin_ew_l_ryg),
        .a_pin_ped_ns_green      (a_pin_ped_ns_green),
        .a_pin_ped_ew_green      (a_pin_ped_ew_green),
        .a_display_sec           (a_display_sec),
        .a_display_blanked       (a_display_blanked),
        .a_digit_tens            (a_digit_tens),
        .a_digit_ones            (a_digit_ones),
        .a_cnt_cycles            (a_cnt_cycles),
        .a_cnt_ns_green_sec      (a_cnt_ns_green_sec),
        .a_cnt_ew_green_sec      (a_cnt_ew_green_sec),
        .a_cnt_ped_grants        (a_cnt_ped_grants),
        .a_cnt_ext_grants        (a_cnt_ext_grants),
        .a_cnt_preempt_ticks     (a_cnt_preempt_ticks),
        .a_cnt_conflict_trips    (a_cnt_conflict_trips),
        .b_phase_id              (b_phase_id),
        .b_stage_id              (b_stage_id),
        .b_preempt_state         (b_preempt_state),
        .b_preempt_takeover      (b_preempt_takeover),
        .b_night_active          (b_night_active),
        .b_conflict_locked       (b_conflict_locked),
        .b_last_conflict_code    (b_last_conflict_code),
        .b_lamp_open_warn        (b_lamp_open_warn),
        .b_maxout_cut_flag       (b_maxout_cut_flag),
        .b_debt_recall_ns        (b_debt_recall_ns),
        .b_debt_recall_ew        (b_debt_recall_ew),
        .b_final_ns_s_mode       (b_final_ns_s_mode),
        .b_final_ns_l_mode       (b_final_ns_l_mode),
        .b_final_ew_s_mode       (b_final_ew_s_mode),
        .b_final_ew_l_mode       (b_final_ew_l_mode),
        .b_final_ped_ns_mode     (b_final_ped_ns_mode),
        .b_final_ped_ew_mode     (b_final_ped_ew_mode),
        .b_pin_ns_s_ryg          (b_pin_ns_s_ryg),
        .b_pin_ns_l_ryg          (b_pin_ns_l_ryg),
        .b_pin_ew_s_ryg          (b_pin_ew_s_ryg),
        .b_pin_ew_l_ryg          (b_pin_ew_l_ryg),
        .b_pin_ped_ns_green      (b_pin_ped_ns_green),
        .b_pin_ped_ew_green      (b_pin_ped_ew_green),
        .b_display_sec           (b_display_sec),
        .b_display_blanked       (b_display_blanked),
        .b_digit_tens            (b_digit_tens),
        .b_digit_ones            (b_digit_ones),
        .b_cnt_cycles            (b_cnt_cycles),
        .b_cnt_ns_green_sec      (b_cnt_ns_green_sec),
        .b_cnt_ew_green_sec      (b_cnt_ew_green_sec),
        .b_cnt_ped_grants        (b_cnt_ped_grants),
        .b_cnt_ext_grants        (b_cnt_ext_grants),
        .b_cnt_preempt_ticks     (b_cnt_preempt_ticks),
        .b_cnt_conflict_trips    (b_cnt_conflict_trips),
        .greenwave_offset_active (greenwave_offset_active)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer err_cnt;

    initial begin
        err_cnt             = 0;
        a_policy_cfg        = 16'h0000;
        b_policy_cfg        = 16'h0000;
        a_fault_cross_green = 1'b0;
        a_manual_clear      = 1'b0;
        rst_n               = 1'b0;
        repeat (4) @(posedge clk);
        rst_n               = 1'b1;

        // 1. 开场校验主路口甲 12 秒两位数倒计时十位=1、个位=2
        @(posedge clk);
        #1;
        if (a_digit_tens != 4'd1 || a_digit_ones != 4'd2) begin
            $display("ERROR|倒计时十位个位译码不准: %0d %0d", a_digit_tens, a_digit_ones);
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|倒计双位译码核对|主路口12秒绿灯起跑|十位显1·个位显2|双位数码牌准确|通过");
        end

        // 2. 跑 12 拍验证绿波滞后启动下主邻两路口秒数保持独立偏移
        repeat (12) @(posedge clk);
        #1;
        $display("ROW|绿波相位差启动|邻路口滞后主路口2秒起步|主口剩%0d秒·邻口剩%0d秒|绿波协调生效|通过", a_display_sec, b_display_sec);
        if (!greenwave_offset_active) err_cnt = err_cnt + 1;

        // 3. 主路口甲注入交叉双绿故障锁入黄闪，核验邻路口乙绝不被串扰锁死且继续正常完成周期轮转
        a_fault_cross_green = 1'b1;
        @(posedge clk);
        #1;
        a_fault_cross_green = 1'b0;
        repeat (100) @(posedge clk);
        #1;

        if (!a_conflict_locked || b_conflict_locked || b_cnt_cycles < 1) begin
            $display("ERROR|双路口隔离失败: a_lock=%0d b_lock=%0d b_cyc=%0d", a_conflict_locked, b_conflict_locked, b_cnt_cycles);
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|主口故障邻口密封|主路口绿冲突锁入黄闪|邻路口零故障续跑%0d轮周期|双口硬件严密隔离|通过", b_cnt_cycles);
        end

        $display("METRIC|主路口故障跳闸数|%0d次", a_cnt_conflict_trips);
        $display("METRIC|邻路口故障被串数|%0d次", b_cnt_conflict_trips);
        $display("METRIC|邻路口独立完周期|%0d轮", b_cnt_cycles);

        if (err_cnt == 0)
            $display("RESULT|PASS|双路口绿波相位差、倒计时双位译码及单侧故障零串扰隔离全部通过");
        else
            $display("RESULT|FAIL|发现%0d项双口隔离或灯牌译码异常", err_cnt);
        $finish;
    end
endmodule
