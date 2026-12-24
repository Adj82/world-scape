extends SceneTree
## Offline Séance level builder. Regenerates minigames/seance/data/levels.json.
## Run: godot --path game --headless -s res://tools/gen_seance_levels.gd
##
## WARNING: the output is deterministic (fixed SEED), but changing SEED,
## COUNTS or the generator changes every player's Séance levels.

const SEED := 20261224
const COUNTS := {4: 12, 5: 30, 6: 50, 7: 60, 8: 80, 9: 80}
const OUT := "res://minigames/seance/data/levels.json"


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var lines := PackedStringArray()
	for n in COUNTS:
		var t0 := Time.get_ticks_msec()
		var seen := {}
		var entries := PackedStringArray()
		var dupes := 0
		while entries.size() < COUNTS[n] and dupes < 500:
			var p := SeanceGenerator.generate(n, rng)
			if p == null:
				continue
			var d := p.to_dict()
			if seen.has(d.regions):
				dupes += 1
				continue
			seen[d.regions] = true
			entries.append("    " + JSON.stringify(d))
		lines.append('  "%d": [\n%s\n  ]' % [n, ",\n".join(entries)])
		print("%d×%d: %d puzzles in %d ms" % [n, n, entries.size(), Time.get_ticks_msec() - t0])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("{\n%s\n}\n" % ",\n".join(lines))
	f.close()
	print("Wrote ", OUT)
	quit()
