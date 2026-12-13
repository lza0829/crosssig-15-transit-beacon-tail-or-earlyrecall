`include "crosssig_defs.vh"

module preempt_arbiter (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sec_tick,
    input  wire       emg_ns_active,
    input  wire       emg_ew_active,
    input  wire       emg_first_is_ew,
    input  wire [1:0] ring_phase_id,
    input  wire [1:0] ring_stage_id,
    input  wire [7:0] ring_elapsed_sec,
    input  wire [7:0] ring_min_green_sec,
    input  wire       ped_hold_barrier,
    input  wire       night_active,
    input  wire       conflict_locked,
    input  wire       policy_cut_before_min,
    input  wire       policy_fcfs_arb,
    input  wire       policy_resume_interrupted,
    input  wire       policy_reopen_in_yellow,
    output reg        preempt_takeover,
    output reg        preempt_cutting_notice,
    output reg  [2:0] preempt_state,
    output reg        preempt_dir_ew,
    output reg  [7:0] preempt_remain_sec,
    output reg        preempt_exit_done,
    output reg  [1:0] resume_phase_hint
);
    wire any_emg = (emg_ns_active || emg_ew_active) && !night_active && !conflict_locked;
    reg  chosen_ew;
    always @(*) begin
        chosen_ew = 1'b0;
        if (emg_ns_active && !emg_ew_active)
            chosen_ew = 1'b0;
        else if (emg_ew_active && !emg_ns_active)
            chosen_ew = 1'b1;
        else if (emg_ns_active && emg_ew_active)
            chosen_ew = policy_fcfs_arb ? emg_first_is_ew : 1'b0;
    end

    wire [1:0] target_phase = chosen_ew ? `PH_EW_STRAIGHT : `PH_NS_STRAIGHT;
    reg  [1:0] saved_phase;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            preempt_takeover       <= 1'b0;
            preempt_cutting_notice <= 1'b0;
            preempt_state          <= `PRM_IDLE;
            preempt_dir_ew         <= 1'b0;
            preempt_remain_sec     <= 8'd0;
            preempt_exit_done      <= 1'b0;
            resume_phase_hint      <= `PH_NS_STRAIGHT;
            saved_phase            <= `PH_NS_STRAIGHT;
        end else begin
            preempt_exit_done <= 1'b0;

            if (conflict_locked || night_active) begin
                preempt_takeover       <= 1'b0;
                preempt_cutting_notice <= 1'b0;
                preempt_state          <= `PRM_IDLE;
                preempt_remain_sec     <= 8'd0;
            end else begin
                case (preempt_state)
                    `PRM_IDLE: begin
                        preempt_cutting_notice <= 1'b0;
                        if (any_emg) begin
                            preempt_dir_ew <= chosen_ew;
                            saved_phase    <= ring_phase_id;
                            if ((ring_phase_id == target_phase) && (ring_stage_id == `STG_GREEN)) begin
                                preempt_takeover   <= 1'b1;
                                preempt_state      <= `PRM_ACTIVE_GRN;
                                preempt_remain_sec <= 8'd6;
                            end else if ((ring_phase_id == target_phase) && (ring_stage_id == `STG_YELLOW) && policy_reopen_in_yellow) begin
                                preempt_takeover   <= 1'b1;
                                preempt_state      <= `PRM_ACTIVE_GRN;
                                preempt_remain_sec <= 8'd6;
                            end else if ((ring_stage_id == `STG_GREEN) && !policy_cut_before_min &&
                                         (ring_elapsed_sec < ring_min_green_sec)) begin
                                preempt_cutting_notice <= 1'b1;
                                preempt_takeover       <= 1'b0;
                                preempt_state          <= `PRM_HOLD_MIN;
                                preempt_remain_sec     <= ring_min_green_sec - ring_elapsed_sec;
                            end else if (ring_stage_id == `STG_ALLRED) begin
                                preempt_takeover       <= 1'b1;
                                preempt_cutting_notice <= 1'b1;
                                preempt_state          <= `PRM_CLEAR_RED;
                                preempt_remain_sec     <= `DEF_ALLRED_SEC;
                            end else begin
                                preempt_takeover       <= 1'b1;
                                preempt_cutting_notice <= 1'b1;
                                preempt_state          <= `PRM_CLEAR_YEL;
                                preempt_remain_sec     <= `DEF_YELLOW_SEC;
                            end
                        end else begin
                            preempt_takeover <= 1'b0;
                        end
                    end

                    `PRM_HOLD_MIN: begin
                        if (!any_emg) begin
                            preempt_state          <= `PRM_IDLE;
                            preempt_cutting_notice <= 1'b0;
                            preempt_takeover       <= 1'b0;
                        end else if ((ring_elapsed_sec >= ring_min_green_sec || ring_stage_id != `STG_GREEN) && !ped_hold_barrier) begin
                            preempt_takeover   <= 1'b1;
                            preempt_state      <= `PRM_CLEAR_YEL;
                            preempt_remain_sec <= `DEF_YELLOW_SEC;
                        end else if (sec_tick && preempt_remain_sec > 8'd1) begin
                            preempt_remain_sec <= preempt_remain_sec - 8'd1;
                        end
                    end

                    `PRM_CLEAR_YEL: begin
                        preempt_takeover <= 1'b1;
                        if (sec_tick) begin
                            if (preempt_remain_sec <= 8'd1) begin
                                preempt_state      <= `PRM_CLEAR_RED;
                                preempt_remain_sec <= `DEF_ALLRED_SEC;
                            end else begin
                                preempt_remain_sec <= preempt_remain_sec - 8'd1;
                            end
                        end
                    end

                    `PRM_CLEAR_RED: begin
                        preempt_takeover <= 1'b1;
                        if (sec_tick) begin
                            if (preempt_remain_sec <= 8'd1) begin
                                preempt_state          <= `PRM_ACTIVE_GRN;
                                preempt_cutting_notice <= 1'b0;
                                preempt_remain_sec     <= 8'd6;
                            end else begin
                                preempt_remain_sec <= preempt_remain_sec - 8'd1;
                            end
                        end
                    end

                    `PRM_ACTIVE_GRN: begin
                        preempt_takeover <= 1'b1;
                        if (!any_emg) begin
                            preempt_state      <= `PRM_EXIT_YEL;
                            preempt_remain_sec <= `DEF_YELLOW_SEC;
                        end else if ((preempt_dir_ew != chosen_ew)) begin
                            // 抢占方向切换时也必须经过黄灯与全红净空严禁秒跳
                            preempt_dir_ew     <= chosen_ew;
                            preempt_state      <= `PRM_CLEAR_YEL;
                            preempt_remain_sec <= `DEF_YELLOW_SEC;
                        end else if (sec_tick && preempt_remain_sec > 8'd1) begin
                            preempt_remain_sec <= preempt_remain_sec - 8'd1;
                        end
                    end

                    `PRM_EXIT_YEL: begin
                        preempt_takeover <= 1'b1;
                        if (sec_tick) begin
                            if (preempt_remain_sec <= 8'd1) begin
                                preempt_state      <= `PRM_EXIT_RED;
                                preempt_remain_sec <= `DEF_ALLRED_SEC;
                            end else begin
                                preempt_remain_sec <= preempt_remain_sec - 8'd1;
                            end
                        end
                    end

                    `PRM_EXIT_RED: begin
                        preempt_takeover <= 1'b1;
                        if (sec_tick) begin
                            if (preempt_remain_sec <= 8'd1) begin
                                preempt_takeover  <= 1'b0;
                                preempt_state     <= `PRM_IDLE;
                                preempt_exit_done <= 1'b1;
                                if (policy_resume_interrupted)
                                    resume_phase_hint <= saved_phase;
                                else
                                    resume_phase_hint <= preempt_dir_ew ? `PH_EW_LEFT : `PH_NS_LEFT;
                            end else begin
                                preempt_remain_sec <= preempt_remain_sec - 8'd1;
                            end
                        end
                    end

                    default: begin
                        preempt_takeover       <= 1'b0;
                        preempt_cutting_notice <= 1'b0;
                        preempt_state          <= `PRM_IDLE;
                    end
                endcase
            end
        end
    end
endmodule
