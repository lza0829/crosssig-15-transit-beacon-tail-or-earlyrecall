`include "crosssig_defs.vh"

module crosssig_core (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  cfg_ticks_per_sec,
    input  wire [7:0]  cfg_main_base_green,
    input  wire [7:0]  cfg_main_max_green,
    input  wire [7:0]  cfg_left_base_green,
    input  wire [7:0]  cfg_left_max_green,
    input  wire [7:0]  cfg_yellow_sec,
    input  wire [7:0]  cfg_allred_sec,
    input  wire [15:0] policy_cfg,
    input  wire        ped_btn_ns,
    input  wire        ped_btn_ew,
    input  wire [3:0]  coil_presence,
    input  wire        emg_ns,
    input  wire        emg_ew,
    input  wire        night_mode_req,
    input  wire        fault_inject_cross_green,
    input  wire        fault_inject_lamp_open,
    input  wire        manual_clear_fault,
    output wire        sec_tick,
    output wire        blink_wave,
    output wire [1:0]  phase_id,
    output wire [1:0]  stage_id,
    output wire [2:0]  preempt_state,
    output wire        preempt_takeover,
    output wire        night_active,
    output wire        conflict_locked,
    output wire [3:0]  last_conflict_code,
    output wire        lamp_open_warn,
    output wire        maxout_cut_flag,
    output wire        debt_recall_ns,
    output wire        debt_recall_ew,
    output wire [2:0]  final_ns_s_mode,
    output wire [2:0]  final_ns_l_mode,
    output wire [2:0]  final_ew_s_mode,
    output wire [2:0]  final_ew_l_mode,
    output wire [1:0]  final_ped_ns_mode,
    output wire [1:0]  final_ped_ew_mode,
    output wire [2:0]  pin_ns_s_ryg,
    output wire [2:0]  pin_ns_l_ryg,
    output wire [2:0]  pin_ew_s_ryg,
    output wire [2:0]  pin_ew_l_ryg,
    output wire        pin_ped_ns_green,
    output wire        pin_ped_ew_green,
    output wire [7:0]  display_sec,
    output wire        display_blanked,
    output wire [3:0]  digit_tens,
    output wire [3:0]  digit_ones,
    output wire [15:0] cnt_cycles,
    output wire [15:0] cnt_ns_green_sec,
    output wire [15:0] cnt_ew_green_sec,
    output wire [15:0] cnt_ped_grants,
    output wire [15:0] cnt_ext_grants,
    output wire [15:0] cnt_preempt_ticks,
    output wire [15:0] cnt_conflict_trips
);
    wire       half_sec_tick;
    wire [7:0] sub_tick_cnt;
    wire       ped_req_ns;
    wire       ped_req_ew;
    wire [3:0] coil_active;
    wire [3:0] coil_memory;
    wire       emg_ns_active;
    wire       emg_ew_active;
    wire       emg_first_is_ew;
    wire       consume_ped_ns;
    wire       consume_ped_ew;
    wire [7:0] elapsed_stage_sec;
    wire [7:0] remain_stage_sec;
    wire [7:0] cur_base_green;
    wire [7:0] cur_max_green;
    wire [7:0] cur_min_green;
    wire       phase_enter_pulse;
    wire       cycle_wrap_pulse;
    wire [7:0] dynamic_green_target;
    wire       ext_granted_pulse;
    wire [1:0] ring_ped_ns_mode;
    wire [1:0] ring_ped_ew_mode;
    wire       ped_hold_barrier;
    wire       preempt_cutting_notice;
    wire       preempt_dir_ew;
    wire [7:0] preempt_remain_sec;
    wire       preempt_exit_done;
    wire [1:0] resume_phase_hint;
    wire       night_exit_allred_pulse;
    wire       night_ew_use_yflash;
    wire [2:0] cand_ns_s_mode;
    wire [2:0] cand_ns_l_mode;
    wire [2:0] cand_ew_s_mode;
    wire [2:0] cand_ew_l_mode;
    wire [1:0] cand_ped_ns_mode;
    wire [1:0] cand_ped_ew_mode;
    wire       conflict_hit_now;

    tick_prescaler u_prescaler (
        .clk               (clk),
        .rst_n             (rst_n),
        .cfg_ticks_per_sec (cfg_ticks_per_sec),
        .sec_tick          (sec_tick),
        .half_sec_tick     (half_sec_tick),
        .blink_wave        (blink_wave),
        .sub_tick_cnt      (sub_tick_cnt)
    );

    input_latch_unit u_inputs (
        .clk                  (clk),
        .rst_n                (rst_n),
        .ped_btn_ns_raw       (ped_btn_ns),
        .ped_btn_ew_raw       (ped_btn_ew),
        .coil_presence_raw    (coil_presence),
        .emg_ns_raw           (emg_ns),
        .emg_ew_raw           (emg_ew),
        .consume_ped_ns       (consume_ped_ns),
        .consume_ped_ew       (consume_ped_ew),
        .recall_ns_s          (debt_recall_ns),
        .recall_ew_s          (debt_recall_ew),
        .policy_priority_fcfs (policy_cfg[4]),
        .ped_req_ns           (ped_req_ns),
        .ped_req_ew           (ped_req_ew),
        .coil_active          (coil_active),
        .coil_memory          (coil_memory),
        .emg_ns_active        (emg_ns_active),
        .emg_ew_active        (emg_ew_active),
        .emg_first_is_ew      (emg_first_is_ew)
    );

    phase_ring_fsm u_ring (
        .clk                           (clk),
        .rst_n                         (rst_n),
        .sec_tick                      (sec_tick),
        .cfg_main_base_green           (cfg_main_base_green),
        .cfg_main_max_green            (cfg_main_max_green),
        .cfg_left_base_green           (cfg_left_base_green),
        .cfg_left_max_green            (cfg_left_max_green),
        .cfg_yellow_sec                (cfg_yellow_sec),
        .cfg_allred_sec                (cfg_allred_sec),
        .dynamic_green_target          (dynamic_green_target),
        .coil_active                   (coil_active),
        .preempt_takeover              (preempt_takeover),
        .preempt_exit_done             (preempt_exit_done),
        .resume_phase_hint             (resume_phase_hint),
        .night_active                  (night_active),
        .night_exit_allred_req         (night_exit_allred_pulse),
        .conflict_locked               (conflict_locked),
        .policy_keep_empty_left        (policy_cfg[8]),
        .policy_extend_allred_on_burst (policy_cfg[11]),
        .phase_id                      (phase_id),
        .stage_id                      (stage_id),
        .elapsed_stage_sec             (elapsed_stage_sec),
        .remain_stage_sec              (remain_stage_sec),
        .cur_base_green                (cur_base_green),
        .cur_max_green                 (cur_max_green),
        .cur_min_green                 (cur_min_green),
        .phase_enter_pulse             (phase_enter_pulse),
        .cycle_wrap_pulse              (cycle_wrap_pulse)
    );

    actuated_extender u_extender (
        .clk                      (clk),
        .rst_n                    (rst_n),
        .sec_tick                 (sec_tick),
        .phase_id                 (phase_id),
        .stage_id                 (stage_id),
        .phase_enter_pulse        (phase_enter_pulse),
        .elapsed_green_sec        (elapsed_stage_sec),
        .base_green_target        (cur_base_green),
        .max_green_limit          (cur_max_green),
        .coil_active              (coil_active),
        .policy_maxout_clear_debt (policy_cfg[2]),
        .dynamic_green_target     (dynamic_green_target),
        .ext_granted_pulse        (ext_granted_pulse),
        .maxout_cut_flag          (maxout_cut_flag),
        .debt_recall_ns           (debt_recall_ns),
        .debt_recall_ew           (debt_recall_ew)
    );

    ped_walk_ctrl u_ped (
        .clk                        (clk),
        .rst_n                      (rst_n),
        .sec_tick                   (sec_tick),
        .phase_id                   (phase_id),
        .stage_id                   (stage_id),
        .phase_enter_pulse          (phase_enter_pulse),
        .remain_stage_sec           (remain_stage_sec),
        .ped_req_ns                 (ped_req_ns),
        .ped_req_ew                 (ped_req_ew),
        .preempt_cutting            (preempt_cutting_notice),
        .policy_late_join_allow     (policy_cfg[1]),
        .policy_preempt_cut_ped_now (policy_cfg[9]),
        .ped_ns_mode                (ring_ped_ns_mode),
        .ped_ew_mode                (ring_ped_ew_mode),
        .consume_ped_ns             (consume_ped_ns),
        .consume_ped_ew             (consume_ped_ew),
        .ped_hold_barrier           (ped_hold_barrier)
    );

    preempt_arbiter u_preempt (
        .clk                       (clk),
        .rst_n                     (rst_n),
        .sec_tick                  (sec_tick),
        .emg_ns_active             (emg_ns_active),
        .emg_ew_active             (emg_ew_active),
        .emg_first_is_ew           (emg_first_is_ew),
        .ring_phase_id             (phase_id),
        .ring_stage_id             (stage_id),
        .ring_elapsed_sec          (elapsed_stage_sec),
        .ring_min_green_sec        (cur_min_green),
        .ped_hold_barrier          (ped_hold_barrier),
        .night_active              (night_active),
        .conflict_locked           (conflict_locked),
        .policy_cut_before_min     (policy_cfg[0]),
        .policy_fcfs_arb           (policy_cfg[4]),
        .policy_resume_interrupted (policy_cfg[7]),
        .policy_reopen_in_yellow   (policy_cfg[14]),
        .preempt_takeover          (preempt_takeover),
        .preempt_cutting_notice    (preempt_cutting_notice),
        .preempt_state             (preempt_state),
        .preempt_dir_ew            (preempt_dir_ew),
        .preempt_remain_sec        (preempt_remain_sec),
        .preempt_exit_done         (preempt_exit_done),
        .resume_phase_hint         (resume_phase_hint)
    );

    night_degrade_ctrl u_night (
        .clk                       (clk),
        .rst_n                     (rst_n),
        .night_mode_req            (night_mode_req),
        .conflict_locked           (conflict_locked),
        .policy_night_direct_green (policy_cfg[5]),
        .policy_night_all_yflash   (policy_cfg[10]),
        .night_active              (night_active),
        .night_exit_allred_pulse   (night_exit_allred_pulse),
        .night_ew_use_yflash       (night_ew_use_yflash)
    );

    conflict_monitor u_conflict (
        .clk                      (clk),
        .rst_n                    (rst_n),
        .cand_ns_s_mode           (cand_ns_s_mode),
        .cand_ns_l_mode           (cand_ns_l_mode),
        .cand_ew_s_mode           (cand_ew_s_mode),
        .cand_ew_l_mode           (cand_ew_l_mode),
        .cand_ped_ns_mode         (cand_ped_ns_mode),
        .cand_ped_ew_mode         (cand_ped_ew_mode),
        .fault_inject_cross_green (fault_inject_cross_green),
        .fault_inject_lamp_open   (fault_inject_lamp_open),
        .manual_clear_fault       (manual_clear_fault),
        .policy_open_warn_only    (policy_cfg[13]),
        .conflict_hit_now         (conflict_hit_now),
        .conflict_locked          (conflict_locked),
        .last_conflict_code       (last_conflict_code),
        .lamp_open_warn           (lamp_open_warn)
    );

    lamp_output_mux u_mux (
        .blink_wave               (blink_wave),
        .ring_phase_id            (phase_id),
        .ring_stage_id            (stage_id),
        .ring_ped_ns_mode         (ring_ped_ns_mode),
        .ring_ped_ew_mode         (ring_ped_ew_mode),
        .preempt_takeover         (preempt_takeover),
        .preempt_state            (preempt_state),
        .preempt_dir_ew           (preempt_dir_ew),
        .night_active             (night_active),
        .night_ew_use_yflash      (night_ew_use_yflash),
        .fault_inject_cross_green (fault_inject_cross_green),
        .conflict_hit_now         (conflict_hit_now),
        .conflict_locked          (conflict_locked),
        .policy_conflict_allred   (policy_cfg[3]),
        .cand_ns_s_mode           (cand_ns_s_mode),
        .cand_ns_l_mode           (cand_ns_l_mode),
        .cand_ew_s_mode           (cand_ew_s_mode),
        .cand_ew_l_mode           (cand_ew_l_mode),
        .cand_ped_ns_mode         (cand_ped_ns_mode),
        .cand_ped_ew_mode         (cand_ped_ew_mode),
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
        .pin_ped_ew_green         (pin_ped_ew_green)
    );

    countdown_decoder u_countdown (
        .clk                    (clk),
        .rst_n                  (rst_n),
        .ring_remain_sec        (remain_stage_sec),
        .preempt_remain_sec     (preempt_remain_sec),
        .preempt_takeover       (preempt_takeover),
        .ext_granted_pulse      (ext_granted_pulse),
        .preempt_cutting_notice (preempt_cutting_notice),
        .phase_enter_pulse      (phase_enter_pulse),
        .night_active           (night_active),
        .conflict_locked        (conflict_locked),
        .policy_blank_on_jump   (policy_cfg[6]),
        .display_sec            (display_sec),
        .display_blanked        (display_blanked),
        .digit_tens             (digit_tens),
        .digit_ones             (digit_ones)
    );

    cycle_telemetry u_telem (
        .clk                (clk),
        .rst_n              (rst_n),
        .sec_tick           (sec_tick),
        .cycle_wrap_pulse   (cycle_wrap_pulse),
        .ext_granted_pulse  (ext_granted_pulse),
        .consume_ped_ns     (consume_ped_ns),
        .consume_ped_ew     (consume_ped_ew),
        .preempt_takeover   (preempt_takeover),
        .conflict_hit_now   (conflict_hit_now),
        .pin_ns_s_ryg       (pin_ns_s_ryg),
        .pin_ns_l_ryg       (pin_ns_l_ryg),
        .pin_ew_s_ryg       (pin_ew_s_ryg),
        .pin_ew_l_ryg       (pin_ew_l_ryg),
        .cnt_cycles         (cnt_cycles),
        .cnt_ns_green_sec   (cnt_ns_green_sec),
        .cnt_ew_green_sec   (cnt_ew_green_sec),
        .cnt_ped_grants     (cnt_ped_grants),
        .cnt_ext_grants     (cnt_ext_grants),
        .cnt_preempt_ticks  (cnt_preempt_ticks),
        .cnt_conflict_trips (cnt_conflict_trips)
    );
endmodule
