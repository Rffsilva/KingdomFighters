"""Generates the sprite art in the low-poly style (docs/design/art-style.md):
every part is a small 3D model (tools/lowpoly/) rendered flat-shaded from
each drawn direction, so fighters, armor and weapons all come out faceted.

    python3 tools/gen_lowpoly_art.py            # everything
    python3 tools/gen_lowpoly_art.py base warlord ...   # only these groups

Groups: base (the base human), one per armor set (see lowpoly/armor.py) and
weapons (see lowpoly/weapons.py). The file names, canvas sizes and anchors
are the contract with the game (art/human/rig.tres).
"""
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "lowpoly"))

import human as H  # noqa: E402
from mesh import YAW, render  # noqa: E402

ART = Path(__file__).resolve().parent.parent / "art"


def standing():
    """The base parts, standing, for holdouts."""
    return {"legs": H.base_legs(0), "body": H.base_body(), "head": H.base_head(bald=True)}


ANCHOR_Z = {"legs": 0, "body": H.HIP_Z, "head": H.NECK_Z}
# How much wider and deeper than modeled each part is drawn (the user,
# 2026-10-22: "make them 30% more bulkier", then "50% up from the original"); heights are unchanged. The rig's
# shoulder_half_width matches H.SHOULDER_X * BULK["body"].
BULK = {"legs": 1.5, "body": 1.5, "head": 1.0, "arm": 1.5}


def bulk(name, mesh):
    k = BULK[name]
    return mesh.scale(k, k, 1.0)
SIZE = {"legs": H.LEGS, "body": H.BODY, "head": H.HEAD}


def render_part(part, mesh, d, holds=None):
    """Renders `mesh` as the `part` canvas facing `d`, hidden where the
    other base parts (standing, or `holds`) are in front of it."""
    w, h, drop = SIZE[part]
    z = ANCHOR_Z[part]
    holds = holds if holds is not None else standing()
    full = bulk(part, mesh).move(0, 0, -z)
    for name, other in holds.items():
        if other is not None:
            full = full + bulk(name, other).move(0, 0, -z).holdout()
    return render(full, (w, h), (w / 2, h - drop), YAW[d])


def render_arm(mesh):
    w, h, _ = H.ARM
    return render(bulk("arm", mesh), (w, h), (w / 2, 2), flat=True)


def save(img, *parts):
    path = ART.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


# --- Jobs: each is (group, function, args); run in parallel ---

def job_base_legs(d, frame):
    s = standing()
    s["legs"] = None
    save(render_part("legs", H.base_legs(frame), d, s), "human", "base", "legs_%s_%d.png" % (d, frame))


def job_base_body(d):
    s = standing()
    s["body"] = None
    save(render_part("body", H.base_body(), d, s), "human", "base", "body_%s.png" % d)


def job_base_head(d):
    s = standing()
    s["head"] = None
    save(render_part("head", H.base_head(), d, s), "human", "base", "head_%s.png" % d)
    save(render_part("head", H.base_head(bald=True), d, s), "human", "base", "head_bald_%s.png" % d)


def job_base_arm():
    save(render_arm(H.base_arm()), "human", "base", "arm.png")


def base_jobs():
    jobs = [(job_base_arm, ())]
    for d in H.DIRS:
        jobs.append((job_base_body, (d,)))
        jobs.append((job_base_head, (d,)))
        for f in range(H.WALK_FRAMES + 1):
            jobs.append((job_base_legs, (d, f)))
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
    jobs = []
    if not groups or "base" in groups:
        jobs += base_jobs()
    try:
        import armor
        sets = [g for g in groups if g in armor.SETS] if groups else list(armor.SETS)
        jobs += armor_jobs(sets)
    except ImportError:
        pass
    try:
        import weapons
        names = [g for g in groups if g in weapons.WEAPONS] if groups else list(weapons.WEAPONS)
        if groups and "weapons" in groups:
            names = list(weapons.WEAPONS)
        jobs += weapon_jobs(names)
    except ImportError:
        pass
    with Pool() as pool:
        pool.map(_run, jobs, chunksize=1)
    print("rendered %d jobs" % len(jobs))


if __name__ == "__main__":
    main(sys.argv[1:])
