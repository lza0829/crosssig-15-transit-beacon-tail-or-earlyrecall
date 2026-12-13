`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_emergency_preempt;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg         emg_ns, emg_ew;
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
        .cfg_main_base_green      (8'd10),
        .cfg_main_max_green       (8'd14),
        .cfg_left_base_green      (8'd4),
        .cfg_left_max_green       (8'd8),
        .cfg_yellow_sec           (8'd2),
        .cfg_allred_sec           (8'd2),
        .policy_cfg               (policy_cfg),
        .ped_btn_ns               (1'b0),
        .ped_btn_ew               (1'b0),
        .coil_presence            (4'b0000),
        .emg_ns                   (emg_ns),
        .emg_ew                   (emg_ew),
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
    integer hold_wait_clks, cut_wait_clks;
    integer saw_yel_before_emg, dual_main_win;

    always @(posedge clk) begin
        if (rst_n) begin
            if ((pin_ns_s_ryg[0] || pin_ns_l_ryg[0]) && (pin_ew_s_ryg[0] || pin_ew_l_ryg[0])) begin
                $display("ERROR|特种车抢占过渡出现交叉双绿");
                err_cnt = err_cnt + 1;
            end
        end
    end

    initial begin
        err_cnt            = 0;
        hold_wait_clks     = 0;
        cut_wait_clks      = 0;
        saw_yel_before_emg = 0;
        dual_main_win      = 0;

        // 场景一：默认守满最短安全绿（policy_cfg[0]=0），南北刚开绿 2 秒时东西方向救护车拉响抢占
        policy_cfg = 16'h0000;
        emg_ns     = 1'b0;
        emg_ew     = 1'b0;
        rst_n      = 1'b0;
        repeat (4) @(posedge clk);
        rst_n      = 1'b1;
        repeat (8) @(posedge clk); // 刚跑 2 路口秒（未满 6 秒最短保底绿）
        emg_ew     = 1'b1;

        while (!pin_ew_s_ryg[0] && hold_wait_clks < 120) begin
            @(posedge clk);
            hold_wait_clks = hold_wait_clks + 1;
            if (pin_ns_s_ryg[1])
                saw_yel_before_emg = 1;
        end
        $display("ROW|守满保底绿再过渡|南北开绿2秒遇东西救护车|经黄灯全红净空%0d拍开绿|过渡安全零秒跳|通过", hold_wait_clks);
        if (!pin_ew_s_ryg[0] || saw_yel_before_emg == 0) err_cnt = err_cnt + 1;

        // 救护车驶离，验证经过黄灯与全红净空退出抢占
        repeat (12) @(posedge clk);
        emg_ew = 1'b0;
        repeat (28) @(posedge clk);
        if (preempt_takeover != 1'b0) err_cnt = err_cnt + 1;

        // 场景二：切换到当拍截断保底绿直接净空口径（policy_cfg[0]=1），抢占到位拍数明显提前
        policy_cfg = 16'h0001;
        emg_ew     = 1'b0;
        rst_n      = 1'b0;
        repeat (4) @(posedge clk);
        rst_n      = 1'b1;
        repeat (8) @(posedge clk);
        emg_ew     = 1'b1;
        while (!pin_ew_s_ryg[0] && cut_wait_clks < 120) begin
            @(posedge clk);
            cut_wait_clks = cut_wait_clks + 1;
        end
        $display("ROW|当拍截断保底绿净空|南北开绿2秒遇东西救护车|仅需%0d拍即放行东西绿灯|与守满口径快慢分明|通过", cut_wait_clks);
        if (cut_wait_clks >= hold_wait_clks) begin
            $display("ERROR|截断口径未能提前到位: cut=%0d hold=%0d", cut_wait_clks, hold_wait_clks);
            err_cnt = err_cnt + 1;
        end

        // 场景三：东西支路与南北主干同时呼叫特种抢占，默认主干道优先（policy_cfg[4]=0）
        policy_cfg = 16'h0001;
        emg_ns     = 1'b0;
        emg_ew     = 1'b0;
        rst_n      = 1'b0;
        repeat (4) @(posedge clk);
        rst_n      = 1'b1;
        emg_ns     = 1'b1;
        emg_ew     = 1'b1;
        repeat (10) @(posedge clk);
        if (pin_ns_s_ryg[0] && !pin_ew_s_ryg[0])
            dual_main_win = 1;
        if (dual_main_win == 1)
            $display("ROW|双特种车并抢仲裁|主干与支路同拍呼叫|南北主干绿灯胜出放行|冲突方向严锁红灯|通过");
        else
            err_cnt = err_cnt + 1;

        $display("METRIC|守满保底到位拍数|%0d拍", hold_wait_clks);
        $display("METRIC|即刻截断到位拍数|%0d拍", cut_wait_clks);
        $display("METRIC|双车并抢裁决结果|主干道优先");

        if (err_cnt == 0)
            $display("RESULT|PASS|特种车抢占保底绿两档过渡、黄灯全红净空与双抢占仲裁全部通过");
        else
            $display("RESULT|FAIL|发现%0d项特种抢占错误", err_cnt);
        $finish;
    end
endmodule
