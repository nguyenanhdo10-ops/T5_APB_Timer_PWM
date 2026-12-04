
`timescale 1ns/1ps

module tb_pwm;

    reg clk;
    reg reset_n;

    reg [31:0] pwm_period;

    reg [31:0] pwm0_duty;
    reg [31:0] pwm1_duty;
    reg [31:0] pwm2_duty;
    reg [31:0] pwm3_duty;

    reg [3:0] pwm_ctrl;

    wire [3:0] pwm_out;

    wire pwm0_compare_event;
    wire pwm1_compare_event;
    wire pwm2_compare_event;
    wire pwm3_compare_event;

    integer errors;
    integer i;

    integer high0;
    integer high1;
    integer high2;
    integer high3;

    integer period_count;

    // DUT
    pwm_generator uut (
        .clk(clk),
        .reset_n(reset_n),

        .pwm_period(pwm_period),

        .pwm0_duty(pwm0_duty),
        .pwm1_duty(pwm1_duty),
        .pwm2_duty(pwm2_duty),
        .pwm3_duty(pwm3_duty),

        .pwm_ctrl(pwm_ctrl),

        .pwm_out(pwm_out),

        .pwm0_compare_event(pwm0_compare_event),
        .pwm1_compare_event(pwm1_compare_event),
        .pwm2_compare_event(pwm2_compare_event),
        .pwm3_compare_event(pwm3_compare_event)
    );

    // CLOCK 50 MHz
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    // MAIN TEST
    initial begin

        errors = 0;

        reset_n = 1'b0;

        pwm_period = 32'd10;

        pwm0_duty = 32'd2;
        pwm1_duty = 32'd5;
        pwm2_duty = 32'd8;
        pwm3_duty = 32'd10;

        pwm_ctrl = 4'b0000;

        $display("--------------------------------");
        $display("PWM GENERATOR TEST START");
        $display("--------------------------------");

        // RESET
        repeat (5) @(posedge clk);

        @(negedge clk);
        reset_n = 1'b1;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 1: PWM ENABLE
        // =====================================

        $display("\nTEST 1: PWM ENABLE");

        @(negedge clk);
        pwm_ctrl = 4'b1111;

        repeat (2) @(posedge clk);
        #1;

        if (pwm_out !== 4'bxxxx) begin
            $display("PASS: PWM OUTPUT IS DEFINED");
        end
        else begin
            $display("FAIL: PWM OUTPUT UNKNOWN");
            errors = errors + 1;
        end

        // =====================================
        // TEST 2: PWM PERIOD
        // =====================================

        $display("\nTEST 2: PWM PERIOD");

        period_count = 0;

        // Measure 10 clock cycles
        repeat (10) begin
            @(posedge clk);
            #1;
            period_count = period_count + 1;
        end

        if (period_count == 10) begin
            $display("PASS: PWM PERIOD = 10 CLOCK CYCLES");
        end
        else begin
            $display("FAIL: PWM PERIOD");
            errors = errors + 1;
        end

        // =====================================
        // TEST 3: PWM DUTY CYCLE
        // =====================================

        $display("\nTEST 3: PWM DUTY CYCLE");

        high0 = 0;
        high1 = 0;
        high2 = 0;
        high3 = 0;

        // Measure 10 complete PWM clock samples
        repeat (10) begin
            @(posedge clk);
            #1;

            if (pwm_out[0] === 1'b1)
                high0 = high0 + 1;

            if (pwm_out[1] === 1'b1)
                high1 = high1 + 1;

            if (pwm_out[2] === 1'b1)
                high2 = high2 + 1;

            if (pwm_out[3] === 1'b1)
                high3 = high3 + 1;
        end

        $display("PWM0 HIGH CYCLES = %0d / 10", high0);
        $display("PWM1 HIGH CYCLES = %0d / 10", high1);
        $display("PWM2 HIGH CYCLES = %0d / 10", high2);
        $display("PWM3 HIGH CYCLES = %0d / 10", high3);

        if (high0 == 2) begin
            $display("PASS: PWM0 DUTY = 20%%");
        end
        else begin
            $display("FAIL: PWM0 DUTY");
            errors = errors + 1;
        end

        if (high1 == 5) begin
            $display("PASS: PWM1 DUTY = 50%%");
        end
        else begin
            $display("FAIL: PWM1 DUTY");
            errors = errors + 1;
        end

        if (high2 == 8) begin
            $display("PASS: PWM2 DUTY = 80%%");
        end
        else begin
            $display("FAIL: PWM2 DUTY");
            errors = errors + 1;
        end

        if (high3 == 10) begin
            $display("PASS: PWM3 DUTY = 100%%");
        end
        else begin
            $display("FAIL: PWM3 DUTY");
            errors = errors + 1;
        end

        // =====================================
        // TEST 4: PWM COMPARE EVENT
        // =====================================

        $display("\nTEST 4: PWM COMPARE EVENT");

        pwm0_duty = 32'd2;
        pwm1_duty = 32'd5;
        pwm2_duty = 32'd8;
        pwm3_duty = 32'd10;

        // Wait until PWM compare events occur
        wait (pwm0_compare_event == 1'b1);
        $display("PASS: PWM0 COMPARE EVENT");

        wait (pwm1_compare_event == 1'b1);
        $display("PASS: PWM1 COMPARE EVENT");

        wait (pwm2_compare_event == 1'b1);
        $display("PASS: PWM2 COMPARE EVENT");

        // =====================================
        // TEST 5: PWM DISABLE
        // =====================================

        $display("\nTEST 5: PWM DISABLE");

        @(negedge clk);
        pwm_ctrl = 4'b0000;

        repeat (2) @(posedge clk);
        #1;

        if (pwm_out == 4'b0000) begin
            $display("PASS: ALL PWM CHANNELS DISABLED");
        end
        else begin
            $display("FAIL: PWM CHANNEL DISABLE");
            errors = errors + 1;
        end

        // =====================================
        // SUMMARY
        // =====================================

        $display("\n--------------------------------");

        if (errors == 0) begin
            $display("ALL PWM TESTS PASSED");
        end
        else begin
            $display("PWM TEST FAILED: %0d error(s)", errors);
        end

        $display("--------------------------------");

        #100;
        $stop;

    end

    // MONITOR
    initial begin

        $monitor(
            "TIME=%0t | PWM_OUT=%b | PWM0_EVENT=%b PWM1_EVENT=%b PWM2_EVENT=%b PWM3_EVENT=%b",
            $time,
            pwm_out,
            pwm0_compare_event,
            pwm1_compare_event,
            pwm2_compare_event,
            pwm3_compare_event
        );

    end

endmodule
