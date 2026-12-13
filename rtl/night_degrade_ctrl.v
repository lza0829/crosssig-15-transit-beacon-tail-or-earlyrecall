`include "crosssig_defs.vh"

module night_degrade_ctrl (
    input  wire clk,
    input  wire rst_n,
    input  wire night_mode_req,
    input  wire conflict_locked,
    input  wire policy_night_direct_green,
    input  wire policy_night_all_yflash,
    output reg  night_active,
    output reg  night_exit_allred_pulse,
    output wire night_ew_use_yflash
);
    assign night_ew_use_yflash = policy_night_all_yflash;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            night_active            <= 1'b0;
            night_exit_allred_pulse <= 1'b0;
        end else begin
            night_exit_allred_pulse <= 1'b0;
            if (conflict_locked) begin
                night_active <= 1'b0;
            end else if (night_mode_req && !night_active) begin
                night_active <= 1'b1;
            end else if (!night_mode_req && night_active) begin
                night_active <= 1'b0;
                if (!policy_night_direct_green)
                    night_exit_allred_pulse <= 1'b1;
            end
        end
    end
endmodule
