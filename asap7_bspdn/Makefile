####################################################################
# Makefile for ibex_core implementation on ASAP7-BB BSPDN (4x SLVT TT)
# Synthesis: Yosys  |  Place & Route: Cadence Innovus 23.1
#
# Liberty source : third_party/asap7sc6t_26  (6-track SLVT, correct for BPR6L cells)
# Tech LEF       : third_party/asap7sc7p5t_28  (ASAP7 4x frontside layer stack)
# BSPDN PDK      : third_party/asap7_bb_pdk
#
# Usage:
#   make libs          # decompress .lib.7z liberty files (run once)
#   make lef           # generate BSPDN tech LEF + BPR6L cell LEF
#   make filtered_libs # filter liberty to BPR6L cell set (run after lef)
#   make synth         # run Yosys synthesis (uses filtered liberty)
#   make pnr           # run Innovus place & route
#   make all           # libs + lef + filtered_libs + synth + pnr
#   make clean         # remove generated files
####################################################################

WORK_DIR := $(shell pwd)
IBEX_CADENCE_ROOT := $(abspath ..)

# asap7sc7p5t_28: used only for the 4x frontside tech LEF (M1-M9 layer stack)
PDK_DIR    := $(IBEX_CADENCE_ROOT)/third_party/asap7sc7p5t_28
# asap7sc6t_26: 6-track SLVT liberty — correct characterization for BPR6L cells
PDK6T_DIR  := $(IBEX_CADENCE_ROOT)/third_party/asap7sc6t_26
BSPDN_PDK  := $(IBEX_CADENCE_ROOT)/third_party/asap7_bb_pdk
COMMON_DIR := $(IBEX_CADENCE_ROOT)/asap7_common

export WORK_DIR
export RTL_DIR        := $(IBEX_CADENCE_ROOT)/third_party/ibex/rtl
export LIB_DIR        := $(WORK_DIR)/libs
export TECH_LEF       := $(PDK_DIR)/techlef_misc/asap7_tech_4x_201209.lef

# BSPDN LEF files (both generated — not committed)
# asap7_bspdn_tech.lef    : generated from asap7_bb_fromAPR.tf (4x scaled)
# asap7_combined_tech.lef : asap7_tech_4x + BSPDN layers (what Innovus loads)
# asap7bb6t.lef           : BPR6L 6-track cell MACROs (4x scaled, extracted from GDS)
export BSPDN_TECH_LEF    := $(WORK_DIR)/lef/asap7_bspdn_tech.lef
export COMBINED_TECH_LEF := $(WORK_DIR)/lef/asap7_combined_tech.lef
export SC_LEF            := $(WORK_DIR)/lef/asap7bb6t.lef

RESULTS_DIR := $(WORK_DIR)/results
NLDM_DIR    := $(PDK6T_DIR)/LIB/NLDM
PRIM_INC    := $(IBEX_CADENCE_ROOT)/third_party/ibex/vendor/lowrisc_ip/ip/prim/rtl

.PHONY: all libs lef filtered_libs synth pnr clean

all: libs lef filtered_libs synth pnr

# Decompress .lib.7z SLVT TT liberty files (run once before synth/pnr)
libs: $(LIB_DIR)

$(LIB_DIR): $(NLDM_DIR)/asap7sc6t_AO_SLVT_TT_nldm_211010.lib.7z
	@echo "=== Decompressing asap7sc6t_26 SLVT TT liberty files ==="
	mkdir -p $(LIB_DIR)
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc6t_AO_SLVT_TT_nldm_211010.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc6t_OA_SLVT_TT_nldm_211010.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc6t_SIMPLE_SLVT_TT_nldm_211010.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc6t_INVBUF_SLVT_TT_nldm_211010.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc6t_SEQ_SLVT_TT_nldm_211010.lib.7z
	@echo "=== Liberty files ready in $(LIB_DIR) ==="

lef: $(COMBINED_TECH_LEF) $(SC_LEF)

# Filter SLVT TT liberty to the BPR6L cell set so Yosys can only map to cells
# that have physical definitions in asap7bb6t.lef.
FILTERED_LIBS_STAMP := $(LIB_DIR)/bpr6l/.filtered

filtered_libs: $(FILTERED_LIBS_STAMP)

