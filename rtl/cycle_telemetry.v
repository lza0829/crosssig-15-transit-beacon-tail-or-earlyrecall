`include "crosssig_defs.vh"

module cycle_telemetry (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        sec_tick,
    input  wire        cycle_wrap_pulse,
    input  wire        ext_granted_pulse,
    input  wire        consume_ped_ns,
    input  wire        consume_ped_ew,
    input  wire        preempt_takeover,
    input  wire        conflict_hit_now,
    input  wire [2:0]  pin_ns_s_ryg,
    input  wire [2:0]  pin_ns_l_ryg,
    input  wire [2:0]  pin_ew_s_ryg,
    input  wire [2:0]  pin_ew_l_ryg,
    output reg  [15:0] cnt_cycles,
    output reg  [15:0] cnt_ns_green_sec,
    output reg  [15:0] cnt_ew_green_sec,
    output reg  [15:0] cnt_ped_grants,
    output reg  [15:0] cnt_ext_grants,
    output reg  [15:0] cnt_preempt_ticks,
    output reg  [15:0] cnt_conflict_trips
);
    reg prev_conflict_hit;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt_cycles         <= 16'd0;
            cnt_ns_green_sec   <= 16'd0;
            cnt_ew_green_sec   <= 16'd0;
            cnt_ped_grants     <= 16'd0;
            cnt_ext_grants     <= 16'd0;
            cnt_preempt_ticks  <= 16'd0;
            cnt_conflict_trips <= 16'd0;
            prev_conflict_hit  <= 1'b0;
        end else begin
            prev_conflict_hit <= conflict_hit_now;

            if (cycle_wrap_pulse)
                cnt_cycles <= cnt_cycles + 16'd1;

            if (ext_granted_pulse)
                cnt_ext_grants <= cnt_ext_grants + 16'd1;

            if (consume_ped_ns || consume_ped_ew)
                cnt_ped_grants <= cnt_ped_grants + 16'd1;

            if (preempt_takeover && sec_tick)
                cnt_preempt_ticks <= cnt_preempt_ticks + 16'd1;

            if (conflict_hit_now && !prev_conflict_hit)
                cnt_conflict_trips <= cnt_conflict_trips + 16'd1;

            if (sec_tick) begin
                if (pin_ns_s_ryg[0] || pin_ns_l_ryg[0])
                    cnt_ns_green_sec <= cnt_ns_green_sec + 16'd1;
                if (pin_ew_s_ryg[0] || pin_ew_l_ryg[0])
                    cnt_ew_green_sec <= cnt_ew_green_sec + 16'd1;
            end
        end
    end
endmodule
