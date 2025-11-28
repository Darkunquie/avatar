#!/usr/bin/env bash
# run_preprocess_all.sh
# Processes every MP4 in dataset/raw_samples/ into dataset/preprocessed/sample_XXX/

set -e

# Detect project root (folder above preprocessing_scripts/)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

RAW_DIR="$ROOT/dataset/raw_samples"
OUT_ROOT="$ROOT/dataset/preprocessed"
SCRIPTS_DIR="$ROOT/preprocessing_scripts"

mkdir -p "$RAW_DIR"
mkdir -p "$OUT_ROOT"

i=1
for vid in "$RAW_DIR"/*.mp4; do
  if [ ! -f "$vid" ]; then
    echo "No mp4 files found in $RAW_DIR"
    break
  fi

  SAMPLE_DIR="$OUT_ROOT/sample_$(printf "%03d" $i)"
  echo "=== Processing ($i): $vid -> $SAMPLE_DIR ==="
  mkdir -p "$SAMPLE_DIR"
  mkdir -p "$SAMPLE_DIR/frames"
  mkdir -p "$SAMPLE_DIR/landmarks"
  mkdir -p "$SAMPLE_DIR/3dmm"

  LOG="$SAMPLE_DIR/log.txt"
  echo "Processing started at $(date)" > "$LOG"
  echo "Video: $vid" >> "$LOG"

  # Step 1: Extract frames & align
  echo "Step 1: extract frames & align" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/face_crop_align.py" \
      --video "$vid" \
      --tmp_frames "$SAMPLE_DIR/tmp_frames" \
      --out_frames "$SAMPLE_DIR/frames" \
      --fps 25 \
      --size 256 \
      2>&1 | tee -a "$LOG" || echo "face_crop_align WARNING" | tee -a "$LOG"

  # Step 2: Landmarks
  echo "Step 2: extract landmarks" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/extract_landmarks.py" \
      --frames "$SAMPLE_DIR/frames" \
      --out "$SAMPLE_DIR/landmarks" \
      2>&1 | tee -a "$LOG" || echo "landmarks WARNING" | tee -a "$LOG"

  # Step 3: Audio + mel + pitch
  echo "Step 3: extract audio & mel" | tee -a "$LOG"
  ffmpeg -y -i "$vid" -ar 16000 -ac 1 "$SAMPLE_DIR/audio.wav" >> "$LOG" 2>&1 \
      || echo "ffmpeg audio extraction FAILED" | tee -a "$LOG"

  python3 "$SCRIPTS_DIR/extract_audio_features.py" \
      --audio "$SAMPLE_DIR/audio.wav" \
      --out_mel "$SAMPLE_DIR/mel.npy" \
      --out_pitch "$SAMPLE_DIR/pitch.npy" \
      2>&1 | tee -a "$LOG" || echo "mel/pitch WARNING" | tee -a "$LOG"

  # Step 4: 3DMM extraction
  echo "Step 4: 3DMM extraction (if DECA installed)" | tee -a "$LOG"
  if python3 - <<EOF
import importlib
exit(0 if importlib.util.find_spec("deca") else 1)
EOF
  then
      python3 "$SCRIPTS_DIR/extract_3dmm.py" \
          --frames "$SAMPLE_DIR/frames" \
          --out "$SAMPLE_DIR/3dmm" \
          2>&1 | tee -a "$LOG" || echo "3DMM WARNING" | tee -a "$LOG"
  else
      echo "DECA not installed — skipping 3DMM" | tee -a "$LOG"
  fi

  # Step 5: Metadata
  echo "Step 5: write metadata" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/write_metadata.py" \
      --sample "$SAMPLE_DIR" \
      --fps 25 \
      --res 256 \
      2>&1 | tee -a "$LOG"

  echo "Processing finished at $(date)" >> "$LOG"
  echo "=== Completed: $SAMPLE_DIR ==="
  i=$((i+1))
done

echo "All done. Processed $((i-1)) video file(s)."
