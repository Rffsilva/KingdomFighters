class_name ChestLoot
extends RefCounted
## What one player's chest holds (ChestRoller.roll).

enum Jewel { POWER, CHANCE, CHAOS }
enum GemSize { SMALL, MEDIUM, LARGE }

## The gear pieces (LootItem), in the order they were rolled.
var gear: Array[LootItem] = []
## How many jewels of each kind (Jewel), and gems of each size (GemSize).
var jewels: Array[int] = [0, 0, 0]
var gems: Array[int] = [0, 0, 0]
## The gold lump.
var gold := 0
