# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "pillow"]
# ///
"""Làm sạch sprite nhân vật và tạo mặt nạ đổi màu cho avatar tự tạo.

Đọc ảnh gốc từ commit SOURCE nên chạy lại bao nhiêu lần cũng ra kết quả như nhau. Với mỗi c1..c12:
- xóa viền trắng còn sót khi tách nền
- cắt avatar.png từ chính dáng đứng, cùng một khung cho mọi nhân vật
- mask.png: các dáng xếp ngang theo thứ tự FRAMES rồi tới avatar, giá trị 1 tóc, 2 da, 3 áo, 4 quần (nhân 60)
Chạy: uv run tools/build_characters.py [ảnh xem thử.png]
"""
import io
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

SOURCE = "24427ae"
ROOT = Path(__file__).resolve().parent.parent
FRAMES = ["idle_se", "idle_nw", "walk_se_0", "walk_se_1", "walk_se_2", "walk_se_3", "walk_nw_0", "walk_nw_1",
          "walk_nw_2", "walk_nw_3", "sit_typing_se", "sit_typing_nw", "sit_chill_se", "sit_floor_se"]
# ảnh gốc vẽ ngược hướng so với tên dáng
MIRRORED = {
    "c1": "sit_chill_se sit_floor_se walk_se_0 walk_se_1 idle_nw",
    "c2": "idle_se walk_se_0 sit_floor_se idle_nw walk_nw_0",
    "c3": "walk_nw_1 walk_nw_2 walk_nw_3",
    "c4": "sit_floor_se",
    "c5": "idle_nw walk_nw_2 walk_nw_3",
    "c6": "sit_floor_se walk_nw_1 walk_nw_2 walk_nw_3",
    "c7": "walk_nw_1",
    "c8": "idle_se",
    "c9": "idle_se idle_nw walk_nw_2 walk_nw_3",
    "c10": "sit_typing_nw idle_nw",
    "c12": "idle_nw",
}
HAIR, SKIN, TOP, BOTTOM = 1, 2, 3, 4
CREAM = "f4e9d0 e2d3ba c9b4a5 d3c3a8 b8a68e"
FAIR = "f3c5a8 e0ab90 be9584"
PROP = "e6e4ea c8c6cc 9c98a0"
# Màu mẫu của từng vùng; x = giữ nguyên. Tóc hoặc quần gần đen ghi là "dark", tách nhau theo vị trí.
SEEDS = {
    "c1": dict(h="dark", s=FAIR, t=CREAM, b="dark", x=PROP),
    "c2": dict(h="42231e 6b3b2a 8b5946 552c22", s="f8ccae d3a58a c08d75", t=CREAM, b="dark", x=PROP),
    "c3": dict(h="b58d56 cda864 e8c675 f5d783 c9983f", s="f3c095 dba27c c98d68", t=CREAM, b="dark", x=PROP),
    "c4": dict(eyes=True, h="dark", s="f1c0a3 dca48b c08a75", t=CREAM, b="dark", x=PROP),
    "c5": dict(eyes=True, h="481e16 6c321d 8b4e32 280d0e", s="eec59d d9a47e bb8565", t=CREAM, b="dark", x=PROP),
    "c6": dict(h="76473b 99624c c28c65 a9714f", s="f3cdb0 e3b397", t="f1e2cb e6d5bb d0bda5", b="dark", x=PROP),
    "c7": dict(h="826b98 ab92c0 c4acd6 5d4a70", s="f4c5aa dba189", t="6a7c70 90a28d a9bba4 4f6256", b="d0ae93 b8957c a08066", x="504f54 cac4cf ece9ec"),
    "c8": dict(h="371b1c 552f25 7e482f", s="f3c1a3 d7a08c b27b6b", t="a96737 cb8e3e dfa54c 8f5a30", b="1f1d2f 333744 414658", x="e4dfe2"),
    "c9": dict(h="8e888d a4a1a5 b2afb1 cfccce 787279 5f5962", s="f0c1a3 cc9383", t="2f3043 23253c 3b3f5a", b="464247 3a373c", x="eee0c4 edeaec d8c9ac"),
    "c10": dict(h="562623 6a352c 80432d 9b5a3a", s="f8c7a7 dda084", t="df9193 fab2b4 c87c82", b="2c1e26 413c45 4f4a52", x="e5e3e9 aeaab3"),
    "c11": dict(h="804c4e 9a5c60 c27a79 e09d95", s="f6cab0 e0a98f", t="a8644b 8a4c38 bd7857", b="c5a993 a98b75 d8bfa6", x="f6eae5 cdbcba 5c383a"),
    "c12": dict(h="121124 191d36 212a48 2e3c60", s="eead8b d08f72 b87a60", t="3d5b80 5c84a7 7aa7c5 98c2da", b="38352c 4f4c41 666354", x="f0e8db d0c4bb"),
}


