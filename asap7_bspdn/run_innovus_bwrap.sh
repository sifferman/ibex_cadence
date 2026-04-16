#!/bin/bash
# Wrapper to run Cadence Innovus 23.1 inside a bubblewrap (bwrap) sandbox
# that fakes RHEL 8 identity to prevent the MmGeneric allocator crash
# caused by Innovus not recognizing Linux Mint 21.2.
#
# Usage: ./run_innovus_bwrap.sh [innovus args...]
# Example: ./run_innovus_bwrap.sh -no_gui -batch -log results/innovus.log -files run_innovus.tcl

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IBEX_CADENCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PDK_DIR="$IBEX_CADENCE_ROOT/third_party/asap7sc7p5t_28"
INNOVUS_ROOT="/mada/software/cadence/DDI231/INNOVUS231"
LIBXP_DIR="$SCRIPT_DIR/.libxp_compat"

# Design environment variables (used by run_innovus.tcl)
export WORK_DIR="${WORK_DIR:-$SCRIPT_DIR}"
export LIB_DIR="${LIB_DIR:-$SCRIPT_DIR/libs}"
export COMBINED_TECH_LEF="${COMBINED_TECH_LEF:-$SCRIPT_DIR/lef/asap7_combined_tech.lef}"
export SC_LEF="${SC_LEF:-$SCRIPT_DIR/lef/asap7bb6t.lef}"

# Create .libxp_compat if needed
if [ ! -d "$LIBXP_DIR" ]; then
    mkdir -p "$LIBXP_DIR"
    INNOVUS_TOOLS="$INNOVUS_ROOT/tools.lnx86"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so.6" "$LIBXP_DIR/"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so.6.2.0" "$LIBXP_DIR/"
    ln -sf "$INNOVUS_TOOLS/voltus_components/xp_tools/anls/lib/libXp.so" "$LIBXP_DIR/"
fi

# Create fake RHEL 8 /etc files
FAKE_ETC="/tmp/esifferm-fake-etc"
mkdir -p "$FAKE_ETC"

cat > "$FAKE_ETC/os-release" << 'EOF'
NAME="Red Hat Enterprise Linux"
VERSION="8.8 (Ootpa)"
ID="rhel"
ID_LIKE="fedora"
VERSION_ID="8.8"
PLATFORM_ID="platform:el8"
PRETTY_NAME="Red Hat Enterprise Linux 8.8 (Ootpa)"
EOF

echo "Red Hat Enterprise Linux release 8.8 (Ootpa)" > "$FAKE_ETC/redhat-release"
echo "Red Hat Enterprise Linux release 8.8 (Ootpa)" > "$FAKE_ETC/system-release"

exec bwrap \
  --bind / / \
  --tmpfs /etc \
  --ro-bind /etc/passwd /etc/passwd \
  --ro-bind /etc/group /etc/group \
  --ro-bind /etc/hosts /etc/hosts \
  --ro-bind /etc/resolv.conf /etc/resolv.conf \
  --ro-bind /etc/nsswitch.conf /etc/nsswitch.conf \
  --ro-bind /etc/ld.so.cache /etc/ld.so.cache \
  --ro-bind /etc/ld.so.conf /etc/ld.so.conf \
  --ro-bind /etc/localtime /etc/localtime \
  --ro-bind /etc/alternatives /etc/alternatives \
  --ro-bind "$FAKE_ETC/os-release" /etc/os-release \
  --ro-bind "$FAKE_ETC/redhat-release" /etc/redhat-release \
  --ro-bind "$FAKE_ETC/system-release" /etc/system-release \
  --dev /dev \
  --proc /proc \
  --setenv PATH "$INNOVUS_ROOT/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
  --setenv CDS_SKIP_OS_CHECK_ON_STARTUP 1 \
  --setenv CDS_LIC_FILE "27000@license.soe.ucsc.edu" \
  --setenv HOME "${HOME:-/soe/esifferm}" \
  --setenv LD_LIBRARY_PATH "$LIBXP_DIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  --setenv WORK_DIR "$WORK_DIR" \
  --setenv LIB_DIR "$LIB_DIR" \
  --setenv COMBINED_TECH_LEF "$COMBINED_TECH_LEF" \
  --setenv SC_LEF "$SC_LEF" \
  --chdir "$SCRIPT_DIR" \
  "$INNOVUS_ROOT/bin/innovus" "$@"
