class_name Level
## The two shifts: what the clock says and which chores turn up.

enum { NIGHT, DAY }

const COUNT := 2
## Both last eight hours on the wall clock.
const HOURS := 8.0
const STARTS: Array[float] = [22.0, 9.0]
const STARS: Array = [[200, 375, 550], [200, 375, 550]]
## Each opens with a fixed order, so every chore is met once.
const OPENINGS: Array = [
	[[1.5, "feed"], [6.0, "cats"], [22.0, "laundry"], [38.0, "diaper"], [52.0, "cuddle"], [56.0, "litter"], [70.0, "cook"]],
	[[1.5, "feed"], [6.0, "work"], [18.0, "parcel"], [32.0, "tummy"], [44.0, "cats"], [54.0, "cook"], [68.0, "diaper"], [78.0, "laundry"], [92.0, "litter"]],
]
## Nobody delivers a parcel at night, and the office is closed.
const DAY_ONLY: Array[String] = ["tummy", "parcel", "work"]


static func has(level: int, chore: String) -> bool:
	return level == DAY or not chore in DAY_ONLY
