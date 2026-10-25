class_name ChestLoot
extends RefCounted
## What one player's chest holds (ChestRoller.roll).

enum Jewel { POWER, CHANCE, CHAOS }
enum GemSize { SMALL, MEDIUM, LARGE }

## The gear pieces (LootItem), in the order they were rolled.
var gear: Array[LootItem] = []
## How many jewels of each kind (Jewel), and how many gems of each code
## (GemTable: kind * 3 + size).
var jewels: Array[int] = [0, 0, 0]
var gems: Array[int] = []
## The gold lump.
var gold := 0
