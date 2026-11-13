"""Generates the sprite art in the low-poly style (docs/design/art-style.md):
every part is a small 3D model (tools/lowpoly/) rendered flat-shaded from
each drawn direction, so fighters, armor and weapons all come out faceted.

    python3 tools/gen_lowpoly_art.py            # everything
    python3 tools/gen_lowpoly_art.py base warlord ...   # only these groups

Groups: base (the base human, and the faces and hair styles of the character
creator, lowpoly/looks.py), hair (only the hair styles), goblin (the goblin's head, lowpoly/goblin.py), orc, troll, demon and dragonkin (their heads, lowpoly/race_heads.py), skeleton (the skeleton's bones and its pile, lowpoly/skeleton.py), one per armor set (see lowpoly/armor.py) and
weapons (see lowpoly/weapons.py). The file names, canvas sizes and anchors
are the contract with the game (art/human/rig.tres).
"""
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "lowpoly"))

import human as H  # noqa: E402
import goblin  # noqa: E402
import race_heads  # noqa: E402
import race_bodies  # noqa: E402
import armor  # noqa: E402
import troll_boss_bodies  # noqa: E402,F401  (adds the troll bosses to race_bodies.BODIES)
import boss_bodies  # noqa: E402,F401  (adds every other boss's body to race_bodies.BODIES)
import skeleton  # noqa: E402
import looks  # noqa: E402
import fighter_looks  # noqa: E402
from mesh import YAW, render, render_overlay, render_split  # noqa: E402

ART = Path(__file__).resolve().parent.parent / "art"


def standing():
    """The base parts, standing, for holdouts."""
    return {"legs": H.base_legs(0), "body": H.base_body(), "head": H.base_head(bald=True)}


ANCHOR_Z = {"legs": 0, "body": H.HIP_Z, "head": H.NECK_Z, "hair": H.NECK_Z}
SEXES = ["male", "female"]
FACES = 10
HAIRS = 10
FACIAL_HAIR = 10
JEWELRY = 11
MARKINGS = 5
# How much wider and deeper than modeled each part is drawn (the user,
# 2026-10-22: "make them 30% more bulkier", then "50% up from the original"); heights are unchanged. The rig's
# shoulder_half_width matches H.SHOULDER_X * BULK["body"].
BULK = {"legs": 1.5, "body": H.BODY_BULK, "head": 1.0, "hair": 1.0, "arm": 1.5}


def bulk(name, mesh):
    k = BULK[name]
    return mesh.scale(k, k, 1.0)
SIZE = {"legs": H.LEGS, "body": H.BODY, "head": H.HEAD, "hair": H.HAIR_CANVAS}


def _full(part, mesh, holds):
    z = ANCHOR_Z[part]
    holds = holds if holds is not None else standing()
    full = bulk(part, mesh).move(0, 0, -z)
    for name, other in holds.items():
        if other is not None:
            full = full + bulk("head" if name == "hair" else name, other).move(0, 0, -z).holdout()
    return full


def _canvas(part, grow):
    """The canvas of `part` and where its anchor lies on it; `grow` (extra width, extra height) widens it about
    the same anchor, for a piece that reaches past the part's canvas (a god's wings: armor.WIDE). The game draws
    a part by its bottom center, so a grown canvas needs nothing from it; a third number grows it below the anchor
    too, which the game adds to the part's drop (a unit's ground_drop in data/boss_builds.json)."""
    w, h, drop = SIZE[part]
    below = 0
    if grow:
        w, h = w + grow[0], h + grow[1]
        below = grow[2] if len(grow) > 2 else 0
    return (w, h + below), (w / 2, h - drop)


def render_part(part, mesh, d, holds=None, force=False, outline=True, grow=None):
    """Renders `mesh` as the `part` canvas facing `d`, hidden where the
    other base parts (standing, or `holds`) are in front of it. Returns
    {suffix: image}: skin goes on a layer of its own (mesh.render_split)."""
    size, anchor = _canvas(part, grow)
    return render_split(_full(part, mesh, holds), size, anchor, H.TINTS, YAW[d], force=force,
                        **({} if outline else {"outline": 0}))


