set_host_options -max_cores 8

source -echo ../scripts/design_setup.tcl

set REPORT_QOR 1

set PREVIOUS_STEP cts

set CURRENT_STEP route

sh mkdir ../reports/${CURRENT_STEP}/
sh mkdir ../outputs/${CURRENT_STEP}/


open_lib ${DESIGN_LIBRARY}

copy_block -from ${DESIGN_NAME}/${PREVIOUS_STEP} -to ${DESIGN_NAME}/${CURRENT_STEP}

current_block ${DESIGN_NAME}/${CURRENT_STEP}

link_block

#set the svf files for LEC for the formality tool 

set_svf ${OUTPUTS_DIR}/${DESIGN_NAME}.${CURRENT_STEP}.svf

##set active scenarios for the step (please include CTS and hold and scenarios for CCD)

if {$ROUTE_AUTO_ACTIVE_SCENARIO_LIST != ""} {
	set_scenario_status -active false [get_scenarios -filter active]
	set_scenario_status -active true $ROUTE_AUTO_ACTIVE_SCENARIO_LIST}

if {[sizeof_collection [get_scenarios -filter "hold && active"]] == 0} {
	puts "Warning : no active hold scenarios is found. Recommend to enable hold scenarios here such that CCD skewing can consider"
	puts "Info : Please activate hold scenarios for place_opt if they are available"}


##########################
#variables
##########################
set_app_options -name route.detail.timing_driven -value true

set_app_options -name route.track.timing_driven -value true

set_app_options -name route.track.crosstalk_driven -value true

set_app_options -name route.global.timing_driven -value true

set_app_options -name route.common.global_min_layer_mode -value allow_pin_connection

set_app_option -name route.common.global_max_layer_mode -value soft

set_app_option -name time.si_enable_analysis -value true

set_app_option -name time.enable_si_timing_windows -value true

set_app_option -name time.enable_ccs_rcv_cap -value true

set_ignored_layers -max_routing_layer M8 -min_routing_layer M2

############################
#route_flow
############################


#route_global

#route_track

#route_detail

##################

route_auto

suppress_message PLACE-007

route_opt

route_eco

connect_pg_net

###########

check_pg_drc

check_pg_connectivity

check_pg_missing_vias

report_constraints -all_violators

report_timing

report_timing -delay_type min

check_routes

check_legality

check_lvs

report_congestion
###########################
#QOR
###########################

set CURRENT_STEP route

if {$REPORT_QOR} {
      redirect ../reports/${CURRENT_STEP}/qor {source ../scripts/report_qor.tcl}
}


######################
#save
######################

save_block -as fpu/route

create_abstract -read_only

create_frame -block_all true

save_lib

close_block

close_lib

exit