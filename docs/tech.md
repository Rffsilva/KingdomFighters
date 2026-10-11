# Tech Stack

Target: **Mac and Windows first**. Long term, also **PlayStation, Xbox, Switch, and tablets/phones with a controller**.

## Engine: Godot 4 with GDScript
- Strong 2D tools, free and open source, with no fees or revenue share.
- Exports to Mac, Windows, Linux, iOS and Android out of the box.
- **Consoles** go through **W4 Games** middleware (Switch, Xbox Series X|S, PS5), which is paid. GDScript works on all of these (C# is only in beta on Switch and Xbox).
- Godot's scenes and resources are plain text files, which Claude can read and edit directly.

## Technical Foundations
- The simulation runs at a **fixed 60 ticks per second**. All frame data is counted in ticks, independent of the screen's refresh rate.
- The **combat simulation is deterministic** and separate from rendering. This keeps frame data exact and leaves room for **rollback netcode** in online co-op, which is how fighting games make online timing feel fair.
- **Data-driven content**: weapons, shields, armor, Skills, Supers, Ultimates and enemies are defined as data (frame data, costs, cancels, poise, scaling formulas), not code.
