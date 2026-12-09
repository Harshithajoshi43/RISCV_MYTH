#!/bin/bash
set -euo pipefail

PDK_LIB="$HOME/.volare/volare/sky130/versions/bdc9412b3e468c102d01b7cf6337be06ec6e9c9a/sky130A/libs.ref/sky130_fd_sc_hd/lib"

CORNERS=(
  tt_025C_1v80
  ff_100C_1v65
  ff_100C_1v95
  ff_n40C_1v56
  ff_n40C_1v65
  ff_n40C_1v76
  ss_100C_1v40
  ss_100C_1v60
  ss_n40C_1v28
  ss_n40C_1v35
  ss_n40C_1v40
  ss_n40C_1v44
  ss_n40C_1v76
)

for MODE in reference custom
do
    echo "======================================"
    echo "Starting $MODE STA for all 13 corners"
    echo "======================================"

    for CORNER in "${CORNERS[@]}"
    do
        echo
        echo "Running $MODE STA: $CORNER"

        docker run --rm \
          -v "$HOME/VSDBabySoC:/work" \
          -v "$PDK_LIB:/pdk:ro" \
          -e CORNER_LIB="/pdk/sky130_fd_sc_hd__${CORNER}.lib" \
          -e CORNER_NAME="$CORNER" \
          opensta:ubuntu24 \
          -exit "/work/sta_project/$MODE/sta_${MODE}.tcl" \
          2>&1 | tee "sta_project/$MODE/reports/${CORNER}_run.log"
    done
done

echo
echo "All 26 STA runs completed successfully."
