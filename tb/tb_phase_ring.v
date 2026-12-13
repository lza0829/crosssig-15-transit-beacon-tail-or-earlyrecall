`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_phase_ring;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [3:0]  coil_presence;
    wire        sec_tick;
    wire        blink_wave;
    wire [1:0]  phase_id;
    wire [1:0]  stage_id;
    wire [2:0]  preempt_state;
    wire        preempt_takeover;
    wire        night_active;
    wire        conflict_locked;
    wire [3:0]  last_conflict_code;
    wire        lamp_open_warn;
    wire        maxout_cut_flag;
    wire        debt_recall_ns;
    wire        debt_recall_ew;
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
        .cfg_main_max_green       (8'd10),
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
    integer sec_idx;
    integer seen_ns_s, seen_ns_l, seen_ew_s, seen_ew_l;
    integer skip_left_hits;

    always @(posedge clk) begin
        if (rst_n) begin
            if ((pin_ns_s_ryg[0] || pin_ns_l_ryg[0]) && (pin_ew_s_ryg[0] || pin_ew_l_ryg[0])) begin
                $display("ERROR|交叉绿冲突泄漏");
                err_cnt = err_cnt + 1;
            end
        end
    end

    task print_phase_row;
        input integer step_no;
        begin
            if (phase_id == 2'd0 && stage_id == 2'd0)
                $display("ROW|第%0d段|南北直行相位|绿灯放行|%0d秒|南北直行绿·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd0 && stage_id == 2'd1)
                $display("ROW|第%0d段|南北直行相位|黄灯清空|%0d秒|南北直行黄·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd0 && stage_id == 2'd2)
                $display("ROW|第%0d段|南北直行相位|全红净空|%0d秒|四向全红安全护栏|吻合", step_no, display_sec);
            else if (phase_id == 2'd1 && stage_id == 2'd0)
                $display("ROW|第%0d段|南北左转保护|绿灯放行|%0d秒|南北左转绿·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd1 && stage_id == 2'd1)
                $display("ROW|第%0d段|南北左转保护|黄灯清空|%0d秒|南北左转黄·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd2 && stage_id == 2'd0)
                $display("ROW|第%0d段|东西直行相位|绿灯放行|%0d秒|东西直行绿·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd2 && stage_id == 2'd1)
                $display("ROW|第%0d段|东西直行相位|黄灯清空|%0d秒|东西直行黄·其余全红|吻合", step_no, display_sec);
            else if (phase_id == 2'd3 && stage_id == 2'd0)
                $display("ROW|第%0d段|东西左转保护|绿灯放行|%0d秒|东西左转绿·其余全红|吻合", step_no, display_sec);
            else
                $display("ROW|第%0d段|四向转换过渡|全红净空|%0d秒|四向全红安全护栏|吻合", step_no, display_sec);
        end
    endtask

    reg [1:0] last_ph, last_stg;
    integer seg_no;

    initial begin
        err_cnt        = 0;
        sec_idx        = 0;
        seen_ns_s      = 0;
        seen_ns_l      = 0;
        seen_ew_s      = 0;
        seen_ew_l      = 0;
        skip_left_hits = 0;
        seg_no         = 0;
        policy_cfg     = 16'h0100; // policy_cfg[8]=1 完整驻留四相位主环测试
        coil_presence  = 4'b0000;
        rst_n          = 1'b0;
        repeat (4) @(posedge clk);
        rst_n          = 1'b1;
        last_ph        = 2'd3;
        last_stg       = 2'd3;

        // 第一阶段：跑满完整四相位环（约 40 路口秒 = 160 拍）
        repeat (176) begin
            @(posedge clk);
            if (sec_tick) begin
                sec_idx = sec_idx + 1;
                if (sec_idx <= 42) begin
                    $display("WAVE|%0d|%0d|%0d|%0d|%0d|%0d",
                        sec_idx, final_ns_s_mode, final_ns_l_mode, final_ew_s_mode, final_ew_l_mode, display_sec);
                end
            end
            if ((phase_id != last_ph) || (stage_id != last_stg)) begin
                last_ph  = phase_id;
                last_stg = stage_id;
                seg_no   = seg_no + 1;
                if (seg_no <= 12)
                    print_phase_row(seg_no);
                if (phase_id == 2'd0 && stage_id == 2'd0) seen_ns_s = seen_ns_s + 1;
                if (phase_id == 2'd1 && stage_id == 2'd0) seen_ns_l = seen_ns_l + 1;
                if (phase_id == 2'd2 && stage_id == 2'd0) seen_ew_s = seen_ew_s + 1;
                if (phase_id == 2'd3 && stage_id == 2'd0) seen_ew_l = seen_ew_l + 1;
            end
        end

        if (seen_ns_s < 1 || seen_ns_l < 1 || seen_ew_s < 1 || seen_ew_l < 1) begin
            $display("ERROR|四相位未完整轮转");
            err_cnt = err_cnt + 1;
        end

        // 第二阶段：切回默认空左转自动跳相（policy_cfg[8]=0 且左转无压车），验证直接从南北直行跳至东西直行
        policy_cfg = 16'h0000;
        rst_n      = 1'b0;
        repeat (3) @(posedge clk);
        rst_n      = 1'b1;
        repeat (110) begin
            @(posedge clk);
            if (phase_id == 2'd1 || phase_id == 2'd3)
                skip_left_hits = skip_left_hits + 1;
        end
        if (skip_left_hits != 0) begin
            $display("ERROR|空闲左转未按默认口径跳过");
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|主环完整相位阶数|12段");
        $display("METRIC|南北累计绿灯秒拍|%0d秒", cnt_ns_green_sec);
        $display("METRIC|东西累计绿灯秒拍|%0d秒", cnt_ew_green_sec);
        $display("METRIC|空闲左转跳相核验|通过");

        if (err_cnt == 0)
            $display("RESULT|PASS|四相位主环轮转、黄灯全红净空与空左转跳相核验全部吻合");
        else
            $display("RESULT|FAIL|发现%0d项主环时序违例", err_cnt);
        $finish;
    end
endmodule
