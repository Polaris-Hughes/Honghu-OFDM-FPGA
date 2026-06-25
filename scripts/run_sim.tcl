set script_dir [file normalize [file dirname [info script]]]
set project_dir [file normalize [file join $script_dir .. final_interface_sim]]
set project_file [file join $project_dir final_interface_sim.xpr]
set repo_dir [file normalize [file join $script_dir ..]]

if {$argc < 1} {
    puts "Usage: vivado -mode batch -source run_sim.tcl -tclargs <top_module>"
    exit 2
}

set top_module [lindex $argv 0]

proc ensure_file_in_set {fileset path} {
    set norm_path [file normalize $path]
    set existing_in_set [get_files -quiet -of_objects [get_filesets $fileset] $norm_path]
    if {[llength $existing_in_set] > 0} {
        return
    }

    set existing_anywhere [get_files -quiet $norm_path]
    if {[llength $existing_anywhere] == 0} {
        add_files -fileset $fileset $norm_path
        return
    }

    add_files -fileset $fileset $norm_path
}

open_project $project_file

set stale_patterns [list \
    "*sources_1/imports/time/*" \
    "*sources_1/imports/rtl/time/*" \
    "*sources_1/imports/rtl/ofdm_phy_tx_axis.v" \
    "*sources_1/imports/rtl/ofdm_phy_rx_axis.v" \
    "*sources_1/imports/rtl/ofdm_phy_loopback.v" \
    "*sources_1/imports/rtl/ldpc_qam_phy_loopback.v" \
    "*sim_1/imports/sim/tb_ofdm_phy_loopback.v" \
    "*sim_1/imports/sim/tb_ldpc_qam_phy_loopback.v" \
]

foreach pattern $stale_patterns {
    set stale_files [get_files -quiet $pattern]
    if {[llength $stale_files] > 0} {
        remove_files -quiet $stale_files
    }
}

set src_files [list \
    [file join $repo_dir rtl time sync_fifo.v] \
    [file join $repo_dir rtl time fftshift_256.v] \
    [file join $repo_dir rtl time ifft_cp_wrapper_axis.v] \
    [file join $repo_dir rtl time cp_insert_axis.v] \
    [file join $repo_dir rtl time cp_remove_axis.v] \
    [file join $repo_dir rtl time fft_wrapper_axis.v] \
    [file join $repo_dir rtl time ofdm_time_tx_axis.v] \
    [file join $repo_dir rtl time ofdm_time_rx_axis.v] \
    [file join $repo_dir rtl time complex_gain_shift_axis.v] \
    [file join $repo_dir rtl frame ofdm_pilot_insert_axis.v] \
    [file join $repo_dir rtl frame ofdm_pilot_extract_axis.v] \
    [file join $repo_dir rtl frame ofdm_preamble_insert_axis.v] \
    [file join $repo_dir rtl frame ofdm_preamble_remove_axis.v] \
    [file join $repo_dir rtl ofdm_phy_tx_axis.v] \
    [file join $repo_dir rtl ofdm_phy_rx_axis.v] \
    [file join $repo_dir rtl ofdm_phy_loopback.v] \
    [file join $repo_dir rtl ldpc_qam_phy_loopback.v] \
]

foreach src $src_files {
    ensure_file_in_set sources_1 $src
}

set tb_map [dict create \
    tb_ofdm_time_loopback_pattern [file join $repo_dir sim tb_ofdm_time_loopback_pattern.v] \
    tb_ofdm_phy_loopback [file join $repo_dir sim tb_ofdm_phy_loopback.v] \
    tb_ldpc_qam_phy_loopback [file join $repo_dir sim tb_ldpc_qam_phy_loopback.v] \
]

if {![dict exists $tb_map $top_module]} {
    puts "Unsupported top module: $top_module"
    close_project
    exit 3
}

ensure_file_in_set sim_1 [dict get $tb_map $top_module]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

set_property top $top_module [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

reset_run sim_1
launch_simulation -simset sim_1 -mode behavioral -scripts_only
close_project
exit 0
