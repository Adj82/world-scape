class_name MiniGameResult
extends RefCounted
## What every mini-game reports when a level ends.
## Shared contract between "the house" and "the games": change it only together.

var game_id: String = ""
var level: int = 1
var won: bool = false
var perfect: bool = false   ## no boosters / no mistakes (each game defines it)
var haunted: bool = false   ## a haunted level (Economy.is_haunted): its coins are already doubled
var stars: int = 0
var coins: int = 0
