#!/usr/bin/env bash
# End-to-end GVHMR -> GMR pipeline.
#
# Usage:
#   ./run_pipeline.sh --video <path.mp4> [--robot unitree_g1]
#                     [--min_cutoff 1.0] [--beta 0.05]
#
# Two versions per run:
#   V1 raw    : straight retarget from GVHMR (no fix)
#   V2 filter : V1 + One Euro filter (jitter)
#
# Per-version outputs in GMR/videos/<stem>_<robot>(_smoothed){.pkl,_demo.mp4,_foot_xyz_mm.png,...}
# Plus one combined comparison: <stem>_<robot>_compare.png

set -euo pipefail

ROOT="/home/lin/GVHMR_HMR"
GVHMR_DIR="$ROOT/GVHMR"
GMR_DIR="$ROOT/GMR"

VIDEO=""
ROBOT="unitree_g1"
MIN_CUTOFF="1.0"
BETA="0.05"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --video)       VIDEO="$2"; shift 2 ;;
    --robot)       ROBOT="$2"; shift 2 ;;
    --min_cutoff)  MIN_CUTOFF="$2"; shift 2 ;;
    --beta)        BETA="$2"; shift 2 ;;
    -h|--help)     sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; exit 1 ;;
  esac
done

[[ -z "$VIDEO" ]] && { echo "ERROR: --video is required" >&2; exit 1; }
[[ ! -f "$VIDEO" ]] && { echo "ERROR: video not found: $VIDEO" >&2; exit 1; }

VIDEO_ABS="$(realpath "$VIDEO")"
STEM="$(basename "${VIDEO_ABS%.*}")"
PT_FILE="$GVHMR_DIR/outputs/demo/$STEM/hmr4d_results.pt"

RAW_PKL="$GMR_DIR/videos/${STEM}_${ROBOT}.pkl"
FILTER_PKL="$GMR_DIR/videos/${STEM}_${ROBOT}_smoothed.pkl"

RAW_DEMO="$GMR_DIR/videos/${STEM}_${ROBOT}_demo.mp4"
FILTER_DEMO="$GMR_DIR/videos/${STEM}_${ROBOT}_smoothed_demo.mp4"

COMPARE_PNG="$GMR_DIR/videos/${STEM}_${ROBOT}_compare.png"
COMPARE_TORSO_PNG="$GMR_DIR/videos/${STEM}_${ROBOT}_compare_torso.png"
# gvhmr_to_robot.py hardcodes the recorded video path from the .pt basename.
AUTO_VIDEO="$GMR_DIR/videos/${ROBOT}_hmr4d_results.mp4"

source /home/lin/miniconda3/etc/profile.d/conda.sh

echo "=== [1/4] GVHMR: video -> SMPL ($STEM) ==="
conda activate gvhmr
cd "$GVHMR_DIR"
python tools/demo/demo.py --video "$VIDEO_ABS" --static_cam
conda deactivate

conda activate gmr
cd "$GMR_DIR"
mkdir -p videos

echo "=== [2/4] V1 raw retarget (records demo) ==="
python scripts/gvhmr_to_robot.py \
  --gvhmr_pred_file "$PT_FILE" \
  --robot "$ROBOT" \
  --save_path "$RAW_PKL" \
  --record_video
if [[ -f "$AUTO_VIDEO" ]]; then
  mv "$AUTO_VIDEO" "$RAW_DEMO"
  echo "[saved] $RAW_DEMO"
fi

echo "=== [3/4] V2 One Euro filter (min_cutoff=$MIN_CUTOFF, beta=$BETA) ==="
python scripts/smooth_motion.py \
  --motion_pkl "$RAW_PKL" \
  --min_cutoff "$MIN_CUTOFF" \
  --beta "$BETA"
python scripts/vis_robot_motion.py \
  --robot "$ROBOT" \
  --robot_motion_path "$FILTER_PKL" \
  --record_video --video_path "$FILTER_DEMO"

echo "=== [4/4] foot + torso xyz plots + comparison ==="
python scripts/foot_positions.py --motion_pkl "$RAW_PKL"
python scripts/foot_positions.py --motion_pkl "$FILTER_PKL"
python scripts/torso_positions.py --motion_pkl "$RAW_PKL"
python scripts/torso_positions.py --motion_pkl "$FILTER_PKL"
python scripts/compare_three.py \
  --pkl "$RAW_PKL:raw" \
  --pkl "$FILTER_PKL:filter" \
  --out_png "$COMPARE_PNG"
python scripts/compare_torso.py \
  --pkl "$RAW_PKL:raw" \
  --pkl "$FILTER_PKL:filter" \
  --out_png "$COMPARE_TORSO_PNG"

conda deactivate
echo "=== DONE.  Outputs in $GMR_DIR/videos/ ==="
