"""Рисува иконата на приложението (собствена графика) за Android, iOS и Windows.

python3 tool/icon/make.py   (нужен е Pillow)
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
RES = os.path.join(ROOT, 'android/app/src/main/res')
BG0, BG1 = (18, 40, 84), (7, 16, 36)
TEAL, BLUE, YELLOW = '#1FD1B2', '#4C9BFF', '#FFD43B'
# Координати в поле 108×108 (адаптивна икона; безопасна зона – кръг с r = 33).
RX, RY, W = 31.0, 12.5, 3.4
BOLT = [(57.5, 36), (45, 56.5), (53, 56.5), (50, 72), (63, 50.5), (55, 50.5)]
ORBITS = [(TEAL, 32), (BLUE, -32)]
E0 = 0.62  # място на електрона върху първата орбита


def ellipse(rot, n=240):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    return [(54 + RX * math.cos(t) * c - RY * math.sin(t) * s, 54 + RX * math.cos(t) * s + RY * math.sin(t) * c)
            for t in (2 * math.pi * i / n for i in range(n + 1))]


def electrons():
    c, s = math.cos(math.radians(32)), math.sin(math.radians(32))
    a = -E0
    x, y = RX * math.cos(a), RY * math.sin(a)
    return (54 + x * c - y * s, 54 + x * s + y * c)


def art(size, view=(0, 108), bg=True, rounded=0.0, circle=False):
    """Растерна икона; [view] изрязва полето 108 (72 за пълна икона)."""
    k = 4
    n = size * k
    lo, hi = view
    z = n / (hi - lo)
    p = lambda q: ((q[0] - lo) * z, (q[1] - lo) * z)
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    if bg:
        g = Image.new('RGBA', (1, n))
        for y in range(n):
            f = y / n
            g.putpixel((0, y), tuple(round(a + (b - a) * f) for a, b in zip(BG0, BG1)) + (255,))
        g = g.resize((n, n))
        m = Image.new('L', (n, n), 0)
        d = ImageDraw.Draw(m)
        if circle:
            d.ellipse((0, 0, n - 1, n - 1), fill=255)
        else:
            d.rounded_rectangle((0, 0, n - 1, n - 1), rounded * n, fill=255)
        im.paste(g, (0, 0), m)
    glow = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.polygon([p(q) for q in BOLT], fill=(255, 212, 59, 150))
    x, y = p(electrons())
    r = 7 * z
    d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 212, 59, 170))
    glow = glow.filter(ImageFilter.GaussianBlur(3.2 * z))
    im.alpha_composite(glow)
    d = ImageDraw.Draw(im)
    for c, rot in ORBITS:
        h = W * z / 2
        for a, b in map(p, ellipse(rot, 2400)):
            d.ellipse((a - h, b - h, a + h, b + h), fill=c)
    d.polygon([p(q) for q in BOLT], fill=YELLOW)
    r = 4.6 * z
    d.ellipse((x - r, y - r, x + r, y + r), fill='#FFFFFF')
    return im.resize((size, size), Image.LANCZOS)


def vector(mono=False):
    def path(pts):
        return 'M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in pts) + ' Z'
    x, y = electrons()
    o = ['<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" '
         'android:viewportWidth="108" android:viewportHeight="108">']
    for c, rot in ORBITS:
        o.append(f'    <path android:pathData="{path(ellipse(rot, 48)[:-1])}" android:strokeColor="{"#FFFFFF" if mono else c}" '
                 f'android:strokeWidth="{W}" android:strokeLineJoin="round" />')
    o.append(f'    <path android:pathData="{path(BOLT)}" android:fillColor="{"#FFFFFF" if mono else YELLOW}" />')
    r = 4.6
    o.append(f'    <path android:pathData="M{x-r:.2f},{y:.2f} a{r},{r} 0 1,0 {2*r},0 a{r},{r} 0 1,0 {-2*r},0" android:fillColor="#FFFFFF" />')
    return '\n'.join(o) + '\n</vector>\n'


def save(path, data):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if isinstance(data, str):
        open(path, 'w').write(data)
    else:
        data.save(path)


full = (15, 93)
for d, s in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
    save(f'{RES}/mipmap-{d}/ic_launcher.png', art(s, full, rounded=.2))
    save(f'{RES}/mipmap-{d}/ic_launcher_round.png', art(s, (11, 97), circle=True))
save(f'{RES}/drawable/ic_launcher_foreground.xml', vector())
save(f'{RES}/drawable/ic_launcher_mono.xml', vector(True))
save(f'{RES}/drawable/ic_launcher_background.xml', '''<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="270" android:startColor="#122854" android:endColor="#071024" />
</shape>
''')
for n in ('ic_launcher', 'ic_launcher_round'):
    save(f'{RES}/mipmap-anydpi-v26/{n}.xml', '''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_mono" />
</adaptive-icon>
''')
ios = os.path.join(ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
if os.path.isdir(ios):
    for f in os.listdir(ios):
        if f.endswith('.png'):
            p = os.path.join(ios, f)
            art(Image.open(p).size[0], full).convert('RGB').save(p)
win = os.path.join(ROOT, 'windows/runner/resources')
if os.path.isdir(win):
    art(256, full, rounded=.2).save(os.path.join(win, 'app_icon.ico'), sizes=[(16, 16), (32, 32), (48, 48), (256, 256)])
save('docs/images/icon.png', art(256, full, rounded=.2))
