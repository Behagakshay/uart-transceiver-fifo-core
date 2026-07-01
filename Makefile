#==============================================================================
# Makefile for Full-Duplex UART Transceiver with Synchronous FIFOs
# Targets:
#   make sim    - Compile RTL and execute loopback self-checking testbench
#   make wave   - Run simulation and open waveform in GTKWave
#   make clean  - Remove simulation output files and logs
#==============================================================================

SIM_TOOL  = iverilog
SIM_OUT   = sim_out
VCD_FILE  = uart_top.vcd
WAVE_TOOL = gtkwave

RTL_DIR   = rtl
TB_DIR    = tb

RTL_SRCS  = $(RTL_DIR)/fifo_sync.v \
            $(RTL_DIR)/uart_baud_gen.v \
            $(RTL_DIR)/uart_tx.v \
            $(RTL_DIR)/uart_rx.v \
            $(RTL_DIR)/uart_top.v

TB_SRCS   = $(TB_DIR)/tb_uart_top.v

.PHONY: all sim wave clean

all: sim

sim: $(RTL_SRCS) $(TB_SRCS)
	@echo "--- Compiling RTL and Testbench ---"
	$(SIM_TOOL) -g2012 -I $(RTL_DIR) -o $(SIM_OUT) $(RTL_SRCS) $(TB_SRCS)
	@echo "--- Running Self-Checking Loopback Simulation ---"
	vvp $(SIM_OUT)

wave: sim
	@echo "--- Launching GTKWave Waveform Viewer ---"
	$(WAVE_TOOL) $(VCD_FILE) &

clean:
	@echo "--- Cleaning Simulation Build Artifacts ---"
	rm -f $(SIM_OUT) $(VCD_FILE) *.log *.vcd
