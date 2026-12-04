
module pwm_generator (
    input wire clk,
    input wire reset_n,

    input wire [31:0] pwm_period,

    input wire [31:0] pwm0_duty,
    input wire [31:0] pwm1_duty,
    input wire [31:0] pwm2_duty,
    input wire [31:0] pwm3_duty,

    input wire [3:0] pwm_ctrl,

    output reg [3:0] pwm_out,

    output wire pwm0_compare_event,
    output wire pwm1_compare_event,
    output wire pwm2_compare_event,
    output wire pwm3_compare_event
);

    reg [31:0] pwm_counter;

    // PWM Counter
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            pwm_counter <= 32'd0;
        end
        else if (pwm_period == 0) begin
            pwm_counter <= 32'd0;
        end
        else if (pwm_counter >= pwm_period - 1'b1) begin
            pwm_counter <= 32'd0;
        end
        else begin
            pwm_counter <= pwm_counter + 1'b1;
        end
    end

    // PWM Output
    always @(*) begin
        pwm_out[0] = pwm_ctrl[0] &&
                     (pwm_period != 0) &&
                     (pwm_counter < pwm0_duty);

        pwm_out[1] = pwm_ctrl[1] &&
                     (pwm_period != 0) &&
                     (pwm_counter < pwm1_duty);

        pwm_out[2] = pwm_ctrl[2] &&
                     (pwm_period != 0) &&
                     (pwm_counter < pwm2_duty);

        pwm_out[3] = pwm_ctrl[3] &&
                     (pwm_period != 0) &&
                     (pwm_counter < pwm3_duty);
    end

    // PWM Compare Events
    // Events only occur when the corresponding PWM channel is enabled.

    assign pwm0_compare_event =
        pwm_ctrl[0] &&
        (pwm_period != 0) &&
        (pwm0_duty > 0) &&
        (pwm0_duty < pwm_period) &&
        (pwm_counter == pwm0_duty);

    assign pwm1_compare_event =
        pwm_ctrl[1] &&
        (pwm_period != 0) &&
        (pwm1_duty > 0) &&
        (pwm1_duty < pwm_period) &&
        (pwm_counter == pwm1_duty);

    assign pwm2_compare_event =
        pwm_ctrl[2] &&
        (pwm_period != 0) &&
        (pwm2_duty > 0) &&
        (pwm2_duty < pwm_period) &&
        (pwm_counter == pwm2_duty);

    assign pwm3_compare_event =
        pwm_ctrl[3] &&
        (pwm_period != 0) &&
        (pwm3_duty > 0) &&
        (pwm3_duty < pwm_period) &&
        (pwm_counter == pwm3_duty);

endmodule
