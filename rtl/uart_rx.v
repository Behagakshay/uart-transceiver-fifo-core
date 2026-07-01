//==============================================================================
// File: uart_rx.v
// Description: UART 16x Oversampling Receiver with Metastability Immunity.
//              Features a 2-stage flip-flop synchronizer on asynchronous rx_in,
//              bit-center recovery (tick #8), and parity/framing error detection.
//==============================================================================
`timescale 1ns/1ps

module uart_rx #(
    parameter DATA_WIDTH = 8,
    parameter PARITY_EN  = 1,
    parameter PARITY_ODD = 0,
    parameter OVERSAMPLE = 16
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  rx_tick,     // 16x oversampling tick
    input  wire                  rx_in,       // Asynchronous external serial pin
    output reg  [DATA_WIDTH-1:0] rx_data,
    output reg                   rx_valid,    // High for 1 clock cycle when byte ready
    output reg                   parity_error,
    output reg                   framing_error
);

    //==========================================================================
    // 1. Hardware Metastability Immunity (2-Stage Flip-Flop Synchronizer)
    //==========================================================================
    reg rx_sync_1, rx_sync_2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync_1 <= 1'b1;
            rx_sync_2 <= 1'b1;
        end else begin
            rx_sync_1 <= rx_in;
            rx_sync_2 <= rx_sync_1;
        end
    end
    wire rx_clean = rx_sync_2;


    //==========================================================================
    // 2. 16x Oversampling Receiver State Machine
    //==========================================================================
    localparam S_IDLE  = 3'd0;
    localparam S_START = 3'd1;
    localparam S_DATA  = 3'd2;
    localparam S_PAR   = 3'd3;
    localparam S_STOP  = 3'd4;

    reg [2:0]            state;
    reg [3:0]            sample_cnt;
    reg [2:0]            bit_cnt;
    reg [DATA_WIDTH-1:0] shift_reg;
    reg                  calc_parity;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= S_IDLE;
            sample_cnt    <= 4'd0;
            bit_cnt       <= 3'd0;
            shift_reg     <= {DATA_WIDTH{1'b0}};
            rx_data       <= {DATA_WIDTH{1'b0}};
            rx_valid      <= 1'b0;
            parity_error  <= 1'b0;
            framing_error <= 1'b0;
            calc_parity   <= 1'b0;
        end else begin
            rx_valid <= 1'b0; // Default clear pulse

            if (rx_tick) begin
                case (state)
                    S_IDLE: begin
                        if (!rx_clean) begin // Start bit falling edge detected
                            state      <= S_START;
                            sample_cnt <= 4'd0;
                        end
                    end

                    S_START: begin
                        // Wait 8 ticks to align to exact bit center
                        if (sample_cnt == (OVERSAMPLE / 2 - 1)) begin
                            if (!rx_clean) begin // Verify start bit is still low
                                sample_cnt  <= 4'd0;
                                bit_cnt     <= 3'd0;
                                calc_parity <= PARITY_ODD ? 1'b1 : 1'b0;
                                state       <= S_DATA;
                            end else begin
                                state <= S_IDLE; // Glitch rejected!
                            end
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end

                    S_DATA: begin
                        // Sample every 16 ticks at bit center
                        if (sample_cnt == (OVERSAMPLE - 1)) begin
                            sample_cnt <= 4'd0;
                            shift_reg  <= {rx_clean, shift_reg[DATA_WIDTH-1:1]};
                            calc_parity <= calc_parity ^ rx_clean;
                            if (bit_cnt == (DATA_WIDTH - 1)) begin
                                state <= PARITY_EN ? S_PAR : S_STOP;
                            end else begin
                                bit_cnt <= bit_cnt + 1'b1;
                            end
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end

                    S_PAR: begin
                        if (sample_cnt == (OVERSAMPLE - 1)) begin
                            sample_cnt   <= 4'd0;
                            parity_error <= (rx_clean != calc_parity);
                            state        <= S_STOP;
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end

                    S_STOP: begin
                        if (sample_cnt == (OVERSAMPLE - 1)) begin
                            sample_cnt    <= 4'd0;
                            framing_error <= !rx_clean; // Stop bit must be '1'
                            if (rx_clean) begin
                                rx_data  <= shift_reg;
                                rx_valid <= 1'b1;       // Successfully received frame!
                            end
                            state <= S_IDLE;
                        end else begin
                            sample_cnt <= sample_cnt + 1'b1;
                        end
                    end

                    default: state <= S_IDLE;
                endcase
            end
        end
    end

endmodule
