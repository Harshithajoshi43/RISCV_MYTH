set_units -time ns

create_clock -name clk -period 12.50 [get_pins {pll/CLK}]

set_clock_uncertainty -setup 0.15 [get_clocks clk]
set_clock_uncertainty -hold 0.05 [get_clocks clk]
