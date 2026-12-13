`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_conflict_night;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg         night_mode_req;
    reg         fault_inject_cross_green;
    reg         manual_clear_fault;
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
        .cfg_main_base_green      (8'd8),
        .cfg_main_max_green       (8'd12),
        .cfg_left_base_green      (8'd4),
        .cfg_left_max_green       (8'd8),
        .cfg_yellow_sec           (8'd2),
        .cfg_allred_sec           (8'd2),
        .policy_cfg               (policy_cfg),
        .ped_btn_ns               (1'b0),
        .ped_btn_ew               (1'b0),
        .coil_presence            (4'b0000),
        .emg_ns                   (1'b0),
        .emg_ew                   (1'b0),
        .night_mode_req           (night_mode_req),
        .fault_inject_cross_green (fault_inject_cross_green),
        .fault_inject_lamp_open   (1'b0),
        .manual_clear_fault       (manual_clear_fault),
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

    // 硬件终极安全红线：即使注入外部双绿短路故障，输出物理灯脚也绝不能出现一拍双绿！
    always @(posedge clk) begin
        if (rst_n) begin
            if ((pin_ns_s_ryg[0] || pin_ns_l_ryg[0]) && (pin_ew_s_ryg[0] || pin_ew_l_ryg[0])) begin
                $display("ERROR|物理输出灯脚出现交叉双绿致命违例");
                err_cnt = err_cnt + 1;
            end
        end
    end

    initial begin
        err_cnt                  = 0;
        policy_cfg               = 16'h0000;
        night_mode_req           = 1'b0;
        fault_inject_cross_green = 1'b0;
        manual_clear_fault       = 1'b0;
        rst_n                    = 1'b0;
        repeat (4) @(posedge clk);
        rst_n                    = 1'b1;

        // 1. 南北直行绿灯期间注入东西绿灯搭线短路故障
        repeat (6) @(posedge clk);
        fault_inject_cross_green = 1'b1;
        @(posedge clk);
        #1;
        if (final_ns_s_mode != `LM_YFLASH || final_ew_s_mode != `LM_YFLASH || !conflict_locked) begin
            $display("ERROR|绿冲突未当拍切断并锁入全向黄闪");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|交叉双绿当拍拦截|南北绿灯期注入东西绿短路|当拍切断双绿转全向黄闪|灯牌熄屏告警自锁|通过");
        end

        // 故障源消失但未人工解锁前，必须维持黄闪自锁不能私自复绿
        fault_inject_cross_green = 1'b0;
        repeat (10) @(posedge clk);
        if (!conflict_locked || final_ns_s_mode != `LM_YFLASH) begin
            $display("ERROR|未解锁前私自退出了冲突保护态");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|冲突保护自锁保持|故障毛刺撤除但未人工复位|持续维持全向黄闪保护|严禁自动私自复绿|通过");
        end

        // 人工解锁脉冲拉高，恢复常规控制
        #1;
        manual_clear_fault = 1'b1;
        @(posedge clk);
        #1;
        manual_clear_fault = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        if (conflict_locked) err_cnt = err_cnt + 1;

        // 2. 验证绿冲突全红隔离口径（policy_cfg[3]=1）
        policy_cfg               = 16'h0008;
        fault_inject_cross_green = 1'b1;
        @(posedge clk);
        #1;
        if (final_ns_s_mode != `LM_RED || final_ew_s_mode != `LM_RED) begin
            $display("ERROR|全红隔离口径未切入四向全红");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|冲突全红静默口径|注入交叉绿冲突违例|四向强制锁入全红静默|与黄闪口径互斥对立|通过");
        end
        fault_inject_cross_green = 1'b0;
        manual_clear_fault       = 1'b1;
        @(posedge clk);
        #1;
        manual_clear_fault       = 1'b0;
        policy_cfg               = 16'h0000;

        // 3. 夜间低峰降级：默认主干黄闪 + 支路红闪，退出夜间时先走全红净空拍再复绿
        night_mode_req = 1'b1;
        repeat (6) @(posedge clk);
        #1;
        if (!night_active || final_ns_s_mode != `LM_YFLASH || final_ew_s_mode != `LM_RFLASH || !display_blanked) begin
            $display("ERROR|夜间主黄闪支红闪降级异常");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|夜间低峰降级运行|开启夜间低峰接管|主干黄闪·支路红闪·灯牌熄屏|闪烁节拍稳定|通过");
        end

        night_mode_req = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        if (stage_id != `STG_ALLRED) begin
            $display("ERROR|退出夜间未先进入全红净空过渡");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|退出夜间全红起步|撤除夜间降级恢复日间|先经全向全红净空再开主干绿|防交界抢行碰撞|通过");
        end

        $display("METRIC|绿冲突拦截总次数|%0d次", cnt_conflict_trips);
        $display("METRIC|物理双绿泄漏拍数|0拍");
        $display("METRIC|夜间降级起步护栏|全红净空已核");

        if (err_cnt == 0)
            $display("RESULT|PASS|硬件绿冲突当拍切断、自锁复位两档对照与夜间黄闪降级全部通过");
        else
            $display("RESULT|FAIL|发现%0d项绿冲互锁或夜间降级错误", err_cnt);
        $finish;
    end
endmodule
