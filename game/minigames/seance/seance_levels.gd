class_name SeanceLevels
extends RefCounted
## Maps a level number to a shipped puzzle (data/levels.json, built by
## tools/gen_seance_levels.gd). Each grid size has a pool; once a pool runs
## out it repeats under one of the 8 square symmetries, so it looks new.

const PATH := "res://minigames/seance/data/levels.json"

## [first level, grid size] — difficulty curve from GDD §7.2.
const BANDS := [[1, 4], [3, 5], [6, 6], [31, 7], [61, 8], [121, 9]]

static var _pools: Dictionary = {}


static func size_for(level: int) -> int:
	return _band(level)[1]


static func puzzle_for(level: int) -> SeancePuzzle:
	var band: Array = _band(level)
	var pool: Array = pools()[str(band[1])]
	var idx: int = level - band[0]
	var base := SeancePuzzle.from_dict(pool[idx % pool.size()])
	return base.transformed((idx / pool.size()) % 8)


static func pools() -> Dictionary:
	if _pools.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(typeof(parsed) == TYPE_DICTIONARY, "Séance levels.json missing or invalid")
		_pools = parsed
	return _pools


static func _band(level: int) -> Array:
	var chosen: Array = BANDS[0]
	for b in BANDS:
		if level >= b[0]:
			chosen = b
	return chosen
