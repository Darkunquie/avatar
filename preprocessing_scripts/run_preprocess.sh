#!/usr/bin/env bash
# run_preprocess_all.sh
# Processes every MP4 in dataset/raw/hd_tf/ into dataset/preprocessed/sample_XXX/
# Usage: ./run_preprocess_all.sh

set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"   # project root if called from preprocessing_scripts/
RAW_DIR="$ROOT/dataset/raw/hd_tf"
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

  # create sample dir
  SAMPLE_DIR="$OUT_ROOT/sample_$(printf "%03d" $i)"
  echo "=== Processing ($i): $vid -> $SAMPLE_DIR ==="
  mkdir -p "$SAMPLE_DIR"
  mkdir -p "$SAMPLE_DIR/frames"
  mkdir -p "$SAMPLE_DIR/landmarks"
  mkdir -p "$SAMPLE_DIR/3dmm"

  LOG="$SAMPLE_DIR/log.txt"
  echo "Processing started at $(date)" > "$LOG"
  echo "Video: $vid" >> "$LOG"

  # Step 1: extract aligned frames (face_crop_align.py creates frames in $SAMPLE_DIR/frames)
  echo "Step 1: extract frames & align" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/face_crop_align.py" --video "$vid" --tmp_frames "$SAMPLE_DIR/tmp_frames" --out_frames "$SAMPLE_DIR/frames" --fps 25 --size 256 2>&1 | tee -a "$LOG" || { echo "face crop failed, see $LOG"; }

  # Step 2: landmarks
  echo "Step 2: extract landmarks" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/extract_landmarks.py" --frames "$SAMPLE_DIR/frames" --out "$SAMPLE_DIR/landmarks" 2>&1 | tee -a "$LOG" || echo "landmarks step warning" | tee -a "$LOG"

  # Step 3: extract audio and mel+pitch
  echo "Step 3: extract audio & mel" | tee -a "$LOG"
  ffmpeg -y -i "$vid" -ar 16000 -ac 1 "$SAMPLE_DIR/audio.wav" >> "$LOG" 2>&1 || echo "ffmpeg audio extraction failed" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/extract_audio_features.py" --audio "$SAMPLE_DIR/audio.wav" --out_mel "$SAMPLE_DIR/mel.npy" --out_pitch "$SAMPLE_DIR/pitch.npy" 2>&1 | tee -a "$LOG" || echo "audio features extraction warning" | tee -a "$LOG"

  # Step 4: 3DMM extraction (DECA/3DDFA)
  echo "Step 4: 3DMM extraction (may require DECA)" | tee -a "$LOG"
  if command -v python3 >/dev/null 2>&1 && python3 -c "import run_deca" >/dev/null 2>&1; then
    python3 "$SCRIPTS_DIR/extract_3dmm.py" --frames "$SAMPLE_DIR/frames" --out "$SAMPLE_DIR/3dmm" 2>&1 | tee -a "$LOG" || echo "3DMM extraction failed" | tee -a "$LOG"
  else
    echo "DECA/3DDFA not available; skipping 3DMM (run extract_3dmm.py manually after install)" | tee -a "$LOG"
  fi

  # Step 5: write metadata
  echo "Step 5: write metadata" | tee -a "$LOG"
  python3 "$SCRIPTS_DIR/write_metadata.py" --sample "$SAMPLE_DIR" --fps 25 --res 256 2>&1 | tee -a "$LOG"

  echo "Processing finished at $(date)" >> "$LOG"
  echo "=== Completed: $SAMPLE_DIR ==="
  i=$((i+1))
done

echo "All done. Processed $((i-1)) file(s)."
