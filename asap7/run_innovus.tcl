####################################################################
# Innovus 23.1 Place & Route — ibex_core on ASAP7 (4x scale, SLVT TT)
#
# PDK    : asap7sc7p5t_28 SLVT, 4x geometric scale (DATABASE MICRONS 8000)
# Liberty: SLVT TT corner
# Routing: M2-M7 (frontside signal), M5 stripes + M6/M7 ring (power)
#
# All physical dimensions are 4x the 1x ASAP7 physical values:
#   cell height: 1.080 um (7.5-track = 0.270 um * 4)
#   M1 pitch:    0.144 um (= 0.036 um * 4)
####################################################################

set DESIGN_NAME ibex_core
set WORK_DIR    $::env(WORK_DIR)
set LIB_DIR     $::env(LIB_DIR)
set TECH_LEF    $::env(TECH_LEF)
set SC_LEF      $::env(SC_LEF)
set RESULTS_DIR ${WORK_DIR}/results
set COMMON_DIR  [file normalize ${WORK_DIR}/../asap7_common]
file mkdir ${RESULTS_DIR}/reports

# =============================================================================
# 1. MMMC — SLVT TT corner; no QRC file exists for ASAP7.
# =============================================================================
set mmmc_file ${RESULTS_DIR}/mmmc.tcl
set fp [open $mmmc_file w]
puts $fp "create_library_set -name libs -timing \[list \\"
puts $fp "    ${LIB_DIR}/asap7sc7p5t_AO_SLVT_TT_nldm_211120.lib \\"
puts $fp "    ${LIB_DIR}/asap7sc7p5t_OA_SLVT_TT_nldm_211120.lib \\"
puts $fp "    ${LIB_DIR}/asap7sc7p5t_SIMPLE_SLVT_TT_nldm_211120.lib \\"
puts $fp "    ${LIB_DIR}/asap7sc7p5t_INVBUF_SLVT_TT_nldm_220122.lib \\"
puts $fp "    ${LIB_DIR}/asap7sc7p5t_SEQ_SLVT_TT_nldm_220123.lib\]"
puts $fp "create_rc_corner -name rc_nom -T 25"
puts $fp "create_delay_corner -name corner -library_set libs -rc_corner rc_nom"
puts $fp "create_constraint_mode -name func -sdc_files \[list ${COMMON_DIR}/constraint.sdc\]"
puts $fp "create_analysis_view -name view -delay_corner corner -constraint_mode func"
puts $fp "set_analysis_view -setup {view} -hold {view}"
close $fp

set init_mmmc_file  $mmmc_file
set init_verilog    ${RESULTS_DIR}/${DESIGN_NAME}_synth.v
set init_top_cell   $DESIGN_NAME
set init_lef_file   [list $TECH_LEF $SC_LEF]
set init_pwr_net    VDD
set init_gnd_net    VSS
init_design
puts ">>> \[1/9\] Design imported (4x SLVT)."

# =============================================================================
# 2. Design Mode
# =============================================================================
# process=45 bypasses the mandatory QRC-file check for <=32nm nodes.
setDesignMode -process 45
setDesignMode -bottomRoutingLayer 2 -topRoutingLayer 7

globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
puts ">>> \[2/9\] Design mode configured (M2-M7 routing)."

# =============================================================================
# 3. Floorplan — ASAP7 4x site: 0.216 x 1.080 um (= 0.054 x 0.270 * 4)
# =============================================================================
# Margins are 4x the 1x values (2.0 um * 4 = 8.0 um).
floorPlan -r 1.0 0.4 8.0 8.0 8.0 8.0

# Well taps — interval 12.96 um = 3.24 um (1x latch-up rule) * 4.
addWellTap -cell TAPCELL_ASAP7_75t_SL -cellInterval 12.96 -inRowOffset 1.296
puts ">>> \[3/9\] Floorplan created."

# =============================================================================
# 4. Power Grid — M5 vertical stripes + M6/M7 ring
#    All dimensions are 4x the 1x values.
# =============================================================================
setAddRingMode -stacked_via_top_layer Pad -stacked_via_bottom_layer M1
addRing -nets {VDD VSS} -type core_rings -follow core \
    -layer {top M7 bottom M7 left M6 right M6} \
    -width 1.152 -spacing 0.384 -offset 0.384

addStripe -skip_via_on_wire_shape Noshape \
    -set_to_set_distance 21.6 \
    -stacked_via_top_layer M7 -stacked_via_bottom_layer M1 \
    -spacing 0.288 -layer M5 -width 0.480 \
    -nets {VDD VSS} -start_from left

setSrouteMode -reset
setSrouteMode -viaConnectToShape {noshape}
sroute -connect {corePin} \
    -layerChangeRange {M1(1) M7(1)} \
    -blockPinTarget {nearestTarget} \
    -floatingStripeTarget {blockring padring ring stripe ringpin blockpin followpin} \
    -deleteExistingRoutes \
    -nets {VDD VSS} \
    -allowJogging 0 \
    -allowLayerChange 0

