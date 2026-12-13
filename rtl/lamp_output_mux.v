`include "crosssig_defs.vh"

module lamp_output_mux (
    input  wire       blink_wave,
    input  wire [1:0] ring_phase_id,
    input  wire [1:0] ring_stage_id,
    input  wire [1:0] ring_ped_ns_mode,
    input  wire [1:0] ring_ped_ew_mode,
    input  wire       preempt_takeover,
    input  wire [2:0] preempt_state,
    input  wire       preempt_dir_ew,
    input  wire       night_active,
    input  wire       night_ew_use_yflash,
    input  wire       fault_inject_cross_green,
    input  wire       conflict_hit_now,
    input  wire       conflict_locked,
    input  wire       policy_conflict_allred,
    output reg  [2:0] cand_ns_s_mode,
    output reg  [2:0] cand_ns_l_mode,
    output reg  [2:0] cand_ew_s_mode,
    output reg  [2:0] cand_ew_l_mode,
    output reg  [1:0] cand_ped_ns_mode,
    output reg  [1:0] cand_ped_ew_mode,
    output reg  [2:0] final_ns_s_mode,
    output reg  [2:0] final_ns_l_mode,
    output reg  [2:0] final_ew_s_mode,
    output reg  [2:0] final_ew_l_mode,
    output reg  [1:0] final_ped_ns_mode,
    output reg  [1:0] final_ped_ew_mode,
    output reg  [2:0] pin_ns_s_ryg,
    output reg  [2:0] pin_ns_l_ryg,
    output reg  [2:0] pin_ew_s_ryg,
    output reg  [2:0] pin_ew_l_ryg,
    output reg        pin_ped_ns_green,
    output reg        pin_ped_ew_green
);
    wire [2:0] stage_lamp = (ring_stage_id == `STG_GREEN)  ? `LM_GREEN  :
                            (ring_stage_id == `STG_YELLOW) ? `LM_YELLOW :
                                                             `LM_RED;

    // 第一级：生成进入硬件绿冲突监视器前的候选灯控信号
    always @(*) begin
        cand_ns_s_mode   = `LM_RED;
        cand_ns_l_mode   = `LM_RED;
        cand_ew_s_mode   = `LM_RED;
        cand_ew_l_mode   = `LM_RED;
        cand_ped_ns_mode = `PED_DONT_WALK;
        cand_ped_ew_mode = `PED_DONT_WALK;

        if (night_active) begin
            cand_ns_s_mode = `LM_YFLASH;
            cand_ns_l_mode = `LM_YFLASH;
            cand_ew_s_mode = night_ew_use_yflash ? `LM_YFLASH : `LM_RFLASH;
            cand_ew_l_mode = night_ew_use_yflash ? `LM_YFLASH : `LM_RFLASH;
        end else if (preempt_takeover) begin
            case (preempt_state)
                `PRM_CLEAR_YEL: begin
                    if (ring_phase_id == `PH_NS_STRAIGHT) cand_ns_s_mode = `LM_YELLOW;
                    else if (ring_phase_id == `PH_NS_LEFT) cand_ns_l_mode = `LM_YELLOW;
                    else if (ring_phase_id == `PH_EW_STRAIGHT) cand_ew_s_mode = `LM_YELLOW;
                    else cand_ew_l_mode = `LM_YELLOW;
                end
                `PRM_CLEAR_RED, `PRM_EXIT_RED: begin
                    cand_ns_s_mode = `LM_RED;
                    cand_ew_s_mode = `LM_RED;
                end
                `PRM_ACTIVE_GRN: begin
                    if (preempt_dir_ew) begin
                        cand_ew_s_mode   = `LM_GREEN;
                        cand_ped_ew_mode = `PED_WALK;
                    end else begin
                        cand_ns_s_mode   = `LM_GREEN;
                        cand_ped_ns_mode = `PED_WALK;
                    end
                end
                `PRM_EXIT_YEL: begin
                    if (preempt_dir_ew) cand_ew_s_mode = `LM_YELLOW;
                    else cand_ns_s_mode = `LM_YELLOW;
                end
                default: begin
                    cand_ns_s_mode = `LM_RED;
                end
            endcase
        end else begin
            case (ring_phase_id)
                `PH_NS_STRAIGHT: cand_ns_s_mode = stage_lamp;
                `PH_NS_LEFT:     cand_ns_l_mode = stage_lamp;
                `PH_EW_STRAIGHT: cand_ew_s_mode = stage_lamp;
                `PH_EW_LEFT:     cand_ew_l_mode = stage_lamp;
                default:         cand_ns_s_mode = `LM_RED;
            endcase
            cand_ped_ns_mode = ring_ped_ns_mode;
            cand_ped_ew_mode = ring_ped_ew_mode;
        end

        if (fault_inject_cross_green) begin
            cand_ew_s_mode = `LM_GREEN;
        end
    end

    // 第二级：硬件绿冲突继电切断卫士（当拍或锁存期间强制接管为安全黄闪或全红）
    wire safety_cutoff = conflict_hit_now || conflict_locked;
    wire [2:0] safe_fallback = policy_conflict_allred ? `LM_RED : `LM_YFLASH;

    always @(*) begin
        final_ns_s_mode   = cand_ns_s_mode;
        final_ns_l_mode   = cand_ns_l_mode;
        final_ew_s_mode   = cand_ew_s_mode;
        final_ew_l_mode   = cand_ew_l_mode;
        final_ped_ns_mode = cand_ped_ns_mode;
        final_ped_ew_mode = cand_ped_ew_mode;

        if (safety_cutoff) begin
            final_ns_s_mode   = safe_fallback;
            final_ns_l_mode   = safe_fallback;
            final_ew_s_mode   = safe_fallback;
            final_ew_l_mode   = safe_fallback;
            final_ped_ns_mode = `PED_DONT_WALK;
            final_ped_ew_mode = `PED_DONT_WALK;
        end
    end

    // 第三级：逻辑灯态转物理红黄绿灯丝驱动脚
    function [2:0] mode_to_ryg;
        input [2:0] m;
        input       bw;
        begin
            case (m)
                `LM_RED:    mode_to_ryg = 3'b100;
                `LM_YELLOW: mode_to_ryg = 3'b010;
                `LM_GREEN:  mode_to_ryg = 3'b001;
                `LM_YFLASH: mode_to_ryg = bw ? 3'b010 : 3'b000;
                `LM_RFLASH: mode_to_ryg = bw ? 3'b100 : 3'b000;
                default:    mode_to_ryg = 3'b100;
            endcase
        end
    endfunction

    always @(*) begin
        pin_ns_s_ryg     = mode_to_ryg(final_ns_s_mode, blink_wave);
        pin_ns_l_ryg     = mode_to_ryg(final_ns_l_mode, blink_wave);
        pin_ew_s_ryg     = mode_to_ryg(final_ew_s_mode, blink_wave);
        pin_ew_l_ryg     = mode_to_ryg(final_ew_l_mode, blink_wave);
        pin_ped_ns_green = (final_ped_ns_mode == `PED_WALK) ||
                           ((final_ped_ns_mode == `PED_FLASH) && blink_wave);
        pin_ped_ew_green = (final_ped_ew_mode == `PED_WALK) ||
                           ((final_ped_ew_mode == `PED_FLASH) && blink_wave);
    end
endmodule
