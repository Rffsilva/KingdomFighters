"""Generates the item icons (docs/design/art-style.md, Item icons): each
weapon and armor piece is rendered again from its low-poly model
(tools/lowpoly/), alone, tilted like an item on a shelf, and fitted in a
square. The game draws the frame, the rarity, the tier mark and the +level
around it (scripts/game/item_icon.gd), so the icon itself is only the item.

    python3 tools/gen_item_icons.py              # every icon
    python3 tools/gen_item_icons.py weapons armor ...   # only these groups
    python3 tools/gen_item_icons.py club fur_mantle ... # only these ids

Groups: weapons (art/icons/weapons/<weapon id>.png), armor
(art/icons/armor/<art folder>.png, one per piece in tools/lowpoly/armor.py),
skills (art/icons/skills/<shape>.png: the glyph of each effect shape in
tools/lowpoly/skill_glyphs.py, in greys the game recolors by element),
menu (art/icons/menu/<entry>.png: the
main menu's emblems, tools/lowpoly/menu_glyphs.py), loot (art/icons/loot/:
jewels, potions and the gold coin), status (art/icons/status/<status id>.png:
greys recolored by the status's element), cards (art/icons/cards/<key>.png:
Survivor run-level card glyphs, tools/lowpoly/card_glyphs.py, greys the game
recolors), castle (art/icons/castle/<id>.png: the goods, the eight buildings as their grown table
pieces and the oath mark, tools/lowpoly/castle_table.py) and slots (art/icons/slots/<slot>.png: white silhouettes the game draws,
dimmed, in an empty equipment slot).
"""
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "lowpoly"))

from PIL import Image  # noqa: E402

import armor  # noqa: E402
import card_glyphs  # noqa: E402
import node_glyphs  # noqa: E402
import castle_table  # noqa: E402
import loot_glyphs  # noqa: E402
import menu_glyphs  # noqa: E402
import skill_glyphs  # noqa: E402
import mesh as M  # noqa: E402
import weapons as W  # noqa: E402
import tier_weapons as TW  # noqa: E402

ICONS = Path(__file__).resolve().parent.parent / "art" / "icons"
# The icon files' side and the margin left around the item, in px.
SIZE = 96
PAD = 7
# How a weapon is turned: its head to the upper right.
WEAPON_TURN = -135
# How an armor piece is turned to show its front and side (degrees of yaw).
ARMOR_YAW = 28
# Whips: a handle and a curled lash (flails, W.HEADS, hang a chain and a head).
WHIPS = ("penitent_lash", "hierophant_scourge", "pontiff_sunlash", "rope_scourge")
# How a glove (an arm piece) is laid: tipped over, hand to the lower right.
GLOVE_TURN = -40
GLOVE_YAW = 30


def tight(mesh, yaw=0.0, flat=False, margin=2.0):
    """`mesh` rendered on a canvas that fits it exactly."""
    m = mesh.rot("z", -yaw) if yaw else mesh
    t = m.tris.reshape(-1, 3)
    tilt = 0.0 if flat else M.DEPTH
    sx, sy = t[:, 0], t[:, 1] * tilt - t[:, 2]
    size = (sx.max() - sx.min() + 2 * margin, sy.max() - sy.min() + 2 * margin)
    return M.render(mesh, size, (-sx.min() + margin, -sy.min() + margin), yaw=yaw, flat=flat)


