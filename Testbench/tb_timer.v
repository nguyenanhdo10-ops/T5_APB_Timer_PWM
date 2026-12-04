
`timescale 1ns/1ps

module tb_timer;

    reg clk;
    reg reset_n;

    reg [31:0] t0_ctrl;
    reg [15:0] t0_prescale;
    reg [31:0] t0_load;
    reg [31:0] t0_compare;

    reg [31:0] t1_ctrl;
    reg [15:0] t1_prescale;
    reg [31:0] t1_load;
    reg [31:0] t1_compare;

    wire [31:0] t0_count;
    wire t0_timeout_event;
    wire t0_compare_event;

    wire [31:0] t1_count;
    wire t1_timeout_event;
    wire t1_compare_event;

    integer errors;
    integer cycles;

    // TIMER 0
    timer0 uut_timer0 (
        .clk(clk),
        .reset_n(reset_n),
        .t0_ctrl(t0_ctrl),
        .t0_prescale(t0_prescale),
        .t0_load(t0_load),
        .t0_compare(t0_compare),
        .t0_count(t0_count),
        .t0_timeout_event(t0_timeout_event),
        .t0_compare_event(t0_compare_event)
    );

    // TIMER 1
    timer1 uut_timer1 (
        .clk(clk),
        .reset_n(reset_n),
        .t1_ctrl(t1_ctrl),
        .t1_prescale(t1_prescale),
        .t1_load(t1_load),
        .t1_compare(t1_compare),
        .t1_count(t1_count),
        .t1_timeout_event(t1_timeout_event),
        .t1_compare_event(t1_compare_event)
    );

    // CLOCK 50 MHz
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    // MAIN TEST
    initial begin

        errors = 0;
        cycles = 0;

        reset_n = 1'b0;

        t0_ctrl = 32'd0;
        t0_prescale = 16'd0;
        t0_load = 32'd0;
        t0_compare = 32'd0;

        t1_ctrl = 32'd0;
        t1_prescale = 16'd0;
        t1_load = 32'd0;
        t1_compare = 32'd0;

        $display("--------------------------------");
        $display("TIMER0 AND TIMER1 TEST START");
        $display("--------------------------------");

        // RESET
        repeat (5) @(posedge clk);

        @(negedge clk);
        reset_n = 1'b1;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 1: TIMER0 ONE-SHOT
        // =====================================

        $display("\nTEST 1: TIMER0 ONE-SHOT");

        @(negedge clk);

        t0_load = 32'd5;
        t0_compare = 32'd3;
        t0_prescale = 16'd0;
        t0_ctrl = 32'b01;

        wait (t0_compare_event == 1'b1);
        $display("PASS: TIMER0 COMPARE EVENT");

        wait (t0_timeout_event == 1'b1);
        $display("PASS: TIMER0 TIMEOUT EVENT");

        // Simulate Register Interface auto-clear
        @(negedge clk);
        t0_ctrl[0] = 1'b0;

        // Wait for Timer to stop
        repeat (5) @(posedge clk);
        #1;

        if (t0_count == 32'd5) begin
            $display("PASS: TIMER0 ONE-SHOT STOPPED");
        end
        else begin
            $display("FAIL: TIMER0 ONE-SHOT COUNT=%d",
                     t0_count);
            errors = errors + 1;
        end

        // Disable Timer0
        @(negedge clk);
        t0_ctrl = 32'd0;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 2: TIMER0 PERIODIC
        // =====================================

        $display("\nTEST 2: TIMER0 PERIODIC");

        @(negedge clk);

        t0_load = 32'd5;
        t0_compare = 32'd3;
        t0_prescale = 16'd0;
        t0_ctrl = 32'b11;

        wait (t0_timeout_event == 1'b1);
        $display("PASS: TIMER0 PERIODIC TIMEOUT 1");

        // Wait for next timeout
        @(negedge clk);
        wait (t0_timeout_event == 1'b1);

        $display("PASS: TIMER0 PERIODIC TIMEOUT 2");

        // Disable Timer0
        @(negedge clk);
        t0_ctrl = 32'd0;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 3: TIMER1 ONE-SHOT
        // =====================================

        $display("\nTEST 3: TIMER1 ONE-SHOT");

        @(negedge clk);

        t1_load = 32'd6;
        t1_compare = 32'd4;
        t1_prescale = 16'd0;
        t1_ctrl = 32'b01;

        wait (t1_compare_event == 1'b1);
        $display("PASS: TIMER1 COMPARE EVENT");

        wait (t1_timeout_event == 1'b1);
        $display("PASS: TIMER1 TIMEOUT EVENT");

        // Simulate Register Interface auto-clear
        @(negedge clk);
        t1_ctrl[0] = 1'b0;

        // Wait for Timer to stop
        repeat (5) @(posedge clk);
        #1;

        if (t1_count == 32'd6) begin
            $display("PASS: TIMER1 ONE-SHOT STOPPED");
        end
        else begin
            $display("FAIL: TIMER1 ONE-SHOT COUNT=%d",
                     t1_count);
            errors = errors + 1;
        end

        // Disable Timer1
        @(negedge clk);
        t1_ctrl = 32'd0;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 4: TIMER1 PERIODIC
        // =====================================

        $display("\nTEST 4: TIMER1 PERIODIC");

        @(negedge clk);

        t1_load = 32'd6;
        t1_compare = 32'd4;
        t1_prescale = 16'd0;
        t1_ctrl = 32'b11;

        wait (t1_timeout_event == 1'b1);
        $display("PASS: TIMER1 PERIODIC TIMEOUT 1");

        // Wait for next timeout
        @(negedge clk);
        wait (t1_timeout_event == 1'b1);

        $display("PASS: TIMER1 PERIODIC TIMEOUT 2");

        // Disable Timer1
        @(negedge clk);
        t1_ctrl = 32'd0;

        repeat (3) @(posedge clk);

        // =====================================
        // TEST 5: TIMER0 PRESCALER
        // =====================================

        $display("\nTEST 5: TIMER0 PRESCALER");

        @(negedge clk);

        t0_load = 32'd100;
        t0_compare = 32'd50;
        t0_prescale = 16'd3;
        t0_ctrl = 32'b01;

        // Wait until count reaches 1
        wait (t0_count == 32'd1);

        cycles = 0;

        // Measure clock cycles to count 2
        while (t0_count != 32'd2) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        if (cycles == 4) begin
            $display("PASS: TIMER0 PRESCALER = 4 CLOCK CYCLES");
        end
        else begin
            $display("FAIL: TIMER0 PRESCALER = %d CYCLES",
                     cycles);
            errors = errors + 1;
        end

        // Disable Timer0
        @(negedge clk);
        t0_ctrl = 32'd0;

        // =====================================
        // TEST SUMMARY
        // =====================================

        $display("\n--------------------------------");

        if (errors == 0) begin
            $display("ALL TIMER TESTS PASSED");
        end
        else begin
            $display("TIMER TEST FAILED: %0d error(s)", errors);
        end

        $display("--------------------------------");

        #100;
        $stop;

    end

    // MONITOR
    initial begin

        $monitor(
            "TIME=%0t | T0_COUNT=%d T0_TIMEOUT=%b T0_COMPARE=%b | T1_COUNT=%d T1_TIMEOUT=%b T1_COMPARE=%b",
            $time,
            t0_count,
            t0_timeout_event,
            t0_compare_event,
            t1_count,
            t1_timeout_event,
            t1_compare_event
        );

    end

endmodule
