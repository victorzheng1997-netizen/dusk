"""Reduce the quay references to the master palette and world texel grid."""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ART = HERE.parents[1]
WORLD = ART.parent / 'game/art/world'
colors = [bytes.fromhex(s[1:]) for s in (ART / 'palette/master_palette.txt').read_text().splitlines()
          if s.startswith('#') and len(s) == 7]
palette = Image.new('P', (1, 1))
palette.putpalette(b''.join(colors))


def reduce(name, folder, size):
    with Image.open(HERE / (name + '.png')) as source:
        small = source.convert('RGBA').resize(size, Image.Resampling.LANCZOS)
    mapped = small.convert('RGB').quantize(palette=palette, dither=Image.Dither.NONE).convert('RGB')
    if folder == 'props':
        mapped.putalpha(small.getchannel('A').point(lambda a: 255 if a >= 128 else 0))
    mapped.save(WORLD / folder / (name + '.png'))


if __name__ == '__main__':
    reduce('moorings', 'facades', (320, 104))
    reduce('gorse', 'props', (192, 96))
    reduce('repairs', 'textures', (128, 96))
    reduce('decking', 'textures', (128, 128))
    reduce('ivy', 'props', (240, 80))
