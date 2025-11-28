#!/usr/bin/env python3
# extract_audio_features.py
# Extract mel spectrogram (80 bins), pitch (CREPE), and energy.
# Requires: librosa, numpy, crepe (pip install crepe)

import os, argparse, numpy as np, librosa

def compute_mel(audio_path, sr=16000, n_mels=80, hop_length=160, win_length=400):
    y, _ = librosa.load(audio_path, sr=sr)
    # Pre-emphasis (optional)
    # y = np.append(y[0], y[1:] - 0.97 * y[:-1])
    S = librosa.feature.melspectrogram(y=y, sr=sr, n_mels=n_mels, hop_length=hop_length, win_length=win_length)
    S_db = librosa.power_to_db(S, ref=np.max)
    return S_db.astype(np.float32), y

def compute_energy(y, hop_length=160, win_length=400):
    import numpy as np, librosa
    frames = librosa.util.frame(y, frame_length=win_length, hop_length=hop_length).astype(np.float32)
    energy = np.sqrt((frames**2).sum(axis=0))
    return energy

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--audio', required=True)
    parser.add_argument('--out_mel', default='mel.npy')
    parser.add_argument('--out_pitch', default='pitch.npy')
    parser.add_argument('--sr', type=int, default=16000)
    args = parser.parse_args()

    mel, y = compute_mel(args.audio, sr=args.sr)
    np.save(args.out_mel, mel)
    # pitch: using librosa as fallback if CREPE not installed
    try:
        import crepe
        timestamps, pitch, confidence, activation = crepe.predict(args.audio, sr=args.sr, viterbi=True)
        np.save(args.out_pitch, pitch.astype(np.float32))
    except Exception as e:
        # fallback: librosa pyin
        pitch_f, voiced_flag, voiced_probs = librosa.pyin(y, fmin=50, fmax=500, sr=args.sr, frame_length=400, hop_length=160)
        pitch_f = np.nan_to_num(pitch_f).astype(np.float32)
        np.save(args.out_pitch, pitch_f)

    print('Saved mel and pitch. mel shape:', mel.shape)

if __name__ == '__main__':
    main()
