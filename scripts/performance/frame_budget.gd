extends RefCounted

const RESOLUTIONS := [100,85,70,50]
const MIN_FPS := 50
const SLOW_WINDOWS := 3

var last_frame := 0
var window_usec := 0
var frame_count := 0
var slow_windows := 0
var prompted := false

static func resolution(value: Variant) -> int:
	return value if value is int and value in RESOLUTIONS else 100

func reset_samples() -> void:
	last_frame = 0
	window_usec = 0
	frame_count = 0
	slow_windows = 0

func should_suggest(now_usec: int) -> bool:
	if prompted:return false
	var interval := now_usec-last_frame
	if last_frame==0 or interval>500000:
		reset_samples()
		last_frame = now_usec
		return false
	last_frame = now_usec
	window_usec += mini(interval,100000)
	frame_count += 1
	if window_usec<1000000:return false
	slow_windows = slow_windows+1 if frame_count*1000000<MIN_FPS*window_usec else 0
	window_usec = 0
	frame_count = 0
	prompted = slow_windows>=SLOW_WINDOWS
	return prompted

static func tier_for(samples: Array[float], target: int) -> int:
	if samples.size()<8:return 0
	var sorted = samples.duplicate()
	sorted.sort()
	var typical: float = sorted[int(sorted.size()*.75)]
	var budget := 1000.0/target
	return 2 if typical>budget*1.9 else (1 if typical>budget*1.22 else 0)
