"""T-017 (AG-14) : génération locale, déterministe, des images de l'Alpha (icônes, UI, textures, concepts).

Aucun appel réseau, aucune API externe. Dessin vectoriel sur-échantillonné (x4) avec Pillow ;
la graine SEED fixe les éléments pseudo-aléatoires (étoiles, skyline, bruit).

Usage (depuis la racine du dépôt) :
    python tools/images/ub_images.py            # génère tout, écrit les aperçus et le JSON d'ajouts manifeste
    python tools/images/ub_images.py --check    # vérifie dimensions, transparence, blanc pur, marges

Sorties : assets/export/image/, assets/export/texture/, assets/source/concept/,
          assets/source/image/previews/, docs/03-Suivi/rapports/T-017-manifest-ajouts.json
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SEED = 1712
SS = 4
OUT_IMAGE = ROOT / "assets" / "export" / "image"
OUT_TEXTURE = ROOT / "assets" / "export" / "texture"
OUT_CONCEPT = ROOT / "assets" / "source" / "concept"
OUT_PREVIEW = ROOT / "assets" / "source" / "image" / "previews"
ADDS = ROOT / "docs" / "03-Suivi" / "rapports" / "T-017-manifest-ajouts.json"

WHITE = 255

# Palettes (docs/05-Design/fighters/*.md)
NAVY = (27, 42, 73, 255)
NAVY_D = (14, 24, 46, 255)
ORANGE = (242, 140, 40, 255)
ORANGE_L = (255, 190, 100, 255)
SKIN = (224, 172, 130, 255)
SKIN_D = (190, 140, 100, 255)
KHAKI = (160, 140, 90, 255)
KHAKI_D = (126, 108, 66, 255)
ANTH = (52, 56, 64, 255)
ANTH_D = (30, 33, 40, 255)
CYAN = (46, 230, 230, 255)
CYAN_D = (20, 140, 150, 255)
BLACK = (10, 10, 14, 255)
GOLD = (245, 200, 66, 255)
GOLD_D = (190, 140, 30, 255)
CREAM = (240, 232, 210, 255)
PW = (255, 255, 255, 255)


# --------------------------------------------------------------------------- canevas

class Cv:
    """Canevas vectoriel sur-échantillonné. Coordonnées en unités (100 = plus petit côté)."""

    def __init__(self, w, h, mode="L", bg=0, unit=None):
        self.w, self.h, self.mode = w, h, mode
        self.u = (unit if unit else min(w, h) / 100) * SS
        self.im = Image.new(mode, (w * SS, h * SS), bg)
        self.d = ImageDraw.Draw(self.im)

    def p(self, x, y):
        return (x * self.u, y * self.u)

    def poly(self, pts, f):
        self.d.polygon([self.p(*q) for q in pts], fill=f)

    def circle(self, c, r, f):
        x, y = c
        self.d.ellipse([(x - r) * self.u, (y - r) * self.u, (x + r) * self.u, (y + r) * self.u], fill=f)

    def ellipse(self, c, rx, ry, f):
        x, y = c
        self.d.ellipse([(x - rx) * self.u, (y - ry) * self.u, (x + rx) * self.u, (y + ry) * self.u], fill=f)

    def ring(self, c, r, w, f):
        x, y = c
        self.d.ellipse([(x - r) * self.u, (y - r) * self.u, (x + r) * self.u, (y + r) * self.u],
                       outline=f, width=max(1, int(w * self.u)))

    def arc(self, c, r, a0, a1, w, f):
        x, y = c
        self.d.arc([(x - r) * self.u, (y - r) * self.u, (x + r) * self.u, (y + r) * self.u],
                   a0, a1, fill=f, width=max(1, int(w * self.u)))

    def rrect(self, x0, y0, x1, y1, r, f):
        self.d.rounded_rectangle([x0 * self.u, y0 * self.u, x1 * self.u, y1 * self.u], r * self.u, fill=f)

    def line(self, a, b, w, f):
        self.d.line([self.p(*a), self.p(*b)], fill=f, width=max(1, int(w * self.u)))
        self.circle(a, w / 2, f)
        self.circle(b, w / 2, f)

    def lines(self, pts, w, f):
        for a, b in zip(pts, pts[1:]):
            self.line(a, b, w, f)

    def out(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def star_pts(c, R, r, n, rot=-90):
    pts = []
    for i in range(n * 2):
        ang = math.radians(rot + i * 180 / n)
        rad = R if i % 2 == 0 else r
        pts.append((c[0] + rad * math.cos(ang), c[1] + rad * math.sin(ang)))
    return pts


def heart_pts(cx, cy, s):
    pts = []
    for i in range(120):
        t = math.pi * 2 * i / 120
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * s, cy - y * s))
    return pts


def glyph_png(size, fn):
    """Glyphe blanc pur sur transparent : le masque L devient le canal alpha."""
    c = Cv(size[0], size[1], "L", 0)
    fn(c)
    mask = c.out()
    img = Image.new("RGBA", size, (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def fist(c, cx, cy, s, f, cut):
    c.rrect(cx - 22 * s, cy - 8 * s, cx + 22 * s, cy + 26 * s, 7 * s, f)
    for i in range(4):
        x = cx - 16.5 * s + i * 11 * s
        c.rrect(x - 5.5 * s, cy - 21 * s, x + 5.5 * s, cy - 2 * s, 5 * s, f)
    c.rrect(cx - 32 * s, cy + 0 * s, cx - 12 * s, cy + 14 * s, 6 * s, f)
    c.rrect(cx - 14 * s, cy + 22 * s, cx + 14 * s, cy + 40 * s, 4 * s, f)
    for i in range(3):
        x = cx - 11 * s + i * 11 * s
        c.line((x, cy - 10 * s), (x, cy - 2 * s), 1.6 * s, cut)
    c.line((cx - 20 * s, cy + 24 * s), (cx + 20 * s, cy + 24 * s), 1.8 * s, cut)


def person(c, x, y, s, f):
    c.circle((x, y), 8 * s, f)
    c.poly([(x - 14 * s, y + 40 * s), (x - 11 * s, y + 13 * s), (x + 11 * s, y + 13 * s), (x + 14 * s, y + 40 * s)], f)


# --------------------------------------------------------------------------- glyphes (blanc, masque L)

def g_fighters(c):
    person(c, 37, 28, 1.0, WHITE)
    c.ring((37, 28), 11.5, 3, 0)  # liseré de séparation
    person(c, 63, 34, 1.0, 0)
    person(c, 63, 34, 0.86, WHITE)
    person(c, 37, 28, 0.86, WHITE)
    c.rrect(14, 78, 86, 88, 4, WHITE)


def g_cosmetics(c):
    c.poly([(36, 14), (14, 28), (22, 44), (30, 40), (30, 86), (70, 86), (70, 40), (78, 44), (86, 28), (64, 14),
            (56, 22), (44, 22)], WHITE)
    c.poly(star_pts((50, 55), 14, 6, 5), 0)


def g_shop(c):
    c.arc((50, 38), 17, 180, 360, 8, WHITE)
    c.rrect(18, 36, 82, 88, 8, WHITE)
    c.circle((38, 50), 4.5, 0)
    c.circle((62, 50), 4.5, 0)


def g_profile(c):
    c.circle((50, 32), 17, WHITE)
    c.poly([(16, 88), (20, 64), (36, 52), (64, 52), (80, 64), (84, 88)], WHITE)


def g_settings(c):
    c.circle((50, 50), 27, WHITE)
    for i in range(8):
        a = math.radians(i * 45)
        ca, sa = math.cos(a), math.sin(a)
        pts = []
        for dx, dy in [(-7, 24), (7, 24), (6, 38), (-6, 38)]:
            pts.append((50 + dx * ca - dy * sa, 50 + dx * sa + dy * ca))
        c.poly(pts, WHITE)
    c.circle((50, 50), 12, 0)


def g_supporter(c):
    c.poly(heart_pts(50, 52, 2.35), WHITE)
    c.poly(star_pts((50, 48), 15, 6.5, 5), 0)


def g_training(c):
    c.rrect(46, 30, 54, 82, 3, WHITE)
    c.rrect(22, 40, 78, 50, 4, WHITE)
    c.circle((50, 22), 11, WHITE)
    c.rrect(30, 80, 70, 88, 3, WHITE)


def g_attack(c):
    fist(c, 50, 40, 1.12, WHITE, 0)


def g_heavy(c):
    c.poly(star_pts((50, 50), 41, 27, 10, -90), WHITE)
    c.circle((50, 50), 26, 0)
    fist(c, 51, 48, 0.62, WHITE, 0)


def g_guard(c):
    sh = [(50, 12), (82, 24), (80, 54), (66, 76), (50, 88), (34, 76), (20, 54), (18, 24)]
    c.poly(sh, WHITE)
    inner = [(50 + (x - 50) * 0.66, 50 + (y - 50) * 0.66) for x, y in sh]
    c.poly(inner, 0)
    inner2 = [(50 + (x - 50) * 0.36, 50 + (y - 50) * 0.36) for x, y in sh]
    c.poly(inner2, WHITE)


def g_dash(c):
    person(c, 66, 30, 0.95, WHITE)
    for y, x0 in ((38, 18), (54, 14), (70, 20)):
        c.line((x0, y), (x0 + 22, y), 8.5, WHITE)


def g_jump(c):
    c.poly([(50, 12), (82, 44), (62, 44), (62, 68), (38, 68), (38, 44), (18, 44)], WHITE)
    c.rrect(16, 78, 84, 88, 4, WHITE)


def g_run(c):
    c.circle((60, 20), 9, WHITE)
    c.lines([(58, 32), (48, 56)], 11, WHITE)
    c.lines([(56, 38), (72, 46), (80, 38)], 8.5, WHITE)
    c.lines([(54, 40), (38, 44), (30, 56)], 8.5, WHITE)
    c.lines([(48, 56), (64, 66), (62, 84)], 9, WHITE)
    c.lines([(48, 56), (34, 70), (18, 72)], 9, WHITE)


def g_target(c):
    c.poly([(50, 12), (88, 50), (50, 88), (12, 50)], WHITE)
    c.poly([(50, 28), (72, 50), (50, 72), (28, 50)], 0)
    c.poly([(50, 40), (60, 50), (50, 60), (40, 50)], WHITE)


def g_ultimate(c):
    c.poly(star_pts((50, 50), 40, 18, 8, -90), WHITE)
    c.circle((50, 50), 9, 0)


def g_close(c):
    c.line((22, 22), (78, 78), 13, WHITE)
    c.line((78, 22), (22, 78), 13, WHITE)


def g_dash_off(c):
    c.lines([(22, 18), (50, 50), (22, 82)], 14, WHITE)
    c.lines([(50, 18), (78, 50), (50, 82)], 14, WHITE)


def g_dash_def(c):
    c.lines([(78, 18), (50, 50), (78, 82)], 14, WHITE)
    c.lines([(50, 18), (22, 50), (50, 82)], 14, WHITE)


def g_dash_lat(c):
    c.line((16, 50), (84, 50), 12, WHITE)
    c.poly([(10, 50), (34, 28), (34, 72)], WHITE)
    c.poly([(90, 50), (66, 28), (66, 72)], WHITE)


def g_warning(c):
    c.poly([(50, 12), (90, 82), (10, 82)], WHITE)
    c.line((50, 36), (50, 58), 9, 0)
    c.circle((50, 70), 5.5, 0)


def g_info(c):
    c.circle((50, 50), 40, WHITE)
    c.circle((50, 29), 6, 0)
    c.line((50, 44), (50, 72), 10, 0)


def g_check(c):
    c.lines([(18, 54), (40, 76), (84, 26)], 15, WHITE)


def g_lock(c):
    c.arc((50, 36), 20, 180, 360, 10, WHITE)
    c.line((30, 36), (30, 50), 10, WHITE)
    c.line((70, 36), (70, 50), 10, WHITE)
    c.rrect(18, 46, 82, 88, 8, WHITE)
    c.circle((50, 62), 7, 0)
    c.rrect(46, 62, 54, 78, 2, 0)


def g_star(c):
    c.poly(star_pts((50, 53), 42, 18, 5), WHITE)


def g_crown(c):
    c.poly([(12, 76), (8, 28), (30, 52), (50, 18), (70, 52), (92, 28), (88, 76)], WHITE)
    c.rrect(12, 78, 88, 90, 3, WHITE)
    c.circle((50, 62), 5, 0)


def g_ko(c):
    c.line((22, 78), (74, 26), 11, WHITE)
    c.poly([(74, 26), (86, 14), (88, 12), (86, 30)], WHITE)
    c.line((78, 78), (26, 26), 11, WHITE)
    c.poly([(26, 26), (14, 14), (12, 12), (14, 30)], WHITE)
    c.rrect(14, 66, 38, 74, 3, WHITE) if False else None


def g_shards(c):
    c.poly([(50, 8), (78, 34), (66, 90), (34, 90), (22, 34)], WHITE)
    c.line((22, 34), (78, 34), 3.5, 0)
    c.line((50, 34), (34, 90), 3.5, 0)
    c.line((50, 34), (66, 90), 3.5, 0)


def g_disc_free(c):
    c.ring((50, 50), 41, 9, WHITE)
    c.poly([(50, 72), (30, 46), (42, 46), (42, 28), (58, 28), (58, 46), (70, 46)], WHITE)


def g_disc_wait(c):
    c.rrect(22, 10, 78, 20, 3, WHITE)
    c.rrect(22, 80, 78, 90, 3, WHITE)
    c.poly([(28, 20), (72, 20), (54, 50), (72, 80), (28, 80), (46, 50)], WHITE)
    c.poly([(40, 26), (60, 26), (50, 44)], 0)
    c.poly([(36, 76), (64, 76), (50, 58)], 0)


def g_disc_count(c):
    c.ring((50, 56), 32, 9, WHITE)
    c.rrect(42, 10, 58, 20, 3, WHITE)
    c.rrect(46, 18, 54, 26, 2, WHITE)
    c.line((50, 56), (50, 38), 8, WHITE)
    c.line((50, 56), (64, 62), 8, WHITE)


def g_disc_arena(c):
    for x in (20, 50, 80):
        c.circle((x, 50), 11, WHITE)


def g_launch(c):
    c.poly([(58, 8), (22, 54), (46, 54), (38, 92), (78, 40), (54, 40)], WHITE)


def g_placeholder_q(c):
    c.arc((50, 38), 18, 160, 400, 11, WHITE)
    c.line((62, 50), (50, 62), 11, WHITE)
    c.line((50, 62), (50, 70), 11, WHITE)
    c.circle((50, 85), 6.5, WHITE)


def g_diamond(c):
    c.poly([(50, 4), (96, 50), (50, 96), (4, 50)], WHITE)
    c.poly([(50, 18), (82, 50), (50, 82), (18, 50)], 0)


# Spécification des glyphes : id -> (taille, fonction)
GLYPHS = {
    "UB_Icon_Menu_Fighters": (256, g_fighters), "UB_Icon_Menu_Cosmetics": (256, g_cosmetics),
    "UB_Icon_Menu_Shop": (256, g_shop), "UB_Icon_Menu_Profile": (256, g_profile),
    "UB_Icon_Menu_Settings": (256, g_settings), "UB_Icon_Menu_Supporter": (256, g_supporter),
    "UB_Icon_Menu_Training": (256, g_training),
    "UB_Icon_Action_Attack": (256, g_attack), "UB_Icon_Action_Heavy": (256, g_heavy),
    "UB_Icon_Action_Guard": (256, g_guard), "UB_Icon_Action_Dash": (256, g_dash),
    "UB_Icon_Action_Jump": (256, g_jump), "UB_Icon_Action_Run": (256, g_run),
    "UB_Icon_Action_Target": (256, g_target), "UB_Icon_Action_Ultimate": (256, g_ultimate),
    "UB_Icon_Action_Close": (256, g_close),
    "UB_Icon_Dash_Offensive": (64, g_dash_off), "UB_Icon_Dash_Defensive": (64, g_dash_def),
    "UB_Icon_Dash_Lateral": (64, g_dash_lat),
    "UB_Icon_Status_Warning": (128, g_warning), "UB_Icon_Status_Info": (128, g_info),
    "UB_Icon_Status_Check": (128, g_check), "UB_Icon_Status_Lock": (128, g_lock),
    "UB_Icon_Status_Star": (64, g_star), "UB_Icon_Status_Crown": (128, g_crown),
    "UB_Icon_Feed_KO": (64, g_ko), "UB_Icon_Currency_Shards": (64, g_shards),
    "UB_Icon_Disc_Free": (128, g_disc_free), "UB_Icon_Disc_Waiting": (128, g_disc_wait),
    "UB_Icon_Disc_Countdown": (128, g_disc_count), "UB_Icon_Disc_ArenaWait": (128, g_disc_arena),
    "UB_Icon_Disc_Launch": (128, g_launch),
    "UB_UI_LockOn_Diamond": (128, g_diamond),
}

# Glyphes sans contrainte de marge de 10 % (cercles pleins ou éléments pleine taille)
MARGIN_EXEMPT = {"UB_UI_LockOn_Diamond"}

# --------------------------------------------------------------------------- éléments techniques


def t_placeholder():
    c = Cv(256, 256, "L", 0)
    g_placeholder_q(c)
    mask = c.out()
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    bg = Cv(256, 256, "RGBA", (0, 0, 0, 0))
    bg.rrect(4, 4, 96, 96, 8, (128, 128, 128, 255))
    img = bg.out()
    white = Image.new("RGBA", (256, 256), (255, 255, 255, 255))
    qm = Image.new("L", (256, 256), 0)
    qm.paste(mask.resize((int(256 * 0.7), int(256 * 0.7)), Image.LANCZOS), (int(256 * 0.15), int(256 * 0.15)))
    img.paste(white, (0, 0), qm)
    return img


def t_spinner():
    c = Cv(128, 128, "L", 0)
    c.arc((50, 50), 38, 0, 270, 11, WHITE)
    for a in (0, 270):
        x, y = 50 + 38 * math.cos(math.radians(a)), 50 + 38 * math.sin(math.radians(a))
        c.circle((x, y), 5.5, WHITE)
    mask = c.out()
    img = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def t_halfmask():
    c = Cv(256, 256, "L", 0)
    c.d.pieslice([0, 0, 256 * SS - 1, 256 * SS - 1], 90, 270, fill=WHITE)
    mask = c.out()
    img = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def t_touchbase():
    c = Cv(256, 256, "L", 0)
    c.circle((50, 50), 48, WHITE)
    outer = c.out()
    inner = Cv(256, 256, "L", 0)
    inner.circle((50, 50), 48 - 2.4, WHITE)
    in_mask = inner.out()
    rad = Image.radial_gradient("L").resize((256, 256), Image.LANCZOS)  # 0 au centre, 255 au bord
    # intérieur : blanc dégradé (255 au centre, 215 au bord) ; contour : blanc plein
    shade = rad.point(lambda v: 255 - int(v * 40 / 255))
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    ring = Image.new("RGBA", (256, 256), (255, 255, 255, 255))
    img.paste(ring, (0, 0), outer)
    gray = Image.merge("RGBA", (shade, shade, shade, Image.new("L", (256, 256), 255)))
    img.paste(gray, (0, 0), in_mask)
    img.putalpha(outer)
    return img


def t_glow():
    rad = Image.radial_gradient("L").resize((256, 256), Image.LANCZOS)
    alpha = rad.point(lambda v: int(255 * max(0.0, 1 - v / 255) ** 2.2) if v < 250 else 0)
    img = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
    img.putalpha(alpha)
    return img


def t_focus():
    c = Cv(128, 128, "L", 0)
    c.d.rounded_rectangle([1.5 * SS, 1.5 * SS, 126.5 * SS, 126.5 * SS], 28 * SS, outline=WHITE, width=6 * SS)
    mask = c.out()
    img = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def t_panel():
    c = Cv(128, 128, "L", 0)
    c.d.rounded_rectangle([0, 0, 128 * SS - 1, 128 * SS - 1], 24 * SS, fill=WHITE)
    mask = c.out()
    img = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
    img.putalpha(mask)
    return img


def t_pip():
    c = Cv(64, 64, "L", 0)
    c.rrect(4, 18, 96, 82, 32, WHITE)
    mask = c.out()
    img = Image.new("RGBA", (64, 64), (255, 255, 255, 0))
    img.putalpha(mask)
    return img


TECH = {
    "UB_Icon_Placeholder_Default": t_placeholder,
    "UB_UI_Spinner_Default": t_spinner,
    "UB_UI_Cooldown_HalfMask": t_halfmask,
    "UB_UI_TouchButton_Base": t_touchbase,
    "UB_UI_Glow_Ultimate": t_glow,
    "UB_UI_Focus_Ring": t_focus,
    "UB_UI_Panel_Base": t_panel,
    "UB_UI_RoundBar_Pip": t_pip,
}

# --------------------------------------------------------------------------- icônes de capacités (couleur)


def ability_base(c0, c1):
    rad = Image.radial_gradient("L").resize((256, 256), Image.LANCZOS)
    base = Image.composite(Image.new("RGBA", (256, 256), c1), Image.new("RGBA", (256, 256), c0), rad)
    return base


def ab_canvas():
    return Cv(256, 256, "RGBA", (0, 0, 0, 0))


def finish(base, cv):
    base = base.copy()
    base.alpha_composite(cv.out())
    return base


def rb_theme():
    return ability_base((52, 78, 128, 255), NAVY_D)


def vs_theme():
    return ability_base((50, 56, 70, 255), BLACK)


def a_rb1():
    c = ab_canvas()
    for i, y in enumerate((38, 50, 62)):
        c.line((14 + i * 4, y), (40 + i * 2, y), 3.5, ORANGE_L)
    c.line((30, 50), (60, 50), 9, SKIN)  # bras étiré
    c.line((30, 50), (60, 50), 3.5, CREAM)
    fist(c, 70, 46, 0.55, ORANGE, NAVY_D)
    return finish(rb_theme(), c)


def a_rb2():
    c = ab_canvas()
    for i, (x, y, s) in enumerate(((30, 30, 0.34), (50, 38, 0.38), (70, 46, 0.42), (40, 58, 0.3), (60, 66, 0.34))):
        fist(c, x, y, s, ORANGE if i % 2 == 0 else ORANGE_L, NAVY_D)
    c.arc((50, 50), 38, 200, 340, 3.5, ORANGE_L)
    return finish(rb_theme(), c)


def a_rb3():
    c = ab_canvas()
    c.ring((74, 50), 11, 4, ORANGE_L)
    c.circle((74, 50), 4, ORANGE_L)
    c.lines([(24, 62), (38, 40), (56, 56), (66, 50)], 4, SKIN)
    c.circle((24, 64), 9, SKIN)
    c.poly([(66, 42), (82, 50), (66, 58)], ORANGE)
    return finish(rb_theme(), c)


def a_rb4():
    c = ab_canvas()
    zig = [(50, 30), (36, 38), (64, 46), (36, 54), (64, 62), (50, 68)]
    c.lines(zig, 5.5, ORANGE)
    c.poly([(50, 82), (34, 66), (66, 66)], ORANGE_L)
    c.ellipse((50, 82), 30, 5, (0, 0, 0, 0)) if False else None
    c.arc((50, 82), 30, 180, 360, 3, ORANGE_L)
    c.circle((50, 22), 7, SKIN)
    return finish(rb_theme(), c)


def a_rb_ult():
    c = ab_canvas()
    c.poly(star_pts((50, 50), 40, 24, 12, -90), ORANGE_L)
    c.circle((50, 50), 27, NAVY_D)
    fist(c, 51, 49, 0.72, ORANGE, NAVY_D)
    return finish(rb_theme(), c)


def a_vs1():
    c = ab_canvas()
    c.circle((50, 50), 13, CYAN)
    c.ring((50, 50), 13, 2, (255, 255, 255, 255))
    for ang in (0, 90, 180, 270):
        a = math.radians(ang + 45)
        x, y = 50 + 36 * math.cos(a), 50 + 36 * math.sin(a)
        x2, y2 = 50 + 20 * math.cos(a), 50 + 20 * math.sin(a)
        c.line((x, y), (x2, y2), 4, CYAN_D)
        c.poly([(x2, y2), (x2 + 8 * math.cos(a + 2.5), y2 + 8 * math.sin(a + 2.5)),
                (x2 + 8 * math.cos(a - 2.5), y2 + 8 * math.sin(a - 2.5))], CYAN)
    c.arc((50, 50), 26, 20, 300, 2.5, PW)
    return finish(vs_theme(), c)


def a_vs2():
    c = ab_canvas()
    c.circle((32, 50), 9, CYAN)
    for r, w in ((16, 5), (26, 4.5), (36, 4)):
        c.arc((32, 50), r, -55, 55, w, CYAN if r < 30 else CYAN_D)
    return finish(vs_theme(), c)


def a_vs3():
    c = ab_canvas()
    c.ring((26, 50), 14, 5, CYAN)
    c.ring((74, 50), 14, 5, CYAN)
    c.circle((74, 50), 5, PW)
    for x in (42, 50, 58):
        c.circle((x, 50), 2.6, CYAN_D)
    c.circle((26, 50), 5, CYAN_D)
    return finish(vs_theme(), c)


def a_vs4():
    c = ab_canvas()
    c.ring((50, 50), 34, 3.5, CYAN_D)
    c.lines([(50, 20), (42, 38), (56, 46), (44, 62), (50, 80)], 5, CYAN)
    c.lines([(30, 48), (42, 50), (36, 60)], 3.5, PW)
    c.lines([(70, 44), (58, 52), (66, 62)], 3.5, PW)
    return finish(vs_theme(), c)


def a_vs_ult():
    c = ab_canvas()
    for r, col in ((38, CYAN_D), (28, CYAN)):
        c.ring((50, 50), r, 3.5, col)
    c.circle((50, 50), 12, BLACK)
    c.ring((50, 50), 12, 2.5, PW)
    for ang in range(0, 360, 45):
        a = math.radians(ang)
        x, y = 50 + 44 * math.cos(a), 50 + 44 * math.sin(a)
        c.poly([(x, y), (50 + 31 * math.cos(a + 0.12), 50 + 31 * math.sin(a + 0.12)),
                (50 + 31 * math.cos(a - 0.12), 50 + 31 * math.sin(a - 0.12))], CYAN)
    return finish(vs_theme(), c)


ABILITIES = {
    "UB_Icon_RubberBrawler_Ability1": a_rb1, "UB_Icon_RubberBrawler_Ability2": a_rb2,
    "UB_Icon_RubberBrawler_Ability3": a_rb3, "UB_Icon_RubberBrawler_Ability4": a_rb4,
    "UB_Icon_RubberBrawler_Ultimate": a_rb_ult,
    "UB_Icon_VoidSorcerer_Ability1": a_vs1, "UB_Icon_VoidSorcerer_Ability2": a_vs2,
    "UB_Icon_VoidSorcerer_Ability3": a_vs3, "UB_Icon_VoidSorcerer_Ability4": a_vs4,
    "UB_Icon_VoidSorcerer_Ultimate": a_vs_ult,
}

# --------------------------------------------------------------------------- utilitaires couleur


def vgrad(w, h, top, bottom):
    m = Image.linear_gradient("L").resize((w, h), Image.BILINEAR)
    return Image.composite(Image.new("RGBA", (w, h), bottom), Image.new("RGBA", (w, h), top), m)


def hgrad(w, h, left, right):
    m = Image.linear_gradient("L").rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT).resize((w, h), Image.BILINEAR)
    return Image.composite(Image.new("RGBA", (w, h), right), Image.new("RGBA", (w, h), left), m)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def glow_layer(w, h, center, radius, color, strength=1.0):
    g = Image.radial_gradient("L").resize((int(radius * 2), int(radius * 2)), Image.LANCZOS)
    alpha = g.point(lambda v: int(255 * strength * max(0.0, 1 - v / 255) ** 1.8) if v < 250 else 0)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tile = Image.new("RGBA", g.size, color[:3] + (255,))
    tile.putalpha(alpha)
    layer.alpha_composite(tile, (int(center[0] - radius), int(center[1] - radius))) if (
        0 <= center[0] - radius and 0 <= center[1] - radius and center[0] + radius <= w and center[1] + radius <= h
    ) else layer.paste(tile, (int(center[0] - radius), int(center[1] - radius)), tile)
    return layer


# --------------------------------------------------------------------------- bustes et personnages


def bust(kind, size=512):
    """Buste stylisé, regard vers la droite, fond uni sombre dégradé (portraits)."""
    if kind == "rb":
        bg = vgrad(size, size, (44, 64, 104, 255), (14, 20, 36, 255))
    elif kind == "vs":
        bg = vgrad(size, size, (34, 44, 58, 255), (8, 10, 16, 255))
    else:
        bg = vgrad(size, size, (30, 28, 40, 255), (6, 6, 10, 255))
    c = Cv(size, size, "RGBA", (0, 0, 0, 0))
    if kind == "rb":
        c.poly([(8, 100), (12, 78), (30, 66), (70, 66), (88, 78), (92, 100)], NAVY)
        c.poly([(30, 66), (40, 66), (38, 100), (26, 100)], NAVY_D)
        c.rrect(42, 58, 62, 74, 4, SKIN_D)
        c.line((10, 90), (26, 74), 3.2, CREAM)
        c.line((90, 90), (74, 74), 3.2, CREAM)
        c.rrect(34, 20, 68, 62, 12, SKIN)
        c.poly([(62, 36), (70, 44), (62, 46)], SKIN_D)  # nez, profil droit
        c.rrect(30, 12, 70, 34, 10, ORANGE)  # bonnet
        c.rrect(30, 28, 70, 34, 3, ORANGE_L)
        c.circle((60, 42), 2.2, NAVY_D)
        c.line((54, 38), (64, 36.5), 1.8, NAVY_D)
        c.line((54, 54), (62, 54), 1.6, SKIN_D)
        accent = ORANGE
    elif kind == "vs":
        c.poly([(4, 100), (10, 74), (30, 62), (70, 62), (90, 74), (96, 100)], ANTH)
        c.poly([(46, 62), (54, 62), (58, 100), (42, 100)], ANTH_D)
        rnd = random.Random(f"{SEED}-vs-bust")
        for _ in range(26):
            x, y = rnd.uniform(10, 90), rnd.uniform(70, 99)
            c.poly(star_pts((x, y), 1.8, 0.7, 4), CYAN)
        c.rrect(42, 54, 62, 70, 4, SKIN_D)
        c.rrect(34, 20, 68, 60, 12, (212, 190, 170, 255))
        c.poly([(62, 36), (70, 44), (62, 46)], (186, 160, 140, 255))
        c.poly([(30, 30), (34, 8), (60, 6), (72, 18), (68, 30), (52, 20), (40, 26), (38, 40), (32, 44)], BLACK)
        c.rrect(56, 37, 66, 41, 2, CYAN)
        c.line((54, 52), (62, 52), 1.5, (150, 120, 100, 255))
        accent = CYAN
    else:
        sil = (6, 6, 9, 255)
        c.poly([(2, 100), (8, 74), (28, 58), (72, 58), (92, 74), (98, 100)], sil)
        c.poly([(28, 58), (24, 32), (36, 12), (56, 8), (72, 20), (74, 42), (68, 58)], sil)
        accent = (150, 120, 220, 255)
    im = bg.copy()
    # lueur d'accent derrière le buste (sauf silhouette, plus discrète)
    im.alpha_composite(glow_layer(size, size, (size * 0.5, size * 0.4), size * 0.5, accent, 0.28 if kind != "sl" else 0.12))
    layer = c.out()
    im.alpha_composite(layer)
    if kind == "sl":
        rim = Cv(size, size, "RGBA", (0, 0, 0, 0))
        rim.arc((50, 38), 31, 250, 20, 1.2, (150, 120, 220, 200))
        im.alpha_composite(rim.out())
    return im


def r6_figure(c, ox, oy, s, head, torso, arms, legs, hands=None, trim=None):
    """Personnage R6 de face (blocs). ox, oy = centre haut de la tête."""
    c.rrect(ox - 10 * s, oy, ox + 10 * s, oy + 20 * s, 3 * s, head)
    c.rrect(ox - 20 * s, oy + 22 * s, ox + 20 * s, oy + 62 * s, 2 * s, torso)
    c.rrect(ox - 34 * s, oy + 22 * s, ox - 22 * s, oy + 62 * s, 2 * s, arms)
    c.rrect(ox + 22 * s, oy + 22 * s, ox + 34 * s, oy + 62 * s, 2 * s, arms)
    c.rrect(ox - 20 * s, oy + 64 * s, ox - 1 * s, oy + 104 * s, 2 * s, legs)
    c.rrect(ox + 1 * s, oy + 64 * s, ox + 20 * s, oy + 104 * s, 2 * s, legs)
    if hands:
        c.rrect(ox - 34 * s, oy + 54 * s, ox - 22 * s, oy + 62 * s, 2 * s, hands)
        c.rrect(ox + 22 * s, oy + 54 * s, ox + 34 * s, oy + 62 * s, 2 * s, hands)
    if trim:
        c.rrect(ox - 20 * s, oy + 22 * s, ox + 20 * s, oy + 26 * s, 1 * s, trim)


# --------------------------------------------------------------------------- illustrations


def ui_portrait_rb():
    return bust("rb")


def ui_portrait_vs():
    return bust("vs")


def ui_portrait_sl():
    return bust("sl")


def ui_supporter():
    w, h = 1024, 512
    im = vgrad(w, h, (36, 28, 52, 255), (12, 10, 20, 255))
    im.alpha_composite(glow_layer(w, h, (w * 0.5, h * 0.58), 330, GOLD, 0.55))
    c = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    # titre vierge : bandeau doré sans texte
    cx = w / h * 50
    c.rrect(cx - 36, 4, cx + 36, 15, 5, GOLD_D)
    c.rrect(cx - 34, 6, cx + 34, 13, 4, (255, 226, 130, 255))
    r6_figure(c, cx, 22, 0.74, SKIN, (200, 200, 210, 255), SKIN, (90, 96, 110, 255), trim=GOLD)
    c.ring((cx, 60), 44, 1.4, (255, 226, 130, 180))
    im.alpha_composite(c.out())
    return im


def ui_banner_mvp():
    w, h = 1024, 256
    c = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    k = w / h * 100
    body = [(0, 0), (k, 0), (k - 10, 50), (k, 100), (0, 100), (10, 50)]
    c.poly(body, GOLD_D)
    inset = [(3, 6), (k - 3, 6), (k - 12, 50), (k - 3, 94), (3, 94), (12, 50)]
    c.poly(inset, GOLD)
    c.poly([(16, 22), (k - 16, 22), (k - 22, 50), (k - 16, 78), (16, 78), (22, 50)], (84, 60, 14, 255))
    c.poly([(18, 26), (k - 18, 26), (k - 24, 50), (k - 18, 74), (18, 74), (24, 50)], (60, 44, 12, 255))
    return c.out()


def ui_logo():
    w, h = 1024, 512
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    em = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    k = w / h * 100
    cx = k / 2
    # emblème : bouclier-étoile
    em.poly(star_pts((cx, 24), 21, 9, 8, -90), GOLD_D)
    em.poly(star_pts((cx, 24), 17, 7, 8, -90), ORANGE)
    em.poly(star_pts((cx, 24), 8, 3, 8, -90), CREAM)
    im.alpha_composite(em.out())
    d = ImageDraw.Draw(im)
    f1 = ImageFont.load_default(150)
    f2 = ImageFont.load_default(92)
    for text, font, y, col, outl in (("UNIVERSAL", f1, 112, CREAM, NAVY_D), ("BATTLEGROUNDS", f2, 292, ORANGE, NAVY_D)):
        # ombre portée puis texte
        bb = d.textbbox((0, 0), text, font=font, stroke_width=6)
        x = (w - (bb[2] - bb[0])) // 2 - bb[0]
        d.text((x + 6, y + 8), text, font=font, fill=(0, 0, 0, 160), stroke_width=6, stroke_fill=(0, 0, 0, 160))
        d.text((x, y), text, font=font, fill=col, stroke_width=6, stroke_fill=outl)
    d.rounded_rectangle([212, 430, 812, 442], 6, fill=ORANGE)
    d.rounded_rectangle([212, 430, 812, 435], 3, fill=ORANGE_L)
    return im


def ui_loading_bg():
    w, h = 1024, 576
    rnd = random.Random(f"{SEED}-loading")
    im = vgrad(w, h, (38, 28, 74, 255), (240, 130, 70, 255))
    mid = vgrad(w, h, (0, 0, 0, 0), (255, 190, 110, 255))
    im.alpha_composite(Image.composite(mid, Image.new("RGBA", (w, h), (0, 0, 0, 0)),
                                       Image.linear_gradient("L").resize((w, h)).point(lambda v: max(0, v - 90))))
    im.alpha_composite(glow_layer(w, h, (w * 0.5, h * 0.62), 320, (255, 214, 140, 255), 0.8))
    c = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    k = w / h * 100
    c.circle((k / 2, 60), 11, (255, 236, 190, 255))
    # skyline low-poly en trois plans, zone centrale basse et calme
    layers = [((70, 52, 110, 255), 58, 18), ((48, 38, 86, 255), 66, 22), ((28, 22, 56, 255), 76, 26)]
    for col, base, maxh in layers:
        x = -4.0
        while x < k + 4:
            bw = rnd.uniform(4, 9)
            central = abs(x + bw / 2 - k / 2) < 24
            bh = rnd.uniform(2, maxh * (0.22 if central else 1.0))
            c.poly([(x, 100), (x, base - bh), (x + bw * 0.5, base - bh - rnd.uniform(0, 3)), (x + bw, base - bh), (x + bw, 100)], col)
            x += bw
    # arène (ellipse basse) au centre
    c.ellipse((k / 2, 82), 30, 5, (20, 14, 36, 255))
    c.rrect(k / 2 - 30, 80, k / 2 + 30, 100, 0, (20, 14, 36, 255))
    c.ellipse((k / 2, 80), 30, 5, (70, 52, 110, 255))
    for _ in range(60):
        c.circle((rnd.uniform(0, k), rnd.uniform(0, 26)), rnd.uniform(0.15, 0.4), (255, 240, 220, 200))
    im.alpha_composite(c.out())
    im = im.convert("RGBA")
    return im


ILLUSTRATIONS = {
    "UB_UI_Portrait_RubberBrawler": (512, 512, ui_portrait_rb),
    "UB_UI_Portrait_VoidSorcerer": (512, 512, ui_portrait_vs),
    "UB_UI_Portrait_ShadeLord": (512, 512, ui_portrait_sl),
    "UB_UI_Supporter_Preview": (1024, 512, ui_supporter),
    "UB_UI_Banner_Mvp": (1024, 256, ui_banner_mvp),
    "UB_UI_Logo_Main": (1024, 512, ui_logo),
    "UB_UI_Loading_Background": (1024, 576, ui_loading_bg),
}

# --------------------------------------------------------------------------- textures de vêtements R6 (585 x 559)

TW, TH = 585, 559
# Gabarit Roblox classique (positions des faces, px) ; torse et membres vérifiés sur le gabarit officiel (voir ci-dessous).
TORSO = {"front": (231, 74, 128, 128), "back": (427, 74, 128, 128), "right": (165, 74, 64, 128),
         "left": (361, 74, 64, 128), "top": (231, 8, 128, 64), "bottom": (231, 204, 128, 64)}
# Source des positions : gabarit officiel « Classic-Clothing-Templates.zip » (Template-Shirts-R15.png et
# Template-Pants-R15.png, 585 x 559), page https://create.roblox.com/docs/art/classic-clothing (relevé le 22/12/2026).
# La page donne les tailles (128x128 avant/arrière, 64x128 côtés, 128x64 haut/bas du torse, 64x64 dessus/dessous
# des membres) ; les positions viennent de l'image du gabarit. Le même gabarit sert aux bras et aux jambes.
# Membre droit : ligne y = 355, faces côte à côte L, B, R, F ; dessus (U) et dessous (D) à la verticale de F.
LIMB_RIGHT_FACES = {"L": (19, 355, 64, 128), "B": (85, 355, 64, 128), "R": (151, 355, 64, 128),
                    "F": (217, 355, 64, 128)}
LIMB_RIGHT_CAPS = {"U": (217, 289, 64, 64), "D": (217, 485, 64, 64)}
# Membre gauche : ligne y = 355, faces F, L, B, R ; dessus et dessous à la verticale de F.
LIMB_LEFT_FACES = {"F": (308, 355, 64, 128), "L": (374, 355, 64, 128), "B": (440, 355, 64, 128),
                   "R": (506, 355, 64, 128)}
LIMB_LEFT_CAPS = {"U": (308, 289, 64, 64), "D": (308, 485, 64, 64)}
LIMB_FRONT_R = LIMB_RIGHT_FACES["F"]  # bras droit / jambe droite (face avant)
LIMB_FRONT_L = LIMB_LEFT_FACES["F"]  # bras gauche / jambe gauche (face avant)
LIMB_SIDES = list(LIMB_RIGHT_FACES.values()) + list(LIMB_LEFT_FACES.values())  # 8 faces latérales
LIMB_CAPS = list(LIMB_RIGHT_CAPS.values()) + list(LIMB_LEFT_CAPS.values())  # 4 dessus / dessous
# Zones à contourner dans la planche d'aperçu : torse puis membres.
ZONES_GABARIT = list(TORSO.values()) + LIMB_SIDES + LIMB_CAPS


def tex_canvas():
    return Image.new("RGBA", (TW, TH), (0, 0, 0, 0))


def fill_rect(im, rect, col):
    d = ImageDraw.Draw(im)
    x, y, w, h = rect
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=col)


def add_noise(im, rnd, amount=6):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                n = rnd.randint(-amount, amount)
                px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)


def tex_rb_shirt():
    rnd = random.Random(f"{SEED}-rb-shirt")
    im = tex_canvas()
    for key in ("front", "back", "right", "left", "top", "bottom"):
        fill_rect(im, TORSO[key], NAVY)
    d = ImageDraw.Draw(im)
    # débardeur : décolleté de peau, liseré orange, bandes
    for key in ("front", "back"):
        x, y, w, h = TORSO[key]
        d.polygon([(x + 28, y), (x + w - 28, y), (x + w - 40, y + 30), (x + 40, y + 30)], fill=SKIN)
        d.line([(x + 28, y), (x + 40, y + 30), (x + w - 40, y + 30), (x + w - 28, y)], fill=ORANGE, width=4)
        d.rectangle([x, y + h - 14, x + w - 1, y + h - 8], fill=ORANGE)
        d.rectangle([x + 20, y + 52, x + w - 21, y + 56], fill=NAVY_D)
    for rect in (TORSO["right"], TORSO["left"]):
        x, y, w, h = rect
        d.rectangle([x, y, x + w - 1, y + 20], fill=SKIN)
        d.rectangle([x, y + h - 14, x + w - 1, y + h - 8], fill=ORANGE)
    # bras nus avec bandages aux poings (bas de bras), 8 faces latérales identiques : bras gauche = bras droit
    for x, y, w, h in LIMB_SIDES:
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=SKIN)
        for k in range(5):
            yy = y + h - 44 + k * 9
            d.rectangle([x, yy, x + w - 1, yy + 6], fill=CREAM)
    for rect in LIMB_CAPS:  # dessus (épaule) et dessous (poing) : peau
        fill_rect(im, rect, SKIN)
    add_noise(im, rnd, 4)
    return im


def tex_rb_pants():
    rnd = random.Random(f"{SEED}-rb-pants")
    im = tex_canvas()
    d = ImageDraw.Draw(im)
    for key in ("front", "back", "right", "left", "top", "bottom"):
        fill_rect(im, TORSO[key], KHAKI)
    x, y, w, h = TORSO["front"]
    d.rectangle([x, y, x + w - 1, y + 10], fill=NAVY_D)  # ceinture
    d.rectangle([x + w // 2 - 6, y, x + w // 2 + 5, y + 10], fill=ORANGE)
    for rect in LIMB_CAPS:
        fill_rect(im, rect, KHAKI)
    for rect in LIMB_SIDES:
        fx, fy, fw, fh = rect
        d.rectangle([fx, fy, fx + fw - 1, fy + fh - 1], fill=KHAKI)
        # poche cargo
        d.rectangle([fx + 10, fy + 44, fx + fw - 11, fy + 78], fill=KHAKI_D)
        d.rectangle([fx + 10, fy + 44, fx + fw - 11, fy + 50], fill=mix(KHAKI_D, (0, 0, 0, 255), 0.25))
        d.rectangle([fx, fy + fh - 12, fx + fw - 1, fy + fh - 1], fill=NAVY_D)  # bas
    add_noise(im, rnd, 4)
    return im


def tex_vs_shirt():
    rnd = random.Random(f"{SEED}-vs-shirt")
    im = tex_canvas()
    d = ImageDraw.Draw(im)
    for key in ("front", "back", "right", "left", "top", "bottom"):
        fill_rect(im, TORSO[key], ANTH)
    for rect in LIMB_CAPS:
        fill_rect(im, rect, ANTH)
    for rect in LIMB_SIDES:
        fx, fy, fw, fh = rect
        d.rectangle([fx, fy, fx + fw - 1, fy + fh - 1], fill=ANTH)
        d.rectangle([fx, fy + fh - 28, fx + fw - 1, fy + fh - 1], fill=(240, 240, 245, 255))  # gants blancs
        d.rectangle([fx, fy + fh - 31, fx + fw - 1, fy + fh - 28], fill=CYAN_D)
    x, y, w, h = TORSO["front"]
    d.rectangle([x + w // 2 - 2, y, x + w // 2 + 1, y + h - 1], fill=ANTH_D)  # fermeture
    d.rectangle([x, y + h - 8, x + w - 1, y + h - 5], fill=CYAN_D)
    for key in ("front", "back", "right", "left"):
        x, y, w, h = TORSO[key]
        for _ in range(9 if key in ("front", "back") else 4):
            sx, sy = rnd.randint(x + 6, x + w - 7), rnd.randint(y + 6, y + h - 14)
            sp = star_pts((sx, sy), rnd.choice((3, 4, 5)), 1.4, 4)
            d.polygon(sp, fill=CYAN)
    for rect in LIMB_SIDES:
        fx, fy, fw, fh = rect
        for _ in range(4):
            sx, sy = rnd.randint(fx + 6, fx + fw - 7), rnd.randint(fy + 6, fy + fh - 40)
            d.polygon(star_pts((sx, sy), 3, 1.2, 4), fill=CYAN)
    add_noise(im, rnd, 3)
    return im


def tex_vs_pants():
    rnd = random.Random(f"{SEED}-vs-pants")
    im = tex_canvas()
    d = ImageDraw.Draw(im)
    for key in ("front", "back", "right", "left", "top", "bottom"):
        fill_rect(im, TORSO[key], ANTH)
    x, y, w, h = TORSO["front"]
    d.rectangle([x, y, x + w - 1, y + 8], fill=ANTH_D)
    for rect in LIMB_CAPS:
        fill_rect(im, rect, ANTH)
    for rect in LIMB_SIDES:
        fx, fy, fw, fh = rect
        d.rectangle([fx, fy, fx + fw - 1, fy + fh - 1], fill=ANTH)
        d.rectangle([fx, fy + fh - 10, fx + fw - 1, fy + fh - 1], fill=ANTH_D)
        d.line([(fx + fw // 2, fy + 8), (fx + fw // 2, fy + fh - 12)], fill=ANTH_D, width=2)
        for _ in range(2):
            d.polygon(star_pts((rnd.randint(fx + 8, fx + fw - 9), rnd.randint(fy + 20, fy + fh - 24)), 3, 1.2, 4), fill=CYAN_D)
    add_noise(im, rnd, 3)
    return im


TEXTURES = {
    "UB_Texture_RubberBrawlerShirt_Default": tex_rb_shirt,
    "UB_Texture_RubberBrawlerPants_Default": tex_rb_pants,
    "UB_Texture_VoidSorcererShirt_Default": tex_vs_shirt,
    "UB_Texture_VoidSorcererPants_Default": tex_vs_pants,
}

# --------------------------------------------------------------------------- concepts (sources seulement)


def concept_fighter(kind):
    w, h = 1024, 512
    top, bot = ((44, 64, 104, 255), (14, 20, 36, 255)) if kind == "rb" else ((34, 44, 58, 255), (8, 10, 16, 255))
    im = vgrad(w, h, top, bot)
    acc = ORANGE if kind == "rb" else CYAN
    im.alpha_composite(glow_layer(w, h, (w * 0.5, h * 0.55), 330, acc, 0.3))
    c = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    k = w / h * 100
    for i, (fx, s) in enumerate(((k * 0.25, 0.62), (k * 0.5, 0.78), (k * 0.75, 0.62))):
        if kind == "rb":
            r6_figure(c, fx, 12, s, SKIN, NAVY, SKIN, KHAKI, hands=CREAM)
            c.rrect(fx - 10.5 * s, 8 * s + 12 - 2, fx + 10.5 * s, 12 + 7 * s, 2 * s, ORANGE)
        else:
            r6_figure(c, fx, 12, s, (212, 190, 170, 255), ANTH, ANTH, ANTH_D, hands=(240, 240, 245, 255))
            c.rrect(fx - 10.5 * s, 12 - 1, fx + 10.5 * s, 12 + 6 * s, 2 * s, BLACK)
            c.rrect(fx - 6 * s, 12 + 9 * s, fx + 6 * s, 12 + 11 * s, 1 * s, CYAN)
    c.rrect(8, 92, k - 8, 94, 1, (255, 255, 255, 60))
    for i, col in enumerate(((NAVY, ORANGE, SKIN, KHAKI, CREAM) if kind == "rb" else (ANTH, ANTH_D, CYAN, PW, BLACK))):
        c.rrect(8 + i * 8, 4, 14 + i * 8, 10, 1, col)
    im.alpha_composite(c.out())
    return im


def concept_arena():
    im = ui_loading_bg()
    return im


def concept_style():
    w, h = 1024, 512
    im = Image.new("RGBA", (w, h), (24, 26, 34, 255))
    c = Cv(w, h, "RGBA", (0, 0, 0, 0), unit=h / 100)
    cols = [NAVY, ORANGE, SKIN, KHAKI, ANTH, CYAN, CREAM, GOLD, BLACK, (150, 120, 220, 255)]
    for i, col in enumerate(cols):
        c.rrect(6 + i * 19.2, 8, 22 + i * 19.2, 34, 3, col)
    # formes : blocs R6 low-poly, étoile, losange
    c.rrect(8, 48, 30, 90, 3, NAVY)
    c.poly(star_pts((50, 68), 18, 7, 5), ORANGE)
    c.poly([(74, 48), (96, 68), (74, 90), (52 + 0, 68)], CYAN_D)
    c.rrect(104, 48, 124, 90, 10, ANTH)
    c.circle((150, 68), 18, GOLD)
    c.rrect(176, 48, 196, 90, 3, KHAKI)
    im.alpha_composite(c.out())
    return im


CONCEPTS = {
    "UB_Image_ConceptRubberBrawler_Main": lambda: concept_fighter("rb"),
    "UB_Image_ConceptVoidSorcerer_Main": lambda: concept_fighter("vs"),
    "UB_Image_ConceptArena_Main": concept_arena,
    "UB_Image_ConceptStyle_Palette": concept_style,
}

# --------------------------------------------------------------------------- génération, aperçus, manifeste

LIC = "Création originale par script Python local (CTR-PI-01), aucun modèle génératif ni service externe"


def generate():
    for p in (OUT_IMAGE, OUT_TEXTURE, OUT_CONCEPT, OUT_PREVIEW):
        p.mkdir(parents=True, exist_ok=True)
    produced = {}  # id -> (path, kind)
    for aid, (size, fn) in GLYPHS.items():
        img = glyph_png((size, size), fn)
        img.save(OUT_IMAGE / f"{aid}.png", optimize=True)
        produced[aid] = OUT_IMAGE / f"{aid}.png"
    for aid, fn in TECH.items():
        img = fn()
        img.save(OUT_IMAGE / f"{aid}.png", optimize=True)
        produced[aid] = OUT_IMAGE / f"{aid}.png"
    for aid, fn in ABILITIES.items():
        fn().save(OUT_IMAGE / f"{aid}.png", optimize=True)
        produced[aid] = OUT_IMAGE / f"{aid}.png"
    for aid, (w, h, fn) in ILLUSTRATIONS.items():
        img = fn().convert("RGBA")
        assert img.size == (w, h), aid
        img.save(OUT_IMAGE / f"{aid}.png", optimize=True)
        produced[aid] = OUT_IMAGE / f"{aid}.png"
    for aid, fn in TEXTURES.items():
        fn().save(OUT_TEXTURE / f"{aid}.png", optimize=True)
        produced[aid] = OUT_TEXTURE / f"{aid}.png"
    for aid, fn in CONCEPTS.items():
        fn().convert("RGBA").save(OUT_CONCEPT / f"{aid}.png", optimize=True)
        produced[aid] = OUT_CONCEPT / f"{aid}.png"
    return produced


def previews():
    font = ImageFont.load_default(11)
    glyph_ids = list(GLYPHS) + ["UB_UI_Spinner_Default", "UB_UI_Cooldown_HalfMask", "UB_UI_Focus_Ring", "UB_UI_Panel_Base",
                                "UB_UI_RoundBar_Pip", "UB_UI_TouchButton_Base", "UB_UI_Glow_Ultimate"]
    for tag, bgcol in (("dark", (34, 36, 44, 255)), ("light", (225, 225, 230, 255))):
        sheet = Image.new("RGBA", (24 * 14 + 40, 24 * 6 + 20), bgcol)
        sheet = Image.new("RGBA", (1000, 230), bgcol)
        d = ImageDraw.Draw(sheet)
        d.text((8, 4), f"Glyphes a 24 px (fond {tag}), puis 48 px", fill=(150, 150, 150, 255), font=font)
        for rowi, px in enumerate((24, 48)):
            x, y = 8, 24 + rowi * 70
            for gid in glyph_ids:
                img = Image.open(OUT_IMAGE / f"{gid}.png").convert("RGBA").resize((px, px), Image.LANCZOS)
                tint = (255, 255, 255, 255) if tag == "dark" else (30, 30, 40, 255)
                if tag == "light":
                    t = Image.new("RGBA", img.size, tint)
                    t.putalpha(img.getchannel("A"))
                    img = t
                if x + px > 990:
                    x, y = 8, y + px + 6
                sheet.alpha_composite(img, (x, y))
                x += px + 6
        sheet.save(OUT_PREVIEW / f"T-017-glyphes-24px-{tag}.png")
    # glyphes en 256 px (grille)
    ids = [g for g, (s, _) in GLYPHS.items() if s == 256]
    cols = 6
    rows = math.ceil(len(ids) / cols)
    big = Image.new("RGBA", (cols * 140, rows * 140), (34, 36, 44, 255))
    for i, gid in enumerate(ids):
        img = Image.open(OUT_IMAGE / f"{gid}.png").convert("RGBA").resize((128, 128), Image.LANCZOS)
        big.alpha_composite(img, ((i % cols) * 140 + 6, (i // cols) * 140 + 6))
    big.save(OUT_PREVIEW / "T-017-glyphes-grands.png")
    # couleur : capacités rondes + portraits + bannières
    sheet = Image.new("RGBA", (1080, 560), (24, 24, 30, 255))
    for i, aid in enumerate(ABILITIES):
        img = Image.open(OUT_IMAGE / f"{aid}.png").convert("RGBA").resize((96, 96), Image.LANCZOS)
        m = Image.new("L", (96, 96), 0)
        ImageDraw.Draw(m).ellipse([0, 0, 95, 95], fill=255)
        sheet.paste(img, (8 + (i % 5) * 104, 8 + (i // 5) * 104), m)
        small = img.resize((48, 48), Image.LANCZOS)
        m2 = m.resize((48, 48))
        sheet.paste(small, (560 + (i % 5) * 56, 8 + (i // 5) * 56), m2)
    x = 8
    for aid in ("UB_UI_Portrait_RubberBrawler", "UB_UI_Portrait_VoidSorcerer", "UB_UI_Portrait_ShadeLord"):
        img = Image.open(OUT_IMAGE / f"{aid}.png").convert("RGBA").resize((200, 200), Image.LANCZOS)
        sheet.alpha_composite(img, (x, 224))
        x += 208
    sheet.alpha_composite(Image.open(OUT_IMAGE / "UB_UI_Banner_Mvp.png").convert("RGBA").resize((384, 96)), (640, 224))
    sheet.alpha_composite(Image.open(OUT_IMAGE / "UB_UI_Supporter_Preview.png").convert("RGBA").resize((256, 128)), (640, 330))
    sheet.alpha_composite(Image.open(OUT_IMAGE / "UB_UI_Logo_Main.png").convert("RGBA").resize((256, 128)), (8, 432))
    sheet.alpha_composite(Image.open(OUT_IMAGE / "UB_UI_Loading_Background.png").convert("RGBA").resize((228, 128)), (272, 432))
    sheet.save(OUT_PREVIEW / "T-017-couleur.png")
    # textures
    ts = Image.new("RGBA", (2 * 585 // 2 + 30, 2 * 559 // 2 + 30), (80, 80, 90, 255))
    for i, tid in enumerate(TEXTURES):
        img = Image.open(OUT_TEXTURE / f"{tid}.png").convert("RGBA").resize((292, 279), Image.LANCZOS)
        ts.alpha_composite(img, (10 + (i % 2) * 302, 10 + (i // 2) * 289))
    dc = ImageDraw.Draw(ts)  # contour des zones du gabarit (rouge = torse, jaune = membres), échelle 1/2
    for i in range(len(TEXTURES)):
        ox, oy = 10 + (i % 2) * 302, 10 + (i // 2) * 289
        for j, (x, y, w, h) in enumerate(ZONES_GABARIT):
            col = (255, 60, 60, 255) if j < len(TORSO) else (255, 220, 0, 255)
            dc.rectangle([ox + x * 292 // 585, oy + y * 279 // 559,
                          ox + (x + w) * 292 // 585 - 1, oy + (y + h) * 279 // 559 - 1], outline=col)
    ts.save(OUT_PREVIEW / "T-017-textures.png")


def entry(aid, path, agent_script, prompt, status, placeholder, extra=None):
    rel = path.relative_to(ROOT).as_posix()
    with Image.open(path) as im:
        w, h = im.size
    e = {
        "id": aid, "type": "texture" if aid.startswith("UB_Texture_") else "image", "fichier": rel,
        "source": "studio", "agent": "AG-14", "tache": "T-017",
        "prompt_ou_script": f"python tools/images/ub_images.py (seed {SEED}) ; {prompt}",
        "licence": LIC, "statut": status, "roblox_asset_id": None,
        "placeholder": placeholder, "mesures": {"largeur": w, "hauteur": h},
    }
    if extra:
        e.update(extra)
    return e


DESC = {
    "UB_Icon_Menu_Fighters": "glyphe blanc, deux silhouettes de combattants", "UB_Icon_Menu_Cosmetics": "glyphe blanc, t-shirt a etoile",
    "UB_Icon_Menu_Shop": "glyphe blanc, sac de boutique", "UB_Icon_Menu_Profile": "glyphe blanc, buste",
    "UB_Icon_Menu_Settings": "glyphe blanc, engrenage", "UB_Icon_Menu_Supporter": "glyphe blanc, coeur avec etoile",
    "UB_Icon_Menu_Training": "glyphe blanc, mannequin d'entrainement", "UB_Icon_Action_Attack": "glyphe blanc, poing",
    "UB_Icon_Action_Heavy": "glyphe blanc, poing avec eclat d'impact", "UB_Icon_Action_Guard": "glyphe blanc, bouclier",
    "UB_Icon_Action_Dash": "glyphe blanc, silhouette avec traînees", "UB_Icon_Action_Jump": "glyphe blanc, fleche haut sur trait de sol",
    "UB_Icon_Action_Run": "glyphe blanc, silhouette qui court", "UB_Icon_Action_Target": "glyphe blanc, viseur en losange",
    "UB_Icon_Action_Ultimate": "glyphe blanc, etoile eclatee", "UB_Icon_Action_Close": "glyphe blanc, croix",
    "UB_Icon_Dash_Offensive": "glyphe blanc, chevron avant", "UB_Icon_Dash_Defensive": "glyphe blanc, chevron arriere",
    "UB_Icon_Dash_Lateral": "glyphe blanc, double fleche laterale", "UB_Icon_Status_Warning": "glyphe blanc, triangle d'avertissement",
    "UB_Icon_Status_Info": "glyphe blanc, cercle i", "UB_Icon_Status_Check": "glyphe blanc, coche",
    "UB_Icon_Status_Lock": "glyphe blanc, cadenas", "UB_Icon_Status_Star": "glyphe blanc, etoile pleine",
    "UB_Icon_Status_Crown": "glyphe blanc, couronne", "UB_Icon_Feed_KO": "glyphe blanc, deux lames croisees",
    "UB_Icon_Currency_Shards": "glyphe blanc, eclat de cristal", "UB_Icon_Disc_Free": "glyphe blanc, fleche vers le bas dans un cercle",
    "UB_Icon_Disc_Waiting": "glyphe blanc, sablier", "UB_Icon_Disc_Countdown": "glyphe blanc, chronometre",
    "UB_Icon_Disc_ArenaWait": "glyphe blanc, trois points", "UB_Icon_Disc_Launch": "glyphe blanc, eclair",
    "UB_UI_LockOn_Diamond": "losange blanc de cible verrouillee (teinte par ImageColor3)",
    "UB_Icon_Placeholder_Default": "carre gris avec point d'interrogation (placeholder visuel)",
    "UB_UI_Spinner_Default": "arc blanc 270 degres", "UB_UI_Cooldown_HalfMask": "demi-disque blanc (moitie gauche)",
    "UB_UI_TouchButton_Base": "disque blanc, contour 6 px, degrade radial", "UB_UI_Glow_Ultimate": "halo radial blanc vers transparent",
    "UB_UI_Focus_Ring": "anneau carre arrondi 9-slice SliceCenter (32,32,96,96)", "UB_UI_Panel_Base": "rectangle arrondi rayon 24 blanc, 9-slice SliceCenter (32,32,96,96)",
    "UB_UI_RoundBar_Pip": "pastille blanche arrondie de la barre de rounds",
    "UB_UI_Portrait_RubberBrawler": "buste stylise, bonnet orange, debardeur marine, regard a droite, fond sombre degrade",
    "UB_UI_Portrait_VoidSorcerer": "buste stylise, manteau anthracite a etoiles, yeux cyan, regard a droite",
    "UB_UI_Portrait_ShadeLord": "silhouette noire sur fond sombre (bientot)",
    "UB_UI_Supporter_Preview": "avatar R6 generique, aura doree, bandeau de titre vierge (sans texte)",
    "UB_UI_Banner_Mvp": "bandeau dore horizontal, centre vide", "UB_UI_Logo_Main": "logo texte et embleme, transparent",
    "UB_UI_Loading_Background": "cite-arene au coucher du soleil low-poly, zone centrale calme",
}


def build_manifest(produced):
    entries = [
        {"id": "UB_Icon_Placeholder_Default", "type": "image", "fichier": None, "source": "studio", "agent": "AG-14",
         "tache": "T-017", "prompt_ou_script": "Aucun fichier : repli PH-I (texte), cf. assets-ui.md. Visuel de reference : UB_Icon_PlaceholderGlyph_Default.",
         "licence": "Sans objet (aucun contenu)", "statut": "placeholder", "roblox_asset_id": None, "placeholder": None, "mesures": {}},
        {"id": "UB_Texture_Placeholder_Default", "type": "texture", "fichier": None, "source": "studio", "agent": "AG-14",
         "tache": "T-017", "prompt_ou_script": "Aucun fichier : couleurs du corps R6 par defaut (torse bleu marine, jambes kaki, bras couleur peau ; Void Sorcerer : anthracite, mains blanches)",
         "licence": "Sans objet (couleurs du corps R6)", "statut": "placeholder", "roblox_asset_id": None, "placeholder": None, "mesures": {}},
    ]
    entries[0]["prompt_ou_script"] = "Aucun fichier : repli PH-I (texte) ou carre gris ; visuel de reference non expose (cf. UB_Icon_Placeholder_Preview dans les apercus)"
    for aid, path in produced.items():
        if aid == "UB_Icon_Placeholder_Default":
            continue  # géré en placeholder sans fichier (le visuel est conservé dans les aperçus)
        if aid.startswith("UB_Image_Concept"):
            entries.append(entry(aid, path, None, "concept visuel de reference (jamais importe dans le jeu), prompt: dessin vectoriel D-12", "produit", "UB_Image_Placeholder_Default"))
            continue
        ph = "UB_Texture_Placeholder_Default" if aid.startswith("UB_Texture_") else "UB_Icon_Placeholder_Default"
        if aid in ABILITIES:
            desc = "icone de capacite en couleur, fond integre, contenu dans le cercle inscrit a 85 %"
        elif aid.startswith("UB_Texture_"):
            desc = "texture de vetement R6, gabarit 585x559 (positions des faces confirmees sur le gabarit officiel Roblox ; rendu en jeu a verifier dans Studio)"
        else:
            desc = DESC[aid]
        entries.append(entry(aid, path, None, desc, "exporte", ph))
    return entries


def main():
    if "--check" in sys.argv:
        return check()
    produced = generate()
    # L'icône placeholder visuelle est déplacée vers les aperçus : l'entrée manifeste reste sans fichier.
    ph_src = OUT_IMAGE / "UB_Icon_Placeholder_Default.png"
    if ph_src.exists():
        OUT_PREVIEW.mkdir(parents=True, exist_ok=True)
        ph_src.replace(OUT_PREVIEW / "UB_Icon_Placeholder_Preview.png")
        produced.pop("UB_Icon_Placeholder_Default", None)
    previews()
    ADDS.write_text(json.dumps({"version": 1, "tache": "T-017", "assets": build_manifest(produced)}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(produced)} fichiers générés ; ajouts manifeste : {ADDS.relative_to(ROOT)}")
    return 0


def check():
    bad = 0
    rows = []
    adds = json.loads(ADDS.read_text(encoding="utf-8"))["assets"]
    for e in adds:
        if not e["fichier"]:
            continue
        p = ROOT / e["fichier"]
        im = Image.open(p)
        ok = im.mode == "RGBA" and im.size == (e["mesures"]["largeur"], e["mesures"]["hauteur"]) and max(im.size) <= 1024
        a = im.getchannel("A")
        amin, amax = a.getextrema()
        transp = sum(1 for v in a.getdata() if v == 0) / (im.width * im.height) if amin == 0 else 0
        note = ""
        aid = e["id"]
        if aid in GLYPHS or aid in TECH:
            rgb_ok = all(px[:3] == (255, 255, 255) for px in im.getdata() if px[3] > 8) if aid != "UB_UI_TouchButton_Base" else True
            if not rgb_ok:
                ok = False
                note += " non-blanc"
            bbox = a.point(lambda v: 255 if v > 24 else 0).getbbox()
            if aid in GLYPHS and aid not in MARGIN_EXEMPT and bbox:
                m = 0.07 * im.width
                if bbox[0] < m or bbox[1] < m or bbox[2] > im.width - m or bbox[3] > im.height - m:
                    ok = False
                    note += f" marge {bbox}"
        if aid in ABILITIES:
            ok = ok and amin == 255
        if aid in ("UB_UI_Logo_Main", "UB_UI_Panel_Base", "UB_UI_Spinner_Default") or aid in GLYPHS:
            if amin != 0:
                ok = False
                note += " pas de transparence"
        rows.append((aid, f"{im.width}x{im.height}", im.mode, f"{transp * 100:.0f}%", "OK" if ok else "KO" + note))
        bad += 0 if ok else 1
    for r in rows:
        print(" | ".join(r))
    print(f"{len(rows)} fichiers, {bad} en échec")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
