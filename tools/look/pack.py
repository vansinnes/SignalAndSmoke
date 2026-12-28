"""Puts the pictures from puffs.c, skies.c, surfaces.py and sprigs.py into the game."""
import numpy as np, cv2, os
o = os.path.dirname(os.path.abspath(__file__)) + '/../../game/art/look/'; os.makedirs(o, exist_ok=True); W = [cv2.IMWRITE_WEBP_QUALITY, 93]
for k in 'ab': cv2.imwrite(o + f'puff_{k}.png', cv2.cvtColor(np.fromfile(f'/tmp/bk/puff_{k}.raw', np.uint8).reshape(1024, 1024, 4), cv2.COLOR_RGBA2BGRA))
for i in range(1, 5): # bright values are squeezed, the shader opens them again
    s = np.fromfile(f'/tmp/bk/s{i}.raw', np.float32).reshape(1024, 4096, 3); s = np.clip(s / (1 + s * .25), 0, 1) ** (1 / 2.2); s = s + (np.random.default_rng(1).random(s.shape) - .5) / 255; cv2.imwrite(o + f'sky_{i}.webp', (np.clip(s, 0, 1) * 255 + .5).astype(np.uint8)[..., ::-1], W)
for n in ('grass', 'dirt', 'plough', 'straw', 'forest'):
    cv2.imwrite(o + n + '.webp', cv2.imread(f'/tmp/bk/{n}_c.png'), W); cv2.imwrite(o + n + '_n.webp', cv2.imread(f'/tmp/bk/{n}_n.png'), W)
cv2.imwrite(o + 'leaves.png', cv2.imread('/tmp/bk/leaves.png', -1))
