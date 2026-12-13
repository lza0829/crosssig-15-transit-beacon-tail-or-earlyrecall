`include "crosssig_defs.vh"

module input_latch_unit (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       ped_btn_ns_raw,
    input  wire       ped_btn_ew_raw,
    input  wire [3:0] coil_presence_raw,
    input  wire       emg_ns_raw,
    input  wire       emg_ew_raw,
    input  wire       consume_ped_ns,
    input  wire       consume_ped_ew,
    input  wire       recall_ns_s,
    input  wire       recall_ew_s,
    input  wire       policy_priority_fcfs,
    output reg        ped_req_ns,
    output reg        ped_req_ew,
    output reg  [3:0] coil_active,
    output reg  [3:0] coil_memory,
    output reg        emg_ns_active,
    output reg        emg_ew_active,
    output reg        emg_first_is_ew
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ped_req_ns      <= 1'b0;
            ped_req_ew      <= 1'b0;
            coil_active     <= 4'b0000;
            coil_memory     <= 4'b0000;
            emg_ns_active   <= 1'b0;
            emg_ew_active   <= 1'b0;
            emg_first_is_ew <= 1'b0;
        end else begin
            // 行人过街按钮锁存与消费
            if (ped_btn_ns_raw)
                ped_req_ns <= 1'b1;
            else if (consume_ped_ns)
                ped_req_ns <= 1'b0;

            if (ped_btn_ew_raw)
                ped_req_ew <= 1'b1;
            else if (consume_ped_ew)
                ped_req_ew <= 1'b0;

            // 四向地感压车实时采样与记忆
            coil_active <= coil_presence_raw;
            coil_memory <= (coil_memory | coil_presence_raw)
                         | {1'b0, recall_ew_s, 1'b0, recall_ns_s};
            if (consume_ped_ns && !ped_btn_ns_raw) begin
                // 保持压车记忆与过街分离
            end

            // 特种车优先信号采样与先到先得先后序登记
            emg_ns_active <= emg_ns_raw;
            emg_ew_active <= emg_ew_raw;

            if (!emg_ns_raw && !emg_ew_raw) begin
                emg_first_is_ew <= 1'b0;
            end else if (!emg_ns_active && !emg_ew_active) begin
                if (emg_ew_raw && !emg_ns_raw)
                    emg_first_is_ew <= 1'b1;
                else if (emg_ns_raw && !emg_ew_raw)
                    emg_first_is_ew <= 1'b0;
                else
                    emg_first_is_ew <= policy_priority_fcfs ? 1'b0 : 1'b0;
            end else if (emg_ew_active && !emg_ns_active && emg_ns_raw) begin
                emg_first_is_ew <= 1'b1;
            end else if (emg_ns_active && !emg_ew_active && emg_ew_raw) begin
                emg_first_is_ew <= 1'b0;
            end
        end
    end
endmodule
