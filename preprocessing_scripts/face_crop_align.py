#!/usr/bin/env python3
# face_crop_align.py
# Detect faces in a video, extract aligned crops, and save frames to output folder.
# Requires: ffmpeg, facenet-pytorch (MTCNN) or retinaface (you can modify to use RetinaFace)

import os, argparse
from facenet_pytorch import MTCNN
from PIL import Image
import cv2
import numpy as np

def extract_frames(video_path, out_dir, fps=None):
    os.makedirs(out_dir, exist_ok=True)
    cap = cv2.VideoCapture(video_path)
    orig_fps = cap.get(cv2.CAP_PROP_FPS) or 25
    frame_idx = 0
    saved = 0
    while True:
        ret, frame = cap.read()
        if not ret:
            break
        if fps is None or (frame_idx % int(orig_fps / fps) == 0):
            fname = os.path.join(out_dir, f"{saved:05d}.png")
            cv2.imwrite(fname, frame)
            saved += 1
        frame_idx += 1
    cap.release()
    return saved, orig_fps

def detect_and_align_frames(frames_dir, out_dir, image_size=256):
    mtcnn = MTCNN(image_size=image_size, margin=20, selection_method='center_face')
    os.makedirs(out_dir, exist_ok=True)
    files = sorted([f for f in os.listdir(frames_dir) if f.endswith('.png')])
    for i, f in enumerate(files):
        img_path = os.path.join(frames_dir, f)
        img = Image.open(img_path).convert('RGB')
        face = mtcnn(img)
        if face is None:
            # skip or fallback: save center-crop
            w,h = img.size
            crop = img.crop(((w-h)//2, 0, (w+h)//2, h)).resize((image_size,image_size))
            crop.save(os.path.join(out_dir, f))
            continue
        face = Image.fromarray((face.permute(1,2,0).numpy()*255).astype('uint8'))
        face.save(os.path.join(out_dir, f))
    return len(files)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--video', required=True)
    parser.add_argument('--tmp_frames', default='tmp_frames')
    parser.add_argument('--out_frames', default='aligned_frames')
    parser.add_argument('--fps', type=float, default=25)
    parser.add_argument('--size', type=int, default=256)
    args = parser.parse_args()

    extract_frames(args.video, args.tmp_frames, fps=args.fps)
    detect_and_align_frames(args.tmp_frames, args.out_frames, image_size=args.size)
    print('Done: aligned frames in', args.out_frames)

if __name__ == '__main__':
    main()
