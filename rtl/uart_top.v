//==============================================================================
// File: uart_top.v
// Description: Full-Duplex UART Transceiver with 16-Deep Synchronous FIFOs.
//              Integrates baud generator, 16x oversampling receiver, serial TX,
//              and an automated TX pacing controller FSM.
//==============================================================================
`timescale 1ns/1ps

module uart_top #(
    parameter integer CLK_FREQ   = 50000000,
    parameter integer BAUD_RATE  = 115200,
    parameter         DATA_WIDTH = 8,
    parameter         PARITY_EN  = 1,
    parameter         PARITY_ODD = 0,
    parameter         FIFO_DEPTH = 16,
    parameter         ADDR_WIDTH = 4
)(
    input  wire                  clk,
    input  wire                  rst_n,

    // User Transmit Interface (TX FIFO)
    input  wire [DATA_WIDTH-1:0] tx_data_in,
    input  wire                  tx_wr_en,
    output wire                  tx_full,
    output wire                  tx_empty,
    output wire                  tx_almost_full,
    output wire                  tx_almost_empty,

    // User Receive Interface (RX FIFO)
    input  wire                  rx_rd_en,
    output wire [DATA_WIDTH-1:0] rx_data_out,
    output wire                  rx_empty,
    output wire                  rx_full,
    output wire                  rx_almost_full,
    output wire                  rx_overflow,

    // Hardware Error Diagnostic Flags
    output wire                  parity_error,
    output wire                  framing_error,

    // Serial Pins
    input  wire                  rx_in,
    output wire                  tx_out
);

    // Internal Ticks
    wire rx_tick, tx_tick;
    uart_baud_gen #(
        .CLK_FREQ   (CLK_FREQ),
        .BAUD_RATE  (BAUD_RATE),
        .OVERSAMPLE (16)
    ) u_baud_gen (
        .clk     (clk),
        .rst_n   (rst_n),
        .rx_tick (rx_tick),
        .tx_tick (tx_tick)
    );

    // TX FIFO
    wire [DATA_WIDTH-1:0] tx_fifo_out;
    reg                   tx_fifo_rd;
    fifo_sync #(
        .DATA_WIDTH (DATA_WIDTH),
        .DEPTH      (FIFO_DEPTH),
        .ADDR_WIDTH (ADDR_WIDTH)
    ) u_tx_fifo (
        .clk          (clk),
        .rst_n        (rst_n),
        .wr_en        (tx_wr_en),
        .din          (tx_data_in),
        .rd_en        (tx_fifo_rd),
        .dout         (tx_fifo_out),
        .full         (tx_full),
        .empty        (tx_empty),
        .almost_full  (tx_almost_full),
        .almost_empty (tx_almost_empty),
        .overflow     () // TX overflow ignored or handled by user !tx_full
    );

    // TX Controller FSM and Transceiver
    reg  tx_start;
    wire tx_busy, tx_done;
    uart_tx #(
        .DATA_WIDTH (DATA_WIDTH),
        .PARITY_EN  (PARITY_EN),
        .PARITY_ODD (PARITY_ODD)
    ) u_tx (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_tick  (tx_tick),
        .tx_start (tx_start),
        .tx_data  (tx_fifo_out),
        .tx_line  (tx_out),
        .tx_busy  (tx_busy),
        .tx_done  (tx_done)
    );

    // 4-State TX Controller FSM: Enforces exactly one pop per serial frame
    localparam CTRL_IDLE  = 2'd0;
    localparam CTRL_POP   = 2'd1;
    localparam CTRL_START = 2'd2;
    localparam CTRL_WAIT  = 2'd3;

    reg [1:0] ctrl_state;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ctrl_state <= CTRL_IDLE;
            tx_fifo_rd <= 1'b0;
            tx_start   <= 1'b0;
        end else begin
            tx_fifo_rd <= 1'b0;
            tx_start   <= 1'b0;

            case (ctrl_state)
                CTRL_IDLE: begin
                    if (!tx_empty && !tx_busy) begin
                        tx_fifo_rd <= 1'b1; // Pop byte from TX FIFO
                        ctrl_state <= CTRL_POP;
                    end
                end

                CTRL_POP: begin
                    // Wait 1 clock cycle for FIFO registered read data valid
                    ctrl_state <= CTRL_START;
                end

                CTRL_START: begin
                    tx_start   <= 1'b1;     // Trigger serial transmitter
                    ctrl_state <= CTRL_WAIT;
                end

                CTRL_WAIT: begin
                    if (tx_done || (!tx_busy && !tx_start)) begin
                        ctrl_state <= CTRL_IDLE;
                    end
                end

                default: ctrl_state <= CTRL_IDLE;
            endcase
        end
    end

    // RX Transceiver & FIFO
    wire [DATA_WIDTH-1:0] rx_byte;
    wire                  rx_valid;
    uart_rx #(
        .DATA_WIDTH (DATA_WIDTH),
        .PARITY_EN  (PARITY_EN),
        .PARITY_ODD (PARITY_ODD),
        .OVERSAMPLE (16)
    ) u_rx (
        .clk           (clk),
        .rst_n         (rst_n),
        .rx_tick       (rx_tick),
        .rx_in         (rx_in),
        .rx_data       (rx_byte),
        .rx_valid      (rx_valid),
        .parity_error  (parity_error),
        .framing_error (framing_error)
    );

    fifo_sync #(
        .DATA_WIDTH (DATA_WIDTH),
        .DEPTH      (FIFO_DEPTH),
        .ADDR_WIDTH (ADDR_WIDTH)
    ) u_rx_fifo (
        .clk          (clk),
        .rst_n        (rst_n),
        .wr_en        (rx_valid),
        .din          (rx_byte),
        .rd_en        (rx_rd_en),
        .dout         (rx_data_out),
        .full         (rx_full),
        .empty        (rx_empty),
        .almost_full  (rx_almost_full),
        .almost_empty (),
        .overflow     (rx_overflow)
    );

endmodule
