"""Builds the fonts used by test/screenshots/login_screenshots_test.dart.

An Android phone draws Latin text with Roboto and falls back to Noto Sans
Hebrew and Noto Sans Arabic for other letters. flutter_tester does not fall
back between fonts, so this script merges all three into one file per weight
(Roboto glyphs first), which the test registers under the family name "Roboto".
Arabic is cut down to the basic Arabic blocks the app's texts need.

Needs fontTools (pip install fonttools). Run from the project root:
    python test/screenshots/fonts/merge_fonts.py <flutter>/bin/cache/artifacts/material_fonts
"""
import os
import sys

from fontTools.merge import Merger
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem

HERE = os.path.dirname(os.path.abspath(__file__))
# Noto weight name -> Roboto weight name in the Flutter SDK.
WEIGHTS = {'Regular': 'regular', 'Medium': 'medium', 'Bold': 'bold'}
ARABIC_RANGES = [(0x0600, 0x06FF), (0x0750, 0x077F), (0xFB50, 0xFDFF), (0xFE70, 0xFEFF)]


def prepare(path, out_path, upem=None, ranges=None):
    """Copy of a font without hinting, with the given units per em, and only
    the code points in [ranges] (all of them when None)."""
    font = TTFont(path)
    unicodes = font.getBestCmap().keys()
    if ranges:
        unicodes = [u for u in unicodes if any(lo <= u <= hi for lo, hi in ranges)]
    options = Options()
    options.hinting = False
    options.glyph_names = True
    options.layout_features = ['*']
    options.name_IDs = ['*']
    options.notdef_outline = True
    subsetter = Subsetter(options)
    subsetter.populate(unicodes=unicodes)
    subsetter.subset(font)
    if upem and font['head'].unitsPerEm != upem:
        scale_upem(font, upem)
    font.save(out_path)


def main(material_fonts):
    tmp = os.path.join(HERE, '_tmp')
    os.makedirs(tmp, exist_ok=True)
    for noto_weight, roboto_weight in WEIGHTS.items():
        roboto = os.path.join(tmp, 'roboto.ttf')
        hebrew = os.path.join(tmp, 'hebrew.ttf')
        arabic = os.path.join(tmp, 'arabic.ttf')
        prepare(os.path.join(material_fonts, f'roboto-{roboto_weight}.ttf'), roboto)
        upem = TTFont(roboto)['head'].unitsPerEm
        prepare(os.path.join(HERE, f'NotoSansHebrew-{noto_weight}.ttf'), hebrew, upem)
        prepare(os.path.join(HERE, f'NotoSansArabic-{noto_weight}.ttf'), arabic, upem, ARABIC_RANGES)
        merged = Merger().merge([roboto, hebrew, arabic])
        out = os.path.join(HERE, f'RobotoNoto-{noto_weight}.ttf')
        merged.save(out)
        print('wrote', os.path.relpath(out))
    for name in os.listdir(tmp):
        os.remove(os.path.join(tmp, name))
    os.rmdir(tmp)


if __name__ == '__main__':
    main(sys.argv[1])
