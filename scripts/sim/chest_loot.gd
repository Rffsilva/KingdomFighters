class_name ChestLoot
extends RefCounted
## What one player's chest holds (ChestRoller.roll).

enum Jewel { POWER, CHANCE, CHAOS, UPGRADE, SHUFFLE }

## The gear pieces (LootItem), in the order they were rolled, each with the
## attributes it rolled.
var gear: Array[LootItem] = []
## How many jewels of each kind (Jewel).
var jewels: Array[int] = [0, 0, 0, 0, 0]
## The boss whose unique this chest rolled for (empty when none was), and whether it dropped
## (the piece is then in `gear`): the Armory counts the misses for the next kill.
var unique_boss: StringName = &""
var unique_dropped := false
## Every boss whose unique this chest rolled for -> whether it dropped (the end boss and, in a
## Survivors run, each act boss that fell). The Armory counts a miss for each that did not.
var unique_rolls: Dictionary = {}
## The gold lump.
var gold := 0
## The cart of goods this chest carries home to the Kingdom ({good: amount}, CastleConfig.cart_for).
var cart: Dictionary = {}
## The chest's depth (1 to 4): each point takes ten minutes off the castle's running order when its cart comes home.
var depth := 1
