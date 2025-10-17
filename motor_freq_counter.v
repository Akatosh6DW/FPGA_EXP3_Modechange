module motor_freq_counter (
    input  wire clk_50m,     // 系统时钟
    input  wire clk_1hz,     // 每秒一次上升沿
    input  wire rst_n,
    input  wire pulse_a,     // A 相输入
    input  wire pulse_b,     // B 相暂时保留
    output reg  [15:0] speed_val  // 实际速度（freq/13）
);
    // 同步 A 相输入
    reg pulse_d1, pulse_d2;
    wire pulse_rise;

    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n) begin
            pulse_d1 <= 0;
            pulse_d2 <= 0;
        end else begin
            pulse_d1 <= pulse_a;
            pulse_d2 <= pulse_d1;
        end
    end
    assign pulse_rise = pulse_d1 & ~pulse_d2;

    // 1Hz 上升沿检测
    reg clk_1hz_d;
    wire clear_pulse;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n)
            clk_1hz_d <= 0;
        else
            clk_1hz_d <= clk_1hz;
    end
    assign clear_pulse = clk_1hz & ~clk_1hz_d;

    // 脉冲计数并计算速度
    reg [15:0] freq_cnt;
    always @(posedge clk_50m or negedge rst_n) begin
        if (!rst_n) begin
            freq_cnt  <= 0;
            speed_val <= 0;
        end else begin
            if (clear_pulse) begin
                // 每秒锁存一次结果
                speed_val <= freq_cnt / 13;  // 转速计算
                freq_cnt  <= 0;
            end
            if (pulse_rise)
                freq_cnt <= freq_cnt + 1'b1;
        end
    end
endmodule
