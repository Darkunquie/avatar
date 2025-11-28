#!/usr/bin/env python3
# extract_landmarks.py
# Uses MediaPipe FaceMesh (recommended) to extract landmarks per frame.
# pip install mediapipe opencv-python

import os, argparse, cv2, numpy as np
import mediapipe as mp

def extract(frames_dir, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    mp_face = mp.solutions.face_mesh
    files = sorted([f for f in os.listdir(frames_dir) if f.endswith('.png')])
    with mp_face.FaceMesh(static_image_mode=True, max_num_faces=1) as fm:
        for f in files:
            img = cv2.imread(os.path.join(frames_dir, f))
            rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
            results = fm.process(rgb)
            if not results.multi_face_landmarks:
                continue
            lm = results.multi_face_landmarks[0]
            pts = [(p.x, p.y, p.z) for p in lm.landmark]
            np.save(os.path.join(out_dir, f.replace('.png', '.npy')), np.array(pts, dtype=np.float32))

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--frames', required=True)
    parser.add_argument('--out', default='landmarks')
    args = parser.parse_args()
    extract(args.frames, args.out)
