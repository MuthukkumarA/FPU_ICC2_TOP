set_host_options -max_cores 2

#################### setup the tech and ref files ##############################

#set Tech "/home1/14_nmts/14_nmts/tech/milkyway/saed14nm_1p9m_mw.tf"   

#set Referance_lib "/home1/14_nmts/14_nmts/stdcell_hvt/ndm/saed14hvt_frame_only.ndm \
				   /home1/14_nmts/14_nmts/stdcell_slvt/ndm/saed14slvt_frame_only.ndm \
				   /home1/14_nmts/14_nmts/stdcell_rvt/ndm/saed14rvt_frame_only.ndm \
				   /home1/14_nmts/14_nmts/stdcell_lvt/ndm/saed14lvt_frame_only.ndm"  

################## source the design setup_file #############################

source -echo ../scripts/design_setup.tcl

set REPORT_QOR 0

set CURRENT_STEP init_design

sh mkdir ../outputs/${CURRENT_STEP}/
sh mkdir ../reports/${CURRENT_STEP}/

set link_library $LINK_LIBRARY

set target_library $LINK_LIBRARY


################### Create the lib ########################################

Create_lib -technology $TECH_FILE -ref_libs $REFERENCE_LIBRARY ../work/${DESIGN_LIBRARY}

################## reading the netlist from the dc tool ################################

read_verilog ${VERILOG_NETLIST_FILES}

current_design ${DESIGN_NAME}

link

################### Abstract view of ADD & MUL #################

change_abstract -view abstract -label route -references fpu_add

change_abstract -view abstract -label route -references fpu_mul

################ UPF ##################################

## for golden UPF flow only (if supplemental UPF is provided ): enable golden UPF flow before reading UPF 

if {[file exists [which $UPF_SUPPLEMENTAL_FILE]]} {set_app_options -name mv.upf.enable_golden_upf -value true}

if {[file exists [which $UPF_FILE]]} {
	load_upf $UPF_FILE

## for golden UPF flow only (if supplemental UPF is provided ): raed the supplemental UPF file. 

	if {[file exists [which $UPF_SUPPLEMENTAL_FILE]]} {
		load_upf -supplemental $UPF_SUPPLEMENTAL_FILE
	} elseif {$UPF_SUPPLEMENTAL_FILE !=""} {
		puts "Error: UPF_SUPPLEMENTAL_FILE($UPF_SUPPLEMENTAL_FILE) is invaild.pleasecorrect it."
	}
	puts "Info:Running commit_upf"
	commit_upf
	} elseif {$UPF_FILE != ""} {
           puts "Error: UPF file($UPF_FILE) is invaild. Please correct it."
          }

############## give the volatge for the fpu ###############

set_voltage 0.6 -object_list VDD

set_voltage 0.72 -object_list VDDH

set_voltage 0.0 -object_list VSS

############ read the parasitics files ######################

source -echo ${TCL_PARASITIC_SETUP_FILE}


#source -echo ../../DC_Synthesis/outputs/fpu.mapped.sdc

################ read the MCMM files ####################

source -echo ${TCL_MCMM_SETUP_FILE}

################# read the ndr rules ####################

source -echo ../scripts/cts_ndr.tcl 

################## set the metal layer directions #####################

#set_attribute [get_layers {M2 M4 M6 M8 MRDL}] routing_direction horizontal
#set_attribute [get_layers {M1 M5 M7 M9}] routing_direction vertical
#get_attribute [get_layers M?] routing_direction

#report_ignored_layers
#set_ignored_layers -max_routing_layer MRDL
#report_ignored_layers

define_user_attribute -type string -name routing_direction -classes routing_rule

set_attr -objects [get_layers {M1 M5 M7 M9}] -name routing_direction -value vertical

set_attr -objects [get_layers {M2 M4 M6 M8 MRDL}] -name routing_direction -value horizontal

redirect ../reports/${CURRENT_STEP}/report_routing_rules {report_routing_rules -verbose}

redirect ../reports/${CURRENT_STEP}/report_clock_routing_rules {report_clock_routing_rules}

redirect ../reports/${CURRENT_STEP}/report_clock_settings {report_clock_settings}



source ${TCL_LIB_CELL_PURPOSE_FILE}

set_attr [get_lib_cells */*AO*] dont_use true

#set_app_var simplified_verification_mode true


############# set the svf file for the formality tool ############# LEC

set_svf ${OUTPUTS_DIR}/${DESIGN_NAME}.mappped.svf

save_block -as fpu/init_design

save_lib

close_block

close_lib

exit





 