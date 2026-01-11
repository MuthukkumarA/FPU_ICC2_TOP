set_host_options -max_cores 4

source -echo ../scripts/design_setup.tcl

set REPORT_QOR 1

set PREVIOUS_STEP floorplan

set CURRENT_STEP powerplan

open_lib ${DESIGN_LIBRARY}

copy_block -from ${DESIGN_NAME}/${PREVIOUS_STEP} -to ${DESIGN_NAME}/${CURRENT_STEP}

current_block ${DESIGN_NAME}/${CURRENT_STEP}

link_block

set_svf ${OUTPUTS_DIR}/${DESIGN_NAME}.${CURRENT_STEP}.svf

set_attr [get_lib_cells */*TIE*] dont_touch false

set_lib_cell_purpose -include optimization [get_lib_cells */*TIE*]

remove_placement_blockages -all

remove_routing_blockages -all
####################################
power plan
####################################

remove_pg_strategies -all
remove_pg_patterns -all
remove_pg_regions -all
remove_pg_via_master_rules -all
remove_pg_strategy_via_rules -all
remove_routes -net_types {power ground} -ring -stripe -macro_pin_connect -lib_cell_pin_connect

connect_pg_net

#connect_pg_net -net VDD [get_pin bound*/VDD]
#connect_pg_net -net VSS [get_pin bound*/VSS]


####################
Ring
######################

create_pg_ring_pattern ring_pattern -horizontal_layer M8 -horizontal_width {2} -horizontal_spacing {1} -vertical_layer M9 -vertical_width {2} -vertical_spacing {1} -corner_bridge true

set_pg_strategy core_ring -pattern {{name: ring_pattern} {nets: {VDD VDDH VSS}} {offset: {1 1}}} -core -extension {{{side 2} {nets:VDD} {direction: L} {stop:design_boundary_and_generate_pin}} \
                                                                                                                   {{side 1} {nets:VSS} {direction: B} {stop:design_boundary_and_generate_pin}} \
                                                                                                                   {{side 2} {nets:VDDH} {direction: R} {stop:design_boundary_and_generate_pin}}}

compile_pg -strategies core_ring

#################################
macro
################################
#set macros [get_cells -hierarchical -physical_context -filter "is_hard_macro  && !is_physical_only"] 

#set blocks [get_blocks -hierarchical -all] 


create_pg_ring_pattern P_HM_ring -horizontal_layer M8 -horizontal_width {0.71} -vertical_layer M9 -vertical_width {0.71} -corner_bridge false

set_pg_strategy S_HM_ring_top  -blocks fpu_mul  -pattern { {pattern: P_HM_ring} {nets: {VSS VDD VDDH}}  {offset: {0.1 0.1}} } 
                                          # -extension {{side:1 4} {nets:VDD VDDH VSS} {direction:L } {stop:outermost_ring}}
						
#{side:4} {nets: VSS VDD VDDH} {direction:B} {stop:outermost_ring}}
					

set_pg_strategy_via_rule S_ring_vias -via_rule { \
	{{{strategies: {S_HM_ring_top }} {layers: {M9}}} {existing: {strap }}{via_master: {default}}} \
	{{{strategies: {S_HM_ring_top }} {layers: {M8}}} {existing: {strap }}{via_master: {default}}} \
}

compile_pg -strategies {S_HM_ring_top} -via_rule S_ring_vias


create_pg_ring_pattern P_HM_ring -horizontal_layer M8 -horizontal_width {0.71} -vertical_layer M9 -vertical_width {0.71} -corner_bridge false
set_pg_strategy S_HM_ring_top  -blocks fpu_add  -pattern { {pattern: P_HM_ring} {nets: {VSS VDD}}  {offset: {0.3 0.3}} } 

set_pg_strategy_via_rule S_ring_vias -via_rule { \
	{{{strategies: {S_HM_ring_top }} {layers: {M9}}} {existing: {strap }}{via_master: {default}}} \
	{{{strategies: {S_HM_ring_top }} {layers: {M8}}} {existing: {strap }}{via_master: {default}}} \
}

compile_pg -strategies {S_HM_ring_top} -via_rule S_ring_vias


#create_pg_macro_conn_pattern macro_connect_pattern -pin_conn_type scattered_pin -layers {M5 M6} 

#set_pg_strategy macro_connect -pattern {{name: macro_connect_pattern} {nets: VSS VDD}} -macros "$macros"

#compile_pg -strategies macro_connect

###########################################
creating the Mesh 
###########################################

create_pg_mesh_pattern mesh_pattern_up \
   -layers {{{vertical_layer: M9} {width:1}\
             {pitch:20} {spacing:interleaving} {offset:1}}\
            {{horizontal_layer: M8} {width:1}\
             {pitch:20} {spacing:interleaving} {offset:1}}}\
   -via_rule {{intersection :adjacent} {via_master:default}}

set_pg_strategy M8M9_mesh_up \
   -pattern {{name: mesh_pattern_up} \
             {nets:VDD VDDH VSS}} -core -extension {stop:first_target} \
 -blockage {{{nets: VDD VDDH VSS} {blocks: {fpu_add fpu_mul}}}}

compile_pg -strategies M8M9_mesh_up

##########lower_mesh 

create_pg_mesh_pattern mesh_pattern \
   -layers {{{vertical_layer: M5} {width: 0.09}\
             {pitch:10} {spacing:interleaving} {offset:0.5}}}\
   -via_rule {{intersection :adjacent} {via_master:default}}

set_pg_strategy M8M9_mesh \
   -pattern {{name: mesh_pattern} \
             {nets:VDD VDDH VSS}} -core -extension {stop:core_boundary} \
 -blockage {{{nets: VDD VDDH VSS} {blocks: {fpu_add fpu_mul}}}}

compile_pg -strategies M8M9_mesh

##########################################
creating the Rails 
##########################################

create_pg_std_cell_conn_pattern rail_pattern -layers M1 

set_pg_strategy M1_rails -core \
   -pattern {{name: rail_pattern} {nets:VDD VSS}} \
 -blockage {{nets:VDD VSS} {blocks: {fpu_mul fpu_add}}}
 

compile_pg -strategies M1_rails
                        
#create_pg_vias -nets {VDD VSS VDDo} -from_layers M1 -to_layers M9 -drc no_check


##########################################
 checks 
##########################################

check_pg_drc

check_pg_connectivity

check_pg_missing_vias

###### Report_qor ####

set CURRENT_STEP init_design 

if {$REPORT_QOR} {
	redirect ../reports/${CURRENT_STEP}/qor {source ../scripts/report_qor.tcl}
}

#######################

save_block -as fpu/powerplan

save_lib

close_block

close_lib

exit

################## creating the keepout margin ##################

set_attribute -objects [get_cells fpu_add] -name outer_keepout_margin_soft -value {2 0 0 2}

set_attribute -objects [get_cells fpu_mul] -name outer_keepout_margin_soft -value {4 4 0 0}

#set_attribute -objects [get_cells fpu_add] -name outer_keepout_margin_soft -value {2 2 2 2}

#set_attribute -objects [get_cells fpu_mul] -name outer_keepout_margin_soft -value {3 3 3 3}