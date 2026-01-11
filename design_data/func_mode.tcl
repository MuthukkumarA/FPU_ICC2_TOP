############# Function Mode SDC #############

set_units -time ns

create_clock [get_ports gclk] -name gclk -period 1.666

set_input_delay 0.5 -clock [get_clocks gclk] [all_inputs]

set_output_delay 0.5 -clock [get_clocks gclk] [all_outputs]

set_max_fanout 200 [get_ports gclk]

set_max_transition 0.1 [current_design]

set_max_capacitance 100 [current_design]

set_load 0.004 -pin_load [all_outputs]