def source(char, name):
    data = subprocess.run(["git", "show", f"{SOURCE}:sprites/characters/{char}/{name}.png"],
                          cwd=ROOT, check=True, capture_output=True).stdout
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def lum(rgb):
    return rgb[..., :3].astype(float) @ [0.299, 0.587, 0.114]


def clean(a):
    a = a.copy()
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    # viền sáng dày tối đa 3 điểm ảnh nằm ngoài nét viền đen thì bỏ
    for _ in range(3):
        solid = a[..., 3] > 0
        edge = solid & ~nd.binary_erosion(solid, np.ones((3, 3)))
        dark_near = nd.binary_dilation(solid & (lum(a) < 55), np.ones((3, 3)), iterations=2)
        a[edge & dark_near & (lum(a) > 75), 3] = 0
    # nền trắng bị kẹt giữa hai chân hoặc giữa tóc và vai
    rgb = a[..., :3].astype(int)
    white = (a[..., 3] > 0) & (rgb.min(-1) > 235)
    labels, n = nd.label(white)
    for i in range(1, n + 1):
        blob = labels == i
        ring = nd.binary_dilation(blob, iterations=2) & ~blob
        if blob.sum() >= 4 and (lum(a)[ring] < 70).mean() > 0.6 and np.where(blob)[0].min() < 205:
            a[blob, 3] = 0
    labels, n = nd.label(a[..., 3] > 0, np.ones((3, 3)))  # hạt bụi rời
    sizes = nd.sum(a[..., 3] > 0, labels, range(1, n + 1))
    for i, size in enumerate(sizes, 1):
        if size < 40 and size < sizes.max():
            a[labels == i, 3] = 0
    a[a[..., 3] == 0] = 0
    return a


def segment(a, seeds, holding):
    solid = a[..., 3] > 0
    rgb = a[..., :3].astype(float)
    colors, classes = [], []
    for key, value in (("h", HAIR), ("s", SKIN), ("t", TOP), ("b", BOTTOM), ("x", 0)):
        for h in seeds.get(key, "").split():
            if h != "dark":
                colors.append([int(h[i : i + 2], 16) for i in (0, 2, 4)])
                classes.append(value)
    dark_classes = "dark" in (seeds["h"], seeds["b"])
    colors.append([30, 27, 34] if dark_classes else [14, 6, 14])
    classes.append(9 if dark_classes else 0)
    d = ((rgb[:, :, None] - np.array(colors)) ** 2).sum(-1)
    mask = np.array(classes)[d.argmin(-1)]
    mask[~solid] = 0
    ys, xs = np.mgrid[: a.shape[0], : a.shape[1]]
    labels, n = nd.label(nd.binary_opening(mask == TOP, np.ones((5, 5))))
    top = labels == 1 + int(np.argmax(nd.sum(labels > 0, labels, range(1, n + 1))))
    hem = np.percentile(ys[top], 97)
    collar = np.percentile(ys[top], 3)
    if dark_classes:
        near = nd.maximum_filter1d(top, 9, axis=1)
        below = near[::-1].cumsum(0)[::-1]
        upper = np.where(below > 3, ys < hem - 6, ys < hem - 5)
        mask[(mask == 9) & ~upper] = BOTTOM if seeds["b"] == "dark" else 0
        mask[(mask == 9) & upper] = HAIR if seeds["h"] == "dark" else 0
    mask[(mask == BOTTOM) & (ys < min(collar + 25, hem - 2))] = 0
    mask[(mask == TOP) & (ys < collar - 12)] = 0
    low = (mask == HAIR) & (ys > hem + 4)
    mask[low] = np.where(lum(a)[low] < 45, BOTTOM if seeds["b"] == "dark" else 0, 0)
    legs = nd.binary_opening(mask == BOTTOM, np.ones((5, 5)))
    mask[(mask == TOP) & (lum(a) < 75) & (ys > np.percentile(ys[legs], 8))] = BOTTOM
    if holding:  # sách trên tay trùng màu tóc hoặc quần
        mask[(mask == BOTTOM) & (ys < hem - 12)] = 0
    # mắt dính vào tóc qua nét mảnh: tách bằng phép mở rồi bỏ mảng nằm sát da
    labels, n = nd.label(nd.binary_opening(mask == HAIR, np.ones((6, 6))))
    for i in range(1, n + 1):
        blob = nd.binary_dilation(labels == i, np.ones((3, 3)), iterations=3)
        near_skin = (mask[nd.binary_dilation(blob, iterations=3) & ~blob] == SKIN).mean()
        if (labels == i).sum() < 500 and near_skin > 0.35:
            mask[blob & (mask == HAIR)] = 0
    # c4, c5: mắt phải liền hẳn với lọn tóc, tìm theo đốm sáng trong mắt
    if seeds.get("eyes"):
        glint = (rgb.min(-1) > 185) & (np.ptp(rgb, -1) < 28) & (ys < collar - 8) & (ys > collar - 60)
        glint &= nd.binary_dilation(mask == SKIN, iterations=9)
        yy, xx = np.mgrid[-13:14, -8:9]
        mask[nd.binary_dilation(glint, (yy / 13) ** 2 + (xx / 8) ** 2 <= 1) & (mask == HAIR)] = 0
    # mắt, miệng, kính: mảng tóc nhỏ nằm giữa mặt
    for value, small in ((HAIR, 260), (TOP, 60), (BOTTOM, 60), (SKIN, 12)):
        labels, n = nd.label(mask == value)
        for i, size in enumerate(nd.sum(mask == value, labels, range(1, n + 1)), 1):
            blob = labels == i
            around = mask[nd.binary_dilation(blob, iterations=3) & ~blob]
            in_face = value != SKIN and size < 700 and (around == SKIN).mean() > 0.4
            in_hand = holding and value == HAIR and ys[blob].min() > collar + 2
            if size < small or in_face or in_hand:
                mask[blob] = 0
    # nét viền ngoài luôn giữ màu tối
    rim = solid & ~nd.binary_erosion(solid, np.ones((3, 3)), iterations=2, border_value=0)
    mask[rim & (lum(a) < 32)] = 0
    return mask


