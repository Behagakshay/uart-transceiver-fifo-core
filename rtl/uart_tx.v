//==============================================================================
// File: uart_tx.v
// Description: UART Transmit State Machine.
//              Serializes 8-bit data payload with start bit, optional parity
//              (even/odd), and 1 stop bit on each 1x baud tick.
//==============================================================================
`timescale 1ns/1ps

module uart_tx #(
    parameter DATA_WIDTH = 8,
    parameter PARITY_EN  = 1,
    parameter PARITY_ODD = 0
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  tx_tick,
    input  wire                  tx_start,
    input  wire [DATA_WIDTH-1:0] tx_data,
    output reg                   tx_line,
    output reg                   tx_busy,
    output reg                   tx_done
);

    localparam S_IDLE  = 3'd0;
    localparam S_START = 3'd1;
    localparam S_DATA  = 3'd2;
    localparam S_PAR   = 3'd3;
    localparam S_STOP  = 3'd4;

    reg [2:0]            state;
    reg [2:0]            bit_cnt;
    reg [DATA_WIDTH-1:0] shift_reg;
    reg                  parity_bit;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= S_IDLE;
            tx_line    <= 1'b1; // Idle line is high
            tx_busy    <= 1'b0;
            tx_done    <= 1'b0;
            bit_cnt    <= 3'd0;
            shift_reg  <= {DATA_WIDTH{1'b0}};
            parity_bit <= 1'b0;
        end else begin
            tx_done <= 1'b0;

            case (state)
                S_IDLE: begin
                    tx_line <= 1'b1;
                    if (tx_start) begin
                        state      <= S_START;
                        shift_reg  <= tx_data;
                        tx_busy    <= 1'b1;
                        // Calculate even or odd parity
                        parity_bit <= PARITY_ODD ? ~(^tx_data) : (^tx_data);
                    end else begin
                        tx_busy    <= 1'b0;
                    end
                end

                S_START: begin
                    if (tx_tick) begin
                        tx_line <= 1'b0; // Start bit is low
                        bit_cnt <= 3'd0;
                        state   <= S_DATA;
                    end
                end

                S_DATA: begin
                    if (tx_tick) begin
                        tx_line   <= shift_reg[0]; // Transmit LSB first
                        shift_reg <= {1'b0, shift_reg[DATA_WIDTH-1:1]};
                        if (bit_cnt == (DATA_WIDTH - 1)) begin
                            state <= PARITY_EN ? S_PAR : S_STOP;
                        end else begin
                            bit_cnt <= bit_cnt + 1'b1;
                        end
                    end
                end

                S_PAR: begin
                    if (tx_tick) begin
                        tx_line <= parity_bit;
                        state   <= S_STOP;
                    end
                end

                S_STOP: begin
                    if (tx_tick) begin
                        tx_line <= 1'b1; // Stop bit is high
                        tx_done <= 1'b1;
                        state   <= S_IDLE;
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
