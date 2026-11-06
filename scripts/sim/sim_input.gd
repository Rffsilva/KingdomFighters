class_name SimInput
extends RefCounted
## One fighter's input for one tick. Buttons are true only on the tick they
## were pressed. The kit (docs/design/combat-rework.md): Combo and Unique
## attacks, Defend (block / parry), Dodge, 2 Specials and a Super (Ultimates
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
## Block with an off hand, parry without one (the weapon's defense).
var defense := false
## Defense is held this tick (keeps a shield's block up).
var defense_held := false
## The dash, which is also the dodge.
var dodge := false
## Switch weapon set. No button sends it any more (the second weapon is gone,
## The two Specials and the Super.
var special_1 := false
var special_extra := -1 ## AI/boss only: index of a Special beyond the two buttons
var special_2 := false
var super_move := false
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