editPowerVia -add_vias 1 -orthogonal_only 0
verify_drc
colorizePowerMesh
puts ">>> \[4/9\] Power grid created (M5 stripes + M6/M7 ring)."

# =============================================================================
# 5. Placement
# =============================================================================
setOptMode -holdTargetSlack 0.020 -setupTargetSlack 0.020
place_opt_design

setTieHiLoMode -maxFanout 5
addTieHiLo -prefix TIE -cell {TIELOx1_ASAP7_75t_SL TIEHIx1_ASAP7_75t_SL}
puts ">>> \[5/9\] Placement complete."

# =============================================================================
# 6. Clock Tree Synthesis
# =============================================================================
if {[catch {clock_opt_design} err]} {
    puts ">>> clock_opt_design failed, trying ccopt_design fallback..."
    ccopt_design
}

set_interactive_constraint_modes [all_constraint_modes -active]
reset_propagated_clock [all_clocks]
set_propagated_clock [all_clocks]
puts ">>> \[6/9\] CTS complete."

optDesign -postCTS
optDesign -postCTS -hold
puts ">>> \[7/9\] Post-CTS optimization complete."

# =============================================================================
# 7. Routing
# =============================================================================
legalizePin
routeDesign
puts ">>> \[8/9\] Routing complete."

# =============================================================================
# 8. Post-Route Optimization
# =============================================================================
editPowerVia -delete_vias 1 -top_layer 7 -bottom_layer 6
editPowerVia -delete_vias 1 -top_layer 6 -bottom_layer 5
editPowerVia -delete_vias 1 -top_layer 5 -bottom_layer 4
editPowerVia -delete_vias 1 -top_layer 4 -bottom_layer 3
editPowerVia -delete_vias 1 -top_layer 3 -bottom_layer 2
editPowerVia -delete_vias 1 -top_layer 2 -bottom_layer 1
editPowerVia -add_vias 1

setAnalysisMode -analysisType onChipVariation
setSIMode -enable_glitch_report true -enable_glitch_propagation true -enable_delay_report true

optDesign -postRoute
optDesign -postRoute -hold

if {[catch {
    addFiller -cell {FILLER_ASAP7_75t_SL FILLERxp5_ASAP7_75t_SL} -prefix FILLER
} err]} {
    puts ">>> WARNING: Filler insertion failed: $err"
}

puts ">>> \[9/9\] Post-route optimization complete."

# =============================================================================
# 9. Verification + Reports
# =============================================================================
verify_drc                   > ${RESULTS_DIR}/reports/innovus_drc.rpt
verifyConnectivity -type all > ${RESULTS_DIR}/reports/innovus_connectivity.rpt
verifyProcessAntenna         > ${RESULTS_DIR}/reports/innovus_antenna.rpt

report_timing -nworst 10     > ${RESULTS_DIR}/reports/innovus_timing.rpt
report_area                  > ${RESULTS_DIR}/reports/innovus_area.rpt
report_power                 > ${RESULTS_DIR}/reports/innovus_power.rpt
summaryReport -noHtml -outfile ${RESULTS_DIR}/reports/innovus_summary.rpt

# =============================================================================
# 10. Outputs
# =============================================================================
set defOutLefVia 1
set defOutLefNDR 1
defOut -netlist -routing -allLayers ${RESULTS_DIR}/${DESIGN_NAME}_routed.def
saveNetlist ${RESULTS_DIR}/${DESIGN_NAME}_routed.v
saveDesign  ${RESULTS_DIR}/${DESIGN_NAME}_innovus.enc

# GDS streamOut: merge SLVT 4x-scaled cell GDS from asap7_common.
set GDS_MAP  ${WORK_DIR}/scripts/gds2.map
set SC_GDS   [file normalize \
    ${WORK_DIR}/../asap7_common/gds/asap7sc7p5t_28_SL_220121a_scaled4x.gds]

streamOut ${RESULTS_DIR}/${DESIGN_NAME}_routed.gds \
    -mapFile   $GDS_MAP \
    -libName   DesignLib \
    -uniquifyCellNames \
    -outputMacros \
    -stripes 1 \
    -mode ALL \
    -units 1000 \
    -reportFile ${RESULTS_DIR}/reports/streamout.rpt \
    -merge [list $SC_GDS]

puts ""
puts "============================================"
puts " P&R Complete: $DESIGN_NAME  (4x SLVT TT)"
puts "============================================"
puts " Check: reports/innovus_timing.rpt   -> slack >= 0"
puts "        reports/innovus_drc.rpt      -> 0 violations"
puts "        reports/innovus_connectivity.rpt"
puts "        reports/innovus_summary.rpt"
puts "============================================"
exit
