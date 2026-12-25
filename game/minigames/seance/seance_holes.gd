class_name SeanceHoles
extends RefCounted
## Haunted levels (docs/MISCHIEFS.md): a Mothkin nibbles a hole in one cell, and
## no ghost can sit on the hole. The hole is never on the solution, so the
## puzzle keeps its one solution (taking a cell away can't add one), and it
## sits in the biggest room, where one cell less gives away the least.

const SEED_SALT := 4421


## The hole's cell index for a level's puzzle. Seeded by level number.
static func pick(p: SeancePuzzle, level: int) -> int:
	var sizes := {}
	for reg in p.regions:
		sizes[reg] = sizes.get(reg, 0) + 1
	var biggest := -1
	for reg: int in sizes:
		if biggest == -1 or sizes[reg] > sizes[biggest] or (sizes[reg] == sizes[biggest] and reg < biggest):
			biggest = reg
	var cells := []
	for i in p.n * p.n:
		if p.regions[i] == biggest and not p.is_solution_cell(i / p.n, i % p.n):
			cells.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = level * 1000 + SEED_SALT
	return cells[rng.randi_range(0, cells.size() - 1)]
