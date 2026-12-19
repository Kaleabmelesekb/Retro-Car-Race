from PIL import Image


def on_bg(im, bg=(30, 30, 60, 255), scale=1):
    base = Image.new("RGBA", im.size, bg)
    base.alpha_composite(im)
    if scale != 1:
        base = base.resize((im.width * scale, im.height * scale), Image.NEAREST)
    return base
