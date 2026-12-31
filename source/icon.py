from PIL import Image, ImageDraw, ImageFont
import pathlib
SRC = pathlib.Path(__file__).resolve().parent.parent.parent/"volvo-connect-full/src/art/icon.png"
class _Img:
    def __init__(self, im): self.im=im
    def save(self, path): self.im.save(path); return True
def draw(size):
    im = Image.open(SRC).convert("RGBA").resize((size,size), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    r = max(14, size//3)
    d.ellipse([size-r-2, size-r-2, size-2, size-2], fill=(0,120,215,255), outline=(255,255,255,255), width=max(2,size//42))
    try: f=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", int(r*0.72))
    except Exception: f=ImageFont.load_default()
    d.text((size-r/2-2, size-r/2-2), "S", font=f, fill="white", anchor="mm")
    return _Img(im)
