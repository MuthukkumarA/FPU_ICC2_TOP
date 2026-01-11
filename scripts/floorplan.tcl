set_host_options -max_cores 4

###########################################
read the design setup file
###########################################

source -echo ../scripts/design_setup.tcl

set REPORT_QOR 0

set PREVIOUS_STEP init_design

set CURRENT_STEP floorplan

open_lib ${DESIGN_LIBRARY}

copy_block -from ${DESIGN_NAME}/${PREVIOUS_STEP} -to ${DESIGN_NAME}/${CURRENT_STEP}

current_block ${DESIGN_NAME}/${CURRENT_STEP}

##Sets the policy for all the checks, or modifies the policy and strategy settings for the list of checks.

set_early_data_check_policy -policy lenient -if_not_exist

link_block

#set the svf files for LEC for the formality tool 

set_svf ${OUTPUTS_DIR}/${DESIGN_NAME}.${CURRENT_STEP}.svf

####################################
 initialize the floor plan
####################################

#initialize_floorplan -core_utilization 0.50 -core_offset {10}

initialize_floorplan -side_length {210 240} -core_offset {10}


set_block_pin_constraints -self -allowed_layers [get_layers {M4}] -sides {3}
place_pins -ports [get_ports -filter "direction== out"]

set_block_pin_constraints -self -allowed_layers {M5} -sides {2}
place_pins -ports [get_ports -filter "direction==in"]

set_attr [get_ports *] physical_status fixed


set a [get_terminals -of_objects [get_ports *]]
remove_terminals $a -force


shape_blocks


set_attribute -objects [get_cells fpu_mul] -name outer_keepout_margin_soft -value {3 3 3 3}

set_attribute -objects [get_cells fpu_add] -name outer_keepout_margin_soft -value {2 2 2 2}

## As this PDK is having some bug please use the following steps:

remove_track -layer M1

create_track -layer M1 -coord 1.111 -space 0.037

report_track

connect_pg_net

connect_pg_net -automatic

######## keepout margin #########


#fix the macro
#set_attr [get_cells -physical_context -filter design_type == macro] physical_status fixed

##add the boundary cells

set_boundary_cell_rules -top_boundary_cells [get_lib_cells */*CAPT2] \
			-bottom_boundary_cells [get_lib_cells */*CAPB2]\
			-right_boundary_cell [get_lib_cells */*CAPBIN13]\
			-left_boundary_cell [get_lib_cells */*CAPBTAP6]\
			-prefix ENDCAP

suppress_message PLACE-007

compile_targeted_boundary_cells -target_objects [get_voltage_areas]

#create_tap_cells -lib_cell saed14lvt_ff0p7vm40c/SAEDLVT14_CAPTTAP6 -distance 30 -skip_fixed_cells

check_legality -cells [get_cells bound*]

#check_legality -cells [get_cells tap*]

#########################
sanity checks
#########################
report_pvt 

report_clock

report_corner

report_scenario

report_constraints

report_design_mismatch

check_netlist

check_timing

check_io_placement

check_pin_placement


save_block -as fpu/floorplan

save_lib

close_block

close_lib

exit

