//==============================================================================
// File: fifo_sync.v
// Description: Synchronous circular FIFO buffer with programmable threshold
//              flags (almost_full, almost_empty) and overflow detection.
//              Designed for high-speed UART TX/RX buffering on Xilinx FPGAs.
//==============================================================================
`timescale 1ns/1ps

module fifo_sync #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16,
    parameter ADDR_WIDTH = 4,   // log2(DEPTH)
    parameter ALMOST_FULL_THRESH  = 12,
    parameter ALMOST_EMPTY_THRESH = 4
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] din,
    input  wire                  rd_en,
    output reg  [DATA_WIDTH-1:0] dout,
    output wire                  full,
    output wire                  empty,
    output wire                  almost_full,
    output wire                  almost_empty,
    output reg                   overflow,
    output reg  [ADDR_WIDTH:0]   count
);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_ptr, rd_ptr;
    integer i;

    assign full         = (count == DEPTH[ADDR_WIDTH:0]);
    assign empty        = (count == {ADDR_WIDTH+1{1'b0}});
    assign almost_full  = (count >= ALMOST_FULL_THRESH[ADDR_WIDTH:0]);
    assign almost_empty = (count <= ALMOST_EMPTY_THRESH[ADDR_WIDTH:0]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr   <= {ADDR_WIDTH{1'b0}};
            rd_ptr   <= {ADDR_WIDTH{1'b0}};
            count    <= {ADDR_WIDTH+1{1'b0}};
            dout     <= {DATA_WIDTH{1'b0}};
            overflow <= 1'b0;
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= {DATA_WIDTH{1'b0}};
            end
        end else begin
            overflow <= 1'b0; // Default clear unless triggered

            case ({wr_en & !full, rd_en & !empty})
                2'b10: begin // Push only
                    mem[wr_ptr] <= din;
                    wr_ptr      <= wr_ptr + 1'b1;
                    count       <= count + 1'b1;
                end
                2'b01: begin // Pop only
                    dout        <= mem[rd_ptr];
                    rd_ptr      <= rd_ptr + 1'b1;
                    count       <= count - 1'b1;
                end
                2'b11: begin // Simultaneous Push and Pop
                    mem[wr_ptr] <= din;
                    dout        <= mem[rd_ptr];
                    wr_ptr      <= wr_ptr + 1'b1;
                    rd_ptr      <= rd_ptr + 1'b1;
                    // count remains unchanged during simultaneous push/pop
                end
                2'b00: begin
                    // Check for write attempt on full FIFO (Overflow condition)
                    if (wr_en && full) begin
                        overflow <= 1'b1;
                    end
                end
            endcase
        end
    end

endmodule
