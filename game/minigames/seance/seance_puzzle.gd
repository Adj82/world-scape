class_name SeancePuzzle
extends RefCounted
## One Séance puzzle: an n×n grid split into n regions ("rooms"),
## plus its unique solution. Stored in data/levels.json as
## {"n": 6, "regions": "aabbc...", "solution": [col of row 0, ...]}.

var n := 0
var regions := PackedInt32Array()   # n*n region ids, row-major
var solution := PackedInt32Array()  # solution[row] = column of that row's ghost


func region(r: int, c: int) -> int:
	return regions[r * n + c]


func is_solution_cell(r: int, c: int) -> bool:
	return solution[r] == c


static func from_dict(d: Dictionary) -> SeancePuzzle:
	var p := SeancePuzzle.new()
	p.n = int(d.n)
	var s: String = d.regions
	for i in s.length():
		p.regions.append(s.unicode_at(i) - 97)   # 'a' = region 0
	for c in d.solution:
		p.solution.append(int(c))
	return p


func to_dict() -> Dictionary:
	var s := ""
	for r in regions:
		s += char(97 + r)
	return {"n": n, "regions": s, "solution": Array(solution)}


## One of the 8 symmetries of the square (rotations/mirrors), 0 = identity.
## Lets one stored puzzle serve as 8 different-looking levels.
func transformed(sym: int) -> SeancePuzzle:
	var p := SeancePuzzle.new()
	p.n = n
	p.regions.resize(n * n)
	p.solution.resize(n)
	for r in n:
		for c in n:
			var t := _map(r, c, sym)
			p.regions[t.x * n + t.y] = regions[r * n + c]
	for r in n:
		var t := _map(r, solution[r], sym)
		p.solution[t.x] = t.y
	return p


func _map(r: int, c: int, sym: int) -> Vector2i:
	var rr := r
	var cc := c
	if sym & 4:
		rr = c
		cc = r
	if sym & 1:
		rr = n - 1 - rr
	if sym & 2:
		cc = n - 1 - cc
	return Vector2i(rr, cc)
