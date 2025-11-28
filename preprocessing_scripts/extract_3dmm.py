#!/usr/bin/env python3
# extract_3dmm.py
# Placeholder wrapper: calls DECA or other 3DMM extractor on a folder of frames.
# DECA installation and usage is beyond the scope of this script; this wrapper shows the expected inputs/outputs.

import os, argparse, subprocess, json

def run_deca(frames_dir, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    # Example command (you must adapt to your DECA install)
    # python run_deca.py --input_folder <frames_dir> --out_folder <out_dir>
    cmd = ['python', 'run_deca.py', '--input_folder', frames_dir, '--out_folder', out_dir]
    print('Running DECA (placeholder):', ' '.join(cmd))
    subprocess.run(cmd)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--frames', required=True)
    parser.add_argument('--out', default='3dmm')
    args = parser.parse_args()
    run_deca(args.frames, args.out)

if __name__ == '__main__':
    main()
