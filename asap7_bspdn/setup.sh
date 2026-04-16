#!/bin/bash
# Setup script for ibex BSPDN implementation flow
# Uses Yosys (synthesis) + Cadence Innovus 23.1 (place & route)
# PDK: ASAP7-BB BPR6L 6-track cells + SLVT TT liberty, 4x scale
# Source this file: source setup.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IBEX_CADENCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PDK_DIR="$IBEX_CADENCE_ROOT/third_party/asap7sc7p5t_28"
BSPDN_PDK="$IBEX_CADENCE_ROOT/third_party/asap7_bb_pdk"

# Cadence Innovus 23.1 (from DDI231 bundle)
INNOVUS_ROOT="/mada/software/cadence/DDI231/INNOVUS231"
INNOVUS_TOOLS="$INNOVUS_ROOT/tools.lnx86"

export PATH="$INNOVUS_ROOT/bin:$PATH"
export CDS_SKIP_OS_CHECK_ON_STARTUP=1

INNOVUS_LIBS=""
INNOVUS_LIBS="$INNOVUS_TOOLS/lib/64bit/RHEL/RHEL8:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/innovus/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/Qt/v5/64bit/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/boost-1.64.0/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/libpng-1.2.59/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/voltus_components/xp_services/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/libtorch/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/torchscatter/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/torchsparse/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/mlpack/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/leveldb_1_2_2/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/zmq/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/yamlcpp-0.6.3/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/IntegrityPlanner/jre/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/IntegrityPlanner/jre/lib/server:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/corelib/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/synth/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/tcltk-8.6.8/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/itkDB/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/gcclib-9.3.0/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/tbb-2020.3/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/hdf5/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/libstdc++6-12.3.0/lib:$INNOVUS_LIBS"
INNOVUS_LIBS="$INNOVUS_TOOLS/TPtools/libpng-1.2.59/lib64:$INNOVUS_LIBS"

LIBXP_DIR="$SCRIPT_DIR/.libxp_compat"
if [ ! -d "$LIBXP_DIR" ]; then
    mkdir -p "$LIBXP_DIR"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so.6" "$LIBXP_DIR/"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so.6.2.0" "$LIBXP_DIR/"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so" "$LIBXP_DIR/"
fi
INNOVUS_LIBS="$LIBXP_DIR:$INNOVUS_LIBS"

export LD_LIBRARY_PATH="$INNOVUS_LIBS${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Base ASAP7 tech LEF (used by gen_bspdn_tech_lef.py to create combined LEF)
export TECH_LEF="$PDK_DIR/techlef_misc/asap7_tech_4x_201209.lef"

# Generated BSPDN LEF files (created by 'make lef')
export COMBINED_TECH_LEF="$SCRIPT_DIR/lef/asap7_combined_tech.lef"
export SC_LEF="$SCRIPT_DIR/lef/asap7bb6t.lef"

# RTL paths
export RTL_DIR="$IBEX_CADENCE_ROOT/third_party/ibex/rtl"
export WORK_DIR="$SCRIPT_DIR"

# Liberty files (decompressed by 'make libs')
export LIB_DIR="$SCRIPT_DIR/libs"
if [ ! -d "$LIB_DIR" ]; then
    echo "WARNING: Liberty files not found. Run 'make libs' first."
fi
if [ ! -f "$COMBINED_TECH_LEF" ]; then
    echo "WARNING: Combined tech LEF not found. Run 'make lef' first."
fi

echo ""
echo "Environment ready:"
echo "  Yosys:   $(which yosys 2>/dev/null || echo 'NOT FOUND')"
echo "  Innovus: $(which innovus 2>/dev/null || echo 'NOT FOUND')"
echo "  TECH_LEF:          $TECH_LEF"
echo "  COMBINED_TECH_LEF: $COMBINED_TECH_LEF"
echo "  SC_LEF:            $SC_LEF"
