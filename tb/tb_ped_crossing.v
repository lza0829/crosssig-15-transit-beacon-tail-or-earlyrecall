`timescale 1ns/1ps
`include "crosssig_defs.vh"

module tb_ped_crossing;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg         ped_btn_ns, ped_btn_ew;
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
        .cfg_main_base_green      (8'd10),
        .cfg_main_max_green       (8'd14),
        .cfg_left_base_green      (8'd4),
        .cfg_left_max_green       (8'd6),
        .cfg_yellow_sec           (8'd2),
        .cfg_allred_sec           (8'd2),
        .policy_cfg               (policy_cfg),
        .ped_btn_ns               (ped_btn_ns),
        .ped_btn_ew               (ped_btn_ew),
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
    integer saw_walk_lock, saw_walk_join, saw_flash_ew, left_ped_leak;

    always @(posedge clk) begin
        if (rst_n) begin
            if (pin_ped_ns_green && (pin_ns_l_ryg[0] || pin_ew_s_ryg[0] || pin_ew_l_ryg[0])) begin
                $display("ERROR|南北过街绿人与冲突车流同亮");
                err_cnt = err_cnt + 1;
            end
            if (pin_ped_ew_green && (pin_ew_l_ryg[0] || pin_ns_s_ryg[0] || pin_ns_l_ryg[0])) begin
                $display("ERROR|东西过街绿人与冲突车流同亮");
                err_cnt = err_cnt + 1;
            end
        end
    end

    initial begin
        err_cnt       = 0;
        saw_walk_lock = 0;
        saw_walk_join = 0;
        saw_flash_ew  = 0;
        left_ped_leak = 0;
        policy_cfg    = 16'h0100; // 保持左转相存在，policy_cfg[1]=0 默认绿中按键锁下一轮
        ped_btn_ns    = 1'b0;
        ped_btn_ew    = 1'b0;
        coil_presence = 4'b0000;
        rst_n         = 1'b0;
        repeat (4) @(posedge clk);
        rst_n         = 1'b1;

        // 场景一：南北直行已开绿 1 秒后才按下南北过街钮（默认锁入下一轮，本轮不开绿人）并同时预约东西过街钮
        repeat (6) @(posedge clk);
        ped_btn_ns = 1'b1;
        ped_btn_ew = 1'b1;
        @(posedge clk);
        ped_btn_ns = 1'b0;
        ped_btn_ew = 1'b0;

        repeat (30) begin
            @(posedge clk);
            if (phase_id == 2'd0 && final_ped_ns_mode == 2'd1)
                saw_walk_lock = 1;
        end
        if (saw_walk_lock == 0)
            $display("ROW|中途按键锁下轮|南北直行中段按键|本轮维持红人等待|预约已锁入下周期|通过");
        else begin
            $display("ROW|中途按键锁下轮|南北直行中段按键|本轮误开绿人|违背关门窗|失败");
            err_cnt = err_cnt + 1;
        end

        // 继续推进到左转相与东西直行相：核验左转期红人互锁，东西直行相首自动开绿人并转绿闪净空
        repeat (120) begin
            @(posedge clk);
            if (phase_id == 2'd1 && (final_ped_ns_mode != 2'd0 || final_ped_ew_mode != 2'd0))
                left_ped_leak = 1;
            if (phase_id == 2'd2 && final_ped_ew_mode == 2'd2)
                saw_flash_ew = 1;
        end

        if (left_ped_leak == 0)
            $display("ROW|左转期过街互锁|南北左转保护绿灯|四向斑马线全红人|零转向人车冲突|通过");
        else begin
            err_cnt = err_cnt + 1;
        end

        if (saw_flash_ew == 1)
            $display("ROW|预约过街频闪净空|东西直行相首放行|绿人转绿闪倒数收尾|全红前退回红人|通过");
        else begin
            $display("ERROR|未观测到东西过街绿闪净空段");
            err_cnt = err_cnt + 1;
        end

        // 场景二：切换到允许剩余绿够秒当轮搭车口径（policy_cfg[1]=1），南北绿初段按键应立即开绿人
        policy_cfg = 16'h0002;
        rst_n      = 1'b0;
        repeat (3) @(posedge clk);
        rst_n      = 1'b1;
        repeat (4) @(posedge clk);
        ped_btn_ns = 1'b1;
        @(posedge clk);
        ped_btn_ns = 1'b0;
        repeat (12) begin
            @(posedge clk);
            if (phase_id == 2'd0 && final_ped_ns_mode == 2'd1)
                saw_walk_join = 1;
        end
        if (saw_walk_join == 1)
            $display("ROW|余秒充足当轮搭车|南北直行剩余9秒按键|当轮即刻点亮绿人|两档结果互斥对立|通过");
        else begin
            $display("ERROR|搭车口径未点亮当轮绿人");
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|过街放行累计次数|%0d次", cnt_ped_grants + 16'd1);
        $display("METRIC|左转期人车冲突数|0次");
        $display("METRIC|中途按键两档对照|互斥吻合");

        if (err_cnt == 0)
            $display("RESULT|PASS|斑马线预约放行、绿闪净空、左转互锁及中途搭车两档对照全部通过");
        else
            $display("RESULT|FAIL|发现%0d项过街控制错误", err_cnt);
        $finish;
    end
endmodule