$(FILTERED_LIBS_STAMP): scripts/filter_liberty_bpr6l.py $(SC_LEF) $(LIB_DIR)
	@echo "=== Filtering liberty files to BPR6L cell set ==="
	python3 scripts/filter_liberty_bpr6l.py
	touch $(FILTERED_LIBS_STAMP)
	@echo "=== Filtered liberty files ready in $(LIB_DIR)/bpr6l/ ==="

# gen_bspdn_tech_lef.py writes both asap7_bspdn_tech.lef and asap7_combined_tech.lef
$(BSPDN_TECH_LEF) $(COMBINED_TECH_LEF): \
    scripts/gen_bspdn_tech_lef.py \
    $(BSPDN_PDK)/tf/asap7_bb_fromAPR.tf \
    $(TECH_LEF)
	@echo "=== Generating BSPDN tech LEF + combined tech LEF (4x) ==="
	mkdir -p $(WORK_DIR)/lef
	python3 scripts/gen_bspdn_tech_lef.py

$(SC_LEF): scripts/extract_bpr6l_lef.py \
    $(BSPDN_PDK)/layout/asap7bb6t.gds \
    $(BSPDN_PDK)/layout/asap7bb6t.cdl
	@echo "=== Extracting BPR6L cell LEF from GDS (KLayout) ==="
	mkdir -p $(WORK_DIR)/lef
	klayout -b -r scripts/extract_bpr6l_lef.py

SYNTH_SRCS := \
    ibex_alu.sv \
    ibex_compressed_decoder.sv \
    ibex_controller.sv \
    ibex_core.sv \
    ibex_counter.sv \
    ibex_cs_registers.sv \
    ibex_csr.sv \
    ibex_decoder.sv \
    ibex_ex_block.sv \
    ibex_fetch_fifo.sv \
    ibex_id_stage.sv \
    ibex_if_stage.sv \
    ibex_load_store_unit.sv \
    ibex_multdiv_fast.sv \
    ibex_multdiv_slow.sv \
    ibex_pkg.sv \
    ibex_pmp.sv \
    ibex_prefetch_buffer.sv \
    ibex_register_file_ff.sv \
    ibex_wb_stage.sv
SV_SRCS := $(addprefix $(RTL_DIR)/,$(SYNTH_SRCS))

synth: $(LIB_DIR) $(FILTERED_LIBS_STAMP) $(RESULTS_DIR)/ibex_core_synth.v

$(RESULTS_DIR)/ibex_sv2v.v: $(SV_SRCS)
	@echo "=== Converting SystemVerilog to Verilog (sv2v) ==="
	mkdir -p $(RESULTS_DIR)
	sv2v -DSYNTHESIS -I$(PRIM_INC) -I$(IBEX_CADENCE_ROOT)/third_party/ibex/vendor/lowrisc_ip/dv/sv/dv_utils $(SV_SRCS) > $@
	@echo "=== sv2v conversion done: $@ ==="

# Uses the BSPDN-local run_yosys.ys (reads BPR6L-filtered liberty from libs/bpr6l/)
$(RESULTS_DIR)/ibex_core_synth.v: run_yosys.ys $(COMMON_DIR)/constraint.sdc $(RESULTS_DIR)/ibex_sv2v.v $(FILTERED_LIBS_STAMP)
	@echo "=== Running Yosys Synthesis (BPR6L-filtered liberty) ==="
	mkdir -p $(RESULTS_DIR)/reports
	cd $(WORK_DIR) && yosys -s run_yosys.ys -l $(RESULTS_DIR)/yosys.log

pnr: $(RESULTS_DIR)/ibex_core_synth.v $(SC_LEF) $(COMBINED_TECH_LEF) $(FILTERED_LIBS_STAMP)
	@echo "=== Running Innovus Place & Route (via bwrap sandbox) ==="
	./run_innovus_bwrap.sh -no_gui -batch -log $(RESULTS_DIR)/innovus.log -files run_innovus.tcl

clean:
	rm -rf $(RESULTS_DIR) $(LIB_DIR) $(WORK_DIR)/lef .libxp_compat run_yosys.log
	rm -rf genus.* innovus.* .cadence *.log *.cmd *.logv
	rm -rf fv/ DBS/ .stylus*
