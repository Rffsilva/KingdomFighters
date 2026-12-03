# The Arena (retired chapters)

> Retired, kept for history. Moved out of [arena.md](../arena.md); never build from it.

> **Removed 2026-11-01** (Ricardo: "clean the arena"): the wave Arena was retired when its door became the **Survive** door into Survivor mode ([survivors.md](../survivors.md)), and its code was deleted the same day: `arena.gd`, the `ArenaWaves` rules, `ArenaConfig` (`data/arena/arena_config.tres`), the online Arena party (`ArenaGame`, `OnlineArena`, `arena_party.gd`) and their tests. The git tag `v1-survivor-2026-11-01` (branch `snapshot/2026-11-01`) still holds them. What it was, in one paragraph: waves of 5 soldiers in rounds, a hard wave (Elite, Fighter, boss) at the end of each round, a race and a monster level to pick, endless in harder cycles of 3 rounds, and a chest only when you walked out.
>
> What stayed: the Online party machinery now carries Survivors parties (`SurvivorGame`, `OnlineSurvivors`, `survivors_party.gd`, the server's `SurvivorKeeper`, the Warden's menu `warden_desk.gd`; the Kingdom's `DungeonSaves` slot kind `survivor`, called `arena` until 2026-11-01: an old kept wave Arena save is dropped on load, an old kept Survivors one moves to the new name). The courtyard's door and yard still have the id `arena` in code (`CourtyardLayout.arena_door_x`, `Courtyard.arrive_at`), and `ArenaView` is the fight view every mode uses.
