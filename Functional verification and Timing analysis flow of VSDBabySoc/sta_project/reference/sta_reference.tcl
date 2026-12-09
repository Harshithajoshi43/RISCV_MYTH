# Reference STA for VSDBabySoC

set corner_lib $::env(CORNER_LIB)
set corner_name $::env(CORNER_NAME)

set report_dir "/work/sta_project/reference/reports"
file mkdir $report_dir

puts "=================================="
puts "Running Reference STA: $corner_name"
puts "=================================="

# Read timing libraries
read_liberty $corner_lib
read_liberty /work/sta_project/reference/lib/avsdpll_sta.lib
read_liberty /work/sta_project/reference/lib/avsddac_sta.lib

# Read synthesized netlist
read_verilog /work/output/synth/vsdbabysoc.synth.v

# Link the design
link_design vsdbabysoc

# Apply reference timing constraints
read_sdc /work/sta_project/reference/reference.sdc

# Check timing setup
check_setup -verbose

# Generate timing reports
report_checks -path_delay min_max \
  -fields {cap slew input_pins fanout} \
  -digits 4 \
  > $report_dir/${corner_name}_checks.txt

report_worst_slack -max -digits 4 \
  > $report_dir/${corner_name}_setup_slack.txt

report_worst_slack -min -digits 4 \
  > $report_dir/${corner_name}_hold_slack.txt

report_tns -digits 4 \
  > $report_dir/${corner_name}_tns.txt

report_wns -digits 4 \
  > $report_dir/${corner_name}_wns.txt

puts "Reference STA completed for $corner_name"
exit
