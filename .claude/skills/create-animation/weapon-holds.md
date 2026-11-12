# create-animation: weapon holds

Part of the [create-animation](SKILL.md) skill.

## The rules: how each weapon class is held and used
These are the targets. A motion that breaks one is a bug (audit findings are on [docs/todo.md](../../../docs/todo.md), "Animation and holding").

**General**
1. **A hand holds what the animation says it holds.** The weapon is in the hand during the whole move, the grip does not slide along the art, and the **art's grip point is where the weapon is really gripped** (a spear is held a hand's width from the butt, not at its very end).
2. **The weapon's business end leads the motion.** Blades cut along their edge, spears and points thrust along their axis, hammers and maces fall head first, bows are drawn from the side, throwing weapons leave the hand. If the weapon does something its shape can't do, change the motion.
3. **Anticipation, strike, follow-through.** SF pulls to the windup (the pose the player reads before the hit), AF crosses the target, RF returns. A heavier button has a bigger windup and a longer follow-through; a light one stays near the guard. Windup must differ from the previous move's end so a gatling reads as a new attack.
4. **The off arm does something with a reason**: it grips the shaft (two-handed), guards (one-handed), draws or holds (bows), carries the book, or swings with the other (`both`). It never floats at a stray pose.
5. **Body skills with a weapon in hand**: a Neutral body Skill (punches, kicks, shouts, claps, ki) must not look like the fighter is swinging a clap with a spear. Today the weapon stays drawn; see the audit entry. Until that is solved, pick motions that keep the weapon arm clear of the body move, and never use a `both` motion that brings both hands together on a weapon-holding fighter without hiding or lowering the weapon.
6. **Every class keeps its guard**: idle (`GUARD`) holds the weapon the way **Rest holds** below says (a staff upright, never level or pointing at the camera); a parry or block (`BLOCK`) raises the held item so it is plausibly between the fighter and the threat.

**By class**
| Class | Hold | Uses |
|---|---|---|
| Fists, wraps, Spirit Fists | Hands only; wraps are an `arm.png` glove. | Jab, hook, uppercut, palm: the arm travels in a line; both arms for pushes, claps, barrage (alternating). |
| Daggers, kris, kunai | One hand, blade forward, point leading. | Short stabs near the guard; thrown knives leave from the hand on `knife_throw` (**the held knife should not stay drawn while its projectile flies**). |
| Swords, spellblades, cleavers (one-handed) | Right hand, blade up and ahead. | Slashes pass the flat plane of a cut (`slash_flat`, `slash_down`), thrusts point the tip; heavy: overhead, wrist 0.2. |
| Axes | One hand, head up and forward. | Hack (overhead and down), cleave (a wide arc). A thrown axe leaves the hand. |
| Hammers, maces, clubs | One hand, head up. | The head falls: windup above the shoulder, strike down and ahead; a sweep is wide and low. |
| Two-handed hammers, mauls, greatswords | Both hands, off hand up the shaft, main hand low. | Shove (short), sweep (the shaft stays level), smash (overhead, wrist ≤ 0.15). |
| Spears, polearms (halberd, scythe-like) | Both hands, **shaft extends behind the rear hand**, head ahead. | Thrust along the shaft; sweep with the shaft level; a polearm light is a thrust or a hook, **not** an overhead bonk. |
| Staves, sceptres | Two hands (staff) or one (wand, short sceptre), head up. | Jab and sweep with the shaft; cast = head raised and pointed, off hand steadies. |
| Wands, catalysts, seals | One hand, held out. | Flick and point, small windups; the focus glows at the strike. |
| Books and scrolls | Upright, in the hand (the codex in both hands, turning with the fighter), open face to the front. | Raise, flick, hold up: **never swung or smeared** (no trail). |
| Bows | Off hand holds the bow across the aim, main hand draws back to the face, the string and the nocked arrow read. | Draw in SF, release at AF, hold the pose over RF; up and down shots tilt the bow. |
| Crossbows | Braced (two hands, or one for a hand crossbow), aimed along the stock. | Aim, fire at AF, recoil; a melee swipe with it is a bludgeon, not a slash. |
| Whips, flails (dangling) | One hand on the handle, the chain hangs by gravity. | Crack: the arm snaps forward and the tip trails then cracks; a flail swings its head round on the chain. The head's hit lands where the chain ends. |
| Shields | Strapped to the left forearm, face outward. | Guard in front of the body, bash and slam push the shield forward; the weapon arm stays ready. |
| Thrown weapons and projectile Skills | The throw starts with the weapon in the hand. | The arm winds back, the throw crosses the target line, the hand is empty after release. |

