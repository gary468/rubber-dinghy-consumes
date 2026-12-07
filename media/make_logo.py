"""Draw the CurseForge logo (512x512 PNG) in the Rubber Dinghy style: the orange dinghy at night
carrying a big potion flask, with three more bottles bobbing in the sea. Usage: python make_logo.py <out.png>"""
import math, sys
from PIL import Image, ImageDraw, ImageFont

S = 512
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
bg = Image.new("RGBA", (S, S))
bd = ImageDraw.Draw(bg)
WATER = 250
for y in range(S):
    if y < WATER:
        t = y / WATER
        c = (int(14 + 18 * t), int(24 + 30 * t), int(52 + 40 * t), 255)
    else:
        t = (y - WATER) / (S - WATER)
        c = (int(16 + 6 * t), int(70 + 30 * t), int(120 + 30 * t), 255)
    bd.line([(0, y), (S, y)], fill=c)
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=90, fill=255)
img.paste(bg, (0, 0), mask)
d = ImageDraw.Draw(img)
try:
    f_title = ImageFont.truetype("arialbd.ttf", 60)
except OSError:
    f_title = ImageFont.load_default()


def flask(cx, base, r, liquid, glow=False):
    """A round-bottomed potion flask: bowl of radius r sitting on `base`, neck and cork above."""
    cy = base - r
    neck_w, neck_h = r * 0.42, r * 0.9
    if glow:
        for k in range(10, 0, -1):
            a = int(10 + 6 * (10 - k))
            d.ellipse([cx - r - k * 3, cy - r - k * 3, cx + r + k * 3, cy + r + k * 3], fill=liquid[:3] + (a // 3,))
    d.rectangle([cx - neck_w / 2, cy - r - neck_h, cx + neck_w / 2, cy - r + 4], fill=(200, 225, 240, 255), outline=(60, 80, 100, 255), width=3)
    d.rounded_rectangle([cx - neck_w / 2 - 4, cy - r - neck_h - r * 0.32, cx + neck_w / 2 + 4, cy - r - neck_h + 2], radius=4, fill=(150, 95, 45, 255), outline=(70, 40, 15, 255), width=2)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(200, 225, 240, 255), outline=(60, 80, 100, 255), width=3)
    d.chord([cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5], 200, 340, fill=liquid)   # liquid line
    d.pieslice([cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5], 0, 180, fill=liquid)
    d.chord([cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5], 340, 360 + 200, fill=liquid)
    d.ellipse([cx - r * 0.55, cy - r * 0.55, cx - r * 0.2, cy - r * 0.2], fill=(255, 255, 255, 160))  # shine


# bottles bobbing in the sea
for (x, y, r, col) in ((345, 318, 22, (220, 40, 40, 255)), (275, 372, 20, (60, 130, 255, 255)), (395, 395, 18, (60, 200, 80, 255))):
    flask(x, y, r, col)
    d.arc([x - r - 10, y - 10, x + r + 10, y + 6], 200, 340, fill=(150, 210, 255, 220), width=4)

# wake behind the boat
for k, (y0, ln) in enumerate(((246, 120), (262, 90), (278, 60))):
    d.line([(150 - ln, y0), (150, y0 - 4)], fill=(220, 240, 255, 210 - k * 40), width=6)
# outboard motor
d.rectangle([128, 196, 150, 238], fill=(40, 40, 40, 255))
d.rectangle([136, 238, 144, 262], fill=(40, 40, 40, 255))
# the big flask riding in the dinghy (drawn before the hull so the hull's rim covers its base)
flask(212, 222, 44, (150, 60, 220, 255))
# dinghy hull, as in the route addon's logo
hull = [(150, 214), (262, 214), (282, 200), (290, 206), (276, 236), (250, 252), (162, 252), (150, 240)]
d.polygon(hull, fill=(255, 112, 30, 255), outline=(110, 38, 0, 255))
d.line(hull + [hull[0]], fill=(110, 38, 0, 255), width=5, joint="curve")
d.rounded_rectangle([166, 220, 258, 232], radius=6, fill=(255, 176, 100, 255))
wave = [(x, WATER + 6 * math.sin(x / 22)) for x in range(40, S - 40, 4)]
d.line(wave, fill=(150, 210, 255, 220), width=5)

d.text((S // 2, 468), "CONSUMES", font=f_title, fill=(255, 255, 255, 255), anchor="mm")
img.save(sys.argv[1])
print("saved", sys.argv[1])