def fit(img, size=SIZE, pad=PAD):
    """`img` cropped to its pixels and scaled to fit the square icon."""
    img = img.crop(img.getbbox())
    k = (size - 2 * pad) / max(img.size)
    img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(img, ((size - img.width) // 2, (size - img.height) // 2))
    return out


def save(img, *parts):
    path = ICONS.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


# A glove icon shows the forearm and fist only, as a pair (art review 2026-11-10: a whole sleeve read as a
# tube): triangles above this height on the arm are left out, and the second glove stands this far beside.
GLOVE_CUT_Z = -8.0
GLOVE_PAIR_GAP = 10.5


def glove_icon(m):
    keep = m.tris[:, :, 2].max(axis=1) <= GLOVE_CUT_Z + 2.0
    if keep.sum() >= 8:
        m = M.Mesh(m.tris[keep], m.cols[keep], m.glow[keep], m.hold[keep])
    # Fists up, side by side, the second a little behind.
    one = m.rot("x", 180).rot("z", 20)
    pair = one.move(-GLOVE_PAIR_GAP / 2, 0, 0) + one.move(GLOVE_PAIR_GAP / 2, -3.0, 1.5)
    return fit(tight(pair, yaw=GLOVE_YAW))


# --- Weapons ---

def hung(name, handle):
    """A flail or a whip hangs from its handle: a few chain links and its head
    (W.HEADS), or a curled lash."""
    low = handle.tris[:, :, 2].min()
    if name in W.HEADS:
        pts = [(0, 0, low), (3, 0, low - 7), (9, 0, low - 14), (13, 0, low - 22)]
        return handle + M.tube(pts, [1.2] * 4, 5, W.IRON) + W.HEADS[name][0]().move(13, 0, low - 31)
    pts = [(0, 0, low), (4, 0, low - 8), (2, 0, low - 17), (-5, 0, low - 24), (-9, 0, low - 31), (-4, 0, low - 36)]
    return handle + M.tube(pts, [1.5, 1.4, 1.2, 1.0, 0.8, 0.5], 5, W.LEATHER)


def shield_looks():
    """Weapon id -> its shield look, read from the weapon data (`shield = true`, `shield_look`)."""
    out = {}
    for path in (ICONS.parent.parent / "data" / "weapons").glob("*/*.tres"):
        text = path.read_text()
        if "\nshield = true" not in text:
            continue
        for line in text.splitlines():
            if line.startswith("shield_look = &"):
                out[path.stem] = line.split('"')[1]
    return out


SHIELD_LOOKS = shield_looks()
# A shield weapon's icon: the shield behind the weapon (trinity step 4b), the shield this part of the square.
SHIELD_BEHIND = 0.80


def shield_behind(img, look):
    """`img` (a weapon's icon) with its shield look drawn behind it, low and to the left."""
    shield = fit(tight(W.WEAPONS[look][0]().rot("z", 10), flat=True), size=round(SIZE * SHIELD_BEHIND), pad=2)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.alpha_composite(shield, (0, SIZE - shield.height))
    out.alpha_composite(img)
    return out


def weapon_icon(name):
    img = _weapon_icon(name)
    if name in SHIELD_LOOKS and SHIELD_LOOKS[name] in W.WEAPONS:
        img = shield_behind(img, SHIELD_LOOKS[name])
    return img


def _weapon_icon(name):
    if name in W.GLOVES:
        return glove_icon(W.GLOVES[name]())
    m = W.WEAPONS[name][0]()
    if name in W.SHIELDS:
        return fit(tight(m.rot("z", 10), flat=True))
    if name in W.BOOKS:
        return fit(tight(m.rot("z", 8), flat=True))
    if name in W.HEADS or name in WHIPS:
        m = hung(name, m)
    return fit(tight(m.rot("y", WEAPON_TURN), flat=True))


# Archetype icons that are not their weapon's (art/icons/archetypes/<archetype id>.png):
# archetype id -> model function in tier_weapons (the Ranger's bow is a real weapon, see
# ArchetypeData.icon_weapon).
ARCHETYPE_MODELS = {"assassin": "crystal_knife"}


def _archetype_job(key):
    save(fit(tight(getattr(TW, ARCHETYPE_MODELS[key])().rot("y", WEAPON_TURN), flat=True)), "archetypes", key + ".png")


def _weapon_job(name):
    save(weapon_icon(name), "weapons", name + ".png")


# --- Armor ---

def armor_icon(slot, fn):
    if slot == "pants":
        return fit(tight(fn(0), yaw=ARMOR_YAW))
    if slot == "gloves":
        return glove_icon(fn())
    return fit(tight(fn(), yaw=ARMOR_YAW))


def _armor_job(folder, slot, name):
    save(armor_icon(slot, armor._fn(name)), "armor", folder + ".png")


# --- Skills ---

def _mark_job(key):
    save(fit(tight(skill_glyphs.MARKS[key](), flat=True), pad=1), "skills", "marks", key + ".png")


def _glyph_job(key):
    save(fit(tight(skill_glyphs.GLYPHS[key](), flat=True)), "skills", key + ".png")


# --- Loot and statuses ---

def _loot_job(key):
    kind, name = key.split("_", 1)
    model = {"jewel": lambda: loot_glyphs.jewel(loot_glyphs.JEWELS[name]),
             "potion": lambda: loot_glyphs.potion(loot_glyphs.POTIONS[name]),
             "gold": loot_glyphs.coin}[kind]()
    save(fit(tight(model, flat=True)), "loot", key + ".png")


def loot_keys():
    return (["jewel_" + k for k in loot_glyphs.JEWELS] + ["potion_" + k for k in loot_glyphs.POTIONS] + ["gold_coin"])


def _menu_job(key):
    save(fit(tight(menu_glyphs.MENU_GLYPHS[key](), flat=True)), "menu", key + ".png")


def _card_job(key):
    save(fit(tight(card_glyphs.CARD_GLYPHS[key](), flat=True)), "cards", key + ".png")


def _node_job(key):
    save(fit(tight(node_glyphs.NODE_GLYPHS[key](), flat=True)), "nodes", key + ".png")


def castle_keys():
    return list(castle_table.GOODS) + list(castle_table.IDS) + list(castle_table.OUT_IDS) + ["oath"]


def _castle_job(key):
    """Goods and buildings stand in the world, so they are seen tilted like the table, not flat like a glyph."""
    if key in castle_table.GOODS:
        model = castle_table.good_icon(key)
    elif key == "oath":
        model = castle_table.oath_mark()
    elif key in castle_table.OUT_IDS:
        model = castle_table.out_icon(key)
    else:
        model = castle_table.icon(key)
    save(fit(tight(model)), "castle", key + ".png")


def _status_job(key):
    save(fit(tight(loot_glyphs.STATUS_GLYPHS[key](), flat=True)), "status", key + ".png")


# --- Slots ---

# The silhouette of each equipment slot, from the icon of a typical item.
SLOT_MODELS = {"main_hand": ("weapons", "club"), "helm": ("armor", "leather_cap"), "gloves": ("armor", "leather_gloves"),
               "chest": ("armor", "leather_jerkin"), "pants": ("armor", "leather_trousers")}


def _slot_job(slot):
    kind, name = SLOT_MODELS[slot]
    img = Image.open(ICONS / kind / (name + ".png")).convert("RGBA")
    white = Image.new("RGBA", img.size, (255, 255, 255, 255))
    white.putalpha(img.getchannel("A"))
    save(white, "slots", slot + ".png")


def pieces():
    """Every armor piece: {art folder: (slot, model function name)}."""
    out = {}
    for slots in armor.SETS.values():
        for slot, (folder, fn) in slots.items():
            out[folder] = (slot, fn.__name__)
    return out


def jobs(groups):
    every = not groups
    # uniques / uniques_<family> / uniques_weapons: the boss uniques' own pieces and weapons (unique_armor.py).
    import weapons  # noqa: F401 (loads unique_weapons in its place)
    import unique_armor
    import unique_weapons
    groups = list(groups)
    for g in list(groups):
        groups += [u for s in unique_armor.groups(g) for u, _ in armor.SETS[s].values()]
        if g in ("uniques", "uniques_weapons"):
            groups += list(unique_weapons.WEAPONS)
    ids = [g for g in groups if g not in ("archetypes", "weapons", "armor", "slots", "skills", "loot", "status", "menu", "cards", "nodes", "castle")]
    out = []
    for name in list(W.WEAPONS) + list(W.GLOVES):
        if every or "weapons" in groups or name in ids:
            out.append((_weapon_job, (name,)))
    for key in ARCHETYPE_MODELS:
        if every or "archetypes" in groups or key in ids:
            out.append((_archetype_job, (key,)))
    for folder, (slot, name) in pieces().items():
        if every or "armor" in groups or folder in ids:
            out.append((_armor_job, (folder, slot, name)))
    for key in skill_glyphs.GLYPHS:
        if every or "skills" in groups or key in ids:
            out.append((_glyph_job, (key,)))
    for key in skill_glyphs.MARKS:
        if every or "skills" in groups or key in ids:
            out.append((_mark_job, (key,)))
    for key in loot_keys():
        if every or "loot" in groups or key in ids:
            out.append((_loot_job, (key,)))
    for key in menu_glyphs.MENU_GLYPHS:
        if every or "menu" in groups or key in ids:
            out.append((_menu_job, (key,)))
    for key in loot_glyphs.STATUS_GLYPHS:
        if every or "status" in groups or key in ids:
            out.append((_status_job, (key,)))
    for key in card_glyphs.CARD_GLYPHS:
        if every or "cards" in groups or key in ids:
            out.append((_card_job, (key,)))
    for key in node_glyphs.NODE_GLYPHS:
        if every or "nodes" in groups:
            out.append((_node_job, (key,)))
    for key in castle_keys():
        if every or "castle" in groups or key in ids:
            out.append((_castle_job, (key,)))
    return out


def slot_jobs(groups):
    """After the icons they are made from."""
    return [(_slot_job, (slot,)) for slot in SLOT_MODELS if not groups or "slots" in groups]


def _run(job):
    fn, args = job
    fn(*args)


def main(groups):
    todo = jobs(groups)
    with Pool() as pool:
        pool.map(_run, todo, chunksize=1)
    for job in slot_jobs(groups):
        _run(job)
    print("rendered %d icons" % (len(todo) + len(slot_jobs(groups))))


if __name__ == "__main__":
    main(sys.argv[1:])
