class_name LevelBrewer
extends RefCounted
## Runs level generators on a worker thread so a game screen never stalls
## (big Potion Sort / Cursed Vines levels can take a few hundred ms on phones),
## and keeps finished levels so the next one can be "pre-brewed" while the
## current one is played. Results survive scene changes (static cache).
##
##   var work := PotionGenerator.generate.bind(12)
##   var board = LevelBrewer.poll("potion:12", work)   # null until ready: poll each frame
##   LevelBrewer.request("potion:13", PotionGenerator.generate.bind(13))   # pre-brew
##
## The work Callable must be thread-safe: pure generator code only (no nodes,
## no autoloads). Call these from the main thread only.

const KEEP_RESULTS := 6


## One background generation. The task calls a method on this object rather
## than a lambda: a lambda task still un-collected when the app quits crashes
## Godot 4.4 on exit, a bound method doesn't.
class Job:
	extends RefCounted
	var work: Callable
	var result = null

	func run() -> void:
		result = work.call()


static var _tasks: Dictionary = {}     # key -> [task_id, Job]
static var _results: Dictionary = {}   # key -> generated value
static var _order: Array[String] = []  # result keys, oldest first
static var _failed: Dictionary = {}    # key -> true when the worker returned nothing


## Starts generating `key` in the background unless it is ready or running.
static func request(key: String, work: Callable) -> void:
	if _results.has(key) or _tasks.has(key):
		return
	_failed.erase(key)
	var job := Job.new()
	job.work = work
	var id := WorkerThreadPool.add_task(job.run, false, "brew " + key)
	_tasks[key] = [id, job]


## The result for `key` if it is ready, else null (and starts it if needed).
## If the worker failed, generates it right here so the game never hangs.
## The result is shared: pass forget = true if the caller will change it
## (it's then dropped from the cache), or copy it.
static func poll(key: String, work: Callable, forget: bool = false):
	_collect()
	if _failed.has(key):
		_failed.erase(key)
		_put(key, work.call())
	elif not _results.has(key):
		request(key, work)
		return null
	return _take(key, forget)


## Blocks until `key` is generated (tests, or when waiting isn't possible).
## Doesn't collect other finished tasks first: with many brewing at once that
## could evict this key from the bounded cache before it is returned.
static func get_now(key: String, work: Callable, forget: bool = false):
	request(key, work)
	if _tasks.has(key):
		var t: Array = _tasks[key]
		WorkerThreadPool.wait_for_task_completion(t[0])
		_tasks.erase(key)
		_store(key, t[1])
	if _failed.has(key) or not _results.has(key):
		_failed.erase(key)
		_put(key, work.call())
	return _take(key, forget)


static func _take(key: String, forget: bool):
	var r = _results.get(key)
	if forget:
		_results.erase(key)
		_order.erase(key)
	return r


## Moves finished tasks into the result cache.
static func _collect() -> void:
	for key in _tasks.keys():
		var t: Array = _tasks[key]
		if WorkerThreadPool.is_task_completed(t[0]):
			WorkerThreadPool.wait_for_task_completion(t[0])   # frees the task
			_tasks.erase(key)
			_store(key, t[1])


static func _store(key: String, job: Job) -> void:
	if job.result == null:
		push_warning("LevelBrewer: background generation failed for %s" % key)
		_failed[key] = true
		return
	_put(key, job.result)


static func _put(key: String, value) -> void:
	_results[key] = value
	_order.erase(key)
	_order.append(key)
	while _order.size() > KEEP_RESULTS:
		_results.erase(_order.pop_front())


## Waits for running tasks and empties the cache (tests; a clean exit).
static func clear() -> void:
	for key in _tasks.keys():
		WorkerThreadPool.wait_for_task_completion(_tasks[key][0])
	_tasks.clear()
	_results.clear()
	_order.clear()
	_failed.clear()
