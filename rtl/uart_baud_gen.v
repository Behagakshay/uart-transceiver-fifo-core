//==============================================================================
// File: uart_baud_gen.v
// Description: Precision fractional baud rate tick generator.
//              Generates 16x oversampling ticks for the receiver and 1x baud
//              ticks for the transmitter from system clock frequency.
//==============================================================================
`timescale 1ns/1ps

module uart_baud_gen #(
    parameter integer CLK_FREQ   = 50000000,
    parameter integer BAUD_RATE  = 115200,
    parameter integer OVERSAMPLE = 16
)(
    input  wire clk,
    input  wire rst_n,
    output reg  rx_tick,   // 16x oversample tick
    output reg  tx_tick    // 1x baud tick
);

    // Calculate counter limit for 16x oversample rate
    localparam integer RX_MAX = CLK_FREQ / (BAUD_RATE * OVERSAMPLE);
    localparam integer TX_MAX = OVERSAMPLE;

    reg [15:0] rx_acc;
    reg [3:0]  tx_acc;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_acc  <= 16'd0;
            tx_acc  <= 4'd0;
            rx_tick <= 1'b0;
            tx_tick <= 1'b0;
        end else begin
            rx_tick <= 1'b0;
            tx_tick <= 1'b0;

            // RX 16x oversampling generator
            if (rx_acc >= (RX_MAX - 1)) begin
                rx_acc  <= 16'd0;
                rx_tick <= 1'b1;

                // TX 1x baud tick generator (divides rx_tick by 16)
                if (tx_acc == (TX_MAX - 1)) begin
                    tx_acc  <= 4'd0;
                    tx_tick <= 1'b1;
                end else begin
                    tx_acc  <= tx_acc + 1'b1;
                end
            end else begin
                rx_acc <= rx_acc + 1'b1;
            end
        end
    end

endmodule
