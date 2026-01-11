set_host_options -max_cores 4

source -echo ../scripts/design_setup.tcl

set REPORT_QOR 1

set PREVIOUS_STEP powerplan

set CURRENT_STEP placement

sh mkdir ../outputs/${CURRENT_STEP}/

sh mkdir ../reports/${CURRENT_STEP}/

set_app_options -name formality.svf.integrate_in_ndm -value true

#set_app_options -list {formality.svf.integrate_in_ndm {true}}

open_lib ${DESIGN_LIBRARY}

copy_block -from ${DESIGN_NAME}/${PREVIOUS_STEP} -to ${DESIGN_NAME}/${CURRENT_STEP}

current_block ${DESIGN_NAME}/${CURRENT_STEP}

link_block

set_dont_touch [get_cells -hier *latch] true

set_vsdc ${OUTPUTS_DIR}/${DESIGN_NAME}.${CURRENT_STEP}.vsdc

##set active scenarios for the step (please include CTS and hold and scenarios for CCD)

if {$PLACE_OPT_ACTIVE_SCENARIO_LIST != ""} {
	set_scenario_status -active false [get_scenarios -filter active]
	set_scenario_status -active true $PLACE_OPT_ACTIVE_SCENARIO_LIST}

if {[sizeof_collection [get_scenarios -filter "hold && active"]] == 0} {
	puts "Warning : no active hold scenarios is found. Recommend to enable hold scenarios here such that CCD skewing can consider"
	puts "Info : Please activate hold scenarios for place_opt if they are available"}

#############################
#variables
#############################

set_app_options -name place.coarse.max_density -value 0.3

set_app_options -name place.coarse.continue_on_missing_scandef -value true

############### IO buffers ###################

#catch {add_buffer [get_nets -of [get_ports]] [get_lib_cells */*SAEDRVT*BUF_20]}

magnet_placement [get_ports *]

suppress_message PLACE-007

set_attr [get_cells eco_cell*] physical_status fixed

################# placement ################

create_placement -congestion -effort high

check_legality -verbose 
#before running the leg_placement legality is failed 

legalize_placement

#here check legality will get succeeded

set_attr [get_lib_cells *lvt*/*] threshold_voltage_group LVT

set_threshold_voltage_group_type -type low_vt LVT

set_multi_vth_constraint -low_vt_percentage 8 -cost cell_count

place_opt

connect_pg_net

check_pg_connectivity -check_std_cell_pins none

check_pg_drc	

check_pg_missing_vias

report_units

################# sanity checks and qor reports #########################

## changing current step to init design as no logicall changesdone yet
 
set CURRENT_STEP placement

if {$REPORT_QOR} {
      redirect ../reports/${CURRENT_STEP}/qor {source ../scripts/report_qor.tcl}
}


################ save ##################

save_block -as fpu/placement

save_lib

close_block

close_lib

exit