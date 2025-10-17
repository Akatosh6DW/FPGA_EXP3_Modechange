//module top(
//    input  wire        clk,
//    input  wire        rst_n,      // 外部复位，暂不使用
//    input  wire [4:0]  key_in,     // K1~K5
//    input  wire        sensor_L,   // 循迹左
//    input  wire        sensor_M,   // 循迹中
//    input  wire        sensor_R,   // 循迹右
//    output reg  [1:0]  mode,
//    output reg  [7:0]  motorL_pwm,
//    output reg  [7:0]  motorR_pwm,
//    output wire [6:0]  seg,
//    output wire [3:0]  an,
//    output reg         ledL,
//    output reg         ledR
//);
//
//    wire [4:0] key_clean;
//    reg  [4:0] key_prev;
//    wire [4:0] key_trigger;  // 各按键下降沿触发信号
//    wire rst_int = 1'b1;     // 恒高，不复位
//
//    // ------------------ 消抖 ------------------
//    debounce_multi #(.N(5)) u_debounce (
//        .clk(clk),
//        .rst_n(rst_int),
//        .key_in(key_in),
//        .key_out(key_clean)
//    );
//
//    // ------------------ 按键下降沿检测 ------------------
//    always @(posedge clk) key_prev <= key_clean;
//    assign key_trigger = key_prev & (~key_clean);  // 高→低触发
//
//    // ------------------ 模式切换 ------------------
//	 
//	 reg [1:0] prev_mode;
//    always @(posedge clk) begin
//    prev_mode <= mode;  // 记录上一个模式
//		if (key_trigger[0])
//        mode <= mode + 1'b1;
//	 end
//
//    // ------------------ 电机任务 ------------------
//    task task_motor;
//        input [7:0] speedL;
//        input [7:0] speedR;
//        begin
//            motorL_pwm <= speedL;
//            motorR_pwm <= speedR;
//        end
//    endtask
//
//    // 模式00：停止
//    task task00;
//        begin
//            task_motor(0,0);
//        end
//    endtask
//
//    // 模式01：循迹（根据三路传感器）
//    task task01;
//        begin
//            if (sensor_M) begin
//                task_motor(80,80);   // 中间 -> 直行
//            end
//            else if (sensor_L) begin
//                task_motor(0,80);    // 左 -> 右转
//            end
//            else if (sensor_R) begin
//                task_motor(80,0);    // 右 -> 左转
//            end
//            else begin
//                task_motor(0,0);     // 丢线 -> 停止
//            end
//        end
//    endtask
//
//    // 模式10：固定左转
//    task task10;
//        begin
//            task_motor(80,80);
//        end
//    endtask
//
//    // ------------------ 模式11：单击切换动作 ------------------
//    reg [1:0] manual_state; // 00=直行  01=左转  10=右转
//    initial manual_state = 2'b00; // 默认直行
//
//    always @(posedge clk) begin
//    // 进入模式11时自动设为直行
//    if (prev_mode != 2'b11 && mode == 2'b11)
//        manual_state <= 2'b00;
//    else if (key_trigger[2])
//        manual_state <= 2'b01;  // K3 左转
//    else if (key_trigger[3])
//        manual_state <= 2'b10;  // K4 右转
//    else if (key_trigger[4])
//        manual_state <= 2'b00;  // K5 直行
//	 end
//
//
//    task task11;
//        begin
//            case(manual_state)
//                2'b00: task_motor(80,80); // 直行
//                2'b01: task_motor(0,80);  // 左转
//                2'b10: task_motor(80,0);  // 右转
//                default: task_motor(80,80);
//            endcase
//        end
//    endtask
//
//    // ------------------ 模式选择 ------------------
//    always @(posedge clk) begin
//        case(mode)
//            2'b00: task00();
//            2'b01: task01();
//            2'b10: task10();
//            2'b11: task11();
//        endcase
//    end
//
//    // ------------------ LED 指示 ------------------
//    always @(*) begin
//        ledL = (motorL_pwm > 0);
//        ledR = (motorR_pwm > 0);
//    end
//
//    // ------------------ 数码管显示 ------------------
//    reg [3:0] bcd_thousands, bcd_hundreds, bcd_tens, bcd_ones;
//    always @(*) begin
//        bcd_thousands = (motorL_pwm % 100) / 10;
//        bcd_hundreds  = motorL_pwm % 10;
//        bcd_tens      = (motorR_pwm % 100) / 10;
//        bcd_ones      = motorR_pwm % 10;
//    end
//
//    seg_display_4bit u_seg(
//        .clk(clk),
//        .rst_n(rst_int),
//        .bcd_thousands(bcd_thousands),
//        .bcd_hundreds(bcd_hundreds),
//        .bcd_tens(bcd_tens),
//        .bcd_ones(bcd_ones),
//        .seg(seg),
//        .an(an)
//    );
//
//endmodule
//

