class_name DailyRewards
extends RefCounted
## Daily gift rules (GDD §6). Pure logic: no nodes, no autoloads, so the
## headless tests can run it (tests/test_daily.gd). GameState stores the state
## and calls in here with today's day number.
##
## State is a plain Dictionary (saved as JSON by GameState):
##   "last_day": local day number of the last claim (NEVER = not claimed yet)
##   "streak":   gifts claimed in the current 7-day row (0..7)
## A day number counts whole local calendar days since 1970-01-01, so a new
## gift opens at local midnight, not 24 h after the last claim.
##
## Rules:
## - One claim per local calendar day.
## - Claims walk along the row (Economy.DAILY_GIFT_COINS); after the last day
##   the row starts again at day 1.
## - Missing a day: with Economy.DAILY_STREAK_RESETS the row restarts at day 1,
##   otherwise it just pauses and the next claim continues where it stopped.
## - Clock going backwards: a day or so back (timezone travel) just waits for
##   the next new day; far back (the clock had been set ahead and was fixed)
##   lets the player claim again instead of locking them out for weeks.

const NEVER := -1
## How far back the clock may move before we assume it was corrected.
const CLOCK_SLACK_DAYS := 1


static func new_state() -> Dictionary:
	return {"last_day": NEVER, "streak": 0}


## Today's local day number from the system clock.
static func today() -> int:
	return day_number(Time.get_datetime_dict_from_system())


## Day number for a date dictionary ({year, month, day}; time is ignored).
static func day_number(dt: Dictionary) -> int:
	var d := {
		"year": int(dt.get("year", 1970)), "month": int(dt.get("month", 1)), "day": int(dt.get("day", 1)),
		"hour": 0, "minute": 0, "second": 0,
	}
	return int(floor(Time.get_unix_time_from_datetime_dict(d) / 86400.0))


## What the gift calendar looks like on `today`:
##   can_claim: a gift is waiting
##   slot:      0-based day in the row (the one to claim, or the one claimed most recently)
##   coins:     coins in that slot
##   claimed:   how many cards in the row to draw as already claimed
static func status(state: Dictionary, today: int, rewards: Array = Economy.DAILY_GIFT_COINS,
		resets: bool = Economy.DAILY_STREAK_RESETS) -> Dictionary:
	var days := rewards.size()
	var last := int(state.get("last_day", NEVER))
	var streak := clampi(int(state.get("streak", 0)), 0, days)
	var can := true
	var slot := streak % days
	if last == NEVER:
		slot = 0
	elif today <= last and today >= last - CLOCK_SLACK_DAYS:
		can = false                                   # claimed today (or clock nudged back): wait
		slot = maxi(streak - 1, 0)
	elif today > last + 1 and resets:
		slot = 0                                      # missed a day: start over
	# else: next day, a missed day (pausing), or a corrected clock -> continue the row
	return {
		"can_claim": can,
		"slot": slot,
		"coins": int(rewards[slot]),
		"claimed": slot if can else slot + 1,
	}


## Claims today's gift. Returns {"state": new state, "coins": coins granted}.
## When nothing can be claimed, coins is 0 and the state is returned unchanged.
static func claim(state: Dictionary, today: int, rewards: Array = Economy.DAILY_GIFT_COINS,
		resets: bool = Economy.DAILY_STREAK_RESETS) -> Dictionary:
	var st := status(state, today, rewards, resets)
	if not st.can_claim:
		return {"state": state.duplicate(), "coins": 0}
	var slot: int = st.slot
	return {"state": {"last_day": today, "streak": slot + 1}, "coins": int(st.coins)}
