#==============================================================================
# Xilinx Artix-7 (xc7a200t-2 / xc7a35t-1) Master Timing Constraints
# Target Board: Nexys A7 / Basys 3 / Custom Artix-7 Carrier
#==============================================================================

# Master System Clock (Pin W5 on Artix-7 FPGA)
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports { clk }];
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports { clk }];

# Active-Low Asynchronous Reset Button (Pin U18)
set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports { rst_n }];

# Serial UART Pins
set_property -dict { PACKAGE_PIN B18  IOSTANDARD LVCMOS33 } [get_ports { rx_in }];
set_property -dict { PACKAGE_PIN A18  IOSTANDARD LVCMOS33 } [get_ports { tx_out }];

# Configuration & Bitstream Properties
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
