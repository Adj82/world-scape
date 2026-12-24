class_name AdBooster
extends RefCounted
## The "or watch an ad" booster option (GDD §6), shared by the mini-games.
## Talks to the "Ads" autoload only dynamically: it may not exist on every
## build, so nothing here names it at compile time.
##
##   btn.visible = AdBooster.available(self)
##   AdBooster.show(self, "seance_hint", _grant_hint)   # fire and forget
##
## on_granted runs only if the player earned the reward AND the game screen is
## still alive and in the tree, so leaving mid-ad is safe. While one ad is
## showing, further requests are ignored (double taps). An ad booster still
## counts as a booster: it breaks "perfect" like the coin version.

## Where the Ads autoload lives (tests point this at a fake).
static var ads_path := "/root/Ads"
static var _showing := false


static func _ads(node: Node) -> Node:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return null
	return node.get_node_or_null(ads_path)


## True when a rewarded ad can be offered right now.
static func available(node: Node) -> bool:
	if _showing:
		return false
	var ads = _ads(node)   # untyped on purpose: dynamic calls
	return ads != null and ads.has_method("is_rewarded_ready") and bool(ads.is_rewarded_ready())


static func is_showing() -> bool:
	return _showing


## Shows a rewarded ad for `placement`; calls on_granted() if it was earned.
## Returns whether it was granted (awaitable, but callers needn't await).
static func show(node: Node, placement: String, on_granted: Callable) -> bool:
	if not available(node):
		return false
	var ads = _ads(node)   # untyped on purpose: dynamic calls
	_showing = true
	var earned: bool = bool(await ads.show_rewarded(placement))
	_showing = false
	if not earned or not is_instance_valid(node) or not node.is_inside_tree() or not on_granted.is_valid():
		return false
	on_granted.call()
	return true
