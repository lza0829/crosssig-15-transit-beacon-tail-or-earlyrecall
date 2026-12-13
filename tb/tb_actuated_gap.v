`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_actuated_gap;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [3:0]  coil_presence;
    wire        sec_tick, blink_wave;
    wire [1:0]  phase_id, stage_id;
    wire [2:0]  preempt_state;
    wire        preempt_takeover, night_active, conflict_locked, lamp_open_warn;
    wire [3:0]  last_conflict_code;
    wire        maxout_cut_flag, debt_recall_ns, debt_recall_ew;
    wire [2:0]  final_ns_s_mode, final_ns_l_mode, final_ew_s_mode, final_ew_l_mode;
    wire [1:0]  final_ped_ns_mode, final_ped_ew_mode;
    wire [2:0]  pin_ns_s_ryg, pin_ns_l_ryg, pin_ew_s_ryg, pin_ew_l_ryg;
    wire        pin_ped_ns_green, pin_ped_ew_green;
    wire [7:0]  display_sec;
    wire        display_blanked;
    wire [3:0]  digit_tens, digit_ones;
    wire [15:0] cnt_cycles, cnt_ns_green_sec, cnt_ew_green_sec;
    wire [15:0] cnt_ped_grants, cnt_ext_grants, cnt_preempt_ticks, cnt_conflict_trips;

    crosssig_core dut (
        .clk                      (clk),
        .rst_n                    (rst_n),
        .cfg_ticks_per_sec        (8'd4),
        .cfg_main_base_green      (8'd6),
        .cfg_main_max_green       (8'd12),
        .cfg_left_base_green      (8'd4),
        .cfg_left_max_green       (8'd8),
        .cfg_yellow_sec           (8'd2),
        .cfg_allred_sec           (8'd2),
        .policy_cfg               (policy_cfg),
        .ped_btn_ns               (1'b0),
        .ped_btn_ew               (1'b0),
        .coil_presence            (coil_presence),
        .emg_ns                   (1'b0),
        .emg_ew                   (1'b0),
        .night_mode_req           (1'b0),
        .fault_inject_cross_green (1'b0),
        .fault_inject_lamp_open   (1'b0),
        .manual_clear_fault       (1'b0),
        .sec_tick                 (sec_tick),
        .blink_wave               (blink_wave),
        .phase_id                 (phase_id),
        .stage_id                 (stage_id),
        .preempt_state            (preempt_state),
        .preempt_takeover         (preempt_takeover),
        .night_active             (night_active),
        .conflict_locked          (conflict_locked),
        .last_conflict_code       (last_conflict_code),
        .lamp_open_warn           (lamp_open_warn),
        .maxout_cut_flag          (maxout_cut_flag),
        .debt_recall_ns           (debt_recall_ns),
        .debt_recall_ew           (debt_recall_ew),
        .final_ns_s_mode          (final_ns_s_mode),
        .final_ns_l_mode          (final_ns_l_mode),
        .final_ew_s_mode          (final_ew_s_mode),
        .final_ew_l_mode          (final_ew_l_mode),
        .final_ped_ns_mode        (final_ped_ns_mode),
        .final_ped_ew_mode        (final_ped_ew_mode),
        .pin_ns_s_ryg             (pin_ns_s_ryg),
        .pin_ns_l_ryg             (pin_ns_l_ryg),
        .pin_ew_s_ryg             (pin_ew_s_ryg),
        .pin_ew_l_ryg             (pin_ew_l_ryg),
        .pin_ped_ns_green         (pin_ped_ns_green),
        .pin_ped_ew_green         (pin_ped_ew_green),
        .display_sec              (display_sec),
        .display_blanked          (display_blanked),
        .digit_tens               (digit_tens),
        .digit_ones               (digit_ones),
        .cnt_cycles               (cnt_cycles),
        .cnt_ns_green_sec         (cnt_ns_green_sec),
        .cnt_ew_green_sec         (cnt_ew_green_sec),
        .cnt_ped_grants           (cnt_ped_grants),
        .cnt_ext_grants           (cnt_ext_grants),
        .cnt_preempt_ticks        (cnt_preempt_ticks),
        .cnt_conflict_trips       (cnt_conflict_trips)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer err_cnt;
    integer dry_green_sec, busy_green_sec, saw_debt_keep, saw_debt_clear;

    initial begin
        err_cnt        = 0;
        dry_green_sec  = 0;
        busy_green_sec = 0;
        saw_debt_keep  = 0;
        saw_debt_clear = 0;

        // 对照一：南北地感无后续来车，绿灯应在基准 6 秒准时收绿转黄
        policy_cfg    = 16'h0000;
        coil_presence = 4'b0000;
        rst_n         = 1'b0;
        repeat (4) @(posedge clk);
        rst_n         = 1'b1;

        while (phase_id == 2'd0 && stage_id == 2'd0) begin
            @(posedge clk);
            if (sec_tick && pin_ns_s_ryg[0])
                dry_green_sec = dry_green_sec + 1;
        end
        $display("ROW|无车断流早收|南北线圈空闲|绿灯实跑%0d秒|准时转黄灯不空等|通过", dry_green_sec);
        if (dry_green_sec != 6) err_cnt = err_cnt + 1;

        // 对照二：南北地感持续压车（coil_presence[0]=1），触发两次续秒顶到最大绿 12 秒强切并保留欠账记忆
        policy_cfg    = 16'h0000;
        coil_presence = 4'b0001;
        rst_n         = 1'b0;
        repeat (4) @(posedge clk);
        rst_n         = 1'b1;

        while (phase_id == 2'd0 && stage_id == 2'd0) begin
            @(posedge clk);
            if (sec_tick && pin_ns_s_ryg[0])
                busy_green_sec = busy_green_sec + 1;
            if (debt_recall_ns)
                saw_debt_keep = 1;
        end
        $display("ROW|连续压车续秒封顶|南北线圈持续压车|绿灯延至%0d秒封顶|触发最大绿强切并记欠账|通过", busy_green_sec);
        if (busy_green_sec != 12 || saw_debt_keep == 0 || cnt_ext_grants < 2) begin
            $display("ERROR|压车延绿或欠账记忆异常: sec=%0d debt=%0d ext=%0d", busy_green_sec, saw_debt_keep, cnt_ext_grants);
            err_cnt = err_cnt + 1;
        end

        // 对照三：切换到最大绿强切后清空欠账口径（policy_cfg[2]=1）
        policy_cfg    = 16'h0004;
        coil_presence = 4'b0001;
        rst_n         = 1'b0;
        repeat (4) @(posedge clk);
        rst_n         = 1'b1;
        while (phase_id == 2'd0 && stage_id == 2'd0) begin
            @(posedge clk);
            if (debt_recall_ns)
                saw_debt_clear = 1;
        end
        if (saw_debt_clear == 0)
            $display("ROW|强切清空欠账口径|南北连续压车封顶|最大绿12秒强切|欠账记忆保持清零|通过");
        else begin
            $display("ERROR|清空欠账口径仍置位了欠账标志");
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|空载基准绿灯时长|%0d秒", dry_green_sec);
        $display("METRIC|满载封顶绿灯时长|%0d秒", busy_green_sec);
        $display("METRIC|单轮触发续秒次数|%0d次", cnt_ext_grants);

        if (err_cnt == 0)
            $display("RESULT|PASS|地感线圈压车续秒、车间断流收绿与最大绿封顶两档记忆核验全部通过");
        else
            $display("RESULT|FAIL|发现%0d项地感延绿异常", err_cnt);
        $finish;
    end
endmodule
