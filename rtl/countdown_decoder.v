`include "crosssig_defs.vh"

module countdown_decoder (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] ring_remain_sec,
    input  wire [7:0] preempt_remain_sec,
    input  wire       preempt_takeover,
    input  wire       ext_granted_pulse,
    input  wire       preempt_cutting_notice,
    input  wire       phase_enter_pulse,
    input  wire       night_active,
    input  wire       conflict_locked,
    input  wire       policy_blank_on_jump,
    output reg  [7:0] display_sec,
    output reg        display_blanked,
    output reg  [3:0] digit_tens,
    output reg  [3:0] digit_ones
);
    reg jump_blank_latch;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            jump_blank_latch <= 1'b0;
        end else begin
            if (phase_enter_pulse)
                jump_blank_latch <= 1'b0;
            else if (policy_blank_on_jump && (ext_granted_pulse || preempt_cutting_notice))
                jump_blank_latch <= 1'b1;
        end
    end

    wire [7:0] raw_sec = preempt_takeover ? preempt_remain_sec : ring_remain_sec;
    wire [7:0] clamped_sec = (raw_sec > 8'd99) ? 8'd99 : raw_sec;

    always @(*) begin
        display_blanked = 1'b0;
        display_sec     = clamped_sec;
        digit_tens      = 4'd0;
        digit_ones      = 4'd0;

        if (night_active || conflict_locked || jump_blank_latch) begin
            display_blanked = 1'b1;
            display_sec     = 8'd0;
            digit_tens      = 4'd15;
            digit_ones      = 4'd15;
        end else begin
            digit_tens = clamped_sec / 8'd10;
            digit_ones = clamped_sec % 8'd10;
        end
    end
endmodule