def render_dye(part, mesh, d, keys, holds=None, grow=None):
    """The dyeable parts of an armor piece (armor.DYES), to draw tinted over
    it: <file>_dye.png."""
    size, anchor = _canvas(part, grow)
    return render_overlay(_full(part, mesh, holds), size, anchor, keys, YAW[d])


def render_arm_dye(mesh, keys):
    w, h, _ = H.ARM
    return render_overlay(bulk("arm", mesh), (w, h), (w / 2, 2), keys, flat=True)


def render_arm(mesh):
    w, h, _ = H.ARM
    return render_split(bulk("arm", mesh), (w, h), (w / 2, 2), H.TINTS, flat=True)


def save(layers, *parts):
    """Saves each layer of `layers` ({suffix: image}, or one image) as the
    file `parts`, with the suffix before .png; an empty layer is left out
    (and an old file of that name removed)."""
    if not isinstance(layers, dict):
        layers = {"": layers}
    path = ART.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    for suffix in ("", "_ink", "_dye") + tuple(t[0] for t in H.TINTS):
        out = path.with_name(path.stem + suffix + path.suffix)
        img = layers.get(suffix)
        if img is None or img.getbbox() is None:
            if out.exists():
                out.unlink()
                imp = out.with_name(out.name + ".import")
                if imp.exists():
                    imp.unlink()
            continue
        img.save(out)


# --- Jobs: each is (group, function, args); run in parallel ---

def job_base_legs(d, frame):
    s = standing()
    s["legs"] = None
    save(render_part("legs", H.base_legs(frame), d, s), "human", "base", "legs_%s_%d.png" % (d, frame))


def job_base_body(sex, d):
    s = standing()
    s["body"] = None
    save(render_part("body", H.base_body(sex), d, s), "human", SEXES[sex], "body_%s.png" % d)


def job_face(sex, face, d):
    s = standing()
    s["head"] = None
    s["body"] = H.base_body(sex)
    save(render_part("head", looks.face_mesh(sex, face), d, s, force=True), "human", SEXES[sex],
         "head_%d_%s.png" % (face, d))


def job_overlay(kind, sex, index, d):
    """Facial hair (men) or a marking, over the face (face 0's skull hides
    what is behind the head)."""
    mesh = {"beard": looks.facial_hair_mesh, "jewel": looks.jewelry_mesh, "mark": looks.marking_mesh}[kind](index)
    if mesh is None:
        return
    s = standing()
    s["head"] = looks.face_mesh(sex, 0)
    s["body"] = H.base_body(sex)
    # Markings are painted on the skin: no outline of their own.
    save(render_part("head", mesh, d, s, force=True, outline=kind != "mark"), "human", SEXES[sex],
         "%s_%d_%s.png" % (kind, index, d))


def job_hair(sex, style, d):
    mesh = looks.hair_mesh(sex, style)
    if mesh is None:
        return
    s = standing()
    s["head"] = looks.face_mesh(sex, 0)
    s["body"] = H.base_body(sex)
    save(render_part("hair", mesh, d, s, force=True), "human", SEXES[sex], "hair_%d_%s.png" % (style, d))


def job_goblin(d):
    """The goblin's head and its tuft of hair (art/human/goblin/): the body,
    arms and legs are the human ones."""
    s = standing()
    s["head"] = None
    s["body"] = H.base_body(0)
    save(render_part("head", goblin.head_mesh(), d, s, force=True), "human", "goblin", "head_0_%s.png" % d)
    s["head"] = goblin.head_mesh()
    save(render_part("hair", goblin.hair_mesh(), d, s, force=True), "human", "goblin", "hair_0_%s.png" % d)


def job_race_head(race, d):
    """A race's head and hair piece (art/human/<race>/, lowpoly/race_heads.py), made like the goblin's."""
    head, hair = race_heads.HEADS[race]
    s = standing()
    s["head"] = None
    s["body"] = H.base_body(0)
    save(render_part("head", head(), d, s, force=True), "human", race, "head_0_%s.png" % d)
    s["head"] = head()
    save(render_part("hair", hair(), d, s, force=True), "human", race, "hair_0_%s.png" % d)


