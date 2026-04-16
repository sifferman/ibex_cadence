####################################################################
# Innovus 23.1 Place & Route — ibex_core on ASAP7-BB BSPDN (4x scale)
#
# Standard cell library : BPR6L 6-track cells (asap7bb6t), SLVT TT liberty
# Power delivery        : Backside (BPR rails / BM1 stripes / BM2 ring)
# Signal routing        : Frontside M2-M7
#
# All physical dimensions are 4x the 1x ASAP7 physical values:
#   cell height: 0.864 um (6-track = 0.216 um * 4)
#   BPR pitch:   0.864 um (= 0.216 um * 4)
#   M1 pitch:    0.144 um (= 0.036 um * 4)
####################################################################

set DESIGN_NAME      ibex_core
set WORK_DIR         $::env(WORK_DIR)
set LIB_DIR          $::env(LIB_DIR)
set COMBINED_TECH_LEF $::env(COMBINED_TECH_LEF)
set SC_LEF           $::env(SC_LEF)
set RESULTS_DIR ${WORK_DIR}/results
set COMMON_DIR  [file normalize ${WORK_DIR}/../asap7_common]
file mkdir ${RESULTS_DIR}/reports

# =============================================================================
# 1. MMMC — SLVT TT corner; no QRC file exists for ASAP7.
# =============================================================================
set mmmc_file ${RESULTS_DIR}/mmmc.tcl
set fp [open $mmmc_file w]
puts $fp "create_library_set -name libs -timing \[list \\"
puts $fp "    ${LIB_DIR}/bpr6l/asap7sc6t_AO_SLVT_TT_nldm_211010.lib \\"
puts $fp "    ${LIB_DIR}/bpr6l/asap7sc6t_OA_SLVT_TT_nldm_211010.lib \\"
puts $fp "    ${LIB_DIR}/bpr6l/asap7sc6t_SIMPLE_SLVT_TT_nldm_211010.lib \\"
puts $fp "    ${LIB_DIR}/bpr6l/asap7sc6t_INVBUF_SLVT_TT_nldm_211010.lib \\"
puts $fp "    ${LIB_DIR}/bpr6l/asap7sc6t_SEQ_SLVT_TT_nldm_211010.lib\]"
puts $fp "create_rc_corner -name rc_nom -T 25"
puts $fp "create_delay_corner -name corner -library_set libs -rc_corner rc_nom"
puts $fp "create_constraint_mode -name func -sdc_files \[list ${COMMON_DIR}/constraint.sdc\]"
puts $fp "create_analysis_view -name view -delay_corner corner -constraint_mode func"
puts $fp "set_analysis_view -setup {view} -hold {view}"
close $fp

# Load LEFs in order: combined tech LEF (asap7 M1-M9 + BSPDN BPR/TSV/BM1/BV1/BM2),
# then BPR6L 6-track cell MACROs.
set init_mmmc_file  $mmmc_file
set init_verilog    ${RESULTS_DIR}/${DESIGN_NAME}_synth.v
set init_top_cell   $DESIGN_NAME
set init_lef_file   [list $COMBINED_TECH_LEF $SC_LEF]
set init_pwr_net    VDD
set init_gnd_net    VSS
init_design
puts ">>> \[1/9\] Design imported (4x BSPDN flow, asap7sc6t site)."

# =============================================================================
# 2. Design Mode
# =============================================================================
setDesignMode -process 45
setDesignMode -bottomRoutingLayer 2 -topRoutingLayer 7

globalNetConnect VDD -type pgpin -pin VDD -all
globalNetConnect VSS -type pgpin -pin VSS -all
puts ">>> \[2/9\] Design mode configured (M2-M7 signal routing, BSPDN power)."

# =============================================================================
# 3. Floorplan — ASAP7-BB 6-track site: 0.216 x 0.864 um (= 0.054 x 0.216 * 4)
# =============================================================================
# Margins are 4x the 1x values (2.0 um * 4 = 8.0 um).
floorPlan -r 1.0 0.4 8.0 8.0 8.0 8.0

# Well taps — interval 12.96 um = 3.24 um (1x latch-up rule) * 4.
addWellTap -cell TAPCELL_BPR_ASAP7_6t_SL -cellInterval 12.96 -inRowOffset 1.296
puts ">>> \[3/9\] Floorplan created (6-track rows, BPR well taps)."

# =============================================================================
# 4. BSPDN Power Grid (4x dimensions)
#
# Strategy (bottom to top):
#   BPR  horizontal rails  -- abutment pins on each cell row (follow-pin)
#   TSV  cut               -- stacked via BPR <-> BM1
#   BM1  vertical stripes  -- pitch 8.64 um, width 0.288 um
#   BV1  cut               -- stacked via BM1 <-> BM2
#   BM2  horizontal ring   -- width 0.576 um around core
# =============================================================================