def steady(a, mask, idle):
    """Dời khung đi để đầu đứng đúng chỗ như dáng đứng, nếu không nhân vật lắc ngang mỗi bước."""
    top, idle_top = (int(np.where(i[..., 3] > 0)[0].min()) for i in (a, idle))
    ref = idle[idle_top : idle_top + 80].astype(int)
    head = a[top : top + 80].astype(int)
    dx = min(range(-12, 13, 2), key=lambda d: (np.abs(np.roll(head, d, 1) - ref).mean(), abs(d)))
    return np.roll(a, dx, 1), np.roll(mask, dx, 1)


def main():
    preview = []
    for char, seeds in SEEDS.items():
        out = ROOT / "sprites/characters" / char
        masks = []
        idles = {}
        for name in FRAMES:
            a = clean(source(char, name))
            mask = segment(a, seeds, name == "sit_chill_se")
            if name in MIRRORED.get(char, "").split():
                a, mask = a[:, ::-1], mask[:, ::-1]
            if name.startswith("idle"):
                idles[name[5:7]] = a
            elif name.startswith("walk"):
                a, mask = steady(a, mask, idles[name[5:7]])
            Image.fromarray(a).save(out / f"{name}.png", optimize=True)
            masks.append(mask)
            if (char, name) == ("c4", "sit_chill_se"):  # cuốn sách đen chạm vào tóc đen
                masks[-1][131:176, 64:148][np.isin(masks[-1][131:176, 64:148], (HAIR, BOTTOM))] = 0
            if len(sys.argv) > 1:
                tint = np.array([[0, 0, 0], [255, 60, 60], [255, 220, 60], [60, 220, 90], [70, 120, 255]])[masks[-1]]
                rgb = np.where(a[..., 3:] > 0, a[..., :3], 128)
                preview.append(np.hstack([rgb, np.where(masks[-1][..., None] > 0, tint * 0.8 + rgb * 0.2, rgb)]))
            if name == "idle_se":
                rows, cols = np.where(a[..., 3] > 0)
                x = int(np.median(cols[rows < rows.min() + 100])) - 70
                box = Image.fromarray(a).crop((x, rows.min() - 6, x + 140, rows.min() + 134))
                box.save(out / "avatar.png", optimize=True)
                face = np.zeros_like(masks[0])
                crop = Image.fromarray(masks[0].astype("uint8")).crop((x, rows.min() - 6, x + 140, rows.min() + 134))
                face[:140, :140] = np.array(crop)
        Image.fromarray((np.hstack([*masks, face]) * 60).astype("uint8")).save(out / "mask.png", optimize=True)
    if preview:
        n = len(FRAMES)
        rows = [np.hstack(preview[i : i + n]) for i in range(0, len(preview), n)]
        Image.fromarray(np.vstack(rows).astype("uint8")).save(sys.argv[1])


main()