def _race_meshes(race):
    if race == "goblin":
        return goblin.head_mesh, goblin.hair_mesh
    if race == "skeleton":
        return skeleton.head_mesh, skeleton.hair_mesh
    return race_heads.HEADS[race]


def job_fighter_look(race, n, fid, d):
    """A named race Fighter's head and hair (art/human/<race>/head_<n>, hair_<n>,
    lowpoly/fighter_looks.py): the race's head with something of its own on it."""
    head, hair = _race_meshes(race)
    extra, own_hair = fighter_looks.build(fid)
    s = standing()
    s["head"] = None
    s["body"] = H.base_body(0)
    full = head() + extra
    save(render_part("head", full, d, s, force=True), "human", race, "head_%d_%s.png" % (n, d))
    if own_hair is not None:
        s["head"] = full
        save(render_part("hair", own_hair, d, s, force=True), "human", race, "hair_%d_%s.png" % (n, d))


def fighter_jobs():
    return [(job_fighter_look, (race, n, fid, d)) for fid, race, n in fighter_looks.roster() for d in H.DIRS]


def job_base_arm():
    save(render_arm(H.base_arm()), "human", "base", "arm.png")


def base_jobs():
    jobs = [(job_base_arm, ())]
    for d in H.DIRS:
        for sex in range(len(SEXES)):
            jobs.append((job_base_body, (sex, d)))
            jobs += [(job_face, (sex, i, d)) for i in range(FACES)]
            jobs += [(job_hair, (sex, i, d)) for i in range(HAIRS)]
            jobs += [(job_overlay, ("mark", sex, i, d)) for i in range(MARKINGS)]
        jobs += [(job_overlay, ("beard", 0, i, d)) for i in range(FACIAL_HAIR)]
        jobs += [(job_overlay, ("jewel", 1, i, d)) for i in range(JEWELRY)]
        for f in range(H.WALK_FRAMES + 1):
            jobs.append((job_base_legs, (d, f)))
    return jobs


def new_look_jobs():
    """Only the faces, facial hair and jewelry added after the first ten faces."""
    jobs = []
    for d in H.DIRS:
        for sex in range(len(SEXES)):
            jobs += [(job_face, (sex, i, d)) for i in range(5, FACES)]
        jobs += [(job_overlay, ("beard", 0, i, d)) for i in range(5, FACIAL_HAIR)]
        jobs += [(job_overlay, ("jewel", 1, i, d)) for i in range(JEWELRY)]
    return jobs


def hair_jobs():
    return [(job_hair, (sex, i, d)) for d in H.DIRS for sex in range(len(SEXES)) for i in range(HAIRS)]


def goblin_jobs():
    return [(job_goblin, (d,)) for d in H.DIRS]


def job_race_body(race, d):
    """A race's torso (art/human/<race>/, lowpoly/race_bodies.py), drawn in place of the humans'."""
    s = standing()
    s["body"] = None
    save(render_part("body", race_bodies.BODIES[race][0](), d, s, force=True), "human", race, "body_%s.png" % d)


def job_race_arm(race):
    w, h, _ = H.ARM
    save(render_split(bulk("arm", race_bodies.BODIES[race][1]()), (w, h), (w / 2, 2), H.TINTS, flat=True, force=True),
         "human", race, "arm.png")


def job_race_legs(race, d, frame):
    s = standing()
    s["legs"] = None
    below = armor.ground_drop(race)
    save(render_part("legs", race_bodies.BODIES[race][2](frame), d, s, force=True, grow=(0, 0, below) if below else None),
         "human", race, "legs_%s_%d.png" % (d, frame))


def race_jobs(races):
    out = [(job_race_head, (r, d)) for r in races if r in race_heads.HEADS for d in H.DIRS]
    for r in races:
        if r in race_bodies.BODIES:
            out.append((job_race_arm, (r,)))
            for d in H.DIRS:
                out.append((job_race_body, (r, d)))
                out += [(job_race_legs, (r, d, f)) for f in range(H.WALK_FRAMES + 1)]
    return out


# The size of the pile of bones a skeleton leaves, and where its middle lands.
PILE = (48, 30, 11)


