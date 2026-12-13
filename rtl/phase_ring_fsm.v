`include "crosssig_defs.vh"

module phase_ring_fsm (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sec_tick,
    input  wire [7:0] cfg_main_base_green,
    input  wire [7:0] cfg_main_max_green,
    input  wire [7:0] cfg_left_base_green,
    input  wire [7:0] cfg_left_max_green,
    input  wire [7:0] cfg_yellow_sec,
    input  wire [7:0] cfg_allred_sec,
    input  wire [7:0] dynamic_green_target,
    input  wire [3:0] coil_active,
    input  wire       preempt_takeover,
    input  wire       preempt_exit_done,
    input  wire [1:0] resume_phase_hint,
    input  wire       night_active,
    input  wire       night_exit_allred_req,
    input  wire       conflict_locked,
    input  wire       policy_keep_empty_left,
    input  wire       policy_extend_allred_on_burst,
    output reg  [1:0] phase_id,
    output reg  [1:0] stage_id,
    output reg  [7:0] elapsed_stage_sec,
    output reg  [7:0] remain_stage_sec,
    output reg  [7:0] cur_base_green,
    output reg  [7:0] cur_max_green,
    output reg  [7:0] cur_min_green,
    output reg        phase_enter_pulse,
    output reg        cycle_wrap_pulse
);
    wire [7:0] eff_main_base = (cfg_main_base_green == 8'd0) ? `DEF_MAIN_BASE_GREEN : cfg_main_base_green;
    wire [7:0] eff_main_max  = (cfg_main_max_green  == 8'd0) ? `DEF_MAIN_MAX_GREEN  : cfg_main_max_green;
    wire [7:0] eff_left_base = (cfg_left_base_green == 8'd0) ? `DEF_LEFT_BASE_GREEN : cfg_left_base_green;
    wire [7:0] eff_left_max  = (cfg_left_max_green  == 8'd0) ? `DEF_LEFT_MAX_GREEN  : cfg_left_max_green;
    wire [7:0] eff_yellow    = (cfg_yellow_sec      == 8'd0) ? `DEF_YELLOW_SEC      : cfg_yellow_sec;
    wire [7:0] eff_allred    = (cfg_allred_sec      == 8'd0) ? `DEF_ALLRED_SEC      : cfg_allred_sec;

    always @(*) begin
        cur_base_green = eff_main_base;
        cur_max_green  = eff_main_max;
        cur_min_green  = `DEF_MAIN_MIN_GREEN;
        if ((phase_id == `PH_NS_LEFT) || (phase_id == `PH_EW_LEFT)) begin
            cur_base_green = eff_left_base;
            cur_max_green  = eff_left_max;
            cur_min_green  = `DEF_LEFT_MIN_GREEN;
        end
    end

    reg [1:0] next_phase_calc;
    always @(*) begin
        next_phase_calc = `PH_NS_STRAIGHT;
        case (phase_id)
            `PH_NS_STRAIGHT: begin
                if (!policy_keep_empty_left && !coil_active[1])
                    next_phase_calc = `PH_EW_STRAIGHT;
                else
                    next_phase_calc = `PH_NS_LEFT;
            end
            `PH_NS_LEFT: begin
                next_phase_calc = `PH_EW_STRAIGHT;
            end
            `PH_EW_STRAIGHT: begin
                if (!policy_keep_empty_left && !coil_active[3])
                    next_phase_calc = `PH_NS_STRAIGHT;
                else
                    next_phase_calc = `PH_EW_LEFT;
            end
            `PH_EW_LEFT: begin
                next_phase_calc = `PH_NS_STRAIGHT;
            end
            default: begin
                next_phase_calc = `PH_NS_STRAIGHT;
            end
        endcase
    end

    wire [7:0] active_target = (stage_id == `STG_GREEN)  ? dynamic_green_target :
                               (stage_id == `STG_YELLOW) ? eff_yellow :
                               (policy_extend_allred_on_burst && (coil_active != 4'b0000)) ? (eff_allred + 8'd1) :
                               eff_allred;

    always @(*) begin
        if (active_target > elapsed_stage_sec)
            remain_stage_sec = active_target - elapsed_stage_sec;
        else
            remain_stage_sec = 8'd1;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_id          <= `PH_NS_STRAIGHT;
            stage_id          <= `STG_GREEN;
            elapsed_stage_sec <= 8'd0;
            phase_enter_pulse <= 1'b1;
            cycle_wrap_pulse  <= 1'b0;
        end else begin
            phase_enter_pulse <= 1'b0;
            cycle_wrap_pulse  <= 1'b0;

            if (conflict_locked) begin
                elapsed_stage_sec <= 8'd0;
            end else if (night_active) begin
                phase_id          <= `PH_NS_STRAIGHT;
                stage_id          <= `STG_GREEN;
                elapsed_stage_sec <= 8'd0;
            end else if (night_exit_allred_req) begin
                phase_id          <= `PH_EW_LEFT;
                stage_id          <= `STG_ALLRED;
                elapsed_stage_sec <= 8'd0;
            end else if (preempt_exit_done) begin
                phase_id          <= resume_phase_hint;
                stage_id          <= `STG_GREEN;
                elapsed_stage_sec <= 8'd0;
                phase_enter_pulse <= 1'b1;
            end else if (preempt_takeover) begin
                elapsed_stage_sec <= 8'd0;
            end else if (sec_tick) begin
                if (elapsed_stage_sec + 8'd1 >= active_target) begin
                    elapsed_stage_sec <= 8'd0;
                    if (stage_id == `STG_GREEN) begin
                        stage_id <= `STG_YELLOW;
                    end else if (stage_id == `STG_YELLOW) begin
                        stage_id <= `STG_ALLRED;
                    end else begin
                        stage_id          <= `STG_GREEN;
                        phase_id          <= next_phase_calc;
                        phase_enter_pulse <= 1'b1;
                        if (next_phase_calc == `PH_NS_STRAIGHT)
                            cycle_wrap_pulse <= 1'b1;
                    end
                end else begin
                    elapsed_stage_sec <= elapsed_stage_sec + 8'd1;
                end
            end
        end
    end
endmodule
