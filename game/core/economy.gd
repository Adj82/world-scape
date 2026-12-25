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

# Rewarded ads (GDD §6). Ads only ever give coins or a booster, never stars.
const AD_COIN_MULTIPLIER := 2      # "×2 coins" after a win doubles that level's coins, once
const AD_DAILY_CAP := 20           # [DECIDE] max rewarded ads per local day (all placements together)
const AD_COOLDOWN_SEC := 0         # [DECIDE] seconds between rewarded ads; 0 = no cooldown

# Daily gift (GDD §6): a 7-day calendar of coins, claimable once per local day.
# Stars are never given here: they come only from winning levels.
const DAILY_GIFT_COINS := [50, 75, 100, 125, 150, 200, 300]   # [DECIDE] day 1..7, then wraps to day 1
const DAILY_STREAK_RESETS := false # [DECIDE] false = missing a day just pauses the calendar;
                                   #          true  = missing a day restarts it at day 1

# Hobs (docs/MISCHIEFS.md): hidden helpers in restored rooms. Coins only, never stars.
const HOBS_PER_ROOM := 3
const HOB_COINS := 10              # each Hob found, once
const HOB_ROOM_BONUS := 50         # extra for finding all of a room's Hobs


# Haunted levels (docs/MISCHIEFS.md): every 10th level of each mini-game has one
# Mischief obstacle and pays double coins. Stars stay the same.
const HAUNTED_EVERY := 10
const HAUNTED_COIN_MULTIPLIER := 2


static func is_haunted(level: int) -> bool:
	return level > 0 and level % HAUNTED_EVERY == 0


## Rewards for finishing a level. Losing gives nothing.
static func rewards_for(won: bool, perfect: bool, haunted: bool = false) -> Dictionary:
	if not won:
		return {"stars": 0, "coins": 0}
	var coins := WIN_COINS + (PERFECT_BONUS_COINS if perfect else 0)
	if haunted:
		coins *= HAUNTED_COIN_MULTIPLIER
	return {"stars": WIN_STARS, "coins": coins}
