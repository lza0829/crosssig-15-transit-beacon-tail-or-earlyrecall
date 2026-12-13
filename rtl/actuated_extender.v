`include "crosssig_defs.vh"

module actuated_extender (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sec_tick,
    input  wire [1:0] phase_id,
    input  wire [1:0] stage_id,
    input  wire       phase_enter_pulse,
    input  wire [7:0] elapsed_green_sec,
    input  wire [7:0] base_green_target,
    input  wire [7:0] max_green_limit,
    input  wire [3:0] coil_active,
    input  wire       policy_maxout_clear_debt,
    output reg  [7:0] dynamic_green_target,
    output reg        ext_granted_pulse,
    output reg        maxout_cut_flag,
    output reg        debt_recall_ns,
    output reg        debt_recall_ew
);
    wire cur_coil_hit = (phase_id == `PH_NS_STRAIGHT) ? coil_active[0] :
                        (phase_id == `PH_NS_LEFT)     ? coil_active[1] :
                        (phase_id == `PH_EW_STRAIGHT) ? coil_active[2] :
                                                        coil_active[3];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dynamic_green_target <= `DEF_MAIN_BASE_GREEN;
            ext_granted_pulse    <= 1'b0;
            maxout_cut_flag      <= 1'b0;
            debt_recall_ns       <= 1'b0;
            debt_recall_ew       <= 1'b0;
        end else begin
            ext_granted_pulse <= 1'b0;

            if (phase_enter_pulse) begin
                dynamic_green_target <= base_green_target;
                maxout_cut_flag      <= 1'b0;
                if (phase_id == `PH_NS_STRAIGHT)
                    debt_recall_ns <= 1'b0;
                if (phase_id == `PH_EW_STRAIGHT)
                    debt_recall_ew <= 1'b0;
            end else if (sec_tick && (stage_id == `STG_GREEN)) begin
                // 绿灯即将耗尽前1秒若地感仍压车，按续秒步长延绿，但受最大绿上限封顶
                if ((elapsed_green_sec + 8'd2 >= dynamic_green_target) && cur_coil_hit) begin
                    if (dynamic_green_target < max_green_limit) begin
                        if (dynamic_green_target + `DEF_EXT_STEP_SEC <= max_green_limit)
                            dynamic_green_target <= dynamic_green_target + `DEF_EXT_STEP_SEC;
                        else
                            dynamic_green_target <= max_green_limit;
                        ext_granted_pulse <= 1'b1;
                    end else begin
                        maxout_cut_flag <= 1'b1;
                        if (!policy_maxout_clear_debt) begin
                            if (phase_id == `PH_NS_STRAIGHT)
                                debt_recall_ns <= 1'b1;
                            else if (phase_id == `PH_EW_STRAIGHT)
                                debt_recall_ew <= 1'b1;
                        end
                    end
                end
            end
        end
    end
endmodule
