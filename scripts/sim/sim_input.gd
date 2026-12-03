class_name SimInput
extends RefCounted
## One fighter's input for one tick. Buttons are true only on the tick they
## were pressed. The kit (docs/design/archive/combat-rework.md): Combo and Unique
## attacks, Defend (block / parry), Dodge, 3 Specials (LB, RB, LT) and a Super (Ultimates
## were retired into Supers, docs/design/skill-rework.md).

var move_dir := Facing.NONE
## Where an action that starts this tick faces, when not where the stick
## points: auto combat (AutoCombat) aims at its target while the stick walks.
var aim_dir := Facing.NONE
## The Combo attack (the weapon's chain; after a block or parry, the counter).
var normal := false
## The weapon family's Unique attack.
var unique := false
## A monster's second attack. No player button sends it: players reach the
## medium through the Combo's chain, counters and dash attack. Only the AI
## presses it, so a boss keeps its three attacks.
var medium_attack := false
## Block (a shield weapon's defense, on the Unique button).
var defense := false
## Defense is held this tick (keeps a shield's block up).
var defense_held := false
## The dash, which is also the dodge.
var dodge := false
## Switch weapon set. No button sends it any more (the second weapon is gone,
## The three Specials and the Super.
var special_1 := false
var special_extra := -1 ## AI/boss only: index of a Special beyond the three buttons
var special_2 := false
## LT: the third Special (trinity step 4b).
var special_3 := false
var super_move := false
## Cast on release (docs/design/roles-and-stats.md rule 6): the player's Skill buttons are sent as held, and the
## sim casts on the tick a button lets go (a tap casts at once, a longer hold aims with the held direction first).
## The `special_1` / `special_2` / `super_move` presses above cast the same tick (the AI, auto combat, the
## tutorial's demos: a press and a release in one tick).
var special_1_held := false
var special_2_held := false
var special_3_held := false
var super_held := false
## A Survivors card picked this tick (1 to 3), 0 for none: the run's cards
## travel in the input so a party's games all pick the same.
var pick := 0
## Combat options (AutoFlags): the kinds of attack this fighter plays by
## itself. Set by the player's game from the account's setting; it travels in
## the input like `pick`, so a party's games agree.
var auto_flags := 0
## The Open World's Quartermaster asked for this tick (a restock for the party's coins): in the input so a party's
## games all restock at the same tick.
var restock := false
## The Open World's boss flames: Interact at a flame or a lit brazier this tick (WorldRunner.ride_flame). It travels in the
## input like `restock`.
var flame := false
## A Battles leader's order for their battalion this tick (BattleConfig.ORDER_*: 0 keeps the last one, 1 Push, 2 Hold,
## 3 Fall back to me). It travels in the input like `auto_flags`, so a party's games all give the order at the same tick.
var order := 0
