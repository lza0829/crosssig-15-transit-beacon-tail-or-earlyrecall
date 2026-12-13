`include "crosssig_defs.vh"

module tick_prescaler #(
    parameter [7:0] DEFAULT_DIV = 8'd4
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] cfg_ticks_per_sec,
    output reg        sec_tick,
    output reg        half_sec_tick,
    output reg        blink_wave,
    output reg  [7:0] sub_tick_cnt
);
    wire [7:0] eff_div = (cfg_ticks_per_sec < 8'd2) ? DEFAULT_DIV : cfg_ticks_per_sec;
    wire [7:0] half_div = (eff_div >> 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sub_tick_cnt  <= 8'd0;
            sec_tick      <= 1'b0;
            half_sec_tick <= 1'b0;
            blink_wave    <= 1'b1;
        end else begin
            if (sub_tick_cnt + 8'd1 >= eff_div) begin
                sub_tick_cnt  <= 8'd0;
                sec_tick      <= 1'b1;
                half_sec_tick <= 1'b1;
                blink_wave    <= ~blink_wave;
            end else if (sub_tick_cnt + 8'd1 == half_div) begin
                sub_tick_cnt  <= sub_tick_cnt + 8'd1;
                sec_tick      <= 1'b0;
                half_sec_tick <= 1'b1;
                blink_wave    <= ~blink_wave;
            end else begin
                sub_tick_cnt  <= sub_tick_cnt + 8'd1;
                sec_tick      <= 1'b0;
                half_sec_tick <= 1'b0;
            end
        end
    end
endmodule
