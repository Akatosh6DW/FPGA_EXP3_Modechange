module debounce_multi #(
    parameter N = 5  // 按键数量
)(
    input wire clk,
    input wire rst_n,
    input wire [N-1:0] key_in,   // 原始按键输入
    output reg [N-1:0] key_out   // 消抖后输出
);
    integer i;
    reg [19:0] cnt [N-1:0];
    reg key_sync [N-1:0];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            for (i=0; i<N; i=i+1) begin
                key_sync[i] <= 1'b1;
                key_out[i] <= 1'b1;
                cnt[i] <= 0;
            end
        else begin
            for (i=0; i<N; i=i+1) begin
                key_sync[i] <= key_in[i];
                if (key_sync[i] != key_out[i]) begin
                    cnt[i] <= cnt[i] + 1;
                    if (cnt[i] == 20'd999_999) begin
                        key_out[i] <= key_sync[i];
                        cnt[i] <= 0;
                    end
                end else begin
                    cnt[i] <= 0;
                end
            end
        end
    end
endmodule
