`include "crosssig_defs.vh"

module ped_walk_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sec_tick,
    input  wire [1:0] phase_id,
    input  wire [1:0] stage_id,
    input  wire       phase_enter_pulse,
    input  wire [7:0] remain_stage_sec,
    input  wire       ped_req_ns,
    input  wire       ped_req_ew,
    input  wire       preempt_cutting,
    input  wire       policy_late_join_allow,
    input  wire       policy_preempt_cut_ped_now,
    output reg  [1:0] ped_ns_mode,
    output reg  [1:0] ped_ew_mode,
    output reg        consume_ped_ns,
    output reg        consume_ped_ew,
    output reg        ped_hold_barrier
);
    localparam [7:0] MIN_CROSS_NEED = `DEF_PED_WALK_SEC + `DEF_PED_FLASH_SEC;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ped_ns_mode      <= `PED_DONT_WALK;
            ped_ew_mode      <= `PED_DONT_WALK;
            consume_ped_ns   <= 1'b0;
            consume_ped_ew   <= 1'b0;
            ped_hold_barrier <= 1'b0;
        end else begin
            consume_ped_ns   <= 1'b0;
            consume_ped_ew   <= 1'b0;
            ped_hold_barrier <= 1'b0;

            if (preempt_cutting && policy_preempt_cut_ped_now) begin
                ped_ns_mode <= `PED_DONT_WALK;
                ped_ew_mode <= `PED_DONT_WALK;
            end else if (stage_id != `STG_GREEN) begin
                ped_ns_mode <= `PED_DONT_WALK;
                ped_ew_mode <= `PED_DONT_WALK;
            end else begin
                // 南北直行绿灯期间：可放行南北向同侧顺行斑马线（严禁左转期放行）
                if (phase_id == `PH_NS_STRAIGHT) begin
                    ped_ew_mode <= `PED_DONT_WALK;
                    if (phase_enter_pulse && ped_req_ns) begin
                        ped_ns_mode    <= `PED_WALK;
                        consume_ped_ns <= 1'b1;
                    end else if ((ped_ns_mode == `PED_DONT_WALK) && ped_req_ns &&
                                 policy_late_join_allow && (remain_stage_sec >= MIN_CROSS_NEED)) begin
                        ped_ns_mode    <= `PED_WALK;
                        consume_ped_ns <= 1'b1;
                    end else if (sec_tick) begin
                        if ((ped_ns_mode == `PED_WALK) && (remain_stage_sec <= `DEF_PED_FLASH_SEC + 8'd1)) begin
                            ped_ns_mode <= `PED_FLASH;
                        end else if ((ped_ns_mode == `PED_FLASH) && (remain_stage_sec <= 8'd1)) begin
                            ped_ns_mode <= `PED_DONT_WALK;
                        end
                    end
                    if (preempt_cutting && !policy_preempt_cut_ped_now && (ped_ns_mode != `PED_DONT_WALK)) begin
                        ped_hold_barrier <= 1'b1;
                    end
                end else if (phase_id == `PH_EW_STRAIGHT) begin
                    ped_ns_mode <= `PED_DONT_WALK;
                    if (phase_enter_pulse && ped_req_ew) begin
                        ped_ew_mode    <= `PED_WALK;
                        consume_ped_ew <= 1'b1;
                    end else if ((ped_ew_mode == `PED_DONT_WALK) && ped_req_ew &&
                                 policy_late_join_allow && (remain_stage_sec >= MIN_CROSS_NEED)) begin
                        ped_ew_mode    <= `PED_WALK;
                        consume_ped_ew <= 1'b1;
                    end else if (sec_tick) begin
                        if ((ped_ew_mode == `PED_WALK) && (remain_stage_sec <= `DEF_PED_FLASH_SEC + 8'd1)) begin
                            ped_ew_mode <= `PED_FLASH;
                        end else if ((ped_ew_mode == `PED_FLASH) && (remain_stage_sec <= 8'd1)) begin
                            ped_ew_mode <= `PED_DONT_WALK;
                        end
                    end
                    if (preempt_cutting && !policy_preempt_cut_ped_now && (ped_ew_mode != `PED_DONT_WALK)) begin
                        ped_hold_barrier <= 1'b1;
                    end
                end else begin
                    // 左转保护相位期间四向行人一律红人禁行互锁
                    ped_ns_mode <= `PED_DONT_WALK;
                    ped_ew_mode <= `PED_DONT_WALK;
                end
            end
        end
    end
endmodule
