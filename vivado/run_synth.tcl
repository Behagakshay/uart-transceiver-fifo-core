#==============================================================================
# Vivado Automated Synthesis & Implementation Script
# Target Device: Xilinx Artix-7 xc7a200t-2 / xc7a35t
# Usage in terminal: vivado -mode batch -source vivado/run_synth.tcl
#==============================================================================

set top_module uart_top
set target_part xc7a200tsbg484-2
set proj_name uart_synth_proj

# Create in-memory project
create_project -in_memory -part $target_part

# Add RTL source files
read_verilog [glob rtl/*.v]

# Add Timing Constraints
read_xdc constraints/artix7.xdc

# Run Logic Synthesis
echo "--- Starting Vivado Logic Synthesis ---"
synth_design -top $top_module -part $target_part -flatten_hierarchy rebuilt

# Generate Synthesis Utilization and Timing Reports
report_utilization -file vivado/post_synth_utilization.rpt
report_timing_summary -file vivado/post_synth_timing.rpt

# Run Place and Route (Implementation)
echo "--- Starting Place & Route (Implementation) ---"
opt_design
place_design
route_design

# Generate Final Implementation Reports
report_utilization -file vivado/post_route_utilization.rpt
report_timing_summary -file vivado/post_route_timing.rpt
report_power -file vivado/post_route_power.rpt

echo "--- Vivado Synthesis & Implementation Completed Successfully ---"
