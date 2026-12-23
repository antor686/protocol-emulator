# IHP SG13CMOS5L single-layer PDN without per-macro grid.
# The SRAM's Metal4 power columns are connected by Project.ExtendPowerStripes
# after OpenROAD.GeneratePDN. Adapted from TinyTapeout's Apache-2.0 SRAM example.
source $::env(SCRIPTS_DIR)/openroad/common/io.tcl
source $::env(SCRIPTS_DIR)/openroad/common/set_global_connections.tcl
set_global_connections
set secondary []
foreach vdd $::env(VDD_NETS) gnd $::env(GND_NETS) {
    if {$vdd != $::env(VDD_NET)} {
        lappend secondary $vdd
        set db_net [[ord::get_db_block] findNet $vdd]
        if {$db_net == "NULL"} { set net [odb::dbNet_create [ord::get_db_block] $vdd]; $net setSpecial; $net setSigType "POWER" }
    }
    if {$gnd != $::env(GND_NET)} {
        lappend secondary $gnd
        set db_net [[ord::get_db_block] findNet $gnd]
        if {$db_net == "NULL"} { set net [odb::dbNet_create [ord::get_db_block] $gnd]; $net setSpecial; $net setSigType "GROUND" }
    }
}
set_voltage_domain -name CORE -power $::env(VDD_NET) -ground $::env(GND_NET) -secondary_power $secondary
if {$::env(PDN_MULTILAYER) == 1} {
    set arg_list [list]
    if {$::env(PDN_ENABLE_PINS)} { lappend arg_list -pins "$::env(PDN_VERTICAL_LAYER) $::env(PDN_HORIZONTAL_LAYER)" }
    define_pdn_grid -name stdcell_grid -starts_with POWER -voltage_domain CORE {*}$arg_list
    set arg_list [list]
    append_if_equals arg_list PDN_EXTEND_TO "core_ring" -extend_to_core_ring
    append_if_equals arg_list PDN_EXTEND_TO "boundary" -extend_to_boundary
    add_pdn_stripe -grid stdcell_grid -layer $::env(PDN_VERTICAL_LAYER) -width $::env(PDN_VWIDTH) -pitch $::env(PDN_VPITCH) -offset $::env(PDN_VOFFSET) -spacing $::env(PDN_VSPACING) -starts_with POWER {*}$arg_list
    add_pdn_stripe -grid stdcell_grid -layer $::env(PDN_HORIZONTAL_LAYER) -width $::env(PDN_HWIDTH) -pitch $::env(PDN_HPITCH) -offset $::env(PDN_HOFFSET) -spacing $::env(PDN_HSPACING) -starts_with POWER {*}$arg_list
    add_pdn_connect -grid stdcell_grid -layers "$::env(PDN_VERTICAL_LAYER) $::env(PDN_HORIZONTAL_LAYER)"
} else {
    set arg_list [list]
    if {$::env(PDN_ENABLE_PINS)} { lappend arg_list -pins "$::env(PDN_VERTICAL_LAYER)" }
    define_pdn_grid -name stdcell_grid -starts_with POWER -voltage_domain CORE {*}$arg_list
    set arg_list [list]
    append_if_equals arg_list PDN_EXTEND_TO "core_ring" -extend_to_core_ring
    append_if_equals arg_list PDN_EXTEND_TO "boundary" -extend_to_boundary
    add_pdn_stripe -grid stdcell_grid -layer $::env(PDN_VERTICAL_LAYER) -width $::env(PDN_VWIDTH) -pitch $::env(PDN_VPITCH) -offset $::env(PDN_VOFFSET) -spacing $::env(PDN_VSPACING) -starts_with POWER {*}$arg_list
}
if {$::env(PDN_ENABLE_RAILS) == 1} {
    add_pdn_stripe -grid stdcell_grid -layer $::env(PDN_RAIL_LAYER) -width $::env(PDN_RAIL_WIDTH) -followpins
    add_pdn_connect -grid stdcell_grid -layers "$::env(PDN_RAIL_LAYER) $::env(PDN_VERTICAL_LAYER)"
}
if {$::env(PDN_CORE_RING) == 1} { throw APPLICATION "PDN_CORE_RING cannot be used when PDN_MULTILAYER is set to false." }
