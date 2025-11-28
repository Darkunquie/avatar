#!/usr/bin/env python3
# write_metadata.py
# Create meta.json for a preprocessed sample folder

import os, argparse, json

def create_meta(sample_dir, fps=25, resolution=256):
    frames = sorted([f for f in os.listdir(os.path.join(sample_dir, 'frames')) if f.endswith('.png')])
    meta = {
        'fps': fps,
        'num_frames': len(frames),
        'resolution': resolution,
        'audio_path': os.path.join(sample_dir, 'audio.wav'),
        'mel_path': os.path.join(sample_dir, 'mel.npy'),
        'pitch_path': os.path.join(sample_dir, 'pitch.npy'),
        '3dmm_dir': os.path.join(sample_dir, '3dmm'),
        'landmarks_dir': os.path.join(sample_dir, 'landmarks')
    }
    with open(os.path.join(sample_dir, 'meta.json'), 'w') as f:
        json.dump(meta, f, indent=2)
    print('Wrote meta.json for', sample_dir)

if __name__ == '__main__':
    import argparse
    p = argparse.ArgumentParser()
    p.add_argument('--sample', required=True)
    p.add_argument('--fps', type=int, default=25)
    p.add_argument('--res', type=int, default=256)
    args = p.parse_args()
    create_meta(args.sample, fps=args.fps, resolution=args.res)