## Rest holds: how a weapon is carried when nobody is attacking
Idle, walking and the guard are most of what the player sees, so they matter more than any swing. The rule: **a weapon rests the way that tool is carried in games and film**, not at whatever angle the arm happens to give it. Today every weapon takes the same arm pose (`GUARD`) and the wrist turn works out its angle, so the rest hold is an accident of the formula (see the audit: a staff or sceptre points **outward**, level with the ground, because `weapon_forward` and `weapon_lift` turn a lowered arm's weapon to nearly horizontal, and `_grip_shaft` adds `two_hand_level` of forward on top).

| Tool | Rest hold (what players expect) |
|---|---|
| Staff, sceptre, crozier | **Upright, hand at chest to shoulder height, head of the staff at or above head height**: planted or at a slight forward lean, held a hand's width from the top (staff) or at the lower third (sceptre); the head is above the shoulder. One hand on the shaft, the other free or on the staff; attacks and casts tip it forward from there. Never level, never pointing at the camera. |
| Wand, catalyst, seal | One hand at the hip or chest, the tip up and slightly forward; a catalyst resting in the open palm. |
| Spear, halberd, polearm | Shaft upright against the shoulder or leaning forward at about 60° (point up and ahead), butt low behind the rear hand; couched level only when thrusting. |
| Greatsword, spellblade, greataxe, maul, greatmaul | Resting on the shoulder (blade up behind the head) or point down in front; level only mid-swing. |
| Sword, axe, mace, hammer, club (one-handed) | Held low at the side or across the body, edge or head pointing up and ahead; hammers and axes may rest on the shoulder. |
| Daggers, kris, kunai | Low, close to the hip, point forward or reverse grip. |
| Bow | Hanging low in the off hand, string side to the body; raised and drawn only for the shot. |
| Crossbow | Carried across the chest, stock tucked, muzzle up; aimed level for the shot. |
| Tome, scroll, seal | At the chest or hip, open face to the front (already built: `books` `guard`). |
| Whip, flail | Coiled or hanging from the hand; the chain hangs by gravity (already built). |
| Shield | On the forearm, held across the body, face outward. |

**Ricardo's direction (2026-10-26): idle holds are raised, closer to the head.** Not at the hip: the hand is at **chest to shoulder height** and the weapon's business end is up **near head height or above it**. A staff is the model case (a mage with a staff: the hand at chest height, the shaft near vertical with a slight forward lean, the head of the staff at or above the head, the butt behind or just off the ground); a hiking staff reaches at least the shoulder and the planted tip gives a 90° elbow, so the hand sits around the chest. Online references for a mage's idle and walk were thin (sprite packs with an idle and an 8-way walk, such as the Fab "Simple Mage-Staff Animation", OpenGameArt's wizard sheets, itch.io "Perspective 45 Mage"); the useful note is that **the staff must stay lined up with the hand in every frame** (a gap between hand and shaft when the arm is down reads as floating). In a walk, the staff stays upright and bobs a little with the stride, the free arm swings.

To change a rest hold, add **data** next to the weapon's family (a `rest` aim per family or per weapon class in `rig.tres`, like the books' `guard`, used in the FREE and walking states and blended into the first windup), not a one-off in the painter; the idle stays 8-direction, a pure function of facing, and the same on every client. A hold that depends on the grip (two-handed: the off hand follows the shaft through `_grip_shaft`) must be checked at all eight facings.