# 4a. BM2 power ring (4x: width 0.576, spacing 0.288, offset 0.864)
setAddRingMode -stacked_via_top_layer BM2 -stacked_via_bottom_layer BM1
addRing -nets {VDD VSS} -type core_rings -follow core \
    -layer {top BM2 bottom BM2 left BM1 right BM1} \
    -width 0.576 -spacing 0.288 -offset 0.864

# 4b. BM1 vertical stripes (4x: set_to_set 8.64, spacing 0.288, width 0.288)
# BPR is not yet routed at this point so bottom layer is BM1, not BPR.
# BM1<->BM2 vias (BV1) are inserted at stripe/ring crossings by addStripe.
setAddStripeMode -stacked_via_top_layer BM2 -stacked_via_bottom_layer BM1
addStripe -skip_via_on_wire_shape Noshape \
    -set_to_set_distance 8.64 \
    -spacing 0.288 -layer BM1 -width 0.288 \
    -nets {VDD VSS} -start_from left

# 4c. BPR follow-pin routing
# -corePinLayer {BPR} : BPR6L cells have VDD/VSS abutment pins on BPR, not M1/M2.
#   Without this, sroute uses the default (M1/M2 only) and creates 0 wires.
# -layerChangeRange {BPR BPR} + -allowLayerChange 0 : follow-pin stays on BPR
#   (horizontal).  TSV vias to BM1 are inserted separately in step 4d.
# -corePinTarget {firstAfterRowEnd} : extends each follow-pin past the last cell
#   to the row boundary so the TSV via search has maximum coverage.
setSrouteMode -reset
sroute -connect {corePin} \
    -corePinLayer {BPR} \
    -layerChangeRange {BPR BPR} \
    -corePinTarget {firstAfterRowEnd} \
    -deleteExistingRoutes \
    -nets {VDD VSS} \
    -allowJogging 0 \
    -allowLayerChange 0

# 4d. Via insertion — two explicit passes in bottom-up order.
# Pass 1: BPR<->BM1 via TSV (inserted at BPR follow-pin / BM1 stripe crossings).
# Pass 2: BM1<->BM2 via BV1 (inserted at BM1 stripe / BM2 ring crossings).
# Explicit -bottom_layer/-top_layer prevents spurious vias on signal layers.
editPowerVia -add_vias 1 -bottom_layer BPR -top_layer BM1 -nets {VDD VSS}
editPowerVia -add_vias 1 -bottom_layer BM1 -top_layer BM2 -nets {VDD VSS}
verify_drc
colorizePowerMesh
puts ">>> \[4/9\] BSPDN power grid created (BPR rails + BM1 stripes + BM2 ring)."

# =============================================================================
# 5. Placement
# =============================================================================
setOptMode -holdTargetSlack 0.020 -setupTargetSlack 0.020
place_opt_design

setTieHiLoMode -maxFanout 5
addTieHiLo -prefix TIE -cell {TIELOx1_ASAP7_6t_SL TIEHIx1_ASAP7_6t_SL}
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
# 7. Routing — frontside M2-M7 for signal nets
# =============================================================================
# setDesignMode -topRoutingLayer 7 / -bottomRoutingLayer 2 (section 2) already
# caps NanoRoute to M2-M7.  No additional setNanoRouteMode layer flags needed.
#
# LEF58_RIGHTWAYONGRIDONLY is stripped from the combined tech LEF by
# gen_bspdn_tech_lef.py to avoid M2 OffGrid violations that would trigger
# NRDR-30.  VIARULE GENERATE for V2/V3/V4 (also in gen_bspdn_tech_lef.py)
# fixes M3 Enc and M5 Enc violations.
legalizePin
routeDesign
puts ">>> \[8/9\] Routing complete."

# =============================================================================
# 8. Post-Route Optimization
# =============================================================================
setAnalysisMode -analysisType onChipVariation
setSIMode -enable_glitch_report true -enable_glitch_propagation true -enable_delay_report true

optDesign -postRoute
optDesign -postRoute -hold

if {[catch {
    addFiller -cell {FILLER_ASAP7_6t_SL TAPCELL_BPR_FILLER_ASAP7_6t_SL} -prefix FILLER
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

# GDS streamOut: merge BPR6L cell GDS (asap7bb6t.gds).
# Note: asap7bb6t.gds is 1x scale; design is 4x — cell polygon scale mismatch
# in merged GDS output. DEF/netlist outputs are unaffected.
set GDS_MAP  ${WORK_DIR}/scripts/gds2_bspdn.map
set SC_GDS   [file normalize \
    ${WORK_DIR}/../third_party/asap7_bb_pdk/layout/asap7bb6t.gds]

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
puts " P&R Complete: $DESIGN_NAME  (4x BSPDN flow)"
puts "============================================"
puts " Check: reports/innovus_timing.rpt   -> slack >= 0"
puts "        reports/innovus_drc.rpt      -> 0 violations"
puts "        reports/innovus_connectivity.rpt"
puts "        reports/innovus_summary.rpt"
puts "============================================"
exit
