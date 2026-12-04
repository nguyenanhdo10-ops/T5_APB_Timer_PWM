
module apb_slave (
    input wire PCLK,
    input wire PRESETn,

    // APB4 Interface
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [31:0] PADDR,
    input wire [31:0] PWDATA,
    input wire [3:0] PSTRB,
    input wire [2:0] PPROT,

    output wire [31:0] PRDATA,
    output wire PREADY,
    output wire PSLVERR,

    // Register Interface
    output wire [31:0] reg_addr,
    output wire [31:0] reg_wdata,
    output wire [3:0] reg_wstrb,
    output wire reg_write,

    input wire [31:0] reg_rdata
);

    localparam IDLE   = 2'b00;
    localparam SETUP  = 2'b01;
    localparam ACCESS = 2'b10;

    reg [1:0] state;
    reg [1:0] next_state;

    // State Register

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn)
            state <= IDLE;

        else
            state <= next_state;

    end

    // Next State Logic

    always @(*) begin

        next_state = state;

        case (state)

            IDLE: begin

                if (PSEL)
                    next_state = SETUP;

                else
                    next_state = IDLE;

            end

            SETUP: begin

                if (!PSEL)
                    next_state = IDLE;

                else if (PENABLE)
                    next_state = ACCESS;

                else
                    next_state = SETUP;

            end

            ACCESS: begin

                if (!PREADY)
                    next_state = ACCESS;

                else if (PSEL && !PENABLE)
                    next_state = SETUP;

                else
                    next_state = IDLE;

            end

            default:
                next_state = IDLE;

        endcase

    end

    // APB Outputs

    assign PREADY = 1'b1;
    assign PSLVERR = 1'b0;

    assign PRDATA = reg_rdata;

    // Register Connections

    assign reg_addr = PADDR;
    assign reg_wdata = PWDATA;
    assign reg_wstrb = PSTRB;

    assign reg_write =
        (state == ACCESS) &&
        PSEL &&
        PENABLE &&
        PWRITE &&
        PREADY;

endmodule
