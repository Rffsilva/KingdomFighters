class_name ChestLoot
extends RefCounted
## What one player's chest holds (ChestRoller.roll).

enum Jewel { POWER, CHANCE, CHAOS, UPGRADE, SHUFFLE }

## The gear pieces (LootItem), in the order they were rolled, each with the
## attributes it rolled.
var gear: Array[LootItem] = []
## How many jewels of each kind (Jewel).
var jewels: Array[int] = [0, 0, 0, 0, 0]
## The gold lump.
var gold := 0
