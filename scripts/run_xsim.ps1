param(
    [Parameter(Mandatory = $true)]
    [string]$Top
)

$ErrorActionPreference = "Stop"

$repoDir = "D:\Xi_Proj\ZH_exp\FinalProject"
$xsimDir = Join-Path $repoDir "final_interface_sim\final_interface_sim.sim\sim_1\behav\xsim"
$vivadoBin = "D:\Xilinx_18\Vivado\2018.3\bin"

$vhdlPrj = Join-Path $xsimDir "codex_$Top`_vhdl.prj"
$vlogPrj = Join-Path $xsimDir "codex_$Top`_vlog.prj"
$snapshot = "${Top}_behav_codex"
$tclBatchFile = Join-Path $xsimDir "codex_$Top`_runall.tcl"
$tclBatch = $tclBatchFile.Replace('\', '/')

switch ($Top) {
    "tb_ofdm_time_loopback_pattern" {
        $tbFile = Join-Path $repoDir "sim\tb_ofdm_time_loopback_pattern.v"
        $extraVhdl = @(
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_1\sim\xfft_1.vhd"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_0\sim\xfft_0.vhd")
        )
        $extraVlog = @()
        $extraIncludeDirs = @()
    }
    "tb_ofdm_phy_loopback" {
        $tbFile = Join-Path $repoDir "sim\tb_ofdm_phy_loopback.v"
        $extraVhdl = @(
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_1\sim\xfft_1.vhd"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_0\sim\xfft_0.vhd")
        )
        $extraVlog = @()
        $extraIncludeDirs = @()
    }
    "tb_ldpc_qam_phy_loopback" {
        $tbFile = Join-Path $repoDir "sim\tb_ldpc_qam_phy_loopback.v"
        $extraVhdl = @(
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_1\sim\xfft_1.vhd"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\xfft_0\sim\xfft_0.vhd")
        )
        $extraVlog = @(
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_encoder\hdl\ecc_v2_0_vl_rfs.v"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_encoder\hdl\fec_5g_common_v1_1_rfs.sv"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_encoder\hdl\ldpc_v2_0_rfs.sv"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_encoder\sim\ldpc_encoder.sv"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_decoder\sim\ldpc_decoder.sv"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\fifo_generator_0\hdl\fifo_generator_v13_2_rfs.v"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\fifo_generator_0\simulation\fifo_generator_vlog_beh.v"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\fifo_generator_0\sim\fifo_generator_0.v")
        )
        $extraIncludeDirs = @(
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_encoder\hdl"),
            (Join-Path $repoDir "final_interface_sim\final_interface_sim.srcs\sources_1\ip\ldpc_decoder\hdl")
        )
    }
    default {
        throw "Unsupported top: $Top"
    }
}

$rtlFiles = Get-ChildItem -LiteralPath (Join-Path $repoDir "rtl") -Recurse -File -Filter *.v |
    Sort-Object FullName |
    Select-Object -ExpandProperty FullName

$vlogLines = @("# compile verilog/system verilog design source files")
$includeArgs = @(
    '--include "../../../../final_interface_sim.ip_user_files/ipstatic/hdl"',
    '--include "D:/Xilinx_18/Vivado/2018.3/data/xilinx_vip/include"'
)
foreach ($dir in $extraIncludeDirs) {
    $normDir = $dir.Replace('\', '/')
    $includeArgs += "--include `"$normDir`""
}
$includeText = $includeArgs -join ' '
foreach ($file in $rtlFiles + $extraVlog + $tbFile) {
    $norm = $file.Replace('\', '/')
    $lang = if ([System.IO.Path]::GetExtension($file).ToLowerInvariant() -eq ".sv") { "sv" } else { "verilog" }
    $vlogLines += "$lang xil_defaultlib $includeText `"$norm`""
}
$vlogLines += ""
$vlogLines += "# compile glbl module"
$vlogLines += 'verilog xil_defaultlib "glbl.v"'
$vlogLines += ""
$vlogLines += "# Do not sort compile order"
$vlogLines += "nosort"
Set-Content -LiteralPath $vlogPrj -Value $vlogLines -Encoding ascii

$vhdlLines = @("# compile vhdl design source files", "vhdl xil_defaultlib  \")
foreach ($file in $extraVhdl) {
    $norm = $file.Replace('\', '/')
    $vhdlLines += "`"$norm`" \"
}
$vhdlLines += ""
$vhdlLines += "# Do not sort compile order"
$vhdlLines += "nosort"
Set-Content -LiteralPath $vhdlPrj -Value $vhdlLines -Encoding ascii

$runTcl = @(
    "run all",
    "quit"
)
Set-Content -LiteralPath $tclBatchFile -Value $runTcl -Encoding ascii

Push-Location $xsimDir
try {
    & (Join-Path $vivadoBin "xvlog.bat") --sv --relax -L fec_5g_common_v1_1_0 -L ldpc_v2_0_2 -prj $vlogPrj -log "codex_${Top}_xvlog.log"
    if ($LASTEXITCODE -ne 0) { throw "xvlog failed" }

    & (Join-Path $vivadoBin "xvhdl.bat") --relax -prj $vhdlPrj -log "codex_${Top}_xvhdl.log"
    if ($LASTEXITCODE -ne 0) { throw "xvhdl failed" }

    & (Join-Path $vivadoBin "xelab.bat") --debug typical --relax --mt 2 `
        -L xbip_utils_v3_0_9 -L axi_utils_v2_0_5 -L c_reg_fd_v12_0_5 `
        -L xbip_dsp48_wrapper_v3_0_4 -L xbip_pipe_v3_0_5 -L xbip_dsp48_addsub_v3_0_5 `
        -L xbip_addsub_v3_0_5 -L c_addsub_v12_0_12 -L c_mux_bit_v12_0_5 `
        -L c_shift_ram_v12_0_12 -L xbip_bram18k_v3_0_5 -L mult_gen_v12_0_14 `
        -L cmpy_v6_0_16 -L floating_point_v7_0_15 -L xfft_v9_1_1 `
        -L xil_defaultlib -L unisims_ver -L unimacro_ver -L secureip -L xpm `
        --snapshot $snapshot "xil_defaultlib.$Top" xil_defaultlib.glbl `
        -log "codex_${Top}_xelab.log"
    if ($LASTEXITCODE -ne 0) { throw "xelab failed" }

    & (Join-Path $vivadoBin "xsim.bat") $snapshot -tclbatch $tclBatch -log "codex_${Top}_xsim.log"
    if ($LASTEXITCODE -ne 0) { throw "xsim failed" }
}
finally {
    Pop-Location
}
