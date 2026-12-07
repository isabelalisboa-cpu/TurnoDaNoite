"""Generates the placeholder pictures used by fnaf.exe (800x600, 24-bit BMP).

    python make_images.py            -> writes them into ../images/

camY_0.bmp = "Câmera Y - Animatrônico Ausente"
camY_1.bmp = "Câmera Y - Animatrônico Presente"
office_LR.bmp = "Porta Esquerda Aberta/Fechada | Porta Direita Aberta/Fechada"  (1 = fechada)
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 800, 600
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images")

# One background colour per camera (number-pad key).
CAM_COLORS = {
    1: (30, 90, 160),    # blue
    3: (150, 40, 40),    # red
    4: (40, 130, 70),    # green
    5: (130, 60, 150),   # purple
    6: (190, 110, 20),   # orange
    7: (20, 130, 140),   # teal
    8: (150, 130, 20),   # mustard
    9: (170, 50, 110),   # magenta
}
OFFICE_COLOR = (35, 35, 40)

FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "C:/Windows/Fonts/arialbd.ttf",
    "DejaVuSans-Bold.ttf",
]


def font(size):
    for path in FONT_CANDIDATES:
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default()


def fitted_font(draw, text, max_w, start=48):
    size = start
    while size > 12:
        f = font(size)
        if draw.textlength(text, font=f) <= max_w:
            return f
        size -= 2
    return font(size)


def make(path, bg, text):
    img = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(img)
    f = fitted_font(d, text, W - 60)
    d.text((W // 2, H // 2), text, font=f, fill=(255, 255, 255),
           anchor="mm", stroke_width=3, stroke_fill=(0, 0, 0))
    img.save(path, "BMP")


MENU_LINES = [
    ("TURNO DA NOITE", 64),
    ("um fan-game em assembly x86", 26),
    ("", 20),
    ("ENTER  -  Começar a noite", 34),
    ("ESC  -  Sair", 34),
    ("", 20),
    ("a / d  portas      espaço  câmera      1-9  câmeras      2  escritório", 20),
    ("Sobreviva da meia-noite às 06:00. Cuidado com a energia.", 20),
]


def make_menu(path):
    img = Image.new("RGB", (W, H), (12, 12, 16))
    d = ImageDraw.Draw(img)
    total = sum(size + 18 for _, size in MENU_LINES)
    y = (H - total) // 2
    for text, size in MENU_LINES:
        if text:
            d.text((W // 2, y + size // 2), text, font=font(size), anchor="mm",
                   fill=(235, 235, 235), stroke_width=2, stroke_fill=(0, 0, 0))
        y += size + 18
    img.save(path, "BMP")


def main():
    os.makedirs(OUT, exist_ok=True)
    make_menu(os.path.join(OUT, "menu.bmp"))
    for cam, color in CAM_COLORS.items():
        make(os.path.join(OUT, f"cam{cam}_1.bmp"), color,
             f"Câmera {cam} - Animatrônico Presente")
        make(os.path.join(OUT, f"cam{cam}_0.bmp"), color,
             f"Câmera {cam} - Animatrônico Ausente")
    state = {0: "Aberta", 1: "Fechada"}
    for left in (0, 1):
        for right in (0, 1):
            make(os.path.join(OUT, f"office_{left}{right}.bmp"), OFFICE_COLOR,
                 f"Porta Esquerda {state[left]} | Porta Direita {state[right]}")
    print("images written to", os.path.normpath(OUT))


if __name__ == "__main__":
    sys.exit(main())
