#!/usr/bin/env python3
"""Writes data/skill_upgrades.json: the Skill upgrade trees, the element table and the
Resonance table (docs/design/skill-upgrades.md). Every number is **Proposed**.

    python3 tools/gen_skill_upgrades.py

The game reads it through SkillUpgrades. A node's `fx` are the changes it bakes into a Skill's
numbers (the vocabulary is SkillUpgrades.apply_fx):

  damage    +% damage (or healing and buff strength for Support Skills' `heal`)
  heal      +% healing
  buff      +% duration of the buff a Skill gives
  startup   frames added to the startup (negative = faster)
  recovery  frames added to the recovery
  area      +% area radius, reach and projectile speed
  status    +% duration of the status a Skill puts on a target
  hitstun   frames added to the hitstun
  cost      +% cost (negative = cheaper); Mana and Stamina only
  invuln    invulnerable frames added (from the first frame if it had none)
  poise     poise levels added
  move      +% distance moved
  tag       a tag the Skill gains
  element_tag   the Skill gains the tag of its own damage type
  add_status    the Skill puts the status of its element on a target when it has none
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data/skill_upgrades.json")

# damage type (art/style/effects.tres) -> tag, and the status Affliction adds
ELEMENTS = {
    "slash": ("Blade", "bleeding"),
    "pierce": ("Blade", "bleeding"),
    "blunt": ("Blunt", "staggered"),
    "fire": ("Fire", "burning"),
    "ice": ("Ice", "chilled"),
    "nature": ("Nature", "poisoned"),
    "lightning": ("Lightning", "dazed"),
    "holy": ("Holy", "winded"),
    "sacred": ("Holy", "winded"),
    "arcane": ("Arcane", "bound"),
    "ki": ("Ki", "winded"),
}

# node id -> (tier, name, one line, fx); ids: a / b (tier I), a1 a2 b1 b2 (tier II), a1m a1n a2m a2n b1m b1n b2m b2n (Mutations, two each)
ATTACK = {
    "a": (1, "Power", "Hits harder.", dict(damage=20)),
    "b": (1, "Technique", "Starts and recovers faster.", dict(startup=-2, recovery=-3)),
    "a1": (2, "Reach", "A wider, longer reaching hit.", dict(area=25)),
    "a2": (2, "Ruin", "Its status lasts longer and the hit staggers more.", dict(status=50, hitstun=4)),
    "b1": (2, "Tempo", "Costs less.", dict(cost=-25)),
    "b2": (2, "Resolve", "Guarded from the first frames.", dict(invuln=6, poise=1)),
    "a1m": (3, "Overreach", "Far wider, and it takes the Skill's element as a tag.", dict(area=50, element_tag=True)),
    "a2m": (3, "Affliction", "Puts its element's status on whoever it hits, and hits harder.", dict(add_status=True, damage=25)),
    "b1m": (3, "Relentless", "Faster, cheaper and harder.", dict(startup=-3, recovery=-4, cost=-25, damage=15)),
    "b2m": (3, "Bulwark", "Long guard frames and a heavy hit.", dict(invuln=10, poise=1, damage=20)),
    "a1n": (3, "Shockwave", "A wide hit that staggers more.", dict(area=30, hitstun=6, damage=15)),
    "a2n": (3, "Festering", "Puts its element's status on, for much longer.", dict(add_status=True, status=100, damage=15)),
    "b1n": (3, "Thrift", "Much cheaper and quicker to recover.", dict(cost=-40, recovery=-3, damage=10)),
    "b2n": (3, "Unyielding", "A very long guard and a harder hit.", dict(invuln=14, damage=10)),
}
SUPPORT = {
    "a": (1, "Potency", "Heals and buffs stronger and longer.", dict(heal=30, buff=30)),
    "b": (1, "Efficiency", "Costs less.", dict(cost=-30)),
    "a1": (2, "Reserve", "The buff lasts much longer.", dict(buff=40)),
    "a2": (2, "Aegis", "Guarded from the first frames.", dict(invuln=6, poise=1)),
    "b1": (2, "Echo", "Costs less again and heals more.", dict(cost=-25, heal=20)),
    "b2": (2, "Surge", "Starts and recovers faster.", dict(startup=-2, recovery=-3)),
    "a1m": (3, "Wellspring", "Heals and buffs far more.", dict(heal=40, buff=40)),
    "a2m": (3, "Lingering", "The buff lasts twice as long and guards.", dict(buff=60, invuln=6)),
    "b1m": (3, "Overflow", "Cheaper, stronger and longer.", dict(cost=-25, heal=30, buff=30)),
    "b2m": (3, "Fortress", "Heavy poise and guard frames, quick to recover.", dict(poise=1, invuln=10, recovery=-4)),
    "a1n": (3, "Sanctuary", "The buff lasts far longer and guards you.", dict(buff=80, invuln=6)),
    "a2n": (3, "Warding", "Heavy poise, a long guard and more healing.", dict(poise=1, invuln=12, heal=20)),
    "b1n": (3, "Frugal", "Much cheaper and heals more.", dict(cost=-40, heal=20)),
    "b2n": (3, "Swift Hands", "Starts and recovers much faster.", dict(startup=-3, recovery=-6)),
}

# tag -> (what it is, [fx with 2 Skills sharing it, fx with 3 or more])
RESONANCE = {
    "Fire": ("Burning", [dict(damage=5, status=25), dict(damage=10, status=50)]),
    "Ice": ("Chill and Root", [dict(damage=5, status=25), dict(damage=10, status=50)]),
    "Nature": ("Poison", [dict(damage=5, status=25), dict(damage=10, status=50)]),
    "Blade": ("Bleeding", [dict(damage=5, status=25), dict(damage=10, status=50)]),
    "Blunt": ("Impact", [dict(damage=5, hitstun=2), dict(damage=10, hitstun=4)]),
    "Lightning": ("Speed", [dict(startup=-1), dict(startup=-2)]),
    "Holy": ("Blessing", [dict(heal=20, buff=20), dict(heal=40, buff=40)]),
    "Arcane": ("Focus", [dict(cost=-10), dict(cost=-20)]),
    "Ki": ("Flow", [dict(recovery=-1), dict(recovery=-2)]),
    "Projectile": ("Flight", [dict(area=15), dict(area=30)]),
    "Area": ("Spread", [dict(area=10), dict(area=20)]),
    "Dash": ("Momentum", [dict(move=15), dict(move=30)]),
}


def tree(nodes):
    return {k: dict(tier=v[0], name=v[1], text=v[2], fx=v[3]) for k, v in nodes.items()}


def main():
    data = dict(
        elements={k: dict(tag=v[0], status=v[1]) for k, v in ELEMENTS.items()},
        trees=dict(attack=tree(ATTACK), support=tree(SUPPORT)),
        resonance={k: dict(name=v[0], levels=v[1]) for k, v in RESONANCE.items()},
    )
    with open(OUT, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
