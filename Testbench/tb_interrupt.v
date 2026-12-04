
`timescale 1ns/1ps

module tb_interrupt;

    reg [7:0] int_enable;
    reg [7:0] int_pending;
    reg [7:0] int_priority;

    wire irq;
    wire [2:0] irq_source;

    integer errors;

    // DUT
    interrupt_controller uut (
        .int_enable(int_enable),
        .int_pending(int_pending),
        .int_priority(int_priority),
        .irq(irq),
        .irq_source(irq_source)
    );

    // CHECK TASK
    task check_result;
        input expected_irq;
        input [2:0] expected_source;
        input [200*8:1] test_name;

        begin
            #10;

            if (irq === expected_irq &&
                irq_source === expected_source) begin

                $display("PASS: %0s", test_name);

            end
            else begin

                $display("FAIL: %0s", test_name);

                $display("Expected IRQ = %b, SOURCE = %d",
                         expected_irq, expected_source);

                $display("Actual   IRQ = %b, SOURCE = %d",
                         irq, irq_source);

                errors = errors + 1;

            end
        end
    endtask

    // MAIN TEST
    initial begin

        errors = 0;

        int_enable   = 8'b00000000;
        int_pending  = 8'b00000000;
        int_priority = 8'b00000000;

        $display("--------------------------------------");
        $display("INTERRUPT CONTROLLER TEST START");
        $display("--------------------------------------");

        // =====================================
        // TEST 1: NO INTERRUPT
        // =====================================

        $display("\nTEST 1: NO INTERRUPT");

        int_enable  = 8'b00000000;
        int_pending = 8'b00000000;

        check_result(1'b0, 3'd0, "NO INTERRUPT REQUEST");

        // =====================================
        // TEST 2: INTERRUPT DISABLED
        // =====================================

        $display("\nTEST 2: INTERRUPT DISABLED");

        int_enable  = 8'b00000000;
        int_pending = 8'b00000001;

        check_result(1'b0, 3'd0, "PENDING BUT DISABLED");

        // =====================================
        // TEST 3: SINGLE INTERRUPT
        // =====================================

        $display("\nTEST 3: SINGLE INTERRUPT");

        int_enable  = 8'b00000001;
        int_pending = 8'b00000001;

        check_result(1'b1, 3'd0, "SOURCE 0 INTERRUPT");

        // =====================================
        // TEST 4: INTERRUPT SOURCE 7
        // =====================================

        $display("\nTEST 4: SOURCE 7");

        int_enable  = 8'b10000000;
        int_pending = 8'b10000000;

        check_result(1'b1, 3'd7, "SOURCE 7 INTERRUPT");

        // =====================================
        // TEST 5: HIGH PRIORITY WINS
        // =====================================

        $display("\nTEST 5: HIGH PRIORITY");

        int_enable   = 8'b00000011;
        int_pending  = 8'b00000011;

        // Source 0 = LOW
        // Source 1 = HIGH
        int_priority = 8'b00000010;

        check_result(1'b1, 3'd1, "HIGH PRIORITY SOURCE 1 WINS");

        // =====================================
        // TEST 6: LOW PRIORITY WINS WHEN ALONE
        // =====================================

        $display("\nTEST 6: LOW PRIORITY");

        int_enable   = 8'b00000001;
        int_pending  = 8'b00000001;
        int_priority = 8'b00000000;

        check_result(1'b1, 3'd0, "LOW PRIORITY SOURCE 0");

        // =====================================
        // TEST 7: EQUAL PRIORITY
        // =====================================

        $display("\nTEST 7: EQUAL PRIORITY");

        int_enable   = 8'b00000011;
        int_pending  = 8'b00000011;
        int_priority = 8'b00000000;

        check_result(1'b1, 3'd0, "EQUAL PRIORITY SELECTS SOURCE 0");

        // =====================================
        // TEST 8: HIGH PRIORITY AMONG 4 SOURCES
        // =====================================

        $display("\nTEST 8: MULTIPLE INTERRUPTS");

        int_enable   = 8'b00001111;
        int_pending  = 8'b00001111;

        // Source 0 = LOW
        // Source 1 = HIGH
        // Source 2 = LOW
        // Source 3 = HIGH
        int_priority = 8'b00001010;

        check_result(1'b1, 3'd1, "SOURCE 1 WINS EQUAL HIGH PRIORITY");

        // =====================================
        // TEST 9: PRIORITY SOURCE 7
        // =====================================

        $display("\nTEST 9: SOURCE 7 HIGH PRIORITY");

        int_enable   = 8'b10000011;
        int_pending  = 8'b10000011;

        // Source 7 = HIGH
        // Source 0 and 1 = LOW
        int_priority = 8'b10000000;

        check_result(1'b1, 3'd7, "SOURCE 7 HIGH PRIORITY WINS");

        // =====================================
        // TEST 10: DISABLE ONE SOURCE
        // =====================================

        $display("\nTEST 10: DISABLE SOURCE");

        // Source 0 is disabled
        // Source 1 remains enabled
        int_enable   = 8'b00000010;
        int_pending  = 8'b00000011;
        int_priority = 8'b00000001;

        check_result(1'b1, 3'd1, "DISABLED SOURCE 0 IS IGNORED");

        // =====================================
        // SUMMARY
        // =====================================

        $display("\n--------------------------------------");

        if (errors == 0) begin
            $display("ALL INTERRUPT TESTS PASSED");
        end
        else begin
            $display("INTERRUPT TEST FAILED: %0d ERROR(S)", errors);
        end

        $display("--------------------------------------");

        #20;
        $stop;

    end

    // MONITOR
    initial begin

        $monitor(
            "TIME=%0t | ENABLE=%b | PENDING=%b | PRIORITY=%b | IRQ=%b | SOURCE=%d",
            $time,
            int_enable,
            int_pending,
            int_priority,
            irq,
            irq_source
        );

    end

endmodule
