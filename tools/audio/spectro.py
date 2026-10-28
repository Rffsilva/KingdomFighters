"""Spectrogram sheets of the sounds (numpy + Pillow only): a picture of what
each sound does over time, to check a recipe without listening."""
import numpy as np
from PIL import Image, ImageDraw

import synth

WINDOW = 256
HOP = 64
BINS = 96


def spectrogram(samples):
    """Rows: frequency (high at the top), columns: time. 0..255 brightness."""
    x = np.asarray(samples, dtype=float) / 32767.0
    x = np.concatenate([x, np.zeros(WINDOW)])
    win = np.hanning(WINDOW)
    frames = []
    for start in range(0, len(x) - WINDOW, HOP):
        mag = np.abs(np.fft.rfft(x[start:start + WINDOW] * win))[:BINS]
        frames.append(mag)
    m = np.array(frames).T
    m = 20 * np.log10(m + 1e-4)
    m = np.clip((m + 50) / 50, 0, 1)
    return (m[::-1] * 255).astype(np.uint8)


def sheet(sounds, names, path, columns=4, cell_w=300):
    """One image with a spectrogram per sound."""
    cell_h = BINS + 14
    rows = (len(names) + columns - 1) // columns
    img = Image.new("RGB", (columns * cell_w, rows * cell_h), (12, 10, 18))
    draw = ImageDraw.Draw(img)
    for i, name in enumerate(names):
        spec = spectrogram(sounds[name])
        pic = Image.fromarray(spec, "L").convert("RGB")
        pic = pic.resize((min(cell_w - 4, max(8, spec.shape[1] * 2)), BINS))
        x0, y0 = (i % columns) * cell_w, (i // columns) * cell_h
        img.paste(pic, (x0 + 2, y0 + 12))
        draw.text((x0 + 3, y0 + 1), "%s  %.2fs" % (name, len(sounds[name]) / synth.SR), fill=(230, 220, 190))
    img.save(path)
