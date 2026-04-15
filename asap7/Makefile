####################################################################
# Makefile for ibex_core implementation on ASAP7 (4x SLVT TT)
# Synthesis: Yosys  |  Place & Route: Cadence Innovus 23.1
#
# PDK source: third_party/asap7sc7p5t_28  (SLVT, 4x scale)
#
# Usage:
#   make libs          # decompress .lib.7z liberty files (run once)
#   make synth         # run Yosys synthesis
#   make pnr           # run Innovus place & route
#   make all           # libs + synth + pnr
#   make clean         # remove generated files
####################################################################

WORK_DIR := $(shell pwd)
IBEX_CADENCE_ROOT := $(abspath ..)

PDK_DIR  := $(IBEX_CADENCE_ROOT)/third_party/asap7sc7p5t_28

COMMON_DIR := $(IBEX_CADENCE_ROOT)/asap7_common

export WORK_DIR
export RTL_DIR        := $(IBEX_CADENCE_ROOT)/third_party/ibex/rtl
export LIB_DIR        := $(WORK_DIR)/libs
export TECH_LEF       := $(PDK_DIR)/techlef_misc/asap7_tech_4x_201209.lef
export SC_LEF         := $(PDK_DIR)/LEF/scaled/asap7sc7p5t_28_SL_4x_220121a.lef

RESULTS_DIR := $(WORK_DIR)/results
NLDM_DIR    := $(PDK_DIR)/LIB/NLDM
PRIM_INC    := $(IBEX_CADENCE_ROOT)/third_party/ibex/vendor/lowrisc_ip/ip/prim/rtl

.PHONY: all libs synth pnr clean

all: libs synth pnr

# Decompress .lib.7z SLVT TT liberty files (run once before synth/pnr)
libs: $(LIB_DIR)

$(LIB_DIR): $(NLDM_DIR)/asap7sc7p5t_AO_SLVT_TT_nldm_211120.lib.7z
	@echo "=== Decompressing ASAP7 SLVT TT liberty files ==="
	mkdir -p $(LIB_DIR)
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc7p5t_AO_SLVT_TT_nldm_211120.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc7p5t_OA_SLVT_TT_nldm_211120.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc7p5t_SIMPLE_SLVT_TT_nldm_211120.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc7p5t_INVBUF_SLVT_TT_nldm_220122.lib.7z
	7z e -y -o$(LIB_DIR) $(NLDM_DIR)/asap7sc7p5t_SEQ_SLVT_TT_nldm_220123.lib.7z
	@echo "=== Liberty files ready in $(LIB_DIR) ==="

# Explicit synthesis file list (matches ORFS ibex_sv set).
# Intentionally excludes simulation-only files (ibex_tracer*.sv, ibex_top*.sv)
# and alternative register file implementations (latch, fpga).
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

synth: $(LIB_DIR) $(RESULTS_DIR)/ibex_core_synth.v

$(RESULTS_DIR)/ibex_sv2v.v: $(SV_SRCS)
	@echo "=== Converting SystemVerilog to Verilog (sv2v) ==="
	mkdir -p $(RESULTS_DIR)
	sv2v -DSYNTHESIS -I$(PRIM_INC) -I$(IBEX_CADENCE_ROOT)/third_party/ibex/vendor/lowrisc_ip/dv/sv/dv_utils $(SV_SRCS) > $@
	@echo "=== sv2v conversion done: $@ ==="

$(RESULTS_DIR)/ibex_core_synth.v: $(COMMON_DIR)/run_yosys.ys $(COMMON_DIR)/constraint.sdc $(RESULTS_DIR)/ibex_sv2v.v
	@echo "=== Running Yosys Synthesis ==="
	mkdir -p $(RESULTS_DIR)/reports
	cd $(WORK_DIR) && yosys -s $(COMMON_DIR)/run_yosys.ys -l $(RESULTS_DIR)/yosys.log

pnr: $(RESULTS_DIR)/ibex_core_synth.v
	@echo "=== Running Innovus Place & Route (via bwrap sandbox) ==="
	./run_innovus_bwrap.sh -no_gui -batch -log $(RESULTS_DIR)/innovus.log -files run_innovus.tcl

clean:
	rm -rf $(RESULTS_DIR) $(LIB_DIR) .libxp_compat
	rm -rf genus.* innovus.* .cadence *.log *.cmd *.logv
	rm -rf fv/ DBS/ .stylus*
