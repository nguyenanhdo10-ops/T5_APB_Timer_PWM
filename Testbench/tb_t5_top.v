
`timescale 1ns/1ps

module tb_t5_top;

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

    // DUT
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

    // CLOCK 50 MHz
    initial begin
        PCLK = 1'b0;
        forever #10 PCLK = ~PCLK;
    end

    // APB WRITE TASK
    task apb_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;

        begin
            // SETUP PHASE
            @(negedge PCLK);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;
            PSTRB   = strobe;
            PPROT   = 3'b000;

            // ACCESS PHASE
            @(negedge PCLK);
            PENABLE = 1'b1;

            // First clock: SETUP -> ACCESS
            @(posedge PCLK);

            // Second clock: register write
            @(posedge PCLK);
            #1;

            if (PSLVERR !== 1'b0) begin
                $display("ERROR: APB WRITE at address %h", address);
                errors = errors + 1;
            end
            else begin
                $display("APB WRITE: Address=%h Data=%h",
                         address, data);
            end

            // END TRANSFER
            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PSTRB   = 4'b0000;
        end
    endtask

    // APB READ TASK
    task apb_read;
        input [31:0] address;
        output [31:0] data;

        begin
            // SETUP PHASE
            @(negedge PCLK);

            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;
            PWDATA  = 32'b0;
            PSTRB   = 4'b0000;
            PPROT   = 3'b000;

            // ACCESS PHASE
            @(negedge PCLK);
            PENABLE = 1'b1;

            // Wait until ACCESS state
            @(posedge PCLK);
            #1;

            data = PRDATA;

            // END TRANSFER
            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
        end
    endtask

    // CHECK REGISTER TASK
    task check_register;
        input [31:0] address;
        input [31:0] expected;

        reg [31:0] actual;

        begin
            apb_read(address, actual);

            if (actual !== expected) begin
                $display(
                    "FAIL: Address=%h Expected=%h Actual=%h",
                    address, expected, actual
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: Address=%h Data=%h",
                    address, actual
                );
            end
        end
    endtask

    // MAIN TEST
    initial begin

        errors = 0;

        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PWRITE  = 1'b0;

        PADDR   = 32'b0;
        PWDATA  = 32'b0;
        PSTRB   = 4'b0000;
        PPROT   = 3'b000;

        // RESET
        $display("--------------------------------");
        $display("T5_APB_Timer_PWM TEST START");
        $display("--------------------------------");

        PRESETn = 1'b0;

        repeat (5) @(posedge PCLK);

        @(negedge PCLK);
        PRESETn = 1'b1;

        repeat (3) @(posedge PCLK);

        // TEST 1: TIMER REGISTER
        $display("\nTEST 1: TIMER REGISTER");

        apb_write(32'h00000008, 32'd100, 4'b1111);
        check_register(32'h00000008, 32'd100);

        apb_write(32'h0000000C, 32'd50, 4'b1111);
        check_register(32'h0000000C, 32'd50);

        // TEST 2: PWM REGISTER
        $display("\nTEST 2: PWM REGISTER");

        apb_write(32'h00000040, 32'd10, 4'b1111);
        check_register(32'h00000040, 32'd10);

        apb_write(32'h00000044, 32'd5, 4'b1111);
        check_register(32'h00000044, 32'd5);

        // ENABLE PWM CHANNEL 0
        apb_write(32'h00000054, 32'h00000001, 4'b0001);
        check_register(32'h00000054, 32'h00000001);

        // TEST 3: PWM OUTPUT
        $display("\nTEST 3: PWM OUTPUT");

        repeat (40) @(posedge PCLK);

        if ((pwm_out[0] === 1'b0) ||
            (pwm_out[0] === 1'b1)) begin

            $display("PASS: PWM0 output is valid");
        end
        else begin
            $display("FAIL: PWM0 output is unknown");
            errors = errors + 1;
        end

        // TEST 4: INTERRUPT
        $display("\nTEST 4: INTERRUPT");

        // ENABLE PWM0 INTERRUPT
        apb_write(32'h00000060, 32'h00000010, 4'b0001);

        // SET PWM0 PRIORITY TO HIGH
        apb_write(32'h00000068, 32'h00000010, 4'b0001);

        // WAIT FOR PWM COMPARE EVENT
        repeat (30) @(posedge PCLK);

        if (irq === 1'b1) begin

            $display("PASS: IRQ asserted");

            if (irq_source == 3'd4) begin
                $display("PASS: IRQ source = PWM0_COMPARE");
            end
            else begin
                $display("FAIL: Incorrect IRQ source = %d", irq_source);
                errors = errors + 1;
            end

        end
        else begin
            $display("FAIL: IRQ not asserted");
            errors = errors + 1;
        end

        // TEST 5: INTERRUPT PENDING
        $display("\nTEST 5: INTERRUPT PENDING");

        apb_read(32'h00000064, read_data);

        if (read_data[4] === 1'b1) begin
            $display("PASS: PWM0 pending flag is set");
        end
        else begin
            $display("FAIL: PWM0 pending flag is not set");
            errors = errors + 1;
        end

        // DISABLE PWM0
        apb_write(32'h00000054, 32'h00000000, 4'b0001);

        // CLEAR PWM0 PENDING FLAG (W1C)
        apb_write(32'h00000064, 32'h00000010, 4'b0001);

        // CHECK PENDING FLAG
        apb_read(32'h00000064, read_data);

        if (read_data[4] === 1'b0) begin
            $display("PASS: PWM0 pending flag cleared");
        end
        else begin
            $display("FAIL: PWM0 pending flag not cleared");
            errors = errors + 1;
        end

        // SUMMARY
        $display("\n--------------------------------");

        if (errors == 0) begin
            $display("ALL TESTS PASSED");
        end
        else begin
            $display("TEST FAILED: %0d error(s)", errors);
        end

        $display("--------------------------------");

        #100;
        $stop;

    end

endmodule