module top(
    input  wire        clk,        // 50MHz
    input  wire        rst_n,
    input  wire [4:0]  key_in,
    input  wire        sensor_L,
    input  wire        sensor_M,
    input  wire        sensor_R,
    input  wire        pulseA,     // 编码器 A 相
    input  wire        pulseB,     // 编码器 B 相（保留）
    output reg  [1:0]  mode,
    output reg  [7:0]  motorL_pwm,
    output reg  [7:0]  motorR_pwm,
    output wire [6:0]  seg,
    output wire [3:0]  an,
	 output wire PC11,            // 异常段1
    output wire PD12,             // 异常段2
	 output wire PC9,             // 异常段3
    output reg         ledL,
    output reg         ledR
);
    wire [4:0] key_clean;
    reg  [4:0] key_prev;
    wire [4:0] key_trigger;
    wire rst_int = 1'b1;

    // 消抖
    debounce_multi #(.N(5)) u_debounce (
        .clk(clk),
        .rst_n(rst_int),
        .key_in(key_in),
        .key_out(key_clean)
    );

    // 按键下降沿
    always @(posedge clk) key_prev <= key_clean;
    assign key_trigger = key_prev & (~key_clean);

    // 模式切换
    reg [1:0] prev_mode;
    always @(posedge clk) begin
        prev_mode <= mode;
        if (key_trigger[0])
            mode <= mode + 1'b1;
    end

    // ------------------ 分频与测速 ------------------
    wire clk_1hz;
    wire [15:0] speed_val;

    pulse_div_1hz u_div(
        .clk_in(clk),
        .rst_n(rst_n),
        .clk_out(clk_1hz)
    );

    motor_freq_counter u_counter(
        .clk_50m(clk),
        .clk_1hz(clk_1hz),
        .rst_n(rst_n),
        .pulse_a(pulseA),
        .pulse_b(pulseB),
        .speed_val(speed_val)
    );

    // ------------------ 电机任务 ------------------
    task task_motor;
        input [7:0] speedL;
        input [7:0] speedR;
        begin
            motorL_pwm <= speedL;
            motorR_pwm <= speedR;
        end
    endtask

    task task00; begin task_motor(0,0); end endtask

    task task01;
        begin
            if (sensor_M)
                task_motor(speed_val, speed_val);
            else if (sensor_L)
                task_motor(0, speed_val);
            else if (sensor_R)
                task_motor(speed_val, 0);
            else
                task_motor(0, 0);
        end
    endtask

    task task10; begin task_motor(speed_val, speed_val); end endtask

    reg [1:0] manual_state;
    initial manual_state = 2'b00;

    always @(posedge clk) begin
        if (prev_mode != 2'b11 && mode == 2'b11)
            manual_state <= 2'b00;
        else if (key_trigger[2])
            manual_state <= 2'b01;
        else if (key_trigger[3])
            manual_state <= 2'b10;
        else if (key_trigger[4])
            manual_state <= 2'b00;
    end

    task task11;
        begin
            case(manual_state)
                2'b00: task_motor(speed_val, speed_val);
                2'b01: task_motor(0, speed_val);
                2'b10: task_motor(speed_val, 0);
                default: task_motor(speed_val, speed_val);
            endcase
        end
    endtask

    always @(posedge clk) begin
        case(mode)
            2'b00: task00();
            2'b01: task01();
            2'b10: task10();
            2'b11: task11();
        endcase
    end

    always @(*) begin
        ledL = (motorL_pwm > 0);
        ledR = (motorR_pwm > 0);
    end

    // 数码管显示
    reg [3:0] bcd_thousands, bcd_hundreds, bcd_tens, bcd_ones;
    always @(*) begin
        bcd_thousands = (motorL_pwm % 100) / 10;
        bcd_hundreds  = motorL_pwm % 10;
        bcd_tens      = (motorR_pwm % 100) / 10;
        bcd_ones      = motorR_pwm % 10;
    end

    seg_display_4bit u_seg(
        .clk(clk),
        .rst_n(rst_int),
        .bcd_thousands(bcd_thousands),
        .bcd_hundreds(bcd_hundreds),
        .bcd_tens(bcd_tens),
        .bcd_ones(bcd_ones),
        .seg(seg),
        .an(an)
    );
	 
	 wire bugfix_PC11 = 1'b1;
    wire bugfix_PD12 = 1'b1;
	 wire bugfix_PC9 = 1'b0;


    assign PC11 = bugfix_PC11;
    assign PD12 = bugfix_PD12;
	 assign PC9 = bugfix_PC9;

	
endmodule
