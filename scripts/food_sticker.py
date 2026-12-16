"""Turn a photo into a food picture in the app's style: cut out, 320 x 320, white outline.

    python3 scripts/food_sticker.py photo.jpg assets/food/canned-tuna-water.webp

Works on a transparent PNG as it is, and on a photo with a plain background.
Needs: pip install pillow numpy opencv-python-headless
"""
import sys

import cv2
import numpy as np
from PIL import Image

SIZE, OUTLINE, SCALE = 320, 8, 4


def cutout(path):
    im = np.array(Image.open(path).convert('RGBA'))
    if (im[..., 3] < 250).mean() > 0.02:
        return im
    side = max(im.shape[:2])
    if side > 1400:
        im = cv2.resize(im, None, fx=1400 / side, fy=1400 / side, interpolation=cv2.INTER_AREA)
    rgb = im[..., :3]
    h, w = rgb.shape[:2]
    lab = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    edge = np.concatenate([lab[:6].reshape(-1, 3), lab[-6:].reshape(-1, 3), lab[:, :6].reshape(-1, 3), lab[:, -6:].reshape(-1, 3)])
    far = np.linalg.norm(lab - np.median(edge, axis=0), axis=2)
    limit = max(9.0, float(np.percentile(np.linalg.norm(edge - np.median(edge, axis=0), axis=1), 95)) * 1.5)
    mask = np.full((h, w), cv2.GC_PR_BGD, np.uint8)
    mask[far > limit] = cv2.GC_PR_FGD
    mask[far > limit * 3] = cv2.GC_FGD
    mask[:4], mask[-4:], mask[:, :4], mask[:, -4:] = (cv2.GC_BGD,) * 4
    cv2.grabCut(cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR), mask, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
    keep = np.isin(mask, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)
    keep = cv2.morphologyEx(keep, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, parts, stats, _ = cv2.connectedComponentsWithStats(keep)
    if n > 1:
        big = stats[1:, cv2.CC_STAT_AREA].max()
        keep = np.isin(parts, [i for i in range(1, n) if stats[i, cv2.CC_STAT_AREA] > big * 0.04]).astype(np.uint8)
    outside = cv2.copyMakeBorder(keep, 1, 1, 1, 1, cv2.BORDER_CONSTANT)
    cv2.floodFill(outside, None, (0, 0), 2)
    keep = (outside[1:-1, 1:-1] != 2).astype(np.uint8)
    im[..., 3] = cv2.GaussianBlur(keep * 255, (3, 3), 0)
    return im


def sticker(im):
    ys, xs = np.where(im[..., 3] > 20)
    im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    big, line = SIZE * SCALE, OUTLINE * SCALE
    k = (big - 2 * (line + SCALE)) / max(im.shape[:2])
    food = im.astype(np.float32)
    food[..., :3] *= food[..., 3:] / 255
    food = cv2.resize(food, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
    h, w = food.shape[:2]
    top, left = (big - h) // 2, (big - w) // 2
    page = np.zeros((big, big, 4), np.float32)
    page[top:top + h, left:left + w] = np.clip(food, 0, 255)
    solid = (page[..., 3] > 110).astype(np.uint8) * 255
    ring = cv2.dilate(solid, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * line + 1,) * 2))
    ring = cv2.GaussianBlur(ring, (0, 0), SCALE)
    ring = np.clip((ring.astype(np.float32) - 90) * 3.4, 0, 255)
    a = page[..., 3:] / 255
    alpha = np.maximum(ring, page[..., 3])
    rgb = page[..., :3] + alpha[..., None] * (1 - a)
    out = cv2.resize(np.dstack([rgb, alpha]), (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    show = np.where(out[..., 3:] > 0, out[..., :3] * 255 / np.maximum(out[..., 3:], 1), 255)
    return Image.fromarray(np.dstack([np.clip(show, 0, 255), out[..., 3]]).astype(np.uint8), 'RGBA')


if __name__ == '__main__':
    sticker(cutout(sys.argv[1])).save(sys.argv[2], quality=88, method=6)
