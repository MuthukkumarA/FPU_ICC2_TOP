##### corner file #####################3

#### FPU ######

###### ss0p6vm40c constraints#####

set_parasitic_parameters -early_spec minTLU -late_spec minTLU -early_temperature -40 -late_temperature -40 -corners {ss0p6vm40c}

set_voltage 0.6  -object_list VDD
set_voltage 0.00  -object_list VSS
set_voltage 0.72  -object_list VDDH


set_operating_conditions -max ss0p6v125c -min ss0p6vm40c


