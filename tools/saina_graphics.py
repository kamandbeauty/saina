"""Saina estate art direction: one palette, 23 districts, 115 props, 3D geometry.

The module is deliberately dependency free so it can run in CI and in the
sandbox: it builds triangle soup with Python and writes GLB through
`gltf_writer.Scene`.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from gltf_writer import Mat4, Primitive, Scene, normalize, write_glb
from persian_architecture import floor_inlay, interior


PASSAGES = json.loads((Path(__file__).resolve().parents[1] / "assets/3d/estate-passages.json").read_text())
ROOM_SIZE = PASSAGES["room_size"]
ENTRY_WIDTH = PASSAGES["entry_width"]
ENTRY_DEPTH = PASSAGES["entry_depth"]


# ------------------------------------------------------------------ palette
def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


PALETTE = {
    "plaster": "#efdcbc",
    "plaster_warm": "#e7cda6",
    "plaster_cool": "#eadfc9",
    "tile_teal": "#2f7f86",
    "tile_deep": "#1d5a63",
    "tile_cream": "#f2e6cf",
    "brick": "#b06a4a",
    "brick_dark": "#8a4f3a",
    "wood": "#8a5a35",
    "wood_dark": "#5d3b24",
    "wood_light": "#c49a63",
    "gold": "#d9a84f",
    "gold_light": "#f2d38a",
    "copper": "#b8734b",
    "carpet_red": "#9c3a3f",
    "carpet_blue": "#315c7a",
    "carpet_cream": "#e7d3ab",
    "rose": "#d0607a",
    "leaf": "#4f7f4a",
    "leaf_dark": "#33583a",
    "water": "#3d93ad",
    "stone": "#c4b39d",
    "sand": "#dcc49b",
    "sand_dark": "#bda077",
    "stone_dark": "#8d7d6b",
    "passage": "#75604b",
    "passage_edge": "#4c675c",
    "cloth": "#e6dccb",
    "night": "#16222a",
    "glass": "#8fc6d6",
    "glow": "#ffcf82",
    "ceramic": "#cfe3dd",
    "ceramic_blue": "#3c8fa0",
    "cream": "#f7ecd8",
    "ink": "#3a2a26",
    "roof": "#5d6f74",
    "roof_warm": "#a4643f",
    "metal": "#8d9095",
    "fire": "#ff9a4a",
    "fruit": "#c94c3f",
}

# District identities: (wall, floor, accent, is_outdoor, roof)
# Each district is readable at a glance, which is the whole point of an art bible.
DISTRICTS = [
    # 0 courtyard - open tiled yard with a pool
    dict(name="courtyard", wall="plaster", floor="tile_teal", accent="tile_cream",
         outdoor=True, roof=None, pool=True, garden=True),
    # 1 hall - grand reception, marble and gold
    dict(name="hall", wall="plaster_warm", floor="cream", accent="gold",
         outdoor=False, roof="roof", columns=True, chandelier=True),
    # 2 library - wood shelves, carpet
    dict(name="library", wall="plaster_cool", floor="wood", accent="carpet_red",
         outdoor=False, roof="roof_warm", shelves=True),
    # 3 kitchen (traditional) - brick dome oven
    dict(name="kitchen", wall="brick", floor="tile_cream", accent="copper",
         outdoor=False, roof="roof_warm", oven=True),
    # 4 grandmother's room - soft plaster, curtains
    dict(name="grandmother", wall="plaster", floor="carpet_blue", accent="rose",
         outdoor=False, roof="roof", curtains=True),
    # 5 greenhouse - glass roof, plants
    dict(name="greenhouse", wall="glass", floor="stone", accent="leaf",
         outdoor=False, roof="glass", plants=True),
    # 6 poolhouse (howz khane) - water, arches
    dict(name="poolhouse", wall="tile_teal", floor="tile_deep", accent="gold",
         outdoor=False, roof="roof", pool=True, arches=True),
    # 7 guesthouse - rugs, cushions
    dict(name="guesthouse", wall="plaster_warm", floor="carpet_cream", accent="carpet_red",
         outdoor=False, roof="roof_warm", cushions=True),
    # 8 treasury - stone vault
    dict(name="treasury", wall="stone", floor="stone_dark", accent="gold",
         outdoor=False, roof="roof", vault=True),
    # 9 persian garden - outdoor, cypress, water channel
    dict(name="garden", wall=None, floor="stone", accent="leaf",
         outdoor=True, roof=None, pool=True, garden=True, cypress=True),
    # 10 saina's room - modern-ish soft room
    dict(name="bedroom", wall="plaster_cool", floor="wood_light", accent="rose",
         outdoor=False, roof="roof", curtains=True),
    # 11 living room - sofa, TV
    dict(name="living", wall="plaster_warm", floor="wood", accent="carpet_blue",
         outdoor=False, roof="roof"),
    # 12 storage - shelves, boxes
    dict(name="storage", wall="plaster", floor="stone", accent="wood_dark",
         outdoor=False, roof="roof_warm", shelves=True),
    # 13 garage - concrete, tool bench
    dict(name="garage", wall="stone", floor="stone_dark", accent="metal",
         outdoor=False, roof="roof"),
    # 14 oil mill - stone wheel
    dict(name="oilmill", wall="brick", floor="stone", accent="wood_dark",
         outdoor=False, roof="roof_warm", millstone=True),
    # 15 craft workshop - loom, benches
    dict(name="workshop", wall="plaster_warm", floor="wood", accent="carpet_red",
         outdoor=False, roof="roof_warm", shelves=True),
    # 16 orchard - outdoor with trees
    dict(name="orchard", wall=None, floor="leaf", accent="fruit",
         outdoor=True, roof=None, trees=True),
    # 17 teahouse - samovar, low seating
    dict(name="teahouse", wall="plaster", floor="carpet_red", accent="gold",
         outdoor=False, roof="roof_warm", cushions=True),
    # 18 music room - instruments
    dict(name="music", wall="tile_teal", floor="wood", accent="gold",
         outdoor=False, roof="roof", arches=True),
    # 19 pond - outdoor water and dock
    dict(name="pond", wall=None, floor="water", accent="leaf",
         outdoor=True, roof=None, pool=True, trees=True),
    # 20 bus stop - street
    dict(name="busstop", wall=None, floor="stone", accent="metal",
         outdoor=True, roof=None, street=True),
    # 21 tram stop - street with clock
    dict(name="tramstop", wall=None, floor="stone", accent="brick",
         outdoor=True, roof=None, street=True),
    # 22 celebration - festive courtyard
    dict(name="celebration", wall="plaster", floor="tile_teal", accent="gold",
         outdoor=True, roof=None, lanterns=True, arches=True),
]


# ------------------------------------------------------------------ props
# (kind, label, height, seat/footprint, optional second colour key)
PROPS = [
    ("paper_pot", "گلدان گل کاغذی", 0.46, 0.42),
    ("tiled_fountain", "فوارهٔ کاشی‌کاری", 0.62, 0.9),
    ("porch_lantern", "فانوس ایوان", 0.85, 0.3),
    ("carpet", "قالی ایرانی", 0.03, 1.5),
    ("carved_bench", "نیمکت منبت‌کاری", 0.5, 1.2),
    ("floor_lamp", "چراغ پایه‌دار", 1.15, 0.35),
    ("walnut_shelf", "کتابخانهٔ چوب گردو", 1.35, 0.9),
    ("writing_desk", "میز تحریر", 0.78, 1.1),
    ("reading_chair", "صندلی مطالعه", 0.95, 0.7),
    ("stone_bench", "نیمکت سنگی حیاط", 0.45, 1.1),
    ("bird_basin", "آبخوری پرنده‌ها", 0.72, 0.5),
    ("khatam_tea_table", "میز چای خاتم‌کاری", 0.55, 1.0),
    ("turquoise_vase", "گلدان فیروزه‌ای تالار", 0.7, 0.36),
    ("round_carpet", "قالیچهٔ گرد کتابخانه", 0.03, 1.25),
    ("side_table_lamp", "میز کنار صندلی و چراغ", 0.7, 0.85),
    ("spice_rack", "قفسهٔ ادویه", 0.45, 0.6),
    ("clay_bowl", "ظرف سفالی", 0.3, 0.45),
    ("dough_table", "میز خمیرگیری", 0.8, 1.0),
    ("copper_lamp", "چراغ مسی", 0.55, 0.28),
    ("bread_basket", "سبد نان", 0.22, 0.42),
    ("fabric_chest", "صندوق پارچه", 0.55, 0.9),
    ("floral_curtain", "پردهٔ گلدار", 0.9, 0.6),
    ("desk_lamp", "چراغ مطالعه", 0.4, 0.28),
    ("handwoven_rug", "قالیچهٔ دست‌باف", 0.03, 1.1),
    ("letter_frame", "قاب نامه", 0.36, 0.4),
    ("clay_pot", "گلدان سفالی", 0.4, 0.4),
    ("seed_tray", "جای بذرها", 0.3, 0.55),
    ("sapling_rack", "قفسهٔ نهال", 0.6, 0.7),
    ("watering_can", "آب‌پاش باغچه", 0.3, 0.35),
    ("garden_bench", "نیمکت گلخانه", 0.5, 1.0),
    ("teal_tile", "کاشی فیروزه‌ای", 0.05, 0.45),
    ("small_fountain", "آبنمای کوچک", 0.5, 0.6),
    ("lotus_pot", "گلدان نیلوفر", 0.45, 0.5),
    ("pool_lamp", "چراغ حوض", 0.6, 0.28),
    ("pool_seat", "نشیمن کنار آب", 0.45, 0.9),
    ("guest_cushion", "پشتی مهمان", 0.32, 0.6),
    ("wall_sconce", "چراغ دیواری", 0.5, 0.24),
    ("tea_table", "میز چای", 0.5, 0.85),
    ("guest_rug", "قالی مهمان‌خانه", 0.03, 1.3),
    ("memoir_frame", "قاب یادگاری", 0.4, 0.36),
    ("document_chest", "صندوق اسناد", 0.5, 0.8),
    ("manuscript_shelf", "قفسهٔ نسخه‌ها", 1.2, 0.85),
    ("vault_lamp", "چراغ گنجینه", 0.7, 0.3),
    ("photo_box", "جعبهٔ عکس", 0.26, 0.4),
    ("restore_table", "میز مرمت", 0.85, 0.95),
    ("garden_bench_wide", "نیمکت باغ", 0.5, 1.2),
    ("path_lantern", "فانوس مسیر", 0.8, 0.3),
    ("channel_pot", "گلدان کنار جوی", 0.45, 0.42),
    ("canopy", "سایه‌بان باغ", 1.9, 1.5),
    ("party_table", "میز جشن", 0.8, 1.2),
    ("bed", "تخت", 0.65, 1.6),
    ("student_desk", "میز تحریر", 0.78, 1.0),
    ("mirror", "آینه", 1.2, 0.6),
    ("wardrobe", "کمد", 1.6, 1.0),
    ("bedside_lamp", "چراغ خواب", 0.4, 0.26),
    ("sofa", "مبل", 0.85, 1.4),
    ("coffee_table", "میز جلو مبلی", 0.42, 1.0),
    ("television", "تلویزیون", 0.8, 0.8),
    ("living_rug", "فرش", 0.03, 1.6),
    ("small_bookcase", "کتابخانه کوچک", 1.1, 0.8),
    ("storage_shelf", "قفسه", 1.4, 0.9),
    ("storage_chest", "صندوق", 0.5, 0.8),
    ("toolbox", "جعبه ابزار", 0.28, 0.45),
    ("basket", "سبد", 0.3, 0.38),
    ("storage_lamp", "چراغ", 0.4, 0.26),
    ("workbench", "میز کار", 0.85, 1.2),
    ("tool_rack", "قفسه ابزار", 1.3, 0.85),
    ("ceiling_lamp", "چراغ سقفی", 0.4, 0.3),
    ("garage_cabinet", "کمد", 1.5, 0.9),
    ("garage_door", "در گاراژ", 2.0, 1.6),
    ("millstone", "سنگ آسیاب", 0.9, 1.2),
    ("oil_jar", "ظرف روغن", 0.5, 0.4),
    ("wood_table", "میز چوبی", 0.55, 0.95),
    ("seed_basket", "سبد دانه", 0.3, 0.4),
    ("mill_lamp", "چراغ مسی", 0.6, 0.28),
    ("craft_bench", "میز کار", 0.85, 1.1),
    ("loom", "دار قالی", 1.5, 1.3),
    ("craft_shelf", "قفسه", 1.3, 0.85),
    ("chair", "صندلی", 0.9, 0.55),
    ("craft_lamp", "چراغ", 0.45, 0.26),
    ("apple_sapling", "نهال سیب", 1.7, 1.2),
    ("pomegranate_sapling", "نهال انار", 1.6, 1.15),
    ("orchard_bench", "نیمکت", 0.5, 1.0),
    ("fruit_basket", "سبد میوه", 0.32, 0.42),
    ("mini_pond", "آب‌نما", 0.25, 1.0),
    ("samovar", "سماور", 0.8, 0.4),
    ("tea_house_table", "میز", 0.45, 0.9),
    ("tea_house_chair", "صندلی", 0.55, 0.5),
    ("kettle", "قوری", 0.3, 0.3),
    ("teahouse_rug", "فرش", 0.03, 1.5),
    ("tar", "تار", 1.0, 0.4),
    ("music_chair", "صندلی", 0.9, 0.55),
    ("music_shelf", "قفسه", 1.2, 0.8),
    ("music_table", "میز", 0.5, 0.9),
    ("music_lamp", "چراغ", 0.45, 0.26),
    ("boat", "قایق", 0.5, 2.0),
    ("dock", "اسکله", 0.25, 2.4),
    ("pond_bench", "نیمکت", 0.5, 1.0),
    ("pond_pot", "گلدان", 0.45, 0.42),
    ("pond_lamp", "چراغ", 0.8, 0.3),
    ("bus_sign", "تابلو", 1.8, 0.5),
    ("bus_bench", "نیمکت", 0.5, 1.1),
    ("bus_canopy", "سایبان", 2.2, 2.0),
    ("bus_lamp", "چراغ", 0.8, 0.3),
    ("bus_planter", "گلدان", 0.5, 0.5),
    ("tram_sign", "تابلو", 1.9, 0.5),
    ("tram_bench", "نیمکت", 0.5, 1.1),
    ("tram_canopy", "سایبان", 2.3, 2.1),
    ("tram_lamp", "چراغ", 0.8, 0.3),
    ("street_clock", "ساعت", 2.0, 0.4),
    ("party_food_table", "میز پذیرایی", 0.8, 1.5),
    ("festoon", "ریسه", 0.2, 2.0),
    ("party_planter", "گلدان", 0.5, 0.46),
    ("party_chair", "صندلی", 0.85, 0.5),
    ("party_sign", "تابلو", 1.6, 0.9),
]


def prop_material_name(index):
    return "prop_%03d" % index


# ------------------------------------------------------------------ building kit
class Kit:
    """Primitive factory bound to one Scene so materials are shared."""

    def __init__(self, scene: Scene):
        self.scene = scene
        self.cache = {}

    def prim(self, material_name, color_key):
        key = (material_name, color_key)
        if key not in self.cache:
            self.cache[key] = Primitive()
        return self.cache[key]

    def flush(self, node_name, node=None, translation=(0, 0, 0)):
        primitives = []
        for (material_name, color_key), prim in self.cache.items():
            primitives.append((prim, material_name))
        self.cache = {}
        return self.scene.add_mesh(node_name, primitives, node=node, translation=translation)


def material_table(scene: Scene):
    """Shared matte/satin/glow materials used by every mesh."""
    for key, value in PALETTE.items():
        rough = 0.55 if key in ("gold", "gold_light", "copper", "glass", "water", "tile_teal", "metal") else 0.86
        metal = 0.72 if key in ("gold", "gold_light", "copper", "metal") else 0.0
        emissive = hex_rgb(PALETTE["glow"]) if key in ("glow", "fire") else None
        scene.material(key, hex_rgb(value), roughness=rough, metallic=metal, emissive=emissive)
    # synthetic groups: tiles and carpets share one material per colour group
    scene.material("floor_tiles", hex_rgb(PALETTE["cream"]), roughness=0.7)
    scene.material("carpet", hex_rgb(PALETTE["carpet_red"]), roughness=0.95)


# ------------------------------------------------------------------ architecture
def courtyard_basin(kit, color, center=(0, 0), radius=1.0, monument=False):
    """Octagonal howz with a deep waterline and individually edged stone coping."""
    x, z = center
    P = kit.prim
    P("stone_dark", "stone_dark").cylinder((x, .012, z), radius + .14, .057, (.29,.23,.18), segments=8)
    P("tile_deep", "tile_deep").cylinder((x, .069, z), radius + .083, .044, (.08,.29,.27), segments=8)
    P("water", "water").cylinder((x, .112, z), radius - .08, .015, color("water"), segments=8)
    for i in range(8):
        a = i * math.tau / 8
        b = (i + 1) * math.tau / 8
        def corner(angle, distance, height):
            return (x + math.cos(angle) * distance, height, z + math.sin(angle) * distance)
        for inner, outer, height, tint in (
            (radius - .08, radius + .04, .134, (.58,.67,.55)),
            (radius + .04, radius + .11, .129, (.83,.70,.53)),
        ):
            P("stone", "stone").quad(corner(a, inner, height), corner(b, inner, height),
                corner(b, outer, height), corner(a, outer, height), (0,1,0), tint)
    if monument:
        P("tile_deep", "tile_deep").cylinder((x,.128,z), .38, .11, (.10,.34,.33), segments=12, top_radius=.28)
        P("ceramic_blue", "ceramic_blue").cylinder((x,.23,z), .19, .23, (.12,.44,.44), segments=16, top_radius=.11)
        P("stone", "stone").cylinder((x,.45,z), .33, .09, (.69,.62,.48), segments=16, top_radius=.38)
        P("water", "water").cylinder((x,.535,z), .31, .009, color("water"), segments=16)
        P("copper", "copper").cylinder((x,.545,z), .07, .16, (.49,.32,.14), segments=12, top_radius=.041)


def estate_landmark(kit, name, color):
    """Permanent furniture around the walk strip, saved furnishings use their own sockets."""
    P = kit.prim
    walnut = (.35,.19,.115)
    ochre = (.69,.39,.19)
    cloth = (.59,.40,.34)
    if name == "hall":
        for sign in (-1, 1):
            x = sign * 1.41
            P("wood_dark", "wood_dark").box((x,.16,-1.23),(.69,.28,.48),walnut)
            P("carpet_red", "carpet_red").box((x,.32,-1.23),(.64,.12,.43),(.49,.16,.17), top_color=(.55,.22,.21))
            P("carpet_red", "carpet_red").box((x,.52,-1.43),(.63,.38,.12),(.45,.17,.19))
            for z in (-1.46,-1.01):
                for dx in (-.26, .26):
                    P("wood", "wood").cylinder((x+dx,.026,z),.036,.13,walnut,segments=8)
        # Layered tilework above the iwan and narrow tapering pilasters read
        # as one house from outside, with the original opening underneath.
        P("plaster_warm", "plaster_warm").box((0,2.52,-1.91),(1.44,.36,.25),(.67,.48,.31),top_color=(.77,.57,.37))
        P("tile_deep", "tile_deep").box((0,2.52,-1.762),(1.20,.233,.051),(.14,.37,.38))
        P("stone", "stone").box((0,2.715,-1.906),(1.54,.064,.30),(.78,.68,.49))
        for i in range(-4, 5):
            x = i * .119
            y = 2.52
            radius = .045 if i%2 else .057
            points = ((x-radius,y,-1.73),(x,y-radius,-1.73),(x+radius,y,-1.73),(x,y+radius,-1.73))
            P("tile_cream", "tile_cream").quad(*points,(0,0,1),(.72,.58,.34) if i%2 else (.42,.65,.59))
        # Slender, suspended chandelier with a silhouette against the rear windows.
        P("copper", "copper").cylinder((0,1.77,-.55),.083,.64,(.46,.27,.12),segments=12,top_radius=.032)
        for i in range(4):
            a = i * math.tau / 4
            x, z = math.cos(a), math.sin(a)
            P("gold", "gold").box((x*.28, 1.85, z*.28-.55),(.39,.027,.039) if i%2 == 0 else (.039,.027,.39),(.60,.39,.18))
            P("copper", "copper").cylinder((x*.46,1.81,z*.46-.55),.09,.068,(.55,.29,.12),segments=12)
            P("glow", "glow").cylinder((x*.46,1.879,z*.46-.55),.043,.12,(.90,.69,.36),segments=8)
    elif name in ("kitchen", "living", "workshop"):
        for i in range(4):
            x = -1.32 + i*.79
            P("wood_dark", "wood_dark").box((x,.31,-1.43),(.76,.57,.53),walnut)
            P("wood", "wood").box((x,.29,-1.15),(.66,.38,.038),ochre if name != "living" else (.48,.28,.18))
            P("wood_dark", "wood_dark").box((x,.27,-1.126),(.56,.28,.026),walnut)
            P("gold", "gold").box((x,.43,-1.106),(.12,.026,.025),(.67,.47,.23))
        P("stone" if name == "kitchen" else "wood", "stone" if name == "kitchen" else "wood").box(
            (-.13,.615,-1.43),(3.18,.065,.66),(.58,.42,.33) if name == "kitchen" else (.52,.32,.20))
        if name == "kitchen":
            for i in range(4):
                x = -.49 + i*.18
                P("ceramic_blue", "ceramic_blue").cylinder((x,.655,-1.38),.072,.09,(.18,.42,.41),segments=10,top_radius=.081)
        if name == "living":
            P("wood_dark", "wood_dark").box((.14,1.06,-1.48),(1.05,.68,.12),walnut)
            P("night", "night").box((.14,1.08,-1.41),(.83,.50,.024),(.13,.25,.27))
        if name == "workshop":
            for x in (-1.58,-.65):
                P("wood", "wood").box((x,1.04,-1.70),(.058,.80,.13),walnut)
            for y in (.70,1.41):
                P("wood", "wood").box((-1.12,y,-1.70),(1.04,.074,.13),walnut)
            for j in range(19):
                P("cloth", "cloth").box((-1.54+j*.047,1.055,-1.624),(.010,.70,.009),(.75,.63,.46))
            for j in range(10):
                P("carpet_red", "carpet_red").box((-1.12,.725+j*.026,-1.618),(.86,.018,.019),(.42,.15,.13) if j%3 else cloth)
    elif name in ("grandmother", "bedroom"):
        x = -.99
        P("wood", "wood").box((x,.32,-1.12),(1.14,.36,1.20),walnut)
        P("wood_dark", "wood_dark").box((x,.61,-1.69),(1.20,.69,.13),walnut)
        P("cloth", "cloth").box((x,.53,-1.08),(1.09,.12,1.18),(.66,.52,.62) if name == "bedroom" else (.72,.51,.44))
        P("cloth", "cloth").box((x,.63,-1.49),(.75,.09,.27),(.80,.73,.60))
        P("carpet_red", "carpet_red").box((x,.61,-.72),(1.12,.048,.52),(.42,.29,.50) if name=="bedroom" else (.55,.27,.25))
    elif name in ("busstop","tramstop"):
        stain = (.23,.39,.37) if name == "busstop" else (.36,.18,.16)
        for x in (-1.05,1.05):
            P("metal", "metal").box((x,.80,-1.48),(.084,1.6,.084),stain)
        P("wood_dark", "wood_dark").box((0,.41,-1.36),(2.0,.102,.38),walnut)
        P("roof", "roof").box((0,1.60,-1.46),(2.49,.12,.75),stain)
        for x in (-.72,.72):
            P("metal", "metal").box((x,.22,-1.33),(.079,.44,.079),stain)
        P("tile_cream", "tile_cream").box((0,1.31,-1.45),(1.08,.22,.05),(.71,.64,.47))
    elif name == "pond":
        for i in range(6):
            P("wood", "wood").box((-.54+i*.182,.117,.92),(.172,.063,.58),(.32+.025*(i%3),.20,.13))
    elif name == "orchard":
        P("stone", "stone").box((0,.033,-.44),(.38,.044,2.4),(.45,.40,.29))
        P("water", "water").box((0,.065,-.44),(.23,.021,2.24),color("water"))


def build_district(kit: Kit, index: int, spec: dict):
    """One district tile, 4x4 world units, floor at y=0."""
    c = lambda key: hex_rgb(PALETTE[key])
    P = kit.prim
    wall_key = spec["wall"]
    floor_key = spec["floor"]
    accent = spec["accent"]
    size = ROOM_SIZE
    half = size / 2
    outdoor = spec["outdoor"]

    # base slab
    P("stone_dark", "stone_dark").box((0, -0.08, 0), (size + .16, .16, size + .16), c("stone_dark"))
    # The reception hall matches the reference's smaller warm limestone tiles.
    hero = spec["name"] == "hall"
    tiles = 12 if hero else 8
    cell = size / tiles
    for tx in range(tiles):
        for tz in range(tiles):
            col_key = floor_key if (tx + tz) % 2 == 0 else ("tile_cream" if floor_key.startswith("tile") else floor_key)
            shade = 1.0 if (tx + tz) % 2 == 0 else 0.94
            base = c(col_key)
            if hero:
                tone = .93 + .009 * ((tx*7 + tz*11 + tx*tz) % 12)
                colour = tuple(min(1.0, v*tone) for v in (.56, .34, .23))
                if (tx + 2 * tz) % 4 == 0:
                    colour = tuple(v * .79 for v in colour)
            elif index in (0, 22):
                inlay = tx in (1,6) or tz in (1,6)
                colour = (.45,.34,.28) if inlay else (.78*shade,.67*shade,.52*shade)
                if (tx,tz) in ((1,1),(1,6),(6,1),(6,6)):
                    colour = (.24,.45,.40)
            elif index == 9:
                colour = (.48,.47,.29) if tx in (2,3,4,5) else (.33,.41,.22)
            else:
                colour = tuple(v * shade for v in base)
            x = -half + cell * (tx + .5)
            z = -half + cell * (tz + .5)
            P("floor_tiles", col_key).plane((x, 0.005, z), (cell * .96, cell * .96), colour)

    if not outdoor:
        floor_inlay(kit, hero)
    textile = {
        "grandmother": (-.12,-.37,1.76,1.11,(.32,.16,.27)),
        "guesthouse": (.23,.15,2.1,1.53,(.32,.11,.15)),
        "bedroom": (-.06,.36,1.88,1.18,(.16,.25,.33)),
        "living": (.36,.11,2.33,1.64,(.18,.28,.20)),
        "teahouse": (.12,.30,2.30,1.45,(.37,.13,.17)),
        "music": (.14,-.54,1.59,1.27,(.20,.24,.37)),
    }.get(spec["name"])
    if textile:
        x,z,w,d,tint = textile
        rug = P("carpet", "carpet")
        gold = (.67,.48,.25)
        green = (.31,.44,.33)
        rug.plane((x,.016,z),(w,d),gold)
        rug.plane((x,.018,z),(w-.072,d-.072),tint)
        rug.plane((x,.020,z),(w-.20,d-.20),tuple(i*.78 for i in tint))
        for sign in (-1, 1):
            for k in range(12):
                u = x + (k-5.5) * (w-.2)/12
                zz = z + sign*(d-.14)/2
                points = [(u-.034,.022,zz), (u,.022,zz+.023), (u+.034,.022,zz), (u,.022,zz-.023)]
                rug.quad(*points,(0,1,0),gold if k%2 else green)
        for j in range(4):
            rx,rz = (w*.27-j*.043),(d*.31-j*.04)
            if rx <= .06 or rz <= .06:
                break
            y = .025+j*.001
            vertices = [(x,y,z-rz), (x-rx,y,z), (x,y,z+rz), (x+rx,y,z)]
            rug.quad(*vertices,(0,1,0),[gold,tint,green,gold][j])

    if index == 0:
        courtyard_basin(kit, c)
    if spec.get("pool") and index != 0:
        width, depth = (.72, 2.64) if index == 9 else (1.90, 1.50)
        pool_z = -.20 if index == 9 else 0
        P("water", "water").box((0, 0.02, pool_z), (width, 0.04, depth), c("water"))
        # coping
        for sign in (-1,1):
            P("tile_cream", "tile_cream").box((0,.05,pool_z + sign*(depth/2+.065)), (width+.24,.10,.13), c("tile_cream"))
            P("tile_cream", "tile_cream").box((sign*(width/2+.065),.05,pool_z), (.13,.10,depth), c("tile_cream"))

    # The public lane meets a flush, open threshold on the cutaway side.
    paver = c("stone")
    P("floor_tiles", "floor_tiles").plane((0, .022, half - ENTRY_DEPTH / 2), (ENTRY_WIDTH, ENTRY_DEPTH + .02), paver)
    for sign in (-1, 1):
        x = sign * (ENTRY_WIDTH / 2 + .075)
        for y, h, w, material in ((.10, .20, .17, "stone_dark"),
                                  (.30, .24, .12, "tile_teal"),
                                  (.46, .08, .21, "tile_cream")):
            P(material, material).box((x, y, half - .04), (w, h, .19), c(material))

    estate_landmark(kit, spec["name"], c)
    if outdoor:
        # low parapet on the back edges only: gives depth without hiding the floor
        if index in (0, 22):
            for x in (-1.43, 1.43):
                P("stone", "stone").box((x,.115,-1.90),(1.14,.23,.20),(.57,.46,.34))
                P("stone", "stone").box((x,.25,-1.90),(1.20,.048,.25),(.74,.59,.45))
            for z in (-1.64,1.64):
                P("stone", "stone").box((-1.90,.13,z),(.23,.26,.56),(.57,.46,.34))
        else:
            P(wall_key or "stone", "stone").box((0, .13, -half+.1), (size,.26,.2), (.57,.47,.35))
            P(wall_key or "stone", "stone").box((-half+.1,.13,0), (.2,.26,size), (.57,.47,.35))
        if spec.get("garden"):
            for sign in (-1, 1):
                P("leaf", "leaf").box((sign * 1.15, 0.1, 1.4), (1.10, .12, .3), c("leaf"))
        return

    # Full rear walls and stepped cutaway side walls. Lower shared partitions
    # preserve the sight line from the main hall to its adjacent rooms.
    wall_h = 2.4
    left_height = {
        "library": 1.00, "kitchen": 1.17, "grandmother": 1.40, "greenhouse": .48,
        "poolhouse": .50, "guesthouse": .93, "living": 1.11, "storage": 1.46,
        "garage": .91, "oilmill": 1.08, "workshop": .86, "teahouse": .67,
        "music": .96,
    }.get(spec["name"], 2.4)
    if not hero:
        wall_tint = c(wall_key)
        P(wall_key, wall_key).box((0, wall_h / 2, -half + .09), (size, wall_h, .18), wall_tint, top_color=c("tile_cream"))
        P(wall_key, wall_key).box((-half + .09, left_height / 2, 0), (.18, left_height, size), wall_tint, top_color=c("tile_cream"))
        if left_height < wall_h:
            P(wall_key, wall_key).box((-half + .09, (wall_h+left_height)/2,-1.58),
                (.18,wall_h-left_height,.65),wall_tint,top_color=c("tile_cream"))
            P("wood_dark", "wood_dark").box((-1.904,left_height+.023,.29),
                (.22,.055,3.37),(.33,.20,.14),top_color=(.43,.30,.21))
    interior(kit, c, wall_key, hero, left_height)
    # Cut-away front edges: a stone fascia reads as the section through the floor,
    # so rooms look like an open doll-house instead of an empty basement.
    fascia_length = (size - ENTRY_WIDTH) / 2
    for sign in (-1, 1):
        x = sign * (ENTRY_WIDTH + fascia_length) / 2
        P("stone", "stone").box((x, -0.02, half - .07), (fascia_length, 0.22, .14), c("stone"), top_color=c("tile_cream"))
    P("stone", "stone").box((half - .07, -0.02, 0), (.14, 0.22, size), c("stone"), top_color=c("tile_cream"))

    if not hero:
        glazing = [(37,63,72), (42,79,85), (89,82,114), (54,48,41), (61,94,70)]
        tone = tuple(v/255 for v in glazing[index % len(glazing)])
        simple = spec["name"] in {"garage", "storage", "oilmill", "treasury"}
        for wx in (-1.09, 1.09):
            width = .62 if simple else .80
            sill = 1.07 if simple else .82
            tall = .83 if simple else 1.25
            P("plaster_warm", "plaster_warm").arch_window((wx,sill-.07,-1.805),width+.15,tall+.17,c("plaster_warm"),recess=.004)
            P("wood_dark", "wood_dark").arch_window((wx,sill-.036,-1.794),width+.057,tall+.074,c("wood_dark"),recess=.003)
            P("glass", "glass").arch_window((wx,sill,-1.78),width,tall,tone,recess=.004)
            P("stone", "stone").box((wx,sill,-1.745),(width+.20,.064,.15),(.54,.42,.31))
            for dx in (-width*.23, 0, width*.23):
                length = tall - width*.40 if dx else tall-.09
                P("wood_dark", "wood_dark").box((wx+dx,sill+length/2,-1.765),(.028,length,.04),(.26,.18,.13))
            for dy in (tall*.26,tall*.51,tall*.72):
                P("wood_dark", "wood_dark").box((wx,sill+dy,-1.765),(width,.027,.04),(.33,.21,.13))
            if not simple:
                for j, dx in enumerate((-width*.36,-width*.11,width*.11,width*.36)):
                    pane = [(.41,.24,.14),(.29,.40,.37),(.33,.26,.40),(.46,.35,.19)][(index+j)%4]
                    P("glass", "glass").box((wx+dx,sill+tall*.64,-1.771),(width*.17,tall*.15,.007),pane)
        if not spec.get("shelves") and not spec.get("oven"):
            if index % 3 == 2:
                P("tile_teal", "tile_teal").arch_window((0,.17,-1.797),.78,1.37,c("tile_deep"),recess=.003)
                for y in (.57,1.03):
                    P("wood_dark", "wood_dark").box((0,y,-1.715),(.75,.041,.21),c("wood_dark"))
            else:
                P("plaster_warm", "plaster_warm").arch_window((0,.0,-1.807),1.12,1.90,c("plaster_warm"),recess=.005)
                P("wood_dark", "wood_dark").arch_window((0,.02,-1.786),.88,1.74,(.26,.14,.085),recess=.005)
                for x in (-.23,.0,.23):
                    P("wood", "wood").box((x,.76,-1.762),(.035,1.46,.044),(.32,.19,.11))
                for y in (.37,1.12):
                    P("wood_light", "wood_light").box((0,y,-1.744),(.77,.038,.027),(.41,.27,.15))
                P("gold", "gold").sphere((.21,.89,-1.713),.031,c("gold"),rings=5,segments=8)

    if spec.get("columns"):
        for (cx, cz) in [(-1.6, -1.6), (1.6, -1.6)]:
            P("cream", "cream").cylinder((cx, 0, cz), .16, 2.25, c("cream"), segments=12)
            P("gold", "gold").cylinder((cx, 2.25, cz), .22, .12, c("gold"), segments=12)
            P("gold", "gold").cylinder((cx, 0, cz), .2, .1, c("gold"), segments=12)
    if spec.get("arches"):
        for (ax, az) in [(-1.6, 1.6), (1.6, 1.6)]:
            P("tile_teal", "tile_teal").box((ax, .95, az), (.2, 1.9, .2), c("tile_teal"))
            P("tile_teal", "tile_teal").arch_window((ax, 1.9, az), .8, 1.0, c("tile_teal"), yaw=math.pi / 2)
    if spec.get("shelves"):
        for sx in (-1.5, 0.0):
            P("wood", "wood").box((sx, 1.05, -half + .32), (1.1, 1.6, .3), c("wood_dark"))
            for level in range(4):
                P("wood_light", "wood_light").box((sx, .35 + level * .42, -half + .32), (1.0, .05, .26), c("wood_light"))
                for book in range(5):
                    bx = sx - .4 + book * .2
                    col = (c("carpet_red"), c("carpet_blue"), c("gold"), c("leaf"))[book % 4]
                    P("cloth", "cloth").box((bx, .48 + level * .42, -half + .32), (.13, .28, .2), col)
    if spec.get("oven"):
        P("brick", "brick").dome((-1.2, 0.0, -1.35), .62, c("brick"), segments=14, rings=6)
        P("brick_dark", "brick_dark").box((-1.2, .2, -1.35), (.6, .4, .3), c("brick_dark"))
        P("fire", "fire").box((-1.2, .2, -1.16), (.34, .24, .04), c("fire"))
        P("brick", "brick").cylinder((1.15, 0, -1.3), .28, .95, c("brick"), segments=10)
    if spec.get("chandelier") and not hero:
        P("gold", "gold").cylinder((0, 2.2, 0), .04, .3, c("gold"), segments=6)
        P("gold_light", "gold_light").sphere((0, 2.05, 0), .28, c("gold_light"), rings=6, segments=10)
        for a in range(6):
            ang = math.tau * a / 6
            P("glow", "glow").sphere((math.cos(ang) * .45, 1.98, math.sin(ang) * .45), .07, c("glow"), rings=4, segments=6)
    if spec.get("curtains"):
        for cx in (-1.55, 1.55):
            P("rose", "rose").box((cx, 1.2, -half + .24), (.45, 2.0, .06), c("rose"))
            P("cloth", "cloth").box((cx, 1.2, -half + .26), (.12, 2.0, .04), c("cream"))
    if spec.get("cushions"):
        for (cx, cz) in [(-1.2, .9), (1.2, .9)]:
            P("carpet_red", "carpet_red").box((cx, .16, cz), (.8, .3, .55), c("carpet_red"), top_color=c("carpet_cream"))
    if spec.get("plants"):
        for (px, pz) in [(-1.5, -.4), (-1.45, .7), (1.3, -1.2), (1.5, .3)]:
            P("ceramic", "ceramic").cylinder((px, 0, pz), .18, .3, c("ceramic"), segments=10)
            P("leaf", "leaf").sphere((px, .55, pz), .3, c("leaf"), rings=6, segments=8)
            P("leaf_dark", "leaf_dark").sphere((px, .8, pz), .22, c("leaf_dark"), rings=5, segments=8)
        # glass roof beams
        for bz in (-1.4, 0.0, 1.4):
            P("wood", "wood").box((0, 2.3, bz), (size, .08, .08), c("wood"))
        for bx in (-1.4, 0.0, 1.4):
            P("wood", "wood").box((bx, 2.3, 0), (.08, .08, size), c("wood"))
    if spec.get("vault"):
        for (vx, vz) in [(-1.4, -1.4), (1.4, -1.4)]:
            P("gold", "gold").box((vx, .45, vz), (.8, .9, .7), c("gold"), top_color=c("gold_light"))
            P("wood_dark", "wood_dark").box((vx, .9, vz), (.82, .06, .72), c("wood_dark"))
    if spec.get("millstone"):
        P("stone", "stone").cylinder((-1.0, 0, -1.0), .75, .18, c("stone"), segments=18)
        P("stone_dark", "stone_dark").cylinder((1.1, 0, -1.1), .3, .5, c("stone_dark"), segments=12)
        P("wood", "wood").box((1.1, .55, -1.1), (1.4, .1, .12), c("wood"))
    if spec["name"] in ("poolhouse", "music"):
        # A dome over the rear niche leaves the occupied floor and hall in view.
        cx, cz = (.80, -1.02) if spec["name"] == "poolhouse" else (-.74,-1.09)
        radius = .72 if spec["name"] == "poolhouse" else .62
        P("tile_deep", "tile_deep").cylinder((cx,1.98,cz),radius,.24,(.16,.33,.32),segments=18)
        P("tile_teal", "tile_teal").dome((cx,2.22,cz),radius,(.19,.45,.44),segments=26,rings=10)
        P("gold", "gold").cylinder((cx,2.22+radius,cz),.040,.27,(.60,.39,.19),segments=8)
        P("gold_light", "gold_light").sphere((cx,2.51+radius,cz),.057,(.79,.58,.25),rings=5,segments=8)
    if spec.get("tower") or spec["name"] in ("celebration", "guesthouse"):
        P("plaster", "plaster").cylinder((-1.5, 0, -1.5), .52, 3.1, c("plaster"), segments=12)
        P("tile_cream", "tile_cream").cylinder((-1.5, 3.1, -1.5), .62, .18, c("tile_cream"), segments=12)
        P("tile_teal", "tile_teal").dome((-1.5, 3.28, -1.5), .62, c("tile_teal"), segments=14, rings=5)
        P("gold", "gold").cylinder((-1.5, 3.9, -1.5), .04, .4, c("gold"), segments=6)
    if spec.get("lanterns"):
        for (lx, lz) in [(-1.6, -1.0), (1.6, -1.0), (-1.6, 1.4), (1.6, 1.4)]:
            P("wood_dark", "wood_dark").cylinder((lx, 0, lz), .05, 1.8, c("wood_dark"), segments=6)
            P("glow", "glow").sphere((lx, 1.85, lz), .14, c("glow"), rings=5, segments=8)


# ------------------------------------------------------------------ props
def build_prop(kit: Kit, index: int, kind: str):
    """Generic kit-bash: every prop is assembled from a few recognisable parts."""
    c = lambda key: hex_rgb(PALETTE[key])
    P = kit.prim
    wood = c("wood")
    wood_dark = c("wood_dark")
    wood_light = c("wood_light")
    gold = c("gold")
    ceramic = c("ceramic")
    leaf = c("leaf")
    cloth = c("cloth")
    carpet = c("carpet_red")

    # Hero objects use baked vertex colours and share a surface where possible.
    # The fine decoration is flat geometry: it does not add texture allocations.
    def medallion(prim, x, z, y, rx, rz, colour, points=8, inset=.58):
        vertices = []
        for step in range(points * 2):
            a = math.tau * step / (points * 2)
            radius = 1.0 if step % 2 == 0 else inset
            vertices.append(prim.vertex((x + math.cos(a) * rx * radius, y,
                                         z + math.sin(a) * rz * radius), (0, 1, 0), colour))
        centre = prim.vertex((x, y, z), (0, 1, 0), colour)
        for step in range(len(vertices)):
            prim.tri(centre, vertices[(step + 1) % len(vertices)], vertices[step])

    def diamond(prim, x, z, y, dx, dz, colour):
        prim.quad((x - dx, y, z), (x, y, z + dz), (x + dx, y, z),
                  (x, y, z - dz), (0, 1, 0), colour)

    if kind in ("carpet", "round_carpet", "handwoven_rug", "guest_rug", "living_rug", "teahouse_rug"):
        # Adapt the same Persian design language, not the same colourway, to each room.
        palette = {
            "carpet": ("#662639", "#a93d4e", "#edce8c", "#254f62"),
            "round_carpet": ("#143d4a", "#28786e", "#f3d79d", "#8b363d"),
            "handwoven_rug": ("#483131", "#99543e", "#e7c28b", "#345f57"),
            "guest_rug": ("#602b3b", "#924556", "#f1cd9d", "#306663"),
            "living_rug": ("#182f4d", "#335777", "#e3c395", "#a64b59"),
            "teahouse_rug": ("#562b2b", "#9a4333", "#eaca91", "#3e695c"),
        }
        edge, field, cream, accent = (hex_rgb(c0) for c0 in palette[kind])
        textile = P("carpet", "woven_detail")
        half_width = PROPS[index][3] * .5
        if kind == "round_carpet":
            textile.cylinder((0, 0, 0), half_width, .022, edge, segments=32)
            medallion(textile, 0, 0, .0225, .89 * half_width, .89 * half_width, cream, 32, 1)
            medallion(textile, 0, 0, .0230, .84 * half_width, .84 * half_width, accent, 32, 1)
            medallion(textile, 0, 0, .0235, .66 * half_width, .66 * half_width, field, 32, 1)
            for step in range(16):
                a = math.tau * step / 16
                x, z = math.cos(a) * .753 * half_width, math.sin(a) * .753 * half_width
                diamond(textile, x, z, .024, .023, .023, cream)
        else:
            half_depth = half_width * .69
            textile.box((0, .011, 0), (2 * half_width, .022, 2 * half_depth), edge)
            for i, (wx, wz, colour) in enumerate(((.966, .953, cream), (.939, .914, accent),
                                                  (.824, .756, cream), (.801, .72, field))):
                dx, dz, y = half_width * wx, half_depth * wz, .0225 + i * .0006
                textile.quad((-dx, y, dz), (dx, y, dz), (dx, y, -dz),
                             (-dx, y, -dz), (0, 1, 0), colour)
            for sign in (-1, 1):
                for i in range(-5, 6):
                    diamond(textile, i * half_width * .149, sign * half_depth * .836,
                            .0255, .028, .018, cream)
                for i in range(-3, 4):
                    diamond(textile, sign * half_width * .881, i * half_depth * .223,
                            .0255, .018, .028, cream)
                for i in range(-10, 11):
                    x, near, far = i * half_width / 11, sign * half_depth, sign * (half_depth + .047)
                    x0, x1 = x - .008, x + .008
                    z0, z1 = sorted((near, far))
                    textile.quad((x0, .009, z1), (x1, .009, z1), (x1, .009, z0),
                                 (x0, .009, z0), (0, 1, 0), cream)
        depth = half_width if kind == "round_carpet" else half_depth
        medallion(textile, 0, 0, .026, .53 * half_width, .54 * depth, cream)
        medallion(textile, 0, 0, .0266, .49 * half_width, .50 * depth, edge)
        medallion(textile, 0, 0, .0272, .39 * half_width, .40 * depth, accent)
        medallion(textile, 0, 0, .0278, .22 * half_width, .24 * depth, cream)
        medallion(textile, 0, 0, .0284, .15 * half_width, .16 * depth, field)
        for sx in (-1, 1):
            for sz in (-1, 1):
                x, z = sx * .394 * half_width, sz * .404 * depth
                medallion(textile, x, z, .029, .075 * half_width, .080 * depth, cream, 4)
                diamond(textile, x, z, .0295, .029 * half_width, .032 * depth, edge)
        return

    if kind == "khatam_tea_table":
        frame = P("wood", "turning")
        inlay = P("wood", "turning")
        brass = P("gold", "edge")
        # Turned central stem, octagonal lip and inlaid eight-point tabletop.
        for y, radius, height, tip in ((0, .23, .046, .21), (.046, .21, .060, .115),
                                       (.106, .115, .094, .061), (.20, .061, .135, .065),
                                       (.335, .065, .102, .132), (.437, .132, .053, .194)):
            frame.cylinder((0, y, 0), radius, height, wood_dark, segments=12, cap=False, top_radius=tip)
        frame.cylinder((0, .478, 0), .414, .069, wood, segments=8, top_radius=.47)
        brass.cylinder((0, .535, 0), .47, .015, gold, segments=8, cap=False)
        medallion(inlay, 0, 0, .550, .47, .47, wood_dark, 8, .9238795)
        medallion(inlay, 0, 0, .5506, .416, .416, wood_light, 8, .9238795)
        medallion(inlay, 0, 0, .5512, .377, .377, wood_dark, 8, .9238795)
        medallion(inlay, 0, 0, .552, .27, .27, c("carpet_cream"))
        medallion(inlay, 0, 0, .5528, .236, .236, c("tile_deep"))
        medallion(inlay, 0, 0, .5536, .132, .132, gold)
        for i in range(16):
            a = math.tau * i / 16
            x, z = .321 * math.cos(a), .321 * math.sin(a)
            diamond(inlay, x, z, .554, .022, .022, c("ceramic") if i % 2 else gold)
        return

    if kind == "turquoise_vase":
        glazed = P("ceramic_blue", "minai")
        profile = ((0, .084, "#235767"), (.048, .103, "#e2bf73"), (.073, .112, "#21636f"),
                   (.126, .147, "#2a8994"), (.265, .179, "#36a5ad"), (.395, .167, "#308a9c"),
                   (.474, .132, "#e7c17d"), (.495, .120, "#245268"), (.546, .076, "#3ba7ab"),
                   (.634, .073, "#e4bf74"), (.660, .099, "#4caeb2"), (.680, .099, "#2b7181"))
        for (y, radius, colour), (top, nr, _) in zip(profile, profile[1:]):
            glazed.cylinder((0, y, 0), radius, top - y, hex_rgb(colour), segments=20,
                            cap=False, top_radius=nr)
        glazed.cylinder((0, .68, 0), .081, .013, c("gold_light"), segments=20,
                        top_radius=.099)
        glazed.cylinder((0, .682, 0), .072, .014, c("night"), segments=20)
        # Cream petal tiles follow the belly taper without floating geometry.
        for step in range(12):
            a = math.tau * step / 12
            def at(angle, radius, y):
                return (math.cos(angle) * radius, y, math.sin(angle) * radius)
            normal = (math.cos(a), 0, math.sin(a))
            glazed.quad(at(a, .180, .265), at(a - .073, .175, .329),
                         at(a, .169, .394), at(a + .073, .175, .329), normal, c("ceramic"))
        return

    if kind == "samovar":
        metal = P("copper", "hammered")
        trim = P("gold", "trim")
        bakelite = P("wood_dark", "grips")
        for y, radius, height, tip in ((.056, .120, .059, .145), (.115, .145, .08, .194),
                                       (.195, .194, .22, .205), (.415, .205, .11, .140),
                                       (.525, .140, .038, .114)):
            metal.cylinder((0, y, 0), radius, height, c("copper"), segments=18,
                           cap=False, top_radius=tip)
        for y, radius, height, tip in ((0, .184, .057, .145), (.105, .146, .026, .156),
                                       (.205, .199, .024, .201), (.385, .206, .024, .207),
                                       (.529, .141, .039, .147), (.567, .147, .07, .112),
                                       (.637, .112, .08, .070), (.717, .070, .02, .072)):
            trim.cylinder((0, y, 0), radius, height, gold, segments=18, top_radius=tip)
        bakelite.sphere((0, .761, 0), .036, wood_dark, rings=4, segments=8)
        for sign in (-1, 1):
            trim.box((sign * .191, .344, 0), (.082, .027, .035), gold)
            trim.box((sign * .191, .262, 0), (.082, .027, .035), gold)
            bakelite.box((sign * .238, .301, 0), (.031, .105, .039), wood_dark)
        trim.box((0, .201, .216), (.054, .046, .112), gold)
        trim.cylinder((0, .148, .267), .026, .095, c("gold_light"), segments=10)
        bakelite.box((0, .253, .267), (.100, .028, .028), wood_dark)
        return

    def legs(width, depth, height=0.3, inset=0.08):
        for sx in (-1, 1):
            for sz in (-1, 1):
                P("wood", "wood").box((sx * (width / 2 - inset), height / 2, sz * (depth / 2 - inset)),
                                      (.06, height, .06), wood_dark)

    if kind.endswith("pot") or kind in ("clay_pot", "lotus_pot", "party_planter", "bus_planter"):
        body = ceramic
        P("ceramic", "ceramic").cylinder((0, 0, 0), .2, .12, body, segments=14, top_radius=.16)
        P("ceramic", "ceramic").cylinder((0, .1, 0), .16, .22, body, segments=14, top_radius=.22)
        P("leaf", "leaf").sphere((0, .48, 0), .22, leaf, rings=6, segments=9)
        P("rose", "rose").sphere((0, .58, .05), .09, c("rose"), rings=4, segments=7)
        P("rose", "rose").sphere((-.12, .5, -.06), .07, c("rose"), rings=4, segments=7)
    elif "fountain" in kind or kind == "bird_basin":
        P("tile_teal", "tile_teal").cylinder((0, 0, 0), .36, .26, c("tile_teal"), segments=16)
        P("tile_cream", "tile_cream").cylinder((0, .24, 0), .38, .06, c("tile_cream"), segments=16)
        P("water", "water").cylinder((0, .28, 0), .27, .03, c("water"), segments=14)
        if "fountain" in kind:
            P("tile_teal", "tile_teal").cylinder((0, .3, 0), .07, .42, c("tile_teal"), segments=10)
            P("water", "water").sphere((0, .78, 0), .12, c("water"), rings=5, segments=8)
    elif "bench" in kind or kind in ("pool_seat", "guest_cushion", "tea_house_chair", "chair", "music_chair",
                                     "tram_bench", "bus_bench", "orchard_bench", "pond_bench", "party_chair",
                                     "reading_chair"):
        seat_colour = c("carpet_red") if "bench" not in kind else wood_light
        P("wood", "wood").box((0, .42, 0), (.95, .09, .42), wood)
        P("wood", "wood").box((0, .68, -.2), (.95, .5, .07), wood_dark)
        P("cloth", "cloth").box((0, .47, .01), (.85, .04, .34), seat_colour)
        legs(.95, .42, .42)
    elif kind in ("floor_lamp", "porch_lantern", "pool_lamp", "path_lantern", "bus_lamp", "tram_lamp",
                  "pond_lamp", "copper_lamp", "mill_lamp", "craft_lamp", "music_lamp", "storage_lamp",
                  "desk_lamp", "bedside_lamp", "side_table_lamp", "wall_sconce", "ceiling_lamp", "vault_lamp"):
        if kind in ("ceiling_lamp",):
            P("gold", "gold").cylinder((0, .3, 0), .26, .18, gold, segments=12)
            P("glow", "glow").sphere((0, .28, 0), .1, c("glow"), rings=5, segments=8)
            return
        height = .95 if kind in ("floor_lamp", "porch_lantern", "path_lantern", "bus_lamp", "tram_lamp", "pond_lamp") else .55
        P("gold", "gold").cylinder((0, 0, 0), .14, .05, gold, segments=12)
        P("gold", "gold").cylinder((0, .05, 0), .03, height, gold, segments=8)
        P("glow", "glow").sphere((0, height + .06, 0), .13, c("glow"), rings=5, segments=9)
        P("gold", "gold").cylinder((0, height + .16, 0), .1, .1, gold, segments=10)
    elif kind in ("walnut_shelf", "manuscript_shelf", "small_bookcase", "storage_shelf", "tool_rack",
                  "craft_shelf", "music_shelf", "seed_tray", "sapling_rack"):
        height = 1.2 if kind not in ("seed_tray", "sapling_rack") else .55
        P("wood", "wood").box((0, height / 2, 0), (.95, height, .32), wood_dark)
        for level in range(4 if height > 1 else 2):
            y = .2 + level * (height - .3) / (4 if height > 1 else 2)
            P("wood_light", "wood_light").box((0, y, 0), (.88, .04, .28), wood_light)
            for item in range(4):
                x = -.33 + item * .22
                colour = (c("carpet_red"), c("carpet_blue"), gold, leaf)[item % 4]
                P("cloth", "cloth").box((x, y + .09, 0), (.11, .18, .2), colour)
    elif kind in ("writing_desk", "student_desk", "dough_table", "tea_table",
                  "wood_table", "music_table", "coffee_table", "side_table_lamp", "restore_table",
                  "workbench", "craft_bench", "garage_cabinet", "wardrobe", "bus_sign", "tram_sign",
                  "party_sign", "party_food_table", "party_table", "tea_house_table"):
        height = .75 if kind not in ("tea_table", "music_table", "coffee_table", "tea_house_table") else .5
        width = 1.15 if kind not in ("coffee_table",) else 1.0
        P("wood", "wood").box((0, height, 0), (width, .09, .7), wood)
        P("wood_light", "wood_light").box((0, height + .05, 0), (width - .08, .02, .62), wood_light)
        legs(width, .7, height)
        if kind == "student_desk" or kind == "writing_desk":
            P("gold", "gold").box((0, height + .1, -.18), (.3, .04, .2), gold)
        if kind == "party_food_table" or kind == "party_table" or kind == "tea_house_table":
            P("cloth", "cloth").box((0, height + .06, 0), (width - .1, .02, .6), cloth)
            P("gold", "gold").cylinder((-.2, height + .09, 0), .09, .12, gold, segments=10)
            P("ceramic", "ceramic").cylinder((.25, height + .09, 0), .07, .1, ceramic, segments=10)
    elif kind in ("sofa",):
        P("cloth", "cloth").box((0, .35, 0), (1.7, .4, .8), c("carpet_blue"))
        P("cloth", "cloth").box((0, .7, -.32), (1.7, .55, .2), c("carpet_blue"))
        P("carpet_red", "carpet_red").box((-.45, .62, .1), (.34, .18, .3), carpet)
        P("carpet_red", "carpet_red").box((.45, .62, .1), (.34, .18, .3), carpet)
        for sx in (-1, 1):
            P("cloth", "cloth").box((sx * .82, .5, 0), (.14, .5, .78), c("carpet_blue"))
    elif kind == "bed":
        P("wood", "wood").box((0, .35, 0), (1.7, .32, 2.1), wood_dark)
        P("cloth", "cloth").box((0, .55, 0), (1.6, .12, 2.0), cloth)
        P("carpet_red", "carpet_red").box((0, .62, .35), (1.5, .06, 1.2), carpet)
        P("cloth", "cloth").box((0, .68, -.75), (.6, .16, .35), cloth)
        P("wood", "wood").box((0, .9, -1.02), (1.75, 1.1, .12), wood)
    elif kind in ("television",):
        P("wood", "wood").box((0, .25, 0), (1.1, .5, .5), wood_dark)
        P("night", "night").box((0, .78, 0), (1.15, .68, .08), c("night"))
        P("glass", "glass").box((0, .78, .05), (1.05, .58, .02), c("glass"))
    elif kind == "mirror":
        P("wood", "wood").box((0, .7, 0), (.8, 1.4, .08), wood_dark)
        P("glass", "glass").box((0, .7, .05), (.66, 1.24, .02), c("glass"))
    elif kind == "loom":
        P("wood", "wood").box((0, .8, 0), (1.3, .12, .12), wood)
        P("wood", "wood").box((0, 1.45, 0), (1.3, .1, .1), wood)
        for sx in (-1, 1):
            P("wood", "wood").box((sx * .62, .8, 0), (.12, 1.6, .12), wood_dark)
        P("carpet_red", "carpet_red").box((0, .85, 0), (1.1, .9, .03), carpet)
        for i in range(5):
            P("carpet_cream", "carpet_cream").box((-.45 + i * .22, .85, .03), (.12, .85, .02), c("carpet_cream"))
    elif kind == "millstone":
        P("stone", "stone").cylinder((0, 0, 0), .62, .16, c("stone"), segments=18)
        P("stone_dark", "stone_dark").cylinder((0, .16, 0), .12, .5, c("stone_dark"), segments=10)
        P("wood", "wood").box((0, .66, 0), (.9, .08, .1), wood)
    elif kind == "kettle":
        P("copper", "copper").sphere((0, .14, 0), .15, c("copper"), rings=6, segments=9)
        P("copper", "copper").cylinder((0, .24, 0), .05, .1, c("copper"), segments=8)
        P("wood", "wood").box((.14, .16, 0), (.18, .03, .04), wood)
    elif kind == "tar":
        P("wood", "wood").sphere((0, .32, 0), .3, wood, rings=6, segments=10, squash=.85)
        P("wood_dark", "wood_dark").cylinder((0, .3, 0), .04, .8, wood_dark, segments=8)
        P("wood_dark", "wood_dark").box((0, .9, -.1), (.1, .1, .2), wood_dark)
    elif kind == "boat":
        P("wood", "wood").box((0, .16, 0), (1.2, .3, 2.4), wood)
        P("wood_light", "wood_light").box((0, .28, 0), (.9, .06, 2.1), wood_light)
        P("wood", "wood").box((0, .5, .9), (.8, .5, .1), wood_dark)
    elif kind == "dock":
        for i in range(6):
            P("wood", "wood").box((0, .12, -1.0 + i * .42), (1.4, .08, .36), wood_light if i % 2 else wood)
        for sz in (-1, 1):
            P("wood_dark", "wood_dark").cylinder((.55 * sz, 0, -1.0), .07, .9, wood_dark, segments=7)
    elif kind in ("canopy", "bus_canopy", "tram_canopy"):
        for sx in (-1, 1):
            P("metal", "metal").cylinder((sx * .85, 0, .7), .06, 2.0, c("metal"), segments=8)
        P("cloth", "cloth").box((0, 2.05, 0), (2.0, .08, 1.9), c("carpet_red") if kind == "canopy" else c("metal"))
    elif kind == "street_clock":
        P("metal", "metal").cylinder((0, 0, 0), .07, 1.7, c("metal"), segments=8)
        P("cream", "cream").cylinder((0, 1.7, 0), .26, .18, c("cream"), segments=14)
        P("ink", "ink").box((0, 1.8, .02), (.04, .16, .02), c("ink"))
    elif kind == "festoon":
        for i in range(5):
            x = -1.0 + i * .5
            P("glow", "glow").sphere((x, .18 - abs(x) * .06, 0), .05, c("glow"), rings=4, segments=6)
    elif kind == "toolbox":
        P("carpet_blue", "carpet_blue").box((0, .14, 0), (.6, .28, .34), c("carpet_blue"))
        P("metal", "metal").box((0, .3, 0), (.62, .04, .36), c("metal"))
        P("metal", "metal").box((0, .38, 0), (.2, .04, .04), c("metal"))
    elif kind in ("basket", "bread_basket", "fruit_basket", "seed_basket", "photo_box", "clay_bowl"):
        P("wood_light", "wood_light").cylinder((0, 0, 0), .26, .22, wood_light, segments=12, top_radius=.3)
        if kind == "fruit_basket":
            for i in range(4):
                a = math.tau * i / 4
                P("fruit", "fruit").sphere((math.cos(a) * .12, .26, math.sin(a) * .12), .08, c("fruit"), rings=4, segments=7)
        if kind == "bread_basket":
            for i in range(3):
                P("wood_light", "wood_light").sphere((-.12 + i * .12, .26, 0), .09, c("wood_light"), rings=4, segments=7, squash=.6)
    elif kind in ("floral_curtain",):
        P("rose", "rose").box((0, 1.2, 0), (.7, 2.0, .06), c("rose"))
        P("leaf", "leaf").box((-.2, 1.3, .04), (.12, .5, .03), leaf)
        P("leaf", "leaf").box((.2, .9, .04), (.12, .5, .03), leaf)
    elif kind == "letter_frame" or kind == "memoir_frame":
        P("wood", "wood").box((0, .3, 0), (.4, .55, .05), wood_dark)
        P("cream", "cream").box((0, .3, .03), (.3, .42, .02), c("cream"))
    elif kind == "teal_tile":
        P("tile_teal", "tile_teal").box((0, .02, 0), (.6, .04, .6), c("tile_teal"))
        P("tile_cream", "tile_cream").box((0, .045, 0), (.4, .02, .4), c("tile_cream"))
    elif kind in ("spice_rack", "mini_pond", "oil_jar"):
        if kind == "spice_rack":
            P("wood", "wood").box((0, .2, 0), (.7, .4, .22), wood)
            for i in range(3):
                P("copper", "copper").cylinder((-.22 + i * .22, .4, 0), .07, .12, c("copper"), segments=9)
        elif kind == "mini_pond":
            P("stone", "stone").cylinder((0, 0, 0), .6, .16, c("stone"), segments=16)
            P("water", "water").cylinder((0, .16, 0), .5, .03, c("water"), segments=14)
        else:
            P("copper", "copper").cylinder((0, 0, 0), .14, .34, c("copper"), segments=12, top_radius=.18)
            P("wood_light", "wood_light").cylinder((0, .34, 0), .06, .05, wood_light, segments=8)
    elif kind == "garage_door":
        P("wood", "wood").box((0, 1.0, 0), (1.7, 2.0, .1), wood)
        for i in range(5):
            P("wood_dark", "wood_dark").box((0, .3 + i * .35, .06), (1.6, .05, .03), wood_dark)
    elif kind in ("wardrobe", "garage_cabinet", "storage_chest", "document_chest", "fabric_chest"):
        height = 1.6 if kind == "wardrobe" else (1.4 if kind == "garage_cabinet" else .5)
        width = 1.0 if height > 1 else .85
        P("wood", "wood").box((0, height / 2, 0), (width, height, .5), wood)
        if height > 1:
            P("wood_dark", "wood_dark").box((0, height / 2, .26), (.06, height - .1, .02), wood_dark)
            P("gold", "gold").sphere((.12, height / 2, .27), .03, gold, rings=4, segments=6)
        else:
            P("gold", "gold").box((0, .3, .26), (.2, .08, .03), gold)
    elif kind in ("apple_sapling", "pomegranate_sapling"):
        P("wood_dark", "wood_dark").cylinder((0, 0, 0), .09, .9, wood_dark, segments=8)
        P("leaf", "leaf").sphere((0, 1.15, 0), .5, leaf, rings=7, segments=10)
        P("leaf_dark", "leaf_dark").sphere((.18, 1.3, .1), .3, c("leaf_dark"), rings=5, segments=8)
        for i in range(3):
            a = math.tau * i / 3
            P("fruit", "fruit").sphere((math.cos(a) * .3, 1.05, math.sin(a) * .3), .07, c("fruit"), rings=4, segments=6)
    elif kind == "bus_sign" or kind == "tram_sign":
        P("metal", "metal").cylinder((0, 0, 0), .06, 1.5, c("metal"), segments=8)
        P("carpet_blue", "carpet_blue").box((0, 1.7, 0), (.5, .6, .05), c("carpet_blue"))
        P("cream", "cream").box((0, 1.7, .03), (.4, .42, .02), c("cream"))
    else:
        # safe fallback: a carved crate so unknown kinds still read as furniture
        P("wood", "wood").box((0, .22, 0), (.55, .44, .55), wood)
        P("gold", "gold").box((0, .46, 0), (.4, .04, .4), gold)


def build_ground(out_path):
    """One large estate ground: paving lanes, garden beds and a perimeter wall."""
    scene = Scene()
    material_table(scene)
    c = lambda key: hex_rgb(PALETTE[key])
    kit = Kit(scene)
    P = kit.prim
    columns, rows, cell = (PASSAGES[key] for key in ("columns", "rows", "cell_size"))
    width, depth = columns * cell + 2.0, rows * cell + 2.0
    half_w, half_d = width / 2, depth / 2
    P("sand", "sand").box((0, -0.16, 0), (width, 0.2, depth), c("sand_dark"), top_color=c("sand"))
    # All six frontages and the four cross-passages are real stone ribbons.
    # Their dimensions come from the same specification as the walking graph.
    seam_w = PASSAGES["paving_width"]
    front_z = [(row - (rows - 2) / 2) * cell for row in range(rows)]
    side_x = [(col - (columns - 2) / 2) * cell for col in range(columns - 1)]
    left, right = -(columns - 1) * cell / 2, (columns - 1) * cell / 2

    def ribbon(cx, cz, length, horizontal):
        dims = (length, seam_w) if horizontal else (seam_w, length)
        P("stone_dark", "stone_dark").box((cx, -.04, cz), (dims[0], .10, dims[1]), c("passage_edge"), top_color=c("passage_edge"))
        n = round(length / .40)
        stride = length / n
        for i in range(n):
            offset = -length / 2 + (i + .5) * stride
            x, z = (cx + offset, cz) if horizontal else (cx, cz + offset)
            color = (.70,.59,.47) if horizontal else (.58,.48,.37)
            tint = tuple(v * (.92 + .022 * ((i * 7) % 6)) for v in color)
            tile = (stride - .018, seam_w - .075) if horizontal else (seam_w - .075, stride - .018)
            P("stone", "stone").plane((x, .014 if horizontal else .013, z), tile, tint)

    for z in front_z:
        ribbon(0, z, right - left + seam_w, True)
    for x in side_x:
        ribbon(x, (front_z[0] + front_z[-1]) / 2, front_z[-1] - front_z[0], False)
        for z in front_z:
            P("floor_tiles", "floor_tiles").plane((x,.018,z),(.46,.46),(.65,.48,.33))
            r = .105
            P("floor_tiles", "floor_tiles").quad((x-r,.020,z),(x,.020,z+r),(x+r,.020,z),(x,.020,z-r),(0,1,0),(.26,.39,.35))
    # Short thresholds bridge the original building slabs and the public path.
    throat = cell / 2 - ROOM_SIZE / 2
    for col, row in PASSAGES["occupied_cells"]:
        x, z = left + col * cell, front_z[row]
        P("stone", "stone").box((x, -.04, z - throat), (ENTRY_WIDTH, .10, throat * 2), c("passage_edge"))
        P("floor_tiles", "floor_tiles").plane((x, .017, z - throat), (ENTRY_WIDTH - .06, throat * 2), c("passage"))

    # A wider central approach visually connects the gate, terrace, courtyard,
    # hall and rear fountain. The lane crossings stay level and clear.
    for z, strip_depth, strip_width in ((9.20,.64,3.15),(4.60,.64,3.15),(0.0,.62,3.15),(-4.60,.75,2.32)):
        for i in range(12):
            x = (i-5.5) * strip_width/12
            trim = i in (0,11)
            tone = .86 + (i*7%5)*.032
            tint = (.33,.42,.34) if trim else (.76*tone,.64*tone,.49*tone)
            P("floor_tiles", "floor_tiles").plane((x,.024,z),(strip_width/12-.014,strip_depth),tint)
    # The rear arch opens into a patterned gallery beneath an open pergola.
    # No vertical posts stand on the walking grid.
    for row in range(4):
        for col in range(7):
            x = (col - 3) * .32
            z = -5.76 + row*.32
            edge = col in (0,6)
            tint = (.30,.42,.37) if edge else (.64 + .019*((col+row)%3),.47,.34)
            P("floor_tiles", "floor_tiles").plane((x,.026,z),(.312,.312),tint)
    for side in (-1, 1):
        for z in (-5.85,-5.02):
            x = side*1.25
            P("stone", "stone").box((x,.073,z),(.24,.146,.24),(.64,.53,.40))
            P("wood_dark", "wood_dark").box((x,.82,z),(.087,1.52,.087),(.35,.21,.13))
            P("wood_light", "wood_light").box((x,1.58,z),(.145,.097,.145),(.47,.31,.19))
        P("wood_dark", "wood_dark").box((side*1.25,1.64,-5.435),(.10,.085,1.19),(.32,.19,.12))
    for j in range(5):
        P("wood", "wood").box((0,1.70,-5.91+j*.237),(2.74,.048,.083),(.38,.25,.16))

    # Set the southern planting behind the last public passage.
    hedge_z = [-half_d + .9, half_d - .36]
    for z in hedge_z:
        P("leaf", "leaf").box((0, .01, z), (width - 2.2, .06, .40), c("leaf"))
    for sign in (-1, 1):
        P("leaf", "leaf").box((sign * (half_w - .9), .01, 0), (.7, .06, depth - 2.2), c("leaf"))
    for i in range(14):
        x = -width / 2 + 2.0 + i * (width - 4.0) / 13.0
        for z in hedge_z:
            P("leaf_dark", "leaf_dark").sphere((x, .28, z), .25, c("leaf_dark"), rings=5, segments=8)
    for i in range(16):
        z = -depth / 2 + 2.0 + i * (depth - 4.0) / 15.0
        for sign in (-1, 1):
            P("leaf_dark", "leaf_dark").sphere((sign * (half_w - .9), .28, z), .32, c("leaf_dark"), rings=5, segments=8)
    # Eight-sided howz in the only free central cell of the grid: districts are
    # dense, so the water basin has to own a whole 4.6 cell instead of the origin.
    howz = (0.0, -7.46)
    # A stone forecourt around the shared howz breaks up the parcel pattern.
    P("stone", "stone").plane((0, .009, -6.9), (4.02, 4.0), (.72,.61,.49))
    for k in range(8):
        a = math.tau*k/8
        x, z = math.cos(a)*1.76, howz[1]+math.sin(a)*1.76
        P("floor_tiles", "floor_tiles").plane((x,.019,z),(.23,.23),(.40,.27,.22))
    # Layered discs, each clearly above the one below: a solid teal cylinder with a
    # water disc 1 cm higher z-fights and renders as a black hole.
    courtyard_basin(kit, c, howz, 1.30, monument=True)
    # Broad west parterre is part of the courtyard, not another square room.
    paving = P("floor_tiles", "floor_tiles")
    for col in range(11):
        for row in range(10):
            x = -6.56 + col*.399
            z = 5.13 + row*.394
            if (col < 2 or col > 8) and (row < 2 or row > 7):
                continue
            tint = (.60,.52,.36) if row in (0,9) else (.66 + .022*((col*7+row)%4),.56,.43)
            paving.plane((x,.018,z),(.386,.382),tint)
    for z in (5.72, 8.04):
        P("stone", "stone").cylinder((-4.64,.019,z),.73,.064,(.67,.56,.42),segments=8)
        P("leaf_dark", "leaf_dark").cylinder((-4.64,.079,z),.65,.018,(.25,.33,.19),segments=8)
    for i in range(5):
        x = -2.54 + i*.12
        paving.plane((x,.023,6.90),(.114,1.26),(.72,.60,.44))
    # Low planting in the unused cells gives the connecting lanes definition.
    occupied = {tuple(cell_pos) for cell_pos in PASSAGES["occupied_cells"]}
    for row in range(rows):
        for col in range(columns):
            if (col, row) in occupied or (col, row) in ((2, 1), (1, 4), (0, rows - 1)):
                continue  # existing basin and the western rill
            x, z = left + col * cell, front_z[row] - cell / 2
            for sign in (-1, 1):
                P("leaf", "leaf").box((x, .01, z + sign * 1.38), (3.1, .13, .22), c("leaf_dark"), top_color=c("leaf"))
                P("leaf", "leaf").box((x + sign * 1.44, .01, z), (.23, .13, 2.7), c("leaf_dark"), top_color=c("leaf"))
            P("leaf_dark", "leaf_dark").plane((x, .012, z), (2.68, 2.49), (.24, .27, .12))
    # A rill in the unbuilt southwest parcel, clear of the walking lanes.
    P("tile_teal", "tile_teal").box((left, .008, front_z[-1] - cell/2), (.65, .1, 3.1), c("tile_teal"))
    P("water", "water").box((left, .01, front_z[-1] - cell/2), (.45, .1, 2.9), c("water"))
    # North and west form the enclosure. South/east are a low cutaway wall,
    # expressed as a garden balustrade so the foreground stays visible.
    for sign in (-1, 1):
        across_z = sign * half_d
        along_x = sign * half_w
        height = 1.58 if sign < 0 else .30
        wall = P("plaster_warm", "plaster_warm")
        cap = P("stone", "stone")
        spans = [(0,width)] if sign < 0 else [(-(half_w+1.18)/2,half_w-1.18), ((half_w+1.18)/2,half_w-1.18)]
        for x, span in spans:
            wall.box((x,height/2,across_z),(span,height,.34),(.65,.48,.34),top_color=(.78,.65,.49))
            cap.box((x,height,across_z),(span,.083,.46),(.69,.56,.42))
        wall.box((along_x,height/2,0),(.34,height,depth),(.64,.48,.35),top_color=(.78,.65,.49))
        cap.box((along_x,height,0),(.46,.083,depth),(.69,.56,.42))
        if sign > 0:
            for i in range(1, int(width/1.26)):
                x = -(width/2) + i*1.26
                if abs(x) > 1.27:
                    cap.box((x,.43,across_z),(.21,.32,.38),(.76,.63,.48))
            for i in range(1, int(depth/1.26)):
                cap.box((along_x,.43,-depth/2+i*1.26),(.38,.32,.21),(.76,.63,.48))
    # Open entry, lit gateposts and a broad connecting fan of limestone pavers.
    for sign in (-1,1):
        x = sign * 1.16
        P("stone", "stone").box((x,.24,half_d),(.50,.48,.53),(.61,.47,.35))
        P("plaster", "plaster").box((x,1.10,half_d),(.42,1.62,.45),(.73,.55,.39))
        P("tile_teal", "tile_teal").box((x,1.83,half_d),(.56,.16,.56),(.16,.39,.37))
        P("stone", "stone").box((x,1.96,half_d),(.53,.10,.54),(.85,.69,.48))
        P("tile_teal", "tile_teal").dome((x,2.00,half_d),.26,(.16,.41,.39),segments=12,rings=5)
        for k in range(6):
            offset = .07 + k * .093
            P("wood_dark", "wood_dark").box((x - sign*offset,.75,half_d+.025),(.026,1.05-k*.046,.035),(.34,.20,.11))
        P("wood_dark", "wood_dark").box((x-sign*.32,.38,half_d+.025),(.65,.069,.061),(.34,.20,.11))
    for row in range(10):
        for col in range(7):
            x = (col - 3) * .32
            z = half_d + (row - 4.5) * .24
            if row < 8 and col in (0,6):
                tint = (.48,.34,.27)
            else:
                tint = (.68 + (row*3+col)%4*.027,.55,.43)
            P("stone", "stone").plane((x,.021,z),(.311,.232),tint)
    # lanterns along the central channel
    for z in (-8.0, -4.0, 4.0, 8.0):
        for x in (-1.1, 1.1):
            P("gold", "gold").cylinder((x, 0, z), 0.12, 0.5, c("gold"), segments=8)
            P("glow", "glow").sphere((x, 0.6, z), 0.16, c("glow"), rings=5, segments=8)
    kit.flush("estate_ground")
    return write_glb(scene, out_path)


def build_architecture(out_path):
    scene = Scene()
    material_table(scene)
    for index, spec in enumerate(DISTRICTS):
        kit = Kit(scene)
        node = scene.node("district_%02d_%s" % (index, spec["name"]), translation=(0, 0, 0))
        build_district(kit, index, spec)
        kit.flush("district_%02d" % index, node=node)
    return write_glb(scene, out_path)


def build_props(out_path):
    scene = Scene()
    material_table(scene)
    for index, (kind, label, height, footprint) in enumerate(PROPS):
        kit = Kit(scene)
        node = scene.node("prop_%03d_%s" % (index, kind))
        build_prop(kit, index, kind)
        kit.flush("prop_%03d" % index, node=node)
    return write_glb(scene, out_path)


def export_prop_manifest(path):
    """Prop index -> height/footprint in the same units the GLB uses."""
    import json
    manifest = {}
    for index, (kind, label, height, footprint) in enumerate(PROPS):
        manifest[str(index)] = {"kind": kind, "name": label, "height": height, "footprint": footprint}
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=1)
    return len(manifest)


if __name__ == "__main__":
    import pathlib
    import sys
    root = pathlib.Path(__file__).resolve().parents[1] / "assets" / "3d"
    root.mkdir(parents=True, exist_ok=True)
    print("ground:", build_ground(root / "estate-ground.glb"), "bytes")
    print("districts:", build_architecture(root / "estate-districts.glb"), "bytes")
    print("props:", build_props(root / "estate-props.glb"), "bytes")
    print("prop manifest:", export_prop_manifest(root / "estate-props.json"), "entries")
