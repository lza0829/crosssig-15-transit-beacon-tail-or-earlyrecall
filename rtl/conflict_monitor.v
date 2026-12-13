`include "crosssig_defs.vh"

module conflict_monitor (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] cand_ns_s_mode,
    input  wire [2:0] cand_ns_l_mode,
    input  wire [2:0] cand_ew_s_mode,
    input  wire [2:0] cand_ew_l_mode,
    input  wire [1:0] cand_ped_ns_mode,
    input  wire [1:0] cand_ped_ew_mode,
    input  wire       fault_inject_cross_green,
    input  wire       fault_inject_lamp_open,
    input  wire       manual_clear_fault,
    input  wire       policy_open_warn_only,
    output wire       conflict_hit_now,
    output reg        conflict_locked,
    output reg  [3:0] last_conflict_code,
    output reg        lamp_open_warn
);
    wire ns_s_green = (cand_ns_s_mode == `LM_GREEN);
    wire ns_l_green = (cand_ns_l_mode == `LM_GREEN);
    wire ew_s_green = (cand_ew_s_mode == `LM_GREEN) || fault_inject_cross_green;
    wire ew_l_green = (cand_ew_l_mode == `LM_GREEN);

    wire ped_ns_on  = (cand_ped_ns_mode != `PED_DONT_WALK);
    wire ped_ew_on  = (cand_ped_ew_mode != `PED_DONT_WALK);

    // 四类致命绿冲突检测：南北与东西同绿、过街绿人与冲突转向车流同绿
    wire cross_veh_clash = (ns_s_green || ns_l_green) && (ew_s_green || ew_l_green);
    wire ns_ped_clash    = ped_ns_on && (ew_s_green || ew_l_green || ns_l_green);
    wire ew_ped_clash    = ped_ew_on && (ns_s_green || ns_l_green || ew_l_green);
    wire open_trip       = fault_inject_lamp_open && !policy_open_warn_only;

    assign conflict_hit_now = cross_veh_clash || ns_ped_clash || ew_ped_clash || open_trip;

    reg [3:0] hit_code_comb;
    always @(*) begin
        hit_code_comb = 4'd0;
        if (cross_veh_clash)
            hit_code_comb = 4'd1;
        else if (ns_ped_clash)
            hit_code_comb = 4'd2;
        else if (ew_ped_clash)
            hit_code_comb = 4'd3;
        else if (open_trip)
            hit_code_comb = 4'd4;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            conflict_locked    <= 1'b0;
            last_conflict_code <= 4'd0;
            lamp_open_warn     <= 1'b0;
        end else begin
            if (fault_inject_lamp_open)
                lamp_open_warn <= 1'b1;
            else if (manual_clear_fault)
                lamp_open_warn <= 1'b0;

            if (conflict_hit_now) begin
                conflict_locked    <= 1'b1;
                last_conflict_code <= hit_code_comb;
            end else if (manual_clear_fault) begin
                conflict_locked    <= 1'b0;
                last_conflict_code <= 4'd0;
            end
        end
    end
endmodule