def job_skeleton_head(d):
    """The skeleton's skull (art/human/skeleton/): bone is the humans' skin
    color and rags their cloth color, tinted in the game."""
    s = standing()
    s["head"] = None
    s["body"] = H.base_body(0)
    save(render_part("head", skeleton.head_mesh(), d, s, force=True), "human", "skeleton", "head_0_%s.png" % d)


def job_skeleton_body(d):
    s = standing()
    s["body"] = None
    save(render_part("body", skeleton.base_body(), d, s, force=True), "human", "skeleton", "body_%s.png" % d)


def job_skeleton_arm():
    w, h, _ = H.ARM
    save(render_split(bulk("arm", skeleton.base_arm()), (w, h), (w / 2, 2), H.TINTS, flat=True, force=True),
         "human", "skeleton", "arm.png")


def job_skeleton_legs(d, frame):
    s = standing()
    s["legs"] = None
    save(render_part("legs", skeleton.base_legs(frame), d, s, force=True), "human", "skeleton",
         "legs_%s_%d.png" % (d, frame))


def job_skeleton_pile():
    w, h, drop = PILE
    save(render_split(skeleton.pile_mesh(), (w, h), (w / 2, h - drop), H.TINTS, YAW["SE"], force=True),
         "human", "skeleton", "pile.png")


def skeleton_jobs():
    jobs = [(job_skeleton_arm, ()), (job_skeleton_pile, ())]
    for d in H.DIRS:
        jobs += [(job_skeleton_head, (d,)), (job_skeleton_body, (d,))]
        jobs += [(job_skeleton_legs, (d, f)) for f in range(H.WALK_FRAMES + 1)]
    return jobs


def armor_jobs(sets):
    import armor
    return armor.jobs(sets)


def weapon_jobs(names):
    import weapons
    return weapons.jobs(names)


def _run(job):
    fn, args = job
    fn(*args)


def main(groups):
    groups = list(groups)
    jobs = []
    if not groups or "base" in groups:
        jobs += base_jobs()
    if groups and "newlooks" in groups and "base" not in groups:
        jobs += new_look_jobs()
    if groups and "hair" in groups and "base" not in groups:
        jobs += hair_jobs()
    if not groups or "goblin" in groups:
        jobs += goblin_jobs()
    if not groups or "skeleton" in groups:
        jobs += skeleton_jobs()
    if not groups or "fighters" in groups:
        jobs += fighter_jobs()
    if groups and "sash" in groups:
        import family_sash
        jobs += family_sash.jobs()
    races = [r for r in list(race_heads.HEADS) + ["goblin"] if not groups or r in groups or "races" in groups or "bodies" in groups]
    races += [r for r in list(troll_boss_bodies.VARIANTS) + list(boss_bodies.VARIANTS)
              if not groups or r in groups or "bossbodies" in groups]
    jobs += race_jobs(races)
    # uniques (every boss unique's own piece and weapon), uniques_<family> (one dungeon's or land's) and
    # uniques_weapons (lowpoly/unique_armor.py, unique_weapons.py).
    import weapons  # noqa: F401 (loads unique_weapons in its place)
    import unique_armor
    import unique_weapons
    for g in list(groups):
        groups += unique_armor.groups(g)
        if g in ("uniques", "uniques_weapons"):
            groups += list(unique_weapons.WEAPONS)
    try:
        import armor
        sets = [g for g in groups if g in armor.SETS] if groups else list(armor.SETS)
        jobs += armor_jobs(sets)
    except ImportError:
        pass
    try:
        import weapons
        names = [g for g in groups if g in weapons.WEAPONS or g in weapons.GLOVES] if groups else list(weapons.WEAPONS) + list(weapons.GLOVES)
        if groups and "weapons" in groups:
            names = list(weapons.WEAPONS) + list(weapons.GLOVES)
        jobs += weapon_jobs(names)
    except ImportError:
        pass
    with Pool() as pool:
        pool.map(_run, jobs, chunksize=1)
    print("rendered %d jobs" % len(jobs))


if __name__ == "__main__":
    main(sys.argv[1:])
