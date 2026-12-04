
module register_interface (
    input wire PCLK,
    input wire PRESETn,

    input wire [31:0] reg_addr,
    input wire [31:0] reg_wdata,
    input wire [3:0] reg_wstrb,
    input wire reg_write,
    output reg [31:0] reg_rdata,

    input wire [31:0] t0_count,
    input wire [31:0] t1_count,

    input wire t0_timeout_event,
    input wire t0_compare_event,
    input wire t1_timeout_event,
    input wire t1_compare_event,

    input wire pwm0_compare_event,
    input wire pwm1_compare_event,
    input wire pwm2_compare_event,
    input wire pwm3_compare_event,

    output reg [31:0] t0_ctrl,
    output reg [15:0] t0_prescale,
    output reg [31:0] t0_load,
    output reg [31:0] t0_compare,

    output reg [31:0] t1_ctrl,
    output reg [15:0] t1_prescale,
    output reg [31:0] t1_load,
    output reg [31:0] t1_compare,

    output reg [31:0] pwm_period,
    output reg [31:0] pwm0_duty,
    output reg [31:0] pwm1_duty,
    output reg [31:0] pwm2_duty,
    output reg [31:0] pwm3_duty,
    output reg [3:0] pwm_ctrl,

    output reg [7:0] int_enable,
    output reg [7:0] int_pending,
    output reg [7:0] int_priority
);

    // Register Addresses

    localparam T0_CTRL_ADDR      = 32'h00;
    localparam T0_PRESCALE_ADDR  = 32'h04;
    localparam T0_LOAD_ADDR      = 32'h08;
    localparam T0_COMPARE_ADDR   = 32'h0C;
    localparam T0_COUNT_ADDR     = 32'h10;
    localparam T0_STATUS_ADDR    = 32'h14;

    localparam T1_CTRL_ADDR      = 32'h20;
    localparam T1_PRESCALE_ADDR  = 32'h24;
    localparam T1_LOAD_ADDR      = 32'h28;
    localparam T1_COMPARE_ADDR   = 32'h2C;
    localparam T1_COUNT_ADDR     = 32'h30;
    localparam T1_STATUS_ADDR    = 32'h34;

    localparam PWM_PERIOD_ADDR   = 32'h40;
    localparam PWM0_DUTY_ADDR    = 32'h44;
    localparam PWM1_DUTY_ADDR    = 32'h48;
    localparam PWM2_DUTY_ADDR    = 32'h4C;
    localparam PWM3_DUTY_ADDR    = 32'h50;
    localparam PWM_CTRL_ADDR     = 32'h54;

    localparam INT_ENABLE_ADDR   = 32'h60;
    localparam INT_PENDING_ADDR  = 32'h64;
    localparam INT_PRIORITY_ADDR = 32'h68;

    // Timer Status Flags

    reg t0_timeout_flag;
    reg t0_compare_flag;
    reg t1_timeout_flag;
    reg t1_compare_flag;

    // Byte Write Function

    function [31:0] merge_bytes;
        input [31:0] old_value;
        input [31:0] new_value;
        input [3:0] strobe;
        integer b;
        begin
            merge_bytes = old_value;

            for (b = 0; b < 4; b = b + 1) begin
                if (strobe[b])
                    merge_bytes[b*8 +: 8] =
                        new_value[b*8 +: 8];
            end
        end
    endfunction

    // Register Write and Event Logic

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            t0_ctrl <= 32'b0;
            t0_prescale <= 16'b0;
            t0_load <= 32'b0;
            t0_compare <= 32'b0;

            t1_ctrl <= 32'b0;
            t1_prescale <= 16'b0;
            t1_load <= 32'b0;
            t1_compare <= 32'b0;

            pwm_period <= 32'b0;
            pwm0_duty <= 32'b0;
            pwm1_duty <= 32'b0;
            pwm2_duty <= 32'b0;
            pwm3_duty <= 32'b0;
            pwm_ctrl <= 4'b0;

            int_enable <= 8'b0;
            int_pending <= 8'b0;
            int_priority <= 8'b0;

            t0_timeout_flag <= 1'b0;
            t0_compare_flag <= 1'b0;
            t1_timeout_flag <= 1'b0;
            t1_compare_flag <= 1'b0;

        end

        else begin

            // Normal Register Write

            if (reg_write) begin

                case (reg_addr)

                    T0_CTRL_ADDR:
                        if (reg_wstrb[0])
                            t0_ctrl <= {
                                30'b0,
                                reg_wdata[1:0]
                            };

                    T0_PRESCALE_ADDR: begin
                        if (reg_wstrb[0])
                            t0_prescale[7:0] <= reg_wdata[7:0];

                        if (reg_wstrb[1])
                            t0_prescale[15:8] <= reg_wdata[15:8];
                    end

                    T0_LOAD_ADDR:
                        t0_load <= merge_bytes(
                            t0_load, reg_wdata, reg_wstrb
                        );

                    T0_COMPARE_ADDR:
                        t0_compare <= merge_bytes(
                            t0_compare, reg_wdata, reg_wstrb
                        );

                    T1_CTRL_ADDR:
                        if (reg_wstrb[0])
                            t1_ctrl <= {
                                30'b0,
                                reg_wdata[1:0]
                            };

                    T1_PRESCALE_ADDR: begin
                        if (reg_wstrb[0])
                            t1_prescale[7:0] <= reg_wdata[7:0];

                        if (reg_wstrb[1])
                            t1_prescale[15:8] <= reg_wdata[15:8];
                    end

                    T1_LOAD_ADDR:
                        t1_load <= merge_bytes(
                            t1_load, reg_wdata, reg_wstrb
                        );

                    T1_COMPARE_ADDR:
                        t1_compare <= merge_bytes(
                            t1_compare, reg_wdata, reg_wstrb
                        );

                    PWM_PERIOD_ADDR:
                        pwm_period <= merge_bytes(
                            pwm_period, reg_wdata, reg_wstrb
                        );

                    PWM0_DUTY_ADDR:
                        pwm0_duty <= merge_bytes(
                            pwm0_duty, reg_wdata, reg_wstrb
                        );

                    PWM1_DUTY_ADDR:
                        pwm1_duty <= merge_bytes(
                            pwm1_duty, reg_wdata, reg_wstrb
                        );

                    PWM2_DUTY_ADDR:
                        pwm2_duty <= merge_bytes(
                            pwm2_duty, reg_wdata, reg_wstrb
                        );

                    PWM3_DUTY_ADDR:
                        pwm3_duty <= merge_bytes(
                            pwm3_duty, reg_wdata, reg_wstrb
                        );

                    PWM_CTRL_ADDR:
                        if (reg_wstrb[0])
                            pwm_ctrl <= reg_wdata[3:0];

                    INT_ENABLE_ADDR:
                        if (reg_wstrb[0])
                            int_enable <= reg_wdata[7:0];

                    INT_PRIORITY_ADDR:
                        if (reg_wstrb[0])
                            int_priority <= reg_wdata[7:0];

                    default: begin
                    end

                endcase

                // Timer 0 Status W1C

                if (reg_addr == T0_STATUS_ADDR &&
                    reg_wstrb[0]) begin

                    if (reg_wdata[0])
                        t0_timeout_flag <= 1'b0;

                    if (reg_wdata[1])
                        t0_compare_flag <= 1'b0;

                end

                // Timer 1 Status W1C

                if (reg_addr == T1_STATUS_ADDR &&
                    reg_wstrb[0]) begin

                    if (reg_wdata[0])
                        t1_timeout_flag <= 1'b0;

                    if (reg_wdata[1])
                        t1_compare_flag <= 1'b0;

                end

                // Interrupt Pending W1C

                if (reg_addr == INT_PENDING_ADDR &&
                    reg_wstrb[0]) begin

                    int_pending <=
                        int_pending & ~reg_wdata[7:0];

                end

            end

            // Timer 0 Events

            if (t0_timeout_event) begin
                t0_timeout_flag <= 1'b1;
                int_pending[0] <= 1'b1;
            end

            if (t0_compare_event) begin
                t0_compare_flag <= 1'b1;
                int_pending[1] <= 1'b1;
            end

            // Timer 1 Events

            if (t1_timeout_event) begin
                t1_timeout_flag <= 1'b1;
                int_pending[2] <= 1'b1;
            end

            if (t1_compare_event) begin
                t1_compare_flag <= 1'b1;
                int_pending[3] <= 1'b1;
            end

            // PWM Events

            if (pwm0_compare_event)
                int_pending[4] <= 1'b1;

            if (pwm1_compare_event)
                int_pending[5] <= 1'b1;

            if (pwm2_compare_event)
                int_pending[6] <= 1'b1;

            if (pwm3_compare_event)
                int_pending[7] <= 1'b1;

            // Timer 0 One-shot Auto Disable

            if (t0_timeout_event && !t0_ctrl[1])
                t0_ctrl[0] <= 1'b0;

            // Timer 1 One-shot Auto Disable

            if (t1_timeout_event && !t1_ctrl[1])
                t1_ctrl[0] <= 1'b0;

        end

    end

    // Register Read Logic

    always @(*) begin

        reg_rdata = 32'b0;

        case (reg_addr)

            T0_CTRL_ADDR:
                reg_rdata = t0_ctrl;

            T0_PRESCALE_ADDR:
                reg_rdata = {16'b0, t0_prescale};

            T0_LOAD_ADDR:
                reg_rdata = t0_load;

            T0_COMPARE_ADDR:
                reg_rdata = t0_compare;

            T0_COUNT_ADDR:
                reg_rdata = t0_count;

            T0_STATUS_ADDR:
                reg_rdata = {
                    30'b0,
                    t0_compare_flag,
                    t0_timeout_flag
                };

            T1_CTRL_ADDR:
                reg_rdata = t1_ctrl;

            T1_PRESCALE_ADDR:
                reg_rdata = {16'b0, t1_prescale};

            T1_LOAD_ADDR:
                reg_rdata = t1_load;

            T1_COMPARE_ADDR:
                reg_rdata = t1_compare;

            T1_COUNT_ADDR:
                reg_rdata = t1_count;

            T1_STATUS_ADDR:
                reg_rdata = {
                    30'b0,
                    t1_compare_flag,
                    t1_timeout_flag
                };

            PWM_PERIOD_ADDR:
                reg_rdata = pwm_period;

            PWM0_DUTY_ADDR:
                reg_rdata = pwm0_duty;

            PWM1_DUTY_ADDR:
                reg_rdata = pwm1_duty;

            PWM2_DUTY_ADDR:
                reg_rdata = pwm2_duty;

            PWM3_DUTY_ADDR:
                reg_rdata = pwm3_duty;

            PWM_CTRL_ADDR:
                reg_rdata = {28'b0, pwm_ctrl};

            INT_ENABLE_ADDR:
                reg_rdata = {24'b0, int_enable};

            INT_PENDING_ADDR:
                reg_rdata = {24'b0, int_pending};

            INT_PRIORITY_ADDR:
                reg_rdata = {24'b0, int_priority};

            default:
                reg_rdata = 32'b0;

        endcase

    end

endmodule
