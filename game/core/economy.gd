class_name Economy
## All tunable economy numbers in one place. See docs/GDD.md §6.
## Change values here, never hard-code rewards inside a mini-game.

const STARTING_COINS := 500

const WIN_STARS := 1
const WIN_COINS := 20
const PERFECT_BONUS_COINS := 10

# Booster prices (coins)
const PRICE_UNDO_PACK := 50        # +5 undos (Potion Sort)
const PRICE_EXTRA_BOTTLE := 150    # Potion Sort
const PRICE_HINT := 100            # Séance, Cursed Vines
const PRICE_AUTO_X := 80           # Séance
const PRICE_CONTINUE := 120        # Cursed Vines (+1 life)


## Rewards for finishing a level. Losing gives nothing.
static func rewards_for(won: bool, perfect: bool) -> Dictionary:
	if not won:
		return {"stars": 0, "coins": 0}
	var coins := WIN_COINS + (PERFECT_BONUS_COINS if perfect else 0)
	return {"stars": WIN_STARS, "coins": coins}
