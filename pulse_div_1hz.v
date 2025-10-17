module pulse_div_1hz (
    input  wire clk_in,    // 50MHz 输入时钟
    input  wire rst_n,
    output reg  clk_out
);
    reg [25:0] cnt;  // 50_000_000 / 2 = 25_000_000

    always @(posedge clk_in or negedge rst_n) begin
        if (!rst_n) begin
            cnt     <= 26'd0;
            clk_out <= 1'b0;
        end else begin
            if (cnt == 26'd24_999_999) begin
                cnt     <= 26'd0;
                clk_out <= ~clk_out;
            end else begin
                cnt <= cnt + 1'd1;
            end
        end
    end
endmodule
