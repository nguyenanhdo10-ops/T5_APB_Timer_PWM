module de2_115_top_NEW (
    input  wire        CLOCK_50,
    input  wire [17:0] SW,

    output wire [17:0] LEDR,
    output wire [8:0]  LEDG,

    output wire [35:0] GPIO_0,

    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4,
    output wire [6:0] HEX5,
    output wire [6:0] HEX6,
    output wire [6:0] HEX7,

    // Onboard LCD
    output reg  [7:0] LCD_DATA,
    output reg        LCD_EN,
    output reg        LCD_RS,
    output wire       LCD_RW,
    output wire       LCD_ON
);

    //==================================================
    // 1. RESET
    // SW17 = 0: RESET
    // SW17 = 1: RUN
    //==================================================

    wire reset_n;
    assign reset_n = SW[17];

    //==================================================
    // 2. APB MASTER SIGNALS
    //==================================================

    reg         psel;
    reg         penable;
    reg         pwrite;
    reg  [31:0] paddr;
    reg  [31:0] pwdata;
    reg  [3:0]  pstrb;
    reg  [2:0]  pprot;

    wire [31:0] prdata;
    wire        pready;
    wire        pslverr;

    wire [3:0] pwm_out;
    wire       irq;
    wire [2:0] irq_source;

    //==================================================
    // 3. EXTERNAL GPIO: 5 LEDs + BUZZER
    //==================================================

    reg        irq_d;
    reg        buzzer_active;
    reg        buzzer_wave;
    reg [13:0] buzzer_divider;
    reg [23:0] buzzer_duration;

    assign GPIO_0[0] = pwm_out[0];
    assign GPIO_0[2] = pwm_out[1];
    assign GPIO_0[4] = pwm_out[2];
    assign GPIO_0[6] = pwm_out[3];
    assign GPIO_0[8] = irq;
    assign GPIO_0[10] = buzzer_active & buzzer_wave;

    assign GPIO_0[1] = 1'b0;
    assign GPIO_0[3] = 1'b0;
    assign GPIO_0[5] = 1'b0;
    assign GPIO_0[7] = 1'b0;
    assign GPIO_0[9] = 1'b0;
    assign GPIO_0[35:11] = 25'b0;

    //==================================================
    // 4. BUZZER CONTROL
    // 2 kHz, approximately 200 ms
    //==================================================

    always @(posedge CLOCK_50 or negedge reset_n) begin
        if (!reset_n) begin
            irq_d           <= 1'b0;
            buzzer_active   <= 1'b0;
            buzzer_wave     <= 1'b0;
            buzzer_divider  <= 14'd0;
            buzzer_duration <= 24'd0;
        end else begin
            irq_d <= irq;

            if (irq && !irq_d) begin
                buzzer_active   <= 1'b1;
                buzzer_wave     <= 1'b0;
                buzzer_divider  <= 14'd0;
                buzzer_duration <= 24'd0;
            end else if (buzzer_active) begin
                if (buzzer_duration >= 24'd9999999) begin
                    buzzer_active   <= 1'b0;
                    buzzer_wave     <= 1'b0;
                    buzzer_divider  <= 14'd0;
                    buzzer_duration <= 24'd0;
                end else begin
                    buzzer_duration <= buzzer_duration + 1'b1;

                    if (buzzer_divider >= 14'd12499) begin
                        buzzer_divider <= 14'd0;
                        buzzer_wave <= ~buzzer_wave;
                    end else begin
                        buzzer_divider <= buzzer_divider + 1'b1;
                    end
                end
            end else begin
                buzzer_wave <= 1'b0;
                buzzer_divider <= 14'd0;
            end
        end
    end

    //==================================================
    // 5. LCD CONNECTION
    //==================================================

    assign LCD_RW = 1'b0;
    assign LCD_ON = 1'b1;

    localparam LCD_POWER_WAIT  = 3'd0;
    localparam LCD_SETUP       = 3'd1;
    localparam LCD_SETUP_WAIT  = 3'd2;
    localparam LCD_ENABLE      = 3'd3;
    localparam LCD_ENABLE_WAIT = 3'd4;
    localparam LCD_DISABLE     = 3'd5;
    localparam LCD_DELAY       = 3'd6;
    localparam LCD_DONE        = 3'd7;

    reg [2:0]  lcd_state;
    reg [5:0]  lcd_step;
    reg [20:0] lcd_counter;

    // LCD command execution delay at 50 MHz
    wire [20:0] lcd_delay_limit;

    assign lcd_delay_limit =
        (lcd_step == 6'd0) ? 21'd249999 :
        ((lcd_step == 6'd1 || lcd_step == 6'd2) ? 21'd9999 :
        (lcd_step == 6'd4) ? 21'd99999 :
        21'd2499);

    reg [7:0] lcd_byte;
    reg       lcd_rs_value;

    //==================================================
    // LCD CHARACTER ROM
    // First line:  ANH DO
    // Second line: QUANG TIEN
    //==================================================

    function [7:0] lcd_line1_char;
        input [3:0] position;
        begin
            case (position)
                4'd0: lcd_line1_char = "A";
                4'd1: lcd_line1_char = "N";
                4'd2: lcd_line1_char = "H";
                4'd3: lcd_line1_char = " ";
                4'd4: lcd_line1_char = "D";
                4'd5: lcd_line1_char = "O";
                default: lcd_line1_char = " ";
            endcase
        end
    endfunction

    function [7:0] lcd_line2_char;
        input [3:0] position;
        begin
            case (position)
                4'd0: lcd_line2_char = "Q";
                4'd1: lcd_line2_char = "U";
                4'd2: lcd_line2_char = "A";
                4'd3: lcd_line2_char = "N";
                4'd4: lcd_line2_char = "G";
                4'd5: lcd_line2_char = " ";
                4'd6: lcd_line2_char = "T";
                4'd7: lcd_line2_char = "I";
                4'd8: lcd_line2_char = "E";
                4'd9: lcd_line2_char = "N";
                default: lcd_line2_char = " ";
            endcase
        end
    endfunction

    // Select LCD byte for each transmission step
    always @(*) begin
        lcd_byte = 8'h20;
        lcd_rs_value = 1'b0;

        case (lcd_step)
            // LCD initialization
            6'd0: lcd_byte = 8'h38;
            6'd1: lcd_byte = 8'h38;
            6'd2: lcd_byte = 8'h38;
            6'd3: lcd_byte = 8'h0C;
            6'd4: lcd_byte = 8'h01;
            6'd5: lcd_byte = 8'h06;

            // Set first line address
            6'd6: lcd_byte = 8'h80;

            // First line characters
            6'd7, 6'd8, 6'd9, 6'd10,
            6'd11, 6'd12, 6'd13, 6'd14,
            6'd15, 6'd16, 6'd17, 6'd18,
            6'd19, 6'd20, 6'd21, 6'd22: begin
                lcd_byte = lcd_line1_char(lcd_step - 6'd7);
                lcd_rs_value = 1'b1;
            end

            // Set second line address
            6'd23: lcd_byte = 8'hC0;

            // Second line characters
            6'd24, 6'd25, 6'd26, 6'd27,
            6'd28, 6'd29, 6'd30, 6'd31,
            6'd32, 6'd33, 6'd34, 6'd35,
            6'd36, 6'd37, 6'd38, 6'd39: begin
                lcd_byte = lcd_line2_char(lcd_step - 6'd24);
                lcd_rs_value = 1'b1;
            end

            default: begin
                lcd_byte = 8'h20;
                lcd_rs_value = 1'b0;
            end
        endcase
    end

    //==================================================
    // LCD CONTROLLER FSM
    // CLOCK_50 = 50 MHz
    //==================================================

    always @(posedge CLOCK_50 or negedge reset_n) begin
        if (!reset_n) begin
            lcd_state   <= LCD_POWER_WAIT;
            lcd_step    <= 6'd0;
            lcd_counter <= 21'd0;

            LCD_DATA <= 8'h00;
            LCD_RS   <= 1'b0;
            LCD_EN   <= 1'b0;
        end else begin
            case (lcd_state)

                // Wait 20 ms after reset
                LCD_POWER_WAIT: begin
                    LCD_EN <= 1'b0;

                    if (lcd_counter >= 21'd999999) begin
                        lcd_counter <= 21'd0;
                        lcd_state <= LCD_SETUP;
                    end else begin
                        lcd_counter <= lcd_counter + 1'b1;
                    end
                end

                // Put data and RS on LCD pins
                LCD_SETUP: begin
                    LCD_DATA <= lcd_byte;
                    LCD_RS <= lcd_rs_value;
                    LCD_EN <= 1'b0;

                    lcd_counter <= 21'd0;
                    lcd_state <= LCD_SETUP_WAIT;
                end

                // Wait for data setup: 1 us
                LCD_SETUP_WAIT: begin
                    if (lcd_counter >= 21'd49) begin
                        lcd_counter <= 21'd0;
                        lcd_state <= LCD_ENABLE;
                    end else begin
                        lcd_counter <= lcd_counter + 1'b1;
                    end
                end

                // Enable pulse starts
                LCD_ENABLE: begin
                    LCD_EN <= 1'b1;
                    lcd_counter <= 21'd0;
                    lcd_state <= LCD_ENABLE_WAIT;
                end

                // Keep enable high for 1 us
                LCD_ENABLE_WAIT: begin
                    if (lcd_counter >= 21'd49) begin
                        lcd_counter <= 21'd0;
                        lcd_state <= LCD_DISABLE;
                    end else begin
                        lcd_counter <= lcd_counter + 1'b1;
                    end
                end

                // Finish enable pulse
                LCD_DISABLE: begin
                    LCD_EN <= 1'b0;
                    lcd_counter <= 21'd0;
                    lcd_state <= LCD_DELAY;
                end

                // Wait for LCD to process the command
                LCD_DELAY: begin
                    if (lcd_counter >= lcd_delay_limit) begin
                        lcd_counter <= 21'd0;

                        if (lcd_step == 6'd39) begin
                            lcd_state <= LCD_DONE;
                        end else begin
                            lcd_step <= lcd_step + 1'b1;
                            lcd_state <= LCD_SETUP;
                        end
                    end else begin
                        lcd_counter <= lcd_counter + 1'b1;
                    end
                end

                // LCD has finished displaying the message
                LCD_DONE: begin
                    LCD_EN <= 1'b0;
                    LCD_RS <= 1'b0;
                end

                default: begin
                    lcd_state <= LCD_POWER_WAIT;
                    lcd_counter <= 21'd0;
                    lcd_step <= 6'd0;
                end
            endcase
        end
    end

    //==================================================
    // 6. APB REGISTER ADDRESSES
    //==================================================

    localparam T0_CTRL      = 32'h00;
    localparam T0_PRESCALE  = 32'h04;
    localparam T0_LOAD      = 32'h08;
    localparam T0_COMPARE   = 32'h0C;

    localparam T1_CTRL      = 32'h20;
    localparam T1_PRESCALE  = 32'h24;
    localparam T1_LOAD      = 32'h28;
    localparam T1_COMPARE   = 32'h2C;

    localparam PWM_PERIOD   = 32'h40;
    localparam PWM0_DUTY    = 32'h44;
    localparam PWM1_DUTY    = 32'h48;
    localparam PWM2_DUTY    = 32'h4C;
    localparam PWM3_DUTY    = 32'h50;
    localparam PWM_CTRL     = 32'h54;

    localparam INT_ENABLE   = 32'h60;
    localparam INT_PRIORITY = 32'h68;

    //==================================================
    // 7. APB MASTER FSM
    //==================================================

    localparam IDLE        = 3'd0;
    localparam SETUP       = 3'd1;
    localparam ACCESS      = 3'd2;
    localparam ACCESS_WAIT = 3'd3;

    reg [2:0] state;

    reg [3:0] init_index;
    reg       init_done;

    reg [31:0] cmd_addr;
    reg [31:0] cmd_data;

    //==================================================
    // 8. PWM RAMP CONTROL
    //==================================================

    reg [31:0] ramp_duty;
    reg        ramp_up;

    reg [25:0] ramp_counter;
    reg        update_pending;

    //==================================================
    // 9. INITIALIZATION COMMAND GENERATOR
    //==================================================

    always @(*) begin
        cmd_addr = 32'h00000000;
        cmd_data = 32'h00000000;

        case (init_index)
            4'd0: begin
                cmd_addr = PWM_PERIOD;
                cmd_data = 32'd100000;
            end

            4'd1: begin
                cmd_addr = PWM0_DUTY;
                cmd_data = 32'd25000;
            end

            4'd2: begin
                cmd_addr = PWM1_DUTY;
                cmd_data = 32'd10000;
            end

            4'd3: begin
                cmd_addr = PWM2_DUTY;
                cmd_data = 32'd50000;
            end

            4'd4: begin
                cmd_addr = PWM3_DUTY;
                cmd_data = 32'd100000;
            end

            4'd5: begin
                cmd_addr = PWM_CTRL;
                cmd_data = 32'h0000000F;
            end

            4'd6: begin
                cmd_addr = T0_PRESCALE;
                cmd_data = 32'd0;
            end

            4'd7: begin
                cmd_addr = T0_LOAD;
                cmd_data = 32'd25000000;
            end

            4'd8: begin
                cmd_addr = T0_COMPARE;
                cmd_data = 32'd12500000;
            end

            4'd9: begin
                cmd_addr = T0_CTRL;
                cmd_data = 32'd3;
            end

            4'd10: begin
                cmd_addr = T1_PRESCALE;
                cmd_data = 32'd0;
            end

            4'd11: begin
                cmd_addr = T1_LOAD;
                cmd_data = 32'd50000000;
            end

            4'd12: begin
                cmd_addr = T1_COMPARE;
                cmd_data = 32'd25000000;
            end

            4'd13: begin
                cmd_addr = T1_CTRL;
                cmd_data = 32'd3;
            end

            4'd14: begin
                cmd_addr = INT_ENABLE;
                cmd_data = 32'h0000000F;
            end

            4'd15: begin
                cmd_addr = INT_PRIORITY;
                cmd_data = 32'h00000002;
            end

            default: begin
                cmd_addr = PWM0_DUTY;
                cmd_data = ramp_duty;
            end
        endcase
    end

    //==================================================
    // 10. APB MASTER + PWM RAMP
    //==================================================

    always @(posedge CLOCK_50 or negedge reset_n) begin
        if (!reset_n) begin
            state           <= IDLE;

            psel            <= 1'b0;
            penable         <= 1'b0;
            pwrite          <= 1'b0;

            paddr           <= 32'd0;
            pwdata          <= 32'd0;

            pstrb           <= 4'b1111;
            pprot           <= 3'b000;

            init_index      <= 4'd0;
            init_done       <= 1'b0;

            ramp_duty       <= 32'd25000;
            ramp_up         <= 1'b1;

            ramp_counter    <= 26'd0;
            update_pending  <= 1'b0;
        end else begin

            // PWM BRIGHTNESS RAMP
            if (init_done) begin
                if (ramp_counter >= 26'd500000) begin
                    ramp_counter <= 26'd0;

                    if (ramp_up) begin
                        if (ramp_duty >= 32'd100000) begin
                            ramp_duty <= 32'd99000;
                            ramp_up <= 1'b0;
                        end else begin
                            ramp_duty <= ramp_duty + 32'd1000;
                        end
                    end else begin
                        if (ramp_duty == 32'd0) begin
                            ramp_duty <= 32'd1000;
                            ramp_up <= 1'b1;
                        end else begin
                            ramp_duty <= ramp_duty - 32'd1000;
                        end
                    end

                    update_pending <= 1'b1;
                end else begin
                    ramp_counter <= ramp_counter + 1'b1;
                end
            end

            // APB MASTER FSM
            case (state)
                IDLE: begin
                    psel <= 1'b0;
                    penable <= 1'b0;

                    if (!init_done) begin
                        paddr <= cmd_addr;
                        pwdata <= cmd_data;

                        pwrite <= 1'b1;
                        pstrb <= 4'b1111;
                        pprot <= 3'b000;

                        psel <= 1'b1;
                        state <= SETUP;
                    end else if (update_pending) begin
                        paddr <= PWM0_DUTY;
                        pwdata <= ramp_duty;

                        pwrite <= 1'b1;
                        pstrb <= 4'b1111;
                        pprot <= 3'b000;

                        psel <= 1'b1;
                        state <= SETUP;
                    end
                end

                SETUP: begin
                    psel <= 1'b1;
                    penable <= 1'b1;
                    state <= ACCESS;
                end

                ACCESS: begin
                    state <= ACCESS_WAIT;
                end

                ACCESS_WAIT: begin
                    if (pready) begin
                        psel <= 1'b0;
                        penable <= 1'b0;
                        state <= IDLE;

                        if (!init_done) begin
                            if (init_index == 4'd15) begin
                                init_done <= 1'b1;
                            end else begin
                                init_index <= init_index + 1'b1;
                            end
                        end else begin
                            update_pending <= 1'b0;
                        end
                    end
                end

                default: begin
                    state <= IDLE;
                    psel <= 1'b0;
                    penable <= 1'b0;
                end
            endcase
        end
    end

    //==================================================
    // 11. T5 APB TIMER PWM CORE
    //==================================================

    t5_top u_t5_top (
        .PCLK       (CLOCK_50),
        .PRESETn    (reset_n),

        .PSEL       (psel),
        .PENABLE    (penable),
        .PWRITE     (pwrite),

        .PADDR      (paddr),
        .PWDATA     (pwdata),
        .PSTRB      (pstrb),
        .PPROT      (pprot),

        .PRDATA     (prdata),
        .PREADY     (pready),
        .PSLVERR    (pslverr),

        .pwm_out    (pwm_out),
        .irq        (irq),
        .irq_source (irq_source)
    );

    //==================================================
    // 12. ONBOARD LED OUTPUT
    //==================================================

    assign LEDR[0] = pwm_out[0];
    assign LEDR[1] = pwm_out[1];
    assign LEDR[2] = pwm_out[2];
    assign LEDR[3] = pwm_out[3];

    assign LEDR[6:4] = irq_source;
    assign LEDR[17:7] = 11'b0;

    assign LEDG[0] = irq;
    assign LEDG[7:1] = 7'b0;
    assign LEDG[8] = 1'b0;

    //==================================================
    // 13. SEVEN-SEGMENT DISPLAY: 27/11/2026
    // HEX7..HEX0 = 2 7 1 1 2 0 2 6
    // Active LOW
    //==================================================

    assign HEX7 = 7'b0100100; // 2
    assign HEX6 = 7'b1111000; // 7
    assign HEX5 = 7'b1111001; // 1
    assign HEX4 = 7'b1111001; // 1
    assign HEX3 = 7'b0100100; // 2
    assign HEX2 = 7'b1000000; // 0
    assign HEX1 = 7'b0100100; // 2
    assign HEX0 = 7'b0000010; // 6

endmodule