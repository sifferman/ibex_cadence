create_clock -name core_clock -period 1000 [get_ports clk_i]
set_input_delay  -clock core_clock 200 [all_inputs -no_clocks]
set_output_delay -clock core_clock 200 [all_outputs]
