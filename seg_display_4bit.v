//
//module seg_display_4bit (
//    input  wire        clk,            // 系统时钟 50MHz
//    input  wire        rst_n,          // 异步复位
//    input  wire [3:0]  bcd_thousands,
//    input  wire [3:0]  bcd_hundreds,
//    input  wire [3:0]  bcd_tens,
//    input  wire [3:0]  bcd_ones,
//    output reg  [6:0]  seg,
//    output reg  [3:0]  an
//);
//
//    // -----------------------------
//    // 内部寄存器
//    // -----------------------------
//    reg [15:0] clk_div;        // 分频寄存器
//    wire scan_clk;             // 扫描时钟
//    reg [1:0] scan_sel;
//    reg [3:0] digit;
//    reg [6:0] seg_data;
//
//    // -----------------------------
//    // 分频逻辑：50MHz -> ~762Hz
//    // -----------------------------
//    always @(posedge clk or negedge rst_n) begin
//        if (!rst_n)
//            clk_div <= 0;
//        else
//            clk_div <= clk_div + 1;
//    end
//    assign scan_clk = clk_div[15]; // 可调高低位改变频率
//
//    // -----------------------------
//    // 扫描计数器
//    // -----------------------------
//    always @(posedge scan_clk or negedge rst_n) begin
//        if (!rst_n)
//            scan_sel <= 0;
//        else
//            scan_sel <= scan_sel + 1'b1;
//    end
//
//    // -----------------------------
//    // 选择当前显示数字
//    // -----------------------------
//    always @(*) begin
//        case (scan_sel)
//            2'd0: begin digit = bcd_ones;     an = 4'b1110; end
//            2'd1: begin digit = bcd_tens;     an = 4'b1101; end
//            2'd2: begin digit = bcd_hundreds; an = 4'b1011; end
//            2'd3: begin digit = bcd_thousands;an = 4'b0111; end
//        endcase
//    end
//
//    // -----------------------------
//    // 段码映射
//    // -----------------------------
//    always @(*) begin
//        case (digit)
//            4'd0: seg_data = 7'b1111110;
//            4'd1: seg_data = 7'b0110000;
//            4'd2: seg_data = 7'b1101101;
//            4'd3: seg_data = 7'b1111001;
//            4'd4: seg_data = 7'b0110011;
//            4'd5: seg_data = 7'b1011011;
//            4'd6: seg_data = 7'b1011111;
//            4'd7: seg_data = 7'b1110000;
//            4'd8: seg_data = 7'b1111111;
//            4'd9: seg_data = 7'b1111011;
//            default: seg_data = 7'b0000000;
//        endcase
//    end
//
//    // -----------------------------
//    // 输出段选信号
//    // -----------------------------
//    always @(posedge scan_clk or negedge rst_n) begin
//        if (!rst_n)
//            seg <= 7'b0000000;
//        else
//            seg <= seg_data;
//    end
//
//endmodule
module seg_display_4bit (
    input  wire        clk,            // 系统时钟 50MHz
    input  wire        rst_n,          // 异步复位（低有效）
    input  wire [3:0]  bcd_thousands,  // 千位
    input  wire [3:0]  bcd_hundreds,   // 百位
    input  wire [3:0]  bcd_tens,       // 十位
    input  wire [3:0]  bcd_ones,       // 个位
    output reg  [6:0]  seg,            // 段选输出 a~g（共阴极）
    output reg  [3:0]  an              // 位选输出
);

    // ----------------------------------------
    // 内部寄存器定义
    // ----------------------------------------
    reg [15:0] scan_sel;        // 位扫描计数器（用于4位轮流显示）
    reg [3:0]  digit;           // 当前要显示的数字
    reg [6:0]  seg_data;        // 当前要显示的段码
    reg [15:0] clk_div_cnt;     // 分频计数器
    reg        scan_clk;        // 分频后的扫描时钟（约1kHz）

    // ----------------------------------------
    // 分频逻辑：50 MHz → 1 kHz
    // ----------------------------------------
    // 目标：1kHz周期 = 1ms；50MHz下一个周期是 20ns
    // 1ms / 20ns = 50,000 → 分频系数为 50,000 / 2 = 25,000 （取一半计数翻转）
    // 所以计数到 25,000 时翻转一次输出信号 scan_clk
    // 最终频率 ≈ 50MHz / (25,000 * 2) = 1kHz
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            clk_div_cnt <= 16'd0;
            scan_clk    <= 1'b0;
        end else if (clk_div_cnt >= 16'd24999) begin
            clk_div_cnt <= 16'd0;
            scan_clk    <= ~scan_clk;   // 翻转输出时钟
        end else begin
            clk_div_cnt <= clk_div_cnt + 1'b1;
        end
    end

    // ----------------------------------------
    // 位选扫描计数（用分频后的1kHz扫描时钟）
    // ----------------------------------------
    always @(posedge scan_clk or negedge rst_n) begin
        if (!rst_n)
            scan_sel <= 0;
        else
            scan_sel <= scan_sel + 1'b1;  // 循环选择4位
    end

    // ----------------------------------------
    // 选择当前显示的数字与位选信号
    // ----------------------------------------
    always @(*) begin
        case (scan_sel[1:0])
            2'd0: begin digit = bcd_ones;      an = 4'b1110; end // 个位
            2'd1: begin digit = bcd_tens;      an = 4'b1101; end // 十位
            2'd2: begin digit = bcd_hundreds;  an = 4'b1011; end // 百位
            2'd3: begin digit = bcd_thousands; an = 4'b0111; end // 千位
        endcase
    end

    // ----------------------------------------
    // 段码映射（共阴极数码管）
    // ----------------------------------------
    always @(*) begin
        case (digit)
            4'd0: seg_data = 7'b1111110;
            4'd1: seg_data = 7'b0110000;
            4'd2: seg_data = 7'b1101101;
            4'd3: seg_data = 7'b1111001;
            4'd4: seg_data = 7'b0110011;
            4'd5: seg_data = 7'b1011011;
            4'd6: seg_data = 7'b1011111;
            4'd7: seg_data = 7'b1110000;
            4'd8: seg_data = 7'b1111111;
            4'd9: seg_data = 7'b1111011;
            default: seg_data = 7'b0000000; // 全灭
        endcase
    end

    // ----------------------------------------
    // 输出段选信号
    // ----------------------------------------
    always @(posedge scan_clk or negedge rst_n) begin
        if (!rst_n)
            seg <= 7'b0000000;
        else
            seg <= seg_data;
    end

endmodule

