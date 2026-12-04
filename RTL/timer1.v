
module timer1 (
    input wire clk,
    input wire reset_n,

    input wire [31:0] t1_ctrl,
    input wire [15:0] t1_prescale,
    input wire [31:0] t1_load,
    input wire [31:0] t1_compare,

    output reg [31:0] t1_count,

    output wire t1_timeout_event,
    output wire t1_compare_event
);

    localparam IDLE     = 2'b00;
    localparam LOAD     = 2'b01;
    localparam COUNTING = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    reg [15:0] prescale_count;

    wire timer_enable;
    wire timer_mode;
    wire timer_tick;

    assign timer_enable = t1_ctrl[0];
    assign timer_mode   = t1_ctrl[1];

    assign timer_tick =
        (state == COUNTING) &&
        (prescale_count == t1_prescale);

    assign t1_timeout_event =
        timer_tick &&
        timer_enable &&
        (t1_count == t1_load) &&
        (t1_load != 32'b0);

    assign t1_compare_event =
        timer_tick &&
        timer_enable &&
        (t1_count == t1_compare);

    // State Register

    always @(posedge clk or negedge reset_n) begin

        if (!reset_n)
            state <= IDLE;

        else
            state <= next_state;

    end

    // Next State Logic

    always @(*) begin

        next_state = state;

        case (state)

            IDLE: begin

                if (timer_enable)
                    next_state = LOAD;

                else
                    next_state = IDLE;

            end

            LOAD: begin

                next_state = COUNTING;

            end

            COUNTING: begin

                if (!timer_enable)
                    next_state = IDLE;

                else if (timer_tick &&
                         (t1_count == t1_load) &&
                         (t1_load != 32'b0) &&
                         !timer_mode)
                    next_state = IDLE;

                else
                    next_state = COUNTING;

            end

            default: begin

                next_state = IDLE;

            end

        endcase

    end

    // Counter and Prescaler Logic

    always @(posedge clk or negedge reset_n) begin

        if (!reset_n) begin

            t1_count <= 32'b0;
            prescale_count <= 16'b0;

        end

        else begin

            case (state)

                IDLE: begin

                    prescale_count <= 16'b0;

                end

                LOAD: begin

                    t1_count <= 32'b0;
                    prescale_count <= 16'b0;

                end

                COUNTING: begin

                    if (!timer_enable) begin

                        prescale_count <= 16'b0;

                    end

                    else if (timer_tick) begin

                        prescale_count <= 16'b0;

                        if (t1_count == t1_load &&
                            t1_load != 32'b0) begin

                            if (timer_mode)
                                t1_count <= 32'b0;

                        end

                        else begin

                            t1_count <= t1_count + 1'b1;

                        end

                    end

                    else begin

                        prescale_count <=
                            prescale_count + 1'b1;

                    end

                end

                default: begin

                    t1_count <= 32'b0;
                    prescale_count <= 16'b0;

                end

            endcase

        end

    end

endmodule
