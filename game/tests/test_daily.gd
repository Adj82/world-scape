extends SceneTree
## Headless checks for the daily gift rules (core/daily_rewards.gd) and the
## ad/daily, streak, chest and starting-star economy numbers.
## Run: godot --path game --headless -s res://tests/test_daily.gd

const R := [50, 75, 100, 125, 150, 200, 300]
const D := 20000   # an arbitrary "today" day number

var _failures := 0


func _init() -> void:
	_test_day_numbers()
	_test_first_claim()
	_test_same_day()
	_test_next_days_and_wrap()
	_test_missed_day_pauses()
	_test_missed_day_resets()
	_test_clock_backwards()
	_test_bad_saved_state()
	_test_economy()
	if _failures:
		printerr("Daily: %d check(s) FAILED" % _failures)
	else:
		print("Daily: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


## Claims on `day` and returns the new state; checks the coins granted.
func _claim(state: Dictionary, day: int, expect_coins: int, resets: bool = false) -> Dictionary:
	var r := DailyRewards.claim(state, day, R, resets)
	_check(int(r.coins) == expect_coins, "day %d: claim gives %d (got %d)" % [day, expect_coins, r.coins])
	return r.state


func _test_day_numbers() -> void:
	_check(DailyRewards.day_number({"year": 1970, "month": 1, "day": 1}) == 0, "1970-01-01 is day 0")
	var a := DailyRewards.day_number({"year": 2026, "month": 2, "day": 28, "hour": 23, "minute": 59})
	var b := DailyRewards.day_number({"year": 2026, "month": 3, "day": 1, "hour": 0, "minute": 1})
	_check(b == a + 1, "month boundary: consecutive days, time of day ignored")
	var y := DailyRewards.day_number({"year": 2026, "month": 12, "day": 31})
	var n := DailyRewards.day_number({"year": 2027, "month": 1, "day": 1})
	_check(n == y + 1, "year boundary: consecutive days")
	_check(DailyRewards.today() > 20000, "today() reads the system clock")


func _test_first_claim() -> void:
	var s := DailyRewards.new_state()
	var st := DailyRewards.status(s, D, R)
	_check(st.can_claim and st.slot == 0 and st.coins == 50 and st.claimed == 0, "first ever: day 1 ready")
	s = _claim(s, D, 50)
	_check(s.last_day == D and s.streak == 1, "first claim records day and streak 1")


func _test_same_day() -> void:
	var s := _claim(DailyRewards.new_state(), D, 50)
	var st := DailyRewards.status(s, D, R)
	_check(not st.can_claim, "same day: nothing more to claim")
	_check(st.slot == 0 and st.claimed == 1, "same day: shows day 1 as claimed")
	var again := _claim(s, D, 0)
	_check(again == s, "same day: state unchanged")


func _test_next_days_and_wrap() -> void:
	var s := DailyRewards.new_state()
	for i in R.size():
		var st := DailyRewards.status(s, D + i, R)
		_check(st.can_claim and st.slot == i and st.claimed == i, "consecutive day %d ready" % (i + 1))
		s = _claim(s, D + i, R[i])
	_check(s.streak == 7, "a full week claimed")
	var st := DailyRewards.status(s, D + 6, R)
	_check(not st.can_claim and st.slot == 6 and st.claimed == 7, "day 7 shown claimed on day 7")
	st = DailyRewards.status(s, D + 7, R)
	_check(st.can_claim and st.slot == 0 and st.claimed == 0, "after day 7 the row wraps to day 1")
	s = _claim(s, D + 7, 50)
	_check(s.streak == 1, "wrapped streak is 1")


func _test_missed_day_pauses() -> void:
	var s := _claim(DailyRewards.new_state(), D, 50)
	s = _claim(s, D + 1, 75)
	var st := DailyRewards.status(s, D + 5, R, false)
	_check(st.can_claim and st.slot == 2, "pause mode: missed days continue at day 3")
	s = _claim(s, D + 5, 100, false)
	_check(s.streak == 3 and s.last_day == D + 5, "pause mode: streak continues")


func _test_missed_day_resets() -> void:
	var s := _claim(DailyRewards.new_state(), D, 50, true)
	s = _claim(s, D + 1, 75, true)
	var st := DailyRewards.status(s, D + 2, R, true)
	_check(st.can_claim and st.slot == 2, "reset mode: next day continues")
	st = DailyRewards.status(s, D + 3, R, true)
	_check(st.can_claim and st.slot == 0 and st.claimed == 0, "reset mode: a missed day restarts at day 1")
	s = _claim(s, D + 3, 50, true)
	_check(s.streak == 1, "reset mode: streak back to 1")


func _test_clock_backwards() -> void:
	var s := _claim(DailyRewards.new_state(), D, 50)
	s = _claim(s, D + 1, 75)
	# One day back (e.g. flying west): wait, no double claim.
	var st := DailyRewards.status(s, D, R)
	_check(not st.can_claim, "clock one day back: no claim")
	_claim(s, D, 0)
	# Far back (the clock had been set ahead and was fixed): don't lock out.
	st = DailyRewards.status(s, D - 10, R)
	_check(st.can_claim and st.slot == 2, "clock far back: can claim, row continues")
	var s2 := _claim(s, D - 10, 100)
	_check(s2.last_day == D - 10, "clock far back: last day follows the clock")
	_check(not DailyRewards.status(s2, D - 10, R).can_claim, "clock far back: still once per day")


func _test_bad_saved_state() -> void:
	# JSON loads numbers as floats; missing keys behave like a fresh state.
	var st := DailyRewards.status({"last_day": float(D), "streak": 3.0}, D + 1, R)
	_check(st.can_claim and st.slot == 3, "float state from JSON works")
	st = DailyRewards.status({}, D, R)
	_check(st.can_claim and st.slot == 0, "empty state = never claimed")
	st = DailyRewards.status({"last_day": D - 1, "streak": 99}, D, R)
	_check(st.can_claim and st.slot == 0, "out-of-range streak is clamped and wraps")


func _test_economy() -> void:
	var gifts: Array = Economy.DAILY_GIFT_COINS
	_check(gifts.size() == 7, "daily gift row has 7 days")
	var prev := 0
	for g in gifts:
		_check(typeof(g) == TYPE_INT and g > 0, "daily gift amounts are positive ints")
		_check(int(g) >= prev, "daily gifts never shrink along the row")
		prev = int(g)
	_check(Economy.AD_COIN_MULTIPLIER >= 2, "×2 coins really adds coins")
	_check(Economy.AD_DAILY_CAP > 0, "ad cap allows some ads")
	_check(Economy.AD_COOLDOWN_SEC >= 0, "ad cooldown is not negative")
	# Default arguments use the Economy numbers.
	var st := DailyRewards.status(DailyRewards.new_state(), D)
	_check(st.coins == gifts[0], "default reward row is Economy.DAILY_GIFT_COINS")
	# Haunted levels: every 10th level pays double coins, never extra stars.
	_check(not Economy.is_haunted(0) and not Economy.is_haunted(9) and Economy.is_haunted(10)
			and Economy.is_haunted(400) and not Economy.is_haunted(401), "every 10th level is haunted")
	for perfect in [false, true]:
		var plain := Economy.rewards_for(true, perfect)
		var spooky := Economy.rewards_for(true, perfect, true)
		_check(spooky.coins == plain.coins * Economy.HAUNTED_COIN_MULTIPLIER and spooky.stars == plain.stars,
				"haunted win doubles coins, not stars (perfect %s)" % perfect)
	_check(Economy.rewards_for(false, false, true).coins == 0, "losing a haunted level gives nothing")
	# The play flow (docs/PLAY_FLOW.md): one gifted star, the perfect streak, room chests.
	_check(Economy.STARTING_STARS == 1, "a new player starts with one star (GDD §6)")
	_check(Economy.streak_bonus(0) == 0 and Economy.streak_bonus(1) == 0, "a first perfect win has no streak bonus")
	_check(Economy.streak_bonus(2) == Economy.STREAK_STEP_COINS, "the 2nd perfect win in a row pays one step")
	_check(Economy.streak_bonus(3) == 2 * Economy.STREAK_STEP_COINS, "the 3rd pays two steps")
	_check(Economy.streak_bonus(99) == Economy.STREAK_MAX_COINS, "the streak bonus stops growing at its cap")
	var pcts: Array = Economy.CHEST_COINS.keys()
	pcts.sort()
	_check(pcts == [50, 100], "room chests at 50% and 100% (GDD §6)")
	for k in pcts:
		_check(typeof(Economy.CHEST_COINS[k]) == TYPE_INT and Economy.CHEST_COINS[k] > 0, "chest %d%% pays coins" % k)
