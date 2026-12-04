
`timescale 1ns/1ps

module tb_full_system;

    reg PCLK;
    reg PRESETn;

    reg PSEL;
    reg PENABLE;
    reg PWRITE;

    reg [31:0] PADDR;
    reg [31:0] PWDATA;

    reg [3:0] PSTRB;
    reg [2:0] PPROT;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    wire [3:0] pwm_out;
    wire irq;
    wire [2:0] irq_source;

    integer errors;
    reg [31:0] read_data;

    // =====================================
    // DUT
    // =====================================

    t5_top uut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),

        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),
        .PPROT(PPROT),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),

        .pwm_out(pwm_out),
        .irq(irq),
        .irq_source(irq_source)
    );

    // =====================================
    // CLOCK 50 MHz
    // =====================================

    initial begin
        PCLK = 0;
        forever #10 PCLK = ~PCLK;
    end

    // =====================================
    // APB WRITE TASK
    // =====================================

    task apb_write;

        input [31:0] address;
        input [31:0] data;

        begin

            @(negedge PCLK);

            PSEL   = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b1;

            PADDR  = address;
            PWDATA = data;

            PSTRB  = 4'b1111;

            @(negedge PCLK);

            PENABLE = 1'b1;

            repeat (2) @(posedge PCLK);

            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;

            PADDR   = 32'd0;
            PWDATA  = 32'd0;

        end

    endtask

    // =====================================
    // APB READ TASK
    // =====================================

    task apb_read;

        input [31:0] address;
        output [31:0] data;

        begin

            @(negedge PCLK);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;

            PADDR   = address;
            PWDATA  = 32'd0;

            @(negedge PCLK);

            PENABLE = 1'b1;

            repeat (2) @(posedge PCLK);

            #1;
            data = PRDATA;

            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;

            PADDR   = 32'd0;

        end

    endtask

    // =====================================
    // CHECK TASK
    // =====================================

    task check_value;

        input [31:0] actual;
        input [31:0] expected;
        input [200*8:1] test_name;

        begin

            if (actual === expected) begin

                $display("PASS: %0s", test_name);

            end
            else begin

                $display("FAIL: %0s", test_name);

                $display("EXPECTED = 0x%08h", expected);
                $display("ACTUAL   = 0x%08h", actual);

                errors = errors + 1;

            end

        end

    endtask

    // =====================================
    // MAIN TEST
    // =====================================

    initial begin

        errors = 0;

        PSEL    = 0;
        PENABLE = 0;
        PWRITE  = 0;

        PADDR   = 0;
        PWDATA  = 0;

        PSTRB   = 4'b1111;
        PPROT   = 3'b000;

        PRESETn = 0;

        $display("======================================");
        $display("FULL SYSTEM TEST START");
        $display("======================================");

        // RESET
        repeat (5) @(posedge PCLK);

        @(negedge PCLK);
        PRESETn = 1;

        repeat (3) @(posedge PCLK);

        // =====================================
        // TEST 1: APB REGISTER ACCESS
        // =====================================

        $display("\nTEST 1: APB REGISTER ACCESS");

        apb_write(32'h00000008, 32'd8);

        apb_read(32'h00000008, read_data);

        check_value(
            read_data,
            32'd8,
            "T0_LOAD WRITE AND READ"
        );

        apb_write(32'h00000028, 32'd10);

        apb_read(32'h00000028, read_data);

        check_value(
            read_data,
            32'd10,
            "T1_LOAD WRITE AND READ"
        );

        // =====================================
        // TEST 2: TIMER 0 AND TIMER 1
        // =====================================

        $display("\nTEST 2: TIMER 0 AND TIMER 1");

        // Timer 0
        apb_write(32'h00000004, 32'd0);
        apb_write(32'h0000000C, 32'd4);

        // Timer 1
        apb_write(32'h00000024, 32'd0);
        apb_write(32'h0000002C, 32'd5);

        // Enable Timer 0 and Timer 1
        // Bit 0 = ENABLE
        // Bit 1 = PERIODIC
        // Mode = One-shot

        apb_write(32'h00000000, 32'h00000001);
        apb_write(32'h00000020, 32'h00000001);

        // Enable timer interrupts
        apb_write(32'h00000060, 32'h00000003);

        // Wait for both timers to finish
        repeat (25) @(posedge PCLK);

        // Read pending
        apb_read(32'h00000064, read_data);

        $display("INT_PENDING = %08h", read_data);

        if (read_data[0] && read_data[2]) begin

            $display("PASS: TIMER 0 AND TIMER 1 INTERRUPTS");

        end
        else begin

            $display("FAIL: TIMER INTERRUPTS");
            errors = errors + 1;

        end

        // =====================================
        // TEST 3: INTERRUPT PRIORITY
        // =====================================

        $display("\nTEST 3: INTERRUPT PRIORITY");

        // Enable Timer 0 and Timer 1
        apb_write(32'h00000060, 32'h00000005);

        // Source 0 = HIGH
        // Source 2 = LOW
        // Priority bits [7:0]
        apb_write(32'h00000068, 32'h00000001);

        #1;

        if (irq && irq_source == 3'd0) begin

            $display("PASS: TIMER 0 HIGH PRIORITY WINS");

        end
        else begin

            $display("FAIL: TIMER 0 PRIORITY");
            $display("IRQ = %b SOURCE = %d", irq, irq_source);

            errors = errors + 1;

        end

        // =====================================
        // TEST 4: PWM GENERATION
        // =====================================

        $display("\nTEST 4: PWM GENERATION");

        // Disable timer interrupts
        apb_write(32'h00000060, 32'h00000000);

        // PWM period = 10
        apb_write(32'h00000040, 32'd10);

        // PWM0 duty = 5
        apb_write(32'h00000044, 32'd5);

        // Enable PWM0
        apb_write(32'h00000054, 32'd1);

        repeat (15) @(posedge PCLK);

        if (pwm_out[0] === 1'b0 ||
            pwm_out[0] === 1'b1) begin

            $display("PASS: PWM0 OUTPUT IS DEFINED");

        end
        else begin

            $display("FAIL: PWM0 OUTPUT UNKNOWN");
            errors = errors + 1;

        end

        // =====================================
        // TEST 5: PWM INTERRUPT
        // =====================================

        $display("\nTEST 5: PWM INTERRUPT");

        // Enable PWM0 interrupt (source 4)
        apb_write(32'h00000060, 32'h00000010);

        // Disable PWM0 output to stop repeated compare events
        apb_write(32'h00000054, 32'd0);

        // Wait for pending to settle
        repeat (3) @(posedge PCLK);

        apb_read(32'h00000064, read_data);

        $display("INT_PENDING = %08h", read_data);

        if (read_data[4]) begin

            $display("PASS: PWM0 INTERRUPT PENDING");

        end
        else begin

            $display("FAIL: PWM0 INTERRUPT PENDING");
            errors = errors + 1;

        end

        // =====================================
        // TEST 6: W1C PENDING CLEAR
        // =====================================

        $display("\nTEST 6: W1C PENDING CLEAR");

        // Clear PWM0 pending bit
        apb_write(32'h00000064, 32'h00000010);

        apb_read(32'h00000064, read_data);

        if (read_data[4] == 1'b0) begin

            $display("PASS: PWM0 PENDING CLEARED");

        end
        else begin

            $display("FAIL: PWM0 PENDING NOT CLEARED");
            errors = errors + 1;

        end

        // =====================================
        // TEST 7: IRQ DEASSERT
        // =====================================

        $display("\nTEST 7: IRQ DEASSERT");

        // Disable all interrupts
        apb_write(32'h00000060, 32'h00000000);

        #1;

        if (irq == 1'b0) begin

            $display("PASS: IRQ DEASSERTED");

        end
        else begin

            $display("FAIL: IRQ NOT DEASSERTED");
            errors = errors + 1;

        end

        // =====================================
        // FINAL RESULT
        // =====================================

        $display("\n======================================");

        if (errors == 0) begin

            $display("ALL FULL SYSTEM TESTS PASSED");

        end
        else begin

            $display("FULL SYSTEM TEST FAILED");
            $display("TOTAL ERRORS = %0d", errors);

        end

        $display("======================================");

        #100;
        $stop;

    end

    // =====================================
    // MONITOR
    // =====================================

    initial begin

        $monitor(
            "TIME=%0t | PWM=%b | IRQ=%b | IRQ_SOURCE=%d",
            $time,
            pwm_out,
            irq,
            irq_source
        );

    end

endmodule
