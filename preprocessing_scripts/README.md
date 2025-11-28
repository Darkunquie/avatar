# Preprocessing Scripts (Template)
Contents:
- face_crop_align.py     : Detects faces, crops and aligns to 256x256, saves frames.
- extract_audio_features.py : Extracts mel spectrogram, pitch (CREPE) and energy.
- extract_landmarks.py   : Extracts landmarks (MediaPipe or FAN placeholder).
- extract_3dmm.py        : Placeholder wrapper to call DECA/3DDFA (requires DECA installed).
- write_metadata.py      : Writes meta.json for each sample folder.
- run_preprocess.sh      : Example shell driver to run pipeline per-video.

These are templates to adapt to your environment. They intentionally use clear, readable code and indicate where to plug installed tool commands (DECA, RetinaFace, etc.).
