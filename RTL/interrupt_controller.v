
module interrupt_controller (
    input wire [7:0] int_enable,
    input wire [7:0] int_pending,
    input wire [7:0] int_priority,

    output reg irq,
    output reg [2:0] irq_source
);

    wire [7:0] interrupt_request;

    reg found;
    reg best_priority;

    integer i;

    // Check enabled pending interrupts

    assign interrupt_request = int_enable & int_pending;

    // Priority Arbitration

    always @(*) begin

        irq = 1'b0;
        irq_source = 3'b000;

        found = 1'b0;
        best_priority = 1'b0;

        // Search from source 0 to source 7

        for (i = 0; i < 8; i = i + 1) begin

            if (interrupt_request[i]) begin

                if (!found ||
                    (int_priority[i] > best_priority)) begin

                    found = 1'b1;
                    best_priority = int_priority[i];
                    irq_source = i;

                end

            end

        end

        // IRQ Output

        if (found)
            irq = 1'b1;

    end

endmodule
