extends Node
## Sends key and gamepad presses and checks the game answers.
##
##   godot --headless --fixed-fps 60 --path . -- --controls_test
##
## --shots=DIR also saves staged screenshots (needs a window).
## --only=tracking,looks runs just those parts.

var main: Node
var shots := ""
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			await _wait(0.5)
			for part in arg.trim_prefix("--only=").split(","):
				await call("_" + part)
			_finish()
			return
	_run()


func _run() -> void:
	await _wait(0.5)
	await _shoot("title")
	await _press(KEY_ENTER)
	_check("Enter on the title starts two players", main.game.running and not main.game.solo)

	# The cats climb only when _counter_cats asks them to.
	main.game.cats._next_prowl = INF
	main.game.cats._next_nap = INF
	var sam: Parent = main.game.parents[0]
	var alex: Parent = main.game.parents[1]
	var sam_from := sam.position
	var alex_from := alex.position
	_key(KEY_A, true)
	_key(KEY_RIGHT, true)
	await _wait(0.4)
	_key(KEY_A, false)
	_key(KEY_RIGHT, false)
	_check("A moves Sam left", sam.position.x < sam_from.x - 0.8)
	_check("Right arrow moves Alex right", alex.position.x > alex_from.x + 0.8)
	_check("nobody moves the other parent", is_equal_approx(sam.position.z, sam_from.z) and is_equal_approx(alex.position.z, alex_from.z))

	_key(KEY_LEFT, true)
	await _wait(0.1)
	await _press(KEY_SHIFT)
	_check("Shift dashes Alex", alex._dash_wait > 0.0)
	_key(KEY_LEFT, false)

	var crib: Station = main.game.station("crib")
	_stand(sam, crib, Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("E picks up the baby", sam.held == Items.BABY and main.game.baby.place == sam)
	await _press(KEY_E)
	_check("E lays the baby back", sam.held == Items.NONE and main.game.baby.place == crib)

	_stand(alex, main.game.station("bed"), Vector3(-1, 0, 0))
	alex.stress = 60.0
	await _wait(0.1)
	await _press(KEY_ENTER)
	await _wait(1.5)
	_check("Alex naps and calms down", alex.state == Parent.State.RESTING and alex.stress < 50.0)
	_check("with their eyes closed", alex._eyes[0].scale.y < 1.0 and sam._eyes[0].scale == Vector3.ONE)
	await _shoot("nap")
	await _press(KEY_ENTER)
	_check("Enter gets Alex up", alex.state == Parent.State.FREE)

	sam.hold(Items.BOTTLE)
	_stand(sam, main.game.station("formula"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(0.5)
	_check("mixing formula takes time", sam.state == Parent.State.WORKING and sam.held == Items.BOTTLE)
	await _wait(1.6)
	_check("then gives a cold bottle", sam.held == Items.COLD_BOTTLE)

	await _press(KEY_ESCAPE)
	var before: float = main.game.elapsed
	await _wait(0.5)
	_check("Esc pauses", main.game.elapsed == before)
	await _shoot("pause")
	await _press(KEY_ESCAPE)
	await _wait(0.2)
	_check("Esc again resumes", main.game.elapsed > before)

	await _counter_cats(sam)
	await _cat_fight(sam)
	await _spoiled_bottle()
	await _burnouts(sam, alex)
	await _litter()
	await _cat_errands()
	await _sweeping()
	await _drying()
	await _burping()
	await _cat_nap()
	_facing_the_room()
	_easing()
	_rooms()
	_wall_clock()
	await _bathroom()
	await _television()
	await _baby_sleeps()
	await _shift()
	await _tummy()
	await _package()
	await _cooking()
	await _desk()
	await _wild_cats()
	await _solo()
	await _breastfeeding()
	await _both_ways()
	_any_parent_nurses()
	await _tracking()
	await _lone_parent()
	await _title_choices()
	await _names()
	await _looks()
	await _gamepads()
	await _touch()
	await _online()
	_words()
	await _portuguese()
	_finish()


func _finish() -> void:
	print("CONTROLS ", "FAILED %d" % failures if failures else "ok")
	get_tree().quit(1 if failures else 0)


func _send_cat(station: Station) -> Cat:
	var cat: Cat = main.game.cats._list[0]
	cat.position = House.to_world(station.front_cell())
	cat.sneak_to(station)
	await _wait(Cat.JUMP_TIME + 0.2)
	return cat


func _counter_cats(sam: Parent) -> void:
	var game: Game = main.game
	var counter: Station = game.stations.filter(func(s: Station) -> bool: return s.kind == "counter")[0]
	sam.hold(Items.NONE)
	counter._set_item(Items.CLEAN_LAUNDRY)
	var cat := await _send_cat(counter)
	_check("a cat jumps on the counter", counter.cat == cat and cat.position.y > 0.7)
	await _wait(2.0)
	await _shoot("cat_on_counter")
	_stand(sam, counter, Vector3(0, 0, 1))
	await _wait(0.1)
	await _shoot("shoo_prompt")
	await _press(KEY_E)
	_check("E shoos the cat and saves the laundry", counter.cat == null and counter.item == Items.CLEAN_LAUNDRY and sam.held == Items.NONE)
	_check("the saved item slides back", counter._item_node.position.is_equal_approx(counter.item_spot()))
	await _wait(1.0)
	_check("the cat is back on the floor", is_zero_approx(cat.position.y) and cat.mood in [Cat.Mood.ROAM, Cat.Mood.ERRAND])

	await _send_cat(counter)
	await _wait(Cat.PAW_TIME + Dropped.FALL_TIME + 0.2)
	_check("left alone, it knocks the laundry down dirty", counter.item == Items.NONE and game.dropped.size() == 1 and game.dropped[0].item == Items.DIRTY_LAUNDRY)
	await _shoot("laundry_on_floor")
	sam.position = game.dropped[0].position
	await _wait(0.1)
	await _press(KEY_E)
	_check("E picks it up", sam.held == Items.DIRTY_LAUNDRY and game.dropped.is_empty())
	sam.hold(Items.NONE)
	sam.position = House.to_world(Vector2i(7, 3))

	var rack := game.station("rack")
	await _send_cat(rack)
	await _wait(Cat.PAW_TIME + Dropped.FALL_TIME + 0.2)
	_check("a bottle off the rack needs a wash", rack.stock == 1 and game.dropped[0].item == Items.DIRTY_BOTTLE)
	for kind: String in ["cat_food", "formula"]:
		var before := game.messes.size()
		await _send_cat(game.station(kind))
		await _wait(1.5)
		await _shoot("cat_on_" + kind)
		await _wait(Cat.PAW_TIME - 1.5 + Dropped.FALL_TIME + 0.2)
		_check("%s spills on the floor" % kind, game.messes.size() == before + 1 and game.dropped.size() == 1)
	await _shoot("spills")

	game.dropped[0]._pick_up(sam)
	sam.hold(Items.NONE)
	rack.stock = Station.BOTTLES
	rack._refresh()
	for mess: Mess in game.messes.duplicate():
		mess._clean(sam)
	sam.hold(Items.NONE)
	var empty_cat: Cat = await _send_cat(counter)
	_check("a cat ignores an empty counter", counter.cat == null and empty_cat.mood == Cat.Mood.ROAM)


func _cat_fight(sam: Parent) -> void:
	var game: Game = main.game
	game.cats._next = 0.0
	sam.stress = 20.0
	game.parents[1].stress = 20.0
	for type: String in ["feed", "diaper", "cuddle", "laundry", "cats"]:
		game.chores.add(type)
	game.chores.find("diaper").left = 5.0
	for i in 200:
		if game.cats.fight:
			break
		await _wait(0.1)
	_check("the cats meet and fight", game.cats.fight != null)
	# However long that took, nobody burns out yet.
	sam.stress = 20.0
	game.parents[1].stress = 20.0
	await _wait(Cats.BREAKS_AFTER + 0.5)
	_check("a long fight breaks something", game.messes.size() == 1)
	await _shoot("fight")
	sam.hold(Items.NONE)
	_stand(sam, game.cats.fight, _open_side(game.cats.fight) * 0.8)
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.3)
	_check("Sam breaks up the fight", game.cats.fight == null and sam.stats.fights == 1)


func _spoiled_bottle() -> void:
	var warmer: Station = main.game.station("warmer")
	warmer._set_item(Items.COLD_BOTTLE)
	warmer.timer = Station.WARM_TIME - 0.1
	await _wait(0.3)
	_check("the warmer warms a bottle", warmer.item == Items.WARM_BOTTLE)
	warmer.timer = Station.WARM_TIME + Station.SPOIL_TIME - 0.1
	await _wait(0.3)
	_check("a forgotten bottle spoils", warmer.item == Items.SPOILED_BOTTLE)


func _burnouts(sam: Parent, alex: Parent) -> void:
	sam.stress = 99.9
	alex.stress = 10.0
	await _wait(0.5)
	_check("full stress burns Sam out", sam.state == Parent.State.BURNED_OUT and main.game.running)
	await _shoot("burnout")
	main.game.baby.move_to(sam)
	_stand(alex, sam, Vector3(0.8, 0, 0))
	await _wait(0.1)
	await _press(KEY_ENTER)
	_check("Alex can take the baby from a burned out Sam", alex.held == Items.BABY and sam.held == Items.NONE)
	await _wait(Parent.BURNOUT_TIME)
	_check("Sam recovers", sam.state == Parent.State.FREE)
	sam.stress = 99.9
	alex.stress = 99.9
	await _wait(1.6)
	_check("both burned out ends the night", not main.game.running)
	await _shoot("collapsed")


func _litter() -> void:
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	var sam: Parent = game.parents[0]
	var boxes := game.stations.filter(func(s: Station) -> bool: return s.kind == "litter")
	_check("one litter box per cat", boxes.size() == 2)
	_check("clean boxes need nothing", boxes[0].offer(sam) == null)
	game.chores.add("litter")
	await _wait(0.2)
	await _shoot("litter")
	_stand(sam, boxes[0], Vector3(0, 0, -1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.5)
	_check("E scoops a box into a bag", sam.held == Items.LITTER and boxes[0].stock == 0)
	_stand(sam, game.station("bin"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("one box isn't enough", sam.held == Items.NONE and game.chores.active("litter"))
	_stand(sam, boxes[1], Vector3(0, 0, -1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.5)
	_stand(sam, game.station("bin"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("both boxes in the bin finish the chore", not game.chores.active("litter") and game.score > 0)


func _until(done: Callable) -> bool:
	for i in 200:
		if done.call():
			return true
		await _wait(0.1)
	return false


func _cat_errands() -> void:
	main.play()
	var game: Game = main.game
	var cats := game.cats._list
	game.cats._next_prowl = INF
	game.cats._next = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	var bowl := game.station("bowl")
	cats[0].position = House.to_world(Vector2i(9, 7))
	cats[1].position = House.to_world(Vector2i(11, 5))
	game.chores._bring("cats")
	_check("the bowl stays full until the cats come", bowl.stock == Station.FULL_BOWL and not game.chores.active("cats"))
	await _until(func() -> bool: return cats.all(func(cat: Cat) -> bool: return cat.mood == Cat.Mood.EAT))
	_check("both cats eat, each from its own dish", cats[0].mood == Cat.Mood.EAT and cats[1].mood == Cat.Mood.EAT and cats[0].position.distance_to(cats[1].position) > 0.35)
	await _shoot("cats_eat")
	await _until(func() -> bool: return bowl.stock != Station.FULL_BOWL)
	_check("one empty dish is no chore yet", bowl.stock in [1, 2] and not game.chores.active("cats") or bowl.stock == 0)
	_check("the chore comes with the empty bowl", await _until(func() -> bool: return game.chores.active("cats")) and bowl.stock == 0)
	_check("with no food showing", not bowl._props[0].visible and not bowl._props[1].visible)
	var sam: Parent = game.parents[0]
	sam.hold(Items.CAT_FOOD)
	bowl.offer(sam).act.call()
	_check("feeding them fills both dishes", bowl.stock == Station.FULL_BOWL and bowl._props[1].visible and bowl._props[1].scale == Station.FOOD_SHAPE)

	var boxes := game.stations.filter(func(s: Station) -> bool: return s.kind == "litter")
	game.chores._bring("litter")
	_check("the boxes stay clean until the cats go", not game.litter_soiled() and not game.chores.active("litter"))
	await _until(func() -> bool: return cats.any(func(cat: Cat) -> bool: return cat.mood == Cat.Mood.DIG))
	await _wait(0.5)
	_check("a cat sits in its own box", range(2).any(func(i: int) -> bool: return cats[i].mood == Cat.Mood.DIG and House.to_cell(cats[i].position) == House.to_cell(boxes[i].position)))
	await _shoot("cats_litter")
	_check("the chore comes once both have been", await _until(func() -> bool: return game.chores.active("litter")) and boxes[0].stock == 1 and boxes[1].stock == 1)
	_check("and the cats wander off again", await _until(func() -> bool: return cats.all(func(cat: Cat) -> bool: return cat.mood == Cat.Mood.ROAM and House.is_floor(House.to_cell(cat.position)))))


func _sweeping() -> void:
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	var sam: Parent = game.parents[0]
	game.add_mess(House.to_world(Vector2i(7, 3)), Items.CAT_FOOD)
	game.add_mess(House.to_world(Vector2i(9, 7)))
	sam.position = game.messes[0].position + Vector3(0, 0, 0.3)
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(2.0)
	_check("sweeping fills a dustpan, without points yet", sam.held == Items.DUSTPAN and game.messes.size() == 1 and game.score == 0)
	await _shoot("dustpan")
	_check("which has to be emptied before the next mess", not game.messes[0].offer(sam).ok)
	_stand(sam, game.station("bin"), Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("the bin takes it and pays", sam.held == Items.NONE and game.score == 5 and sam.stats.chores == 1)
	var counter: Station = game.stations.filter(func(s: Station) -> bool: return s.kind == "counter")[0]
	counter._set_item(Items.DUSTPAN)
	await _send_cat(counter)
	await _wait(Cat.PAW_TIME + Dropped.FALL_TIME + 0.2)
	_check("a cat can spill it all again", game.messes.size() == 2 and game.messes[1].of == Items.DUSTPAN)
	await _shoot("dustpan_spilled")


func _drying() -> void:
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	var sam: Parent = game.parents[0]
	var washer := game.station("washer")
	var dryer := game.station("dryer")
	game.chores.add("laundry")
	game.station("hamper")._take_laundry(sam)
	_check("the dryer doesn't take dirty laundry", not dryer.offer(sam).ok)
	washer.offer(sam).act.call()
	washer.timer = Station.WASH_TIME - 0.05
	await _wait(0.2)
	_check("the washer gives wet laundry", washer.item == Items.WET_LAUNDRY and game.chores.step("laundry") == 2)
	washer.offer(sam).act.call()
	_check("which can't go in the wardrobe", sam.held == Items.WET_LAUNDRY and not game.station("wardrobe").offer(sam).ok)
	await _shoot("wet_laundry")
	_stand(sam, dryer, Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	_check("the dryer takes it", dryer.item == Items.WET_LAUNDRY and dryer._props[0].visible and sam.held == Items.NONE)
	await _wait(3.0)
	_check("and takes time to dry", dryer.progress() > 0.2 and not dryer.offer(sam).ok)
	await _shoot("drying")
	dryer.timer = Station.DRY_TIME - 0.05
	await _wait(0.2)
	_check("then it's dry", dryer.item == Items.CLEAN_LAUNDRY and game.chores.step("laundry") == 3)
	await _shoot("dry")
	await _press(KEY_E)
	_check("E takes it", sam.held == Items.CLEAN_LAUNDRY and not dryer._props[0].visible)
	game.station("wardrobe").offer(sam).act.call()
	_check("and the wardrobe finishes the chore", not game.chores.active("laundry") and game.score > 0)


func _cat_nap() -> void:
	main.choice.cat_looks = [TABBY.duplicate(), TABBY.duplicate()] as Array[Dictionary]
	main.play()
	var game: Game = main.game
	var sam: Parent = game.parents[0]
	game.cats._next_prowl = INF
	game.cats._next = 99.0
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	game.cats._next_nap = 0.0
	_check("a cat picks the sofa or the bed for a nap", await _until(func() -> bool: return game.cats._list.any(func(each: Cat) -> bool: return each.napping())))
	var cat: Cat = game.cats._list.filter(func(each: Cat) -> bool: return each.napping())[0]
	var seat := cat.perch
	_check("one of the soft places", seat.kind in ["sofa", "bed"])
	cat._jump_off()
	await _wait(0.5)
	await _bed_nap(cat)
	seat = game.station("sofa")
	cat.position = House.to_world(seat.front_cell())
	cat.nap_on(seat)
	await _until(cat.napping)
	await _wait(0.5)
	_check("curled up with its eyes closed", seat.kind == "sofa" and seat.cat == cat and cat._eyes[0].scale.y < 0.5 and not cat._irises[0].visible and cat.position.y > 0.4)
	await _shoot("cat_nap")
	_stand(sam, seat, Vector3(1, 0, 0))
	await _wait(0.1)
	_check("its seat is taken", sam.target_offer.text == "Wake %s" % cat.cname)
	var other: Station = game.stations.filter(func(s: Station) -> bool: return s.kind == "sofa" and s != seat)[0]
	_check("but the other one is free", other.offer(sam).text == "Sit down")
	var score := game.score
	await _press(KEY_E)
	await _wait(1.0)
	_check("waking it frees the seat, for no points", seat.cat == null and game.score == score and cat.mood == Cat.Mood.ROAM and cat._eyes[0].scale == Vector3.ONE and cat._irises[0].visible)
	cat.position = House.to_world(seat.front_cell())
	cat.nap_on(seat)
	_check("left alone, it gets up by itself", await _until(func() -> bool: return cat.napping()) and await _until(func() -> bool: return cat.mood == Cat.Mood.ROAM or cat._nap_left <= 0.0))
	await _wait(0.6)
	_check("and leaves the sofa", seat.cat == null and is_zero_approx(cat.position.y))
	main.choice.cat_looks = [{}, {}] as Array[Dictionary]


func _bed_nap(cat: Cat) -> void:
	var game: Game = main.game
	var sides := game.stations.filter(func(s: Station) -> bool: return s.kind == "bed")
	_check("the bed has a side for each parent", sides.size() == 2 and absf(sides[0].position.x - sides[1].position.x) == 1.0)
	cat.position = House.to_world(sides[0].front_cell())
	cat.nap_on(sides[0])
	await _until(cat.napping)
	game.parents[1].rest_at(sides[1])
	await _wait(0.5)
	_check("a cat sleeps on one side and a parent on the other", sides[0].cat == cat and cat.position.y > 0.5 and game.parents[1].asleep())
	_check("which takes that side", sides[0].offer(game.parents[0]).text == "Wake %s" % cat.cname)
	await _shoot("bed_nap")
	game.parents[1]._get_up()
	cat.wake()
	await _wait(0.5)
	_check("until it is woken", sides[0].cat == null)
	game.parents[0].rest_at(sides[0])
	game.parents[1].rest_at(sides[1])
	await _wait(0.5)
	_check("both parents fit", game.parents.all(func(p: Parent) -> bool: return p.asleep()))
	await _shoot("bed_both")
	for p in game.parents:
		p._get_up()


func _burping() -> void:
	main.choice = NightSetup.new()
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	var sam: Parent = game.parents[0]
	var crib := game.station("crib")
	game.chores.add("feed")
	sam.hold(Items.WARM_BOTTLE)
	crib.offer(sam).act.call()
	_check("a fed baby needs a burp", game.chores.active("burp") and not game.chores.active("feed"))
	sam.hold(Items.NONE)
	_stand(sam, crib, Vector3(0, 0, 1))
	await _wait(0.1)
	_check("and doesn't sleep before it", not game.baby.asleep)
	await _press(KEY_E)
	await _wait(0.1)
	_check("holding them offers it, even next to the crib", sam.held == Items.BABY and sam.target_offer.text == "Burp the baby" and game.chores.step("burp") == 1)
	await _shoot("burp_prompt")
	await _press(KEY_E)
	await _wait(1.0)
	_check("patting takes a moment", sam.burping() and game.chores.active("burp"))
	await _shoot("burping")
	await _wait(1.8)
	_check("then they burp and settle", not game.chores.active("burp") and game.baby.asleep and sam.stats.chores == 2)
	await _shoot("burped")
	await _press(KEY_E)
	_check("and can be laid down", sam.held == Items.NONE and game.baby.place == crib)
	var counter: Station = game.stations.filter(func(s: Station) -> bool: return s.kind == "counter")[0]
	counter._set_item(Items.CLEAN_LAUNDRY)
	game.chores.add("burp")
	game.baby.move_to(sam)
	await _send_cat(counter)
	_stand(sam, counter, Vector3(0, 0, 1))
	await _wait(0.1)
	_check("a cat still comes first", sam.target_offer.text == "Shoo the cat")
	_check("and a burp never comes up by itself", range(50).all(func(_i: int) -> bool:
		game.chores.list.clear()
		game.chores._add_random()
		return not game.chores.active("burp")))


func _baby_sleeps() -> void:
	main.play()
	var game: Game = main.game
	await _wait(0.3)
	_check("the baby sleeps while nothing is needed", game.baby.asleep and game.baby._eyes.size() == 2 and game.baby._eyes[0].scale.x < 1.0)
	await _shoot("baby_asleep")
	game.chores.add("diaper")
	await _wait(0.1)
	_check("and wakes up for a diaper", not game.baby.asleep and game.baby._eyes[0].scale == Vector3.ONE)


func _facing_the_room() -> void:
	var stuck: Array = main.game.stations.filter(func(s: Station) -> bool:
		return not s.kind in ["tub", "toys", "dining"] and not House.is_floor(s.front_cell()))
	_check("no furniture faces a wall", stuck.is_empty())
	_check("and the wardrobe shows its doors", main.game.station("wardrobe").edge() != Vector2i.UP)


## The first chores and the cats wait longer for somebody playing alone.
func _easing() -> void:
	var waits := func(family: int, one_player: bool) -> Array:
		main.choice = NightSetup.new()
		main.choice.family = family
		main.choice.one_player = one_player
		main.play()
		var game: Game = main.game
		game.chores._time = game.chores.opening()[0][0] + 0.1
		game.chores._physics_process(0.0)
		return [game.cats._next / Cats.FIRST_FIGHT, game.cats._next_prowl / Cats.FIRST_PROWL, game.chores._opened]
	_check("two players get the night at full speed", waits.call(0, false) == [1.0, 1.0, 1])
	var alone: Array = waits.call(0, true)
	_check("one player gets slower cats and first chores", is_equal_approx(alone[0], Game.SOLO_EASE) and is_equal_approx(alone[1], Game.SOLO_EASE) and alone[2] == 0)
	var lone: Array = waits.call(3, true)
	_check("and so does a solo parent", is_equal_approx(lone[0], Game.LONE_EASE) and lone[2] == 0)
	main.choice = NightSetup.new()
	main.play()


## Room by room, without going through the doors of any other.
func _rooms() -> void:
	var nursery := Rect2i(5, 1, 5, 4)
	var kitchen := Rect2i(11, 1, 7, 4)
	var bathroom := Rect2i(1, 1, 3, 4)
	var bedroom := Rect2i(1, 6, 5, 4)
	var laundry := Rect2i(14, 6, 4, 4)
	_check("the bathroom is only off the bedroom", _leads(bathroom, [bedroom]) and not _leads(bathroom, [nursery, kitchen, laundry]))
	_check("the nursery has no door to the kitchen", not _leads(nursery, [kitchen, bathroom]))
	var living := Rect2i(7, 6, 6, 4)
	_check("the bed has a table on each side", main.game.stations.filter(func(s: Station) -> bool: return s.kind == "nightstand").size() == 2)
	_check("the laundry area is only off the kitchen", _leads(laundry, [kitchen]) and not _leads(laundry, [living, nursery, bedroom]))
	_check("with the machines and the litter boxes in it", main.game.stations.filter(func(s: Station) -> bool: return s.kind in ["washer", "dryer", "litter", "hamper"]).all(func(s: Station) -> bool: return laundry.has_point(House.to_cell(s.position))))
	var cells := House.floor_cells()
	_check("you can walk everywhere", cells.all(func(cell: Vector2i) -> bool: return not main.game.nav.get_id_path(cells[0], cell).is_empty()))


## Whether you can get from one room straight into any of the others, going
## through nothing but the doorway between them.
func _leads(from: Rect2i, rooms: Array) -> bool:
	for cell in House.floor_cells():
		if not from.has_point(cell):
			continue
		for side: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			var beyond := cell + side * 2
			if House.is_floor(cell + side) and House.is_floor(beyond) and rooms.any(func(room: Rect2i) -> bool: return room.has_point(beyond)):
				return true
	return false


func _wall_clock() -> void:
	var world: Node3D = main.game.world
	var at := func(hand: String) -> Vector3: return Vector3.UP.rotated(Vector3.BACK, world.get_node("Clock/" + hand).rotation.z)
	House.set_clock(world, 22.0)
	_check("the wall clock starts at ten", at.call("Hour").x < -0.8 and at.call("Hour").y > 0.4 and at.call("Minute").y > 0.99)
	House.set_clock(world, 3.0)
	_check("says three at three", at.call("Hour").x > 0.99)
	House.set_clock(world, 6.0)
	_check("and six in the morning", at.call("Hour").y < -0.99 and at.call("Minute").y > 0.99)


func _quiet_night() -> Game:
	main.choice = NightSetup.new()
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.cats._next_nap = INF
	game.cats._next = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	return game


func _quiet_day() -> Game:
	_quiet_night()
	main.choice.level = Level.DAY
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.cats._next_nap = INF
	game.cats._next = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	return game


func _shift() -> void:
	main.choice = NightSetup.new()
	main._to_title()
	await _wait(0.1)
	main._title.shifts[Level.DAY].grab_focus()
	await _press(KEY_ENTER)
	_check("the title switches to the day", main.choice.by_day() and main._title.shifts[Level.DAY].has_focus() and main.game.night_setup.by_day())
	await _wait(0.3)
	await _shoot("day_title")
	await _press(KEY_DOWN)
	_check("and leads down to the ways to play", main._title.ways.together.has_focus())
	await _press(KEY_ENTER)
	var game: Game = main.game
	_check("the day starts at nine", game.running and is_equal_approx(floorf(game.hour()), 9.0))
	game.elapsed = Game.NIGHT * 0.5
	game._set_daylight(0.5)
	_check("and is at one halfway", is_equal_approx(game.hour(), 13.0))
	_check("with the lamps off", game._lamps.all(func(lamp: OmniLight3D) -> bool: return lamp.light_energy == 0.0))
	_check("a day goes over the line", NightSetup.unpacked(main.choice.packed()).by_day())
	for level in Level.COUNT:
		main.choice.level = level
		main.play()
		game = main.game
		var met := {}
		for i in 300:
			game.chores.list.clear()
			game.chores._add_random()
			for chore in game.chores.list:
				met[chore.type] = true
		_check("the right chores come up %s" % ["at night", "by day"][level], ["tummy", "parcel", "work"].all(func(type: String) -> bool: return met.has(type) == (level == Level.DAY)) and met.has("cook"))
		_check("and it opens with them all", Chores.TYPES.keys().all(func(type: String) -> bool:
			return type in ["burp", "cuddle"] or not Level.has(level, type) or game.chores.opening().any(func(entry: Array) -> bool: return entry[1] == type)))
	_check("cooking at night is a snack", main.game.chores.info("cook").title == "Cook a meal")
	main.choice = NightSetup.new()
	main.play()
	_check("only at night", main.game.chores.info("cook").title == "Midnight snack")


func _use(p: Parent, thing: Node3D, offset := Vector3.ZERO) -> void:
	_stand(p, thing, offset if offset else _open_side(thing))
	await _wait(0.1)
	await _press(KEY_E)


func _tummy() -> void:
	var game := _quiet_day()
	var sam := game.parents[0]
	var mat := game.station("mat")
	game.baby.move_to(sam)
	_stand(sam, mat, _open_side(mat))
	await _wait(0.1)
	_check("the mat waits for tummy time", sam.target != mat)
	game.chores.add("tummy")
	_check("which starts with the baby in arms", game.chores.step("tummy") == 0)
	await _wait(0.1)
	await _press(KEY_E)
	_check("the baby goes on the mat", game.baby.place == mat and game.chores.step("tummy") == 1)
	await _press(KEY_E)
	await _wait(1.0)
	_check("playing takes a while", sam.state == Parent.State.WORKING and game.chores.active("tummy"))
	await _shoot("day_tummy")
	await _wait(Station.PLAY_TIME)
	_check("and ends in giggles", not game.chores.active("tummy") and sam.stats.chores == 1)
	await _press(KEY_E)
	_check("then the baby can be picked up", sam.held == Items.BABY)


func _package() -> void:
	var game := _quiet_day()
	var sam := game.parents[0]
	var door := game.station("door")
	_check("nothing waits at the door", door.offer(sam) == null and not door._props[0].visible)
	game.chores.add("parcel")
	await _wait(0.2)
	await _shoot("day_parcel")
	_check("until the bell rings", door._props[0].visible)
	await _use(sam, door, Vector3(0, 0, 1.05))
	_check("the package comes inside", sam.held == Items.PARCEL and door.stock == 0 and game.chores.step("parcel") == 1)
	_check("and can go back if there's no room", door.offer(sam).ok)
	var counter := game.station("counter")
	await _use(sam, counter)
	_check("it goes on a counter", counter.item == Items.PARCEL and counter.offer(sam).text == "Open the package")
	await _press(KEY_E)
	await _wait(2.3)
	_check("opening it gives diapers", sam.held == Items.DIAPER_PACK and counter.item == Items.NONE and game.chores.step("parcel") == 2)
	await _use(sam, game.station("diapers"))
	await _wait(1.5)
	_check("the shelf takes them", sam.held == Items.NONE and not game.chores.active("parcel") and game.score > 20)


func _cooking() -> void:
	var game := _quiet_day()
	var sam := game.parents[0]
	var fridge := game.station("fridge")
	var stove := game.station("stove")
	_check("the fridge is only furniture until somebody is hungry", fridge.offer(sam) == null)
	game.chores.add("cook")
	await _use(sam, fridge)
	_check("the fridge has ingredients", sam.held == Items.GROCERIES and game.chores.step("cook") == 1)
	await _use(sam, stove)
	_check("the stove cooks them", stove.item == Items.GROCERIES and stove._props[0].visible and stove.loose() == Items.NONE)
	_check("one meal at a time", fridge.offer(sam) == null)
	await _wait(1.0)
	_check("with a bar", stove.progress() > 0.05)
	await _shoot("day_cooking")
	await _wait(Station.COOK_TIME)
	_check("until it's ready", stove.item == Items.MEAL and stove.danger() >= 0.0 and not stove._props[0].visible and stove.loose() == Items.MEAL)
	await _press(KEY_E)
	_check("the meal comes off", sam.held == Items.MEAL and game.chores.step("cook") == 2)
	_check("but nobody takes it to bed", not game.station("bed").offer(sam).ok)
	sam.stress = 60.0
	_check("nor to the sofa", game.station("sofa").offer(sam).text == "Eat at the table")
	var seats := game.stations.filter(func(s: Station) -> bool: return s.kind == "dining")
	_check("there is a table for two", seats.size() == 2)
	game.parents[1].rest_at(seats[1])
	await _use(sam, seats[0])
	await _wait(1.0)
	_check("it is eaten at the table", sam.care == "eat" and sam.care_progress() > 0.1 and not sam.asleep())
	await _shoot("day_eating")
	await _wait(Parent.EAT_TIME)
	_check("which calms down", sam.held == Items.NONE and sam.stress < 40.0 and not game.chores.active("cook") and sam.state == Parent.State.RESTING)
	sam._get_up()
	game.chores.add("cook")
	stove._set_item(Items.MEAL)
	stove.timer = Station.COOK_TIME + Station.BURN_TIME - 0.1
	await _wait(0.3)
	_check("a forgotten meal burns", stove.item == Items.BURNT_MEAL and game.chores.step("cook") == 0)
	sam.hold(Items.BURNT_MEAL)
	_check("and goes in the bin", game.station("bin").offer(sam).ok and not game.station("dining").offer(sam).ok)


func _desk() -> void:
	var game := _quiet_day()
	var sam := game.parents[0]
	var desk := game.station("desk")
	for chore: String in Chores.TYPES:
		_check("the English steps of %s fit too" % chore, _step_lines(game.hud, Chores.TYPES[chore].steps, 128.0) <= 2)
	_check("no work, no computer", desk.offer(sam) == null and not desk.tempting())
	game.chores.add("work")
	_stand(sam, desk, Vector3(1, 0, -1))
	_check("nobody works from the doorway", desk.offer(sam) == null)
	await _use(sam, desk)
	await _wait(5.0)
	_check("work takes a while", sam.state == Parent.State.WORKING and desk.user == sam and desk.progress() < 0.0)
	await _shoot("day_work")
	sam._stop_work()
	var saved := desk.timer
	await _wait(0.5)
	_check("and keeps what is done", saved > 4.5 and desk.timer == saved and desk.progress() > 0.4)
	var cat := await _send_cat(desk)
	_check("a cat gets on the keyboard", desk.cat == cat)
	await _wait(1.0)
	await _shoot("day_keyboard")
	_check("nobody can work there", desk.offer(sam).text == "Shoo the cat")
	await _wait(Cat.PAW_TIME)
	_check("and undoes some of it", desk.cat == null and is_equal_approx(desk.timer, saved - Station.TYPO_TIME) and game.dropped.is_empty())
	await _use(sam, desk)
	await _wait(Station.DESK_TIME - desk.timer + 0.3)
	_check("the rest still gets done", not game.chores.active("work") and desk.timer == 0.0 and sam.state == Parent.State.FREE)


func _wild_cats() -> void:
	var game := _quiet_night()
	var cats := game.cats._list
	game.station("counter")._set_item(Items.CLEAN_LAUNDRY)
	game.cats.tempt(cats[0])
	game.cats.tempt(cats[1])
	_check("both cats get into trouble at once", cats.all(func(cat: Cat) -> bool: return cat.mood == Cat.Mood.SNEAK) and cats[0].perch != cats[1].perch)
	game = _quiet_night()
	cats = game.cats._list
	var sam := game.parents[0]
	sam.stress = 20.0
	cats[0].zoom()
	_check("a cat races around the house", cats[0].mood == Cat.Mood.ZOOM and cats[0]._path.size() > 15)
	sam.position = cats[0].position
	await _wait(0.1)
	_check("right between your feet", sam.stress > 24.0 and sam.stress < 26.0)
	await _shoot("zoomies")
	_check("and then finds something to push", await _until(func() -> bool: return cats[0].mood != Cat.Mood.ZOOM) and cats[0].mood == Cat.Mood.SNEAK and cats[0]._startled.count(sam) == 1)


func _bathroom() -> void:
	var game := _quiet_night()
	var sam := game.parents[0]
	var tub := game.station("tub")
	var usual := game.stress_rate(sam)
	sam.stress = 60.0
	_stand(sam, tub, Vector3(1, 0, 0.4))
	await _wait(0.1)
	_check("the bathtub offers a bath", sam.target_offer.text == "Take a bath")
	await _press(KEY_E)
	await _wait(1.0)
	_check("a bath has a bar and open eyes", sam.care_progress() > 0.0 and not sam.asleep() and tub.user == sam)
	_check("nobody else fits", tub.offer(game.parents[1]).text == "Taken")
	await _shoot("bath")
	await _wait(5.4)
	_check("then Sam gets out by themselves, calmer and fresh", sam.state == Parent.State.FREE and tub.user == null and sam.stress < 20.0 and sam.fresh > 35.0)
	_check("and stress climbs half as fast", is_equal_approx(game.stress_rate(sam), usual * 0.5))
	sam.fresh = 0.0
	var toilet := game.station("toilet")
	sam.stress = 60.0
	_stand(sam, toilet, Vector3(0, 0, 1))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.0)
	await _shoot("toilet")
	_check("the toilet takes a moment", sam.seat == toilet and sam.care == "toilet")
	await _wait(1.9)
	_check("and helps", sam.state == Parent.State.FREE and sam.stress < 42.0)
	_check("then it has to refill", toilet.offer(sam).text == "Still refilling")
	toilet.timer = 0.05
	await _wait(0.2)
	_check("before the next visit", toilet.offer(sam).ok)
	sam.stress = 60.0
	sam.rest_at(toilet)
	await _wait(0.5)
	await _press(KEY_E)
	_check("leaving early leaves it ready", sam.state == Parent.State.FREE and sam.care == "" and toilet.timer == 0.0)
	var basin := game.station("basin")
	_stand(sam, basin, Vector3(-1, 0, 0))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.8)
	_check("washing your face helps for a while", sam.fresh > 10.0 and basin.offer(sam).text == "Already fresh")
	await _shoot("basin")
	sam.hold(Items.DIAPER)
	_check("not with your hands full", not tub.offer(sam).ok and not toilet.offer(sam).ok and not basin.offer(sam).ok)
	sam.hold(Items.BABY)
	_check("and not with the baby", [tub, toilet, basin].all(func(s: Station) -> bool: return s.offer(sam).text == "Not with the baby!"))
	sam.hold(Items.NONE)


func _television() -> void:
	var game := _quiet_night()
	var tv := game.station("tv")
	await _wait(0.1)
	_check("the TV is off", not tv._light.material_override.emission_enabled)
	var sam := game.parents[0]
	sam.rest_at(game.station("sofa"))
	await _wait(0.5)
	_check("the TV comes on for whoever sits on the sofa", tv._light.material_override.emission_enabled)
	await _shoot("tv")
	var sofas := game.stations.filter(func(s: Station) -> bool: return s.kind == "sofa")
	_check("the sofa and the TV face each other", sofas.all(func(s: Station) -> bool: return s.edge() == -tv.edge() and absf(s.position.z - tv.position.z) < 0.6 and (tv.position - s.position).dot(Vector3(s.edge().x, 0, s.edge().y)) > 2.0))
	sam._get_up()
	await _wait(0.1)
	_check("and goes off again", not tv._light.material_override.emission_enabled)


func _letter(letter: String) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0)
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(0.05)


func _names() -> void:
	main.choice = NightSetup.new()
	main._to_title()
	await _wait(0.2)
	await _press(KEY_RIGHT)
	_check("the family is to the right of the menu", main._title.family_button.has_focus())
	await _press(KEY_ENTER)
	_check("and opens its own page", main._family != null)
	await _wait(0.1)
	await _press(KEY_DOWN)
	await _press(KEY_DOWN)
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	_check("the name fields are reachable by keyboard", field == main._family.name_fields[0])
	for letter in "Pimi":
		await _letter(letter)
	_check("typing renames a parent", main.choice.parent_name(0) == "Pimi" and main._family != null)
	_check("typing M doesn't mute", not AudioServer.is_bus_mute(0))
	await _press(KEY_ENTER)
	await _letter("x")
	_check("typing after Enter carries on", field.text == "Pimix")
	await _press(KEY_BACKSPACE)
	_check("and so does Backspace", field.text == "Pimi" and main.choice.parent_name(0) == "Pimi")
	_stick(7, JOY_AXIS_LEFT_Y, 0.8)
	await _wait(0.1)
	_stick(7, JOY_AXIS_LEFT_Y, 0.0)
	_check("a drifting stick doesn't leave the name", field.has_focus() and field.is_editing())
	var other: LineEdit = main._family.name_fields[3]
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = other.get_global_rect().get_center()
		get_viewport().push_input(click, true)
		await _wait(0.05)
	await _letter("B")
	_check("clicking a name picks all of it", other.text == "B" and main.choice.cat_name(1) == "B")
	await _press(KEY_ENTER)
	main._family.name_fields[2].text = "Wwwwwwwwww"
	main._family.name_fields[2].text_changed.emit("Wwwwwwwwww")
	main._family.name_fields[1].text = ""
	main._family.name_fields[1].text_changed.emit("")
	await _shoot("names")
	await _press(KEY_ESCAPE)
	_check("Esc goes back to the title", main._title != null and main._title.family_button.has_focus())
	await _shoot("names_title")
	main._show_help()
	_check("the key list uses the names", main._key_owners[0].text == "Pimi")
	await _shoot("help")
	main.play()
	_check("the night uses the names", main.game.parents[0].pname == "Pimi" and main.game.cats._list[0].cname == "Wwwwwwwwww")
	_check("a blank one keeps the usual name", main.game.parents[1].pname == "Alex")
	main.game.parents[1].pname = "Wwwwwwwwww"
	main.game.parents[1].stress = 50.0
	await _wait(0.1)
	await _shoot("names_hud")
	main.choice = NightSetup.new()


const TABBY := {"fur": 7, "pattern": 5, "marks": 2, "eyes": 1, "collar": 0}


## How many shapes a cat with this coat is built from.
func _pieces(pattern: String) -> int:
	var cat := Cat.new()
	cat.build_model(Looks.usual_cat(0).merged({"pattern": Looks.PATTERNS.find(pattern)}, true))
	var count := cat.find_children("*", "MeshInstance3D", true, false).size()
	cat.free()
	return count


func _looks() -> void:
	main.choice = NightSetup.new()
	main._show_family()
	await _wait(0.1)
	await _shoot("family")
	main._family.look_buttons[0].grab_focus()
	await _press(KEY_ENTER)
	_check("a parent's looks open", main._look != null)
	await _shoot("looks")
	await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	_check("the keyboard picks the next skin", main.choice.parent_look(0).skin == 2)
	main._look.pick("shirt", 1)
	_check("the other parent's shirt is taken", main.choice.parent_look(0).shirt == 0)
	main._look.pick("shirt", 2)
	main.choice.parent_looks[1] = {"skin": 5, "hair": 3, "face": 3, "hair_color": 1}
	main.choice.cat_looks = [{"fur": 2, "pattern": 4, "marks": 2, "collar": 1}, {"fur": 3, "pattern": 2, "marks": 2, "collar": 2}] as Array[Dictionary]
	main._show_look(1, true)
	await _wait(0.2)
	await _shoot("looks_cat")
	_check("cats keep their dark eyes until somebody picks a color", main.choice.cat_look(1).eyes == 0)
	for part: String in TABBY:
		main._look.pick(part, TABBY[part])
	_check("a cat can be a brown tabby with green eyes", main.choice.cat_look(1) == TABBY)
	_check("the tabby survives saving and going online", Looks.cleaned(main.choice.cat_looks[1], true) == TABBY)
	var bare := _pieces("Solid")
	_check("stripes and patches are painted on, not stuck on", _pieces("Stripes") == bare and _pieces("Patches") == bare)
	await _wait(0.2)
	await _shoot("looks_tabby")
	_check("nor the tuxedo", _pieces("Tuxedo") == bare)
	var mine := {"fur": 8, "pattern": 7, "marks": 6, "eyes": 5, "collar": 0}
	_check("a cat can be a sialata", Looks.PATTERNS[7] == "Sialata" and Looks.cleaned(mine, true) == mine)
	await _press(KEY_ESCAPE)
	_check("Esc goes back to the family", main._look == null and main._family.look_buttons[3].has_focus())
	await _shoot("looks_changed")
	main.play()
	var game: Game = main.game
	await _wait(0.2)
	_check("the night uses the looks", game.parents[0].color == Looks.SHIRTS[2])
	_check("the baby takes after both", Items.baby_skin.is_equal_approx(Looks.SKINS[2].lerp(Looks.SKINS[5], 0.5)))
	await _shoot("looks_night")
	main._to_title()
	main._show_look(0, false)
	for i in 20:
		main._look.surprise()
		if main.choice.parent_look(0).shirt == main.choice.parent_look(1).shirt:
			_check("surprises keep the shirts apart", false)
	main.choice.parent_looks[0].nurses = 0
	main._look.usual()
	_check("who can breastfeed isn't left to chance or reset", not main.choice.nurses(0))
	_check("the usual look comes back", main.choice.parent_look(0) == Looks.usual_parent(0, "mom").merged({"nurses": 0}, true))
	main.choice.parent_looks = [{"shirt": 3}, {"shirt": 0}] as Array[Dictionary]
	main._look.usual()
	_check("but not in the other parent's shirt", main.choice.parent_look(0).shirt != 0)
	_check("a broken save is ignored", Looks.cleaned({"skin": 99, "hair": "x", "face": 1}, false) == {"face": 1})
	main.choice.cat_looks = [{"pattern": 1, "fur": 5}, {"pattern": 3, "fur": 2, "marks": 4, "collar": 3}] as Array[Dictionary]
	main.choice.parent_looks = [{"hair": 4, "face": 1}, {"hair": 3, "hair_color": 5}] as Array[Dictionary]
	main._to_title()
	await _wait(0.2)
	await _shoot("looks_more")
	main.choice = NightSetup.new()


func _solo() -> void:
	main.choice.one_player = true
	main.play()
	var sam: Parent = main.game.parents[0]
	var alex: Parent = main.game.parents[1]
	await _press(KEY_TAB)
	_check("Tab switches to Alex", main.game.active == 1)
	var sam_from := sam.position
	var alex_from := alex.position
	_key(KEY_D, true)
	await _wait(0.4)
	_key(KEY_D, false)
	_check("WASD now moves only Alex", alex.position.x > alex_from.x + 0.8 and sam.position == sam_from)
	await _shoot("solo")
	alex.stress = 99.9
	await _wait(0.5)
	_check("a burnout hands control to Sam", main.game.active == 0)


func _breastfeeding() -> void:
	main.choice.one_player = false
	main.choice.feeding = NightSetup.Feeding.BREAST
	main.play()
	var game: Game = main.game
	var mom: Parent = game.parents[0]
	var dad: Parent = game.parents[1]
	game.chores.add("feed")
	_check("no bottles when breastfeeding", game.station("rack").offer(dad) == null)
	game.baby.move_to(dad)
	_check("dad can't nurse", not game.station("sofa").offer(dad).ok)
	game.baby.move_to(mom)
	_stand(mom, game.station("rocker"), Vector3(1, 0, 0))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.0)
	_check("mom sits down to nurse", mom.state == Parent.State.RESTING and mom.care == "feed")
	var chair := game.station("rocker")
	var most := 0.0
	for i in 20:
		await _wait(0.1)
		most = maxf(most, absf(chair.rotation.x))
	_check("the chair rocks with her", most > 0.08 and absf(chair.rotation.x - mom._model.rotation.x) < 0.03)
	_check("and stays awake for it", mom._eyes[0].scale == Vector3.ONE)
	await _shoot("nursing")
	await _wait(Parent.NURSE_TIME)
	_check("and the baby is fed", not game.chores.active("feed") and game.score > 0)
	_check("then burped in the same seat", await _until(func() -> bool: return not game.chores.active("burp")) and mom.state == Parent.State.RESTING)


func _both_ways() -> void:
	main.choice = NightSetup.new()
	main._show_family()
	await _wait(0.2)
	main._family.feeding[1].pressed.emit()
	_check("the family can feed both ways", main.choice.feeding == NightSetup.Feeding.BOTH and "make a bottle" in main._family.hint.text)
	await _shoot("family_both")
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	var mom: Parent = game.parents[0]
	var dad: Parent = game.parents[1]
	game.chores.add("feed")
	_check("the card says either will do", game.chores.info("feed").steps == Chores.EITHER_STEPS)
	await _wait(0.2)
	await _shoot("both_card")
	_check("dad can take a bottle", game.station("rack").offer(dad).ok)
	dad.hold(Items.COLD_BOTTLE)
	_check("then the card tracks the bottle", game.chores.info("feed").steps == Chores.TYPES.feed.steps and game.chores.step("feed") == 2)
	game.baby.move_to(mom)
	_check("mom can breastfeed meanwhile", game.station("sofa").offer(mom).text == "Breastfeed")
	_stand(mom, game.station("rocker"), Vector3(1, 0, 0))
	await _wait(0.1)
	await _press(KEY_E)
	await _wait(1.0)
	_check("and sits down to do it", mom.care == "feed")
	dad.hold(Items.WARM_BOTTLE)
	mom.offer(dad).act.call()
	_check("dad's bottle can finish the feed", not game.chores.active("feed") and dad.held == Items.DIRTY_BOTTLE and game.chores.done == 1)
	await _wait(0.2)
	_check("which leaves mom the burping", mom.care == "burp")
	game.chores.add("feed")
	await _wait(Parent.NURSE_TIME + 0.5)
	_check("the next one can be all mom's", not game.chores.active("feed") and game.chores.done == 2)
	_check("and the bottle still gets washed", game.station("sink").offer(dad).ok)
	main.choice.family = 4
	_check("without anyone to breastfeed, both means formula", not main.choice.breastfeeds() and main.choice.uses_bottles())
	main.choice = NightSetup.new()


func _tracking() -> void:
	main.choice = NightSetup.new()
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	var sam: Parent = game.parents[0]
	for type: String in ["feed", "laundry", "diaper", "litter", "cats"]:
		game.chores.add(type)
	_check("every chore starts at its first step", ["feed", "laundry", "diaper", "litter", "cats"].all(func(type: String) -> bool: return game.chores.step(type) == 0))
	var seen: Array[int] = []
	for item: int in [Items.BOTTLE, Items.COLD_BOTTLE, Items.WARM_BOTTLE]:
		sam.hold(item)
		seen.append(game.chores.step("feed"))
	_check("the bottle's steps are tracked", str(seen) == "[1, 2, 3]")
	sam.hold(Items.NONE)
	var washer := game.station("washer")
	var warmer := game.station("warmer")
	washer._set_item(Items.DIRTY_LAUNDRY)
	warmer._set_item(Items.COLD_BOTTLE)
	warmer.timer = 0.0
	game.baby.move_to(game.station("table"))
	game.hug_wait = 20.0
	await _wait(3.0)
	_check("the warmer and washer show progress", warmer.progress() > 0.4 and washer.progress() > 0.2)
	_check("so do the laundry and the diaper", game.chores.step("laundry") == 1 and game.chores.step("diaper") == 1)
	await _shoot("tracking")
	game.cats._next = 0.0
	for i in 200:
		if game.cats.fight:
			break
		await _wait(0.1)
	sam.stress = 99.9
	await _wait(2.0)
	_check("a fight and a burnout count down", game.cats.fight.time_left() < 0.9 and sam.recovery() > 0.1)
	await _shoot("tracking_fight")


func _any_parent_nurses() -> void:
	main.choice = NightSetup.new()
	main.choice.family = 2
	main.choice.feeding = NightSetup.Feeding.BREAST
	_check("two dads start with formula", not main.choice.breastfeeds())
	main.choice.parent_looks[1] = {"nurses": 1} as Dictionary
	main.play()
	var game: Game = main.game
	game.chores.add("feed")
	game.baby.move_to(game.parents[0])
	_check("the one who can't is told so", not game.station("sofa").offer(game.parents[0]).ok)
	game.baby.move_to(game.parents[1])
	_check("a dad who can breastfeeds", game.station("sofa").offer(game.parents[1]).text == "Breastfeed")
	main.choice = NightSetup.new()
	main.choice.feeding = NightSetup.Feeding.BREAST
	main.choice.parent_looks[0] = {"nurses": 0} as Dictionary
	_check("and a mom can choose not to", not main.choice.breastfeeds())
	main.choice = NightSetup.new()


func _lone_parent() -> void:
	main.choice.family = 4
	main.play()
	var game: Game = main.game
	var dad: Parent = game.parents[0]
	_check("a solo dad is alone and uses formula", game.parents.size() == 1 and not game.night_setup.breastfeeds())
	var from := dad.position
	_key(KEY_LEFT, true)
	await _wait(0.4)
	_key(KEY_LEFT, false)
	_check("the arrows drive him too", dad.position.x < from.x - 0.8)
	dad.stress = 99.9
	await _wait(0.5)
	_check("he survives one burnout", game.running and dad.state == Parent.State.BURNED_OUT)
	await _shoot("solo_dad")
	await _wait(Parent.BURNOUT_TIME)
	dad.stress = 99.9
	await _wait(1.5)
	_check("the second one ends the night", not game.running)
	main.choice = NightSetup.new()


func _title_choices() -> void:
	main._to_title()
	await _wait(0.2)
	_check("the title is the family asleep", main.game.parents[0].asleep() and main.game.baby.place == main.game.parents[0])
	await _press(KEY_DOWN)
	_check("down leads to playing alone", main._title.ways.alone.has_focus())
	await _press(KEY_ENTER)
	_check("which starts one player with both parents", main.game.running and main.game.solo)
	main._to_title()
	_check("the title remembers how you played", main._title.ways.alone.has_focus())
	main._show_family()
	await _wait(0.1)
	for i in 5:
		await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	var page: FamilyScreen = main._family
	_check("a solo dad is a family too", main.choice.family == 4 and page.name_fields.size() == 3)
	_check("who uses formula", page.feeding[1].disabled and page.feeding[2].disabled and page.feeding[0].button_pressed)
	_check("and greyed-out buttons never take the focus", page.feeding[2].focus_mode == Control.FOCUS_NONE)
	page.nurses[0].pressed.emit()
	_check("unless he can breastfeed", not page.feeding[2].disabled and main.choice.can_breastfeed())
	page.nurses[0].pressed.emit()
	await _shoot("family_solo")
	main._way = "together"
	main._leave_family()
	_check("a solo parent can't share", main._title.ways.together.disabled and main._title.ways.online.disabled)
	await _shoot("title_solo")
	main._title.focus_way("together")
	for i in 3:
		await _press(KEY_UP)
	_check("so the menu goes from playing alone to the shifts", main._title.shifts.any(func(shift: Button) -> bool: return shift.has_focus()))
	await _press(KEY_DOWN)
	_check("and back, past what is off", main._title.ways.alone.has_focus())
	main.choice = NightSetup.new()
	main._to_title()
	main._title.ways.online.grab_focus()
	await _press(KEY_DOWN)
	var focused := get_viewport().gui_get_focus_owner() as Button
	_check("How to play is next after Online", focused.text == "How to play")


func _touch() -> void:
	Controls.pretend_pads = []
	main.choice = NightSetup.new()
	main.choice.one_player = true
	Touch.choose(true)
	main._to_title()
	await _wait(0.3)
	var view := get_viewport().get_visible_rect().size
	_check("and the title still fits", main._panel.size.y <= view.y)
	await _shoot("touch_title")
	_check("two can't share a phone without gamepads", main._title.ways.together.disabled and main._title.ways.alone.has_focus())
	main._show_help()
	_check("touch hides the key list", main._key_owners.is_empty())
	main._show_family()
	await _wait(0.3)
	await _shoot("touch_family")
	main._show_look(0, false)
	await _wait(0.3)
	_check("so do the looks", main._panel.size.y <= get_viewport().get_visible_rect().size.y)
	await _shoot("touch_looks")
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	await _wait(0.2)
	var pad: Touch = main.find_children("*", "Touch", true, false)[0]
	var sam: Parent = game.parents[0]
	var from := sam.position
	_finger(pad, 0, Vector2(150, pad.size.y - 150), true)
	_drag(pad, 0, Vector2(80, pad.size.y - 150))
	await _wait(0.4)
	_check("the thumb stick walks", sam.position.x < from.x - 0.8 and absf(sam.position.z - from.z) < 0.1)
	await _shoot("touch_night")
	var spot: Dictionary = {}
	for entry: Dictionary in pad._buttons():
		spot[entry.name] = entry.at
	_finger(pad, 1, spot.dash, true)
	await _wait(0.1)
	_check("dash works while walking", sam._dash_wait > 0.0)
	_finger(pad, 1, spot.dash, false)
	_finger(pad, 0, Vector2(80, pad.size.y - 150), false)
	await _wait(0.2)
	from = sam.position
	await _wait(0.2)
	_check("letting go stops", sam.position.distance_to(from) < 0.01)
	_stand(sam, game.station("crib"), Vector3(0, 0, 1))
	await _wait(0.1)
	_finger(pad, 0, spot.use, true)
	await _wait(0.3)
	_finger(pad, 0, spot.use, false)
	_check("Use picks up the baby once", sam.held == Items.BABY)
	_finger(pad, 0, spot.swap, true)
	_finger(pad, 0, spot.swap, false)
	await _wait(0.1)
	_check("Switch changes parent", game.active == 1)
	_finger(pad, 0, spot.pause, true)
	await _wait(0.1)
	_check("and pause pauses", main._paused)
	_finger(pad, 0, spot.pause, false)
	Touch.choose(false)
	main._to_title()
	await _wait(0.2)
	_check("without touch everything is its usual size", get_window().content_scale_factor == 1.0)


func _finger(pad: Touch, index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pad.get_global_transform_with_canvas() * at
	event.pressed = down
	pad._input(event)


func _drag(pad: Touch, index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pad.get_global_transform_with_canvas() * at
	pad._input(event)


## The rules of an online night, without a relay; tests/online.sh has the rest.
func _online() -> void:
	main.choice = NightSetup.new()
	main.choice.parent_names[1] = "Kim"
	main.choice.online = true
	main._to_title()
	await _wait(0.1)
	main._title.ways.online.pressed.emit()
	_check("the title offers online play", main.choice.plays_online() and main._title == null)
	main._show_online("Something went wrong.")
	await _shoot("online")
	main._show_join()
	await _press(KEY_4)
	await _press(KEY_2)
	_check("the code can be typed", main._code_label.text == "4 2 - - -")
	await _press(KEY_BACKSPACE)
	_check("and corrected", main._code_label.text == "4 - - - -")
	await _shoot("online_join")
	main.online.hosting = true
	main.online.code = "48213"
	main._show_room()
	await _shoot("online_room")
	main.online.together = true
	main._on_partner_joined()
	await _wait(0.1)
	await _shoot("online_ready")
	main.choice.parent_looks[1] = {"nurses": 1}
	main._on_told("look", {"hair": 2, "shirt": 0, "nurses": 0, "face": 99, "hat": 3})
	await _press(KEY_ENTER)
	var game: Game = main.game
	_check("the host starts as the first parent", game.running and game.seat == 0 and not game.solo)
	var dressed: Dictionary = game.night_setup.parent_look(1)
	_check("the guest wears what they picked", dressed.hair == 2 and dressed.nurses == 1)
	_check("but never the host's shirt", dressed.shirt != game.night_setup.parent_look(0).shirt and game.parents[1].color == Looks.SHIRTS[dressed.shirt])
	_check("and the host's own family stays as it was", main.choice.parent_looks[1] == {"nurses": 1})
	game.cats._next_prowl = INF
	var sam: Parent = game.parents[0]
	var kim: Parent = game.parents[1]
	var from := sam.position
	_key(KEY_LEFT, true)
	await _wait(0.4)
	_key(KEY_LEFT, false)
	_check("every key drives the host's parent", sam.position.x < from.x - 0.8)
	var crib := game.station("crib")
	_stand(sam, game.station("bed"), Vector3(3, 0, 0))
	main._on_told("hands", [kim.moves, crib.position + Vector3(0, 0, 1), PI, Vector2.ZERO, true])
	await _wait(0.1)
	_check("the guest's presses count where the guest stands", kim.held == Items.BABY)
	main._on_told("hands", [kim.moves + 5, Vector3.ZERO, 0.0, Vector2.ZERO, false])
	main._on_told("hands", ["nonsense"])
	await _wait(0.1)
	_check("old news and nonsense are ignored", kim.position.distance_to(Vector3.ZERO) > 2.0)

	game.chores.add("laundry")
	game.add_mess(Vector3(1, 0, 1))
	game.station("warmer")._set_item(Items.COLD_BOTTLE)
	game.drop(Items.DIAPER, Vector3(0, 1, 0), game.station("diapers"))
	await _wait(0.6)
	var copy := Game.new()
	copy.setup(NightSetup.unpacked(bytes_to_var(var_to_bytes(main.choice.packed()))), main.sfx)
	add_child(copy)
	copy.seat_online(1, true)
	copy.running = true
	var there := Mirror.new(copy)
	var here := Mirror.new(game)
	there.apply(bytes_to_var(var_to_bytes(here.pack())))
	_check("the guest sees the same night", copy.parents[1].held == Items.BABY and copy.baby.place == copy.parents[1]
		and copy.station("warmer").item == Items.COLD_BOTTLE and copy.messes.size() == game.messes.size()
		and copy.dropped.size() == 1 and copy.dropped[0].landed and copy.chores.active("laundry")
		and copy.parents[1].pname == "Kim")
	_check("and nothing is sent twice", here.pack()[7] == [])
	copy.free()
	game.camera.make_current()

	main._on_partner_left()
	_check("when the guest leaves, the host gets both", main._paused and game.solo and game.seat == -1 and not kim.driven)
	await _shoot("online_left")
	main._on_partner_joined()
	_check("and hands one back when they return", game.seat == 0 and not game.solo and kim.driven)
	main._keep_going()
	await _wait(main.SILENCE + 1.0)
	_check("silence is explained", "Kim" in game.hud.notice)
	main._resume()
	main.game.stop()
	main.online.hosting = false
	main._show_wait()
	_check("a guest can't dress up before the family is known", main._host_family == null)
	main._on_told("family", main.choice.packed())
	await _wait(0.1)
	await _shoot("online_guest")
	await _press(KEY_ENTER)
	_check("the guest can change their look", main._look != null and main._lobby == "wait")
	main._look.pick("hair", 4)
	main._look.pick("shirt", 0)
	_check("except into the host's shirt", main._host_family.parent_look(1).hair == 4 and main._host_family.parent_look(1).shirt == 1)
	await _shoot("online_guest_look")
	await _press(KEY_ESCAPE)
	_check("and goes back to waiting", main._look == null and main._lobby == "wait")
	main._show_my_look()
	main._on_told("start", main._host_family.packed())
	_check("the night starts even from there", main._look == null and main.game.running and main.game.seat == 1)
	main.online.together = false
	main._to_title()
	main.choice = NightSetup.new()


func _gamepads() -> void:
	main.choice = NightSetup.new()
	Controls.pretend_pads = [7]
	main._way = "together"
	main._to_title()
	await _wait(0.2)
	_check("the title says who the gamepad plays", main._pads_label.text.begins_with("Gamepad: Alex"))
	await _shoot("title_gamepad")
	await _button(7, JOY_BUTTON_Y)
	_check("Y gives it to Sam", main._pads_label.text.begins_with("Gamepad: Sam"))
	await _button(7, JOY_BUTTON_Y)
	await _button(7, JOY_BUTTON_DPAD_DOWN)
	var focused := get_viewport().gui_get_focus_owner() as Button
	_check("the d-pad moves through the menu", focused == main._title.ways.alone)
	await _button(7, JOY_BUTTON_DPAD_UP)
	main._show_family()
	main._family.name_fields[0].grab_focus()
	await _button(7, JOY_BUTTON_A)
	_check("a gamepad flips through names", main.choice.parent_name(0) == "Robin")
	main.choice = NightSetup.new()
	await _button(7, JOY_BUTTON_B)
	main.choice.parent_names[0] = "Sam"
	main._title.focus_way("together")

	await _button(7, JOY_BUTTON_A)
	var game: Game = main.game
	_check("A starts the night", game.running)
	var sam: Parent = game.parents[0]
	var alex: Parent = game.parents[1]
	_stand(alex, game.station("diapers"), Vector3(0, 0, 1))
	await _wait(0.1)
	_check("that A isn't also a use", alex.held == Items.NONE)
	await _button(7, JOY_BUTTON_A)
	_check("A uses things, for Alex only", alex.held == Items.DIAPER and sam.held == Items.NONE)

	var alex_from := alex.position
	var sam_from := sam.position
	_stick(7, JOY_AXIS_LEFT_Y, 1.0)
	await _wait(0.3)
	await _button(7, JOY_BUTTON_B)
	_check("B dashes", alex._dash_wait > 0.0)
	_stick(7, JOY_AXIS_LEFT_Y, 0.0)
	_check("the stick moves only Alex", alex.position.z > alex_from.z + 0.8 and sam.position == sam_from)
	await _wait(0.3)
	_stick(7, JOY_AXIS_LEFT_X, 0.15)
	alex_from = alex.position
	await _wait(0.3)
	_check("stick drift is ignored", alex.position.distance_to(alex_from) < 0.05)
	_stick(7, JOY_AXIS_LEFT_X, 0.0)

	await _button(7, JOY_BUTTON_START)
	_check("Start pauses", main._paused)
	alex._dash_wait = 0.0
	_stick(7, JOY_AXIS_LEFT_Y, -1.0)
	_pad_button(7, JOY_BUTTON_B, true)
	await _wait(0.2)
	_check("B resumes", not main._paused)
	_check("without dashing", alex._dash_wait == 0.0)
	_pad_button(7, JOY_BUTTON_B, false)
	_stick(7, JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.1)
	Controls.pretend_pads = []
	Input.joy_connection_changed.emit(7, false)
	await _wait(0.1)
	_check("unplugging pauses", main._paused)
	await _shoot("unplugged")
	main._resume()
	Controls.pretend_pads = [9]
	Input.joy_connection_changed.emit(9, true)
	_check("a replacement gamepad gets Alex back", Controls.parent_of(9) == 1)
	Controls.pretend_pads = [3, 9]
	Input.joy_connection_changed.emit(3, true)
	_check("a second one gets Sam, and Alex's stays", Controls.parent_of(3) == 0 and Controls.parent_of(9) == 1)
	Controls.pretend_pads = [3]
	Input.joy_connection_changed.emit(9, false)
	await _wait(0.1)
	_check("losing an idle gamepad neither pauses nor moves Sam's", not main._paused and Controls.parent_of(3) == 0)

	Controls.pretend_pads = [7, 8]
	main.play()
	await _wait(0.1)
	sam = main.game.parents[0]
	alex = main.game.parents[1]
	sam_from = sam.position
	alex_from = alex.position
	_stick(7, JOY_AXIS_LEFT_X, -1.0)
	_stick(8, JOY_AXIS_LEFT_X, 1.0)
	await _wait(0.4)
	_stick(7, JOY_AXIS_LEFT_X, 0.0)
	_stick(8, JOY_AXIS_LEFT_X, 0.0)
	_check("two gamepads drive one parent each", sam.position.x < sam_from.x - 0.8 and alex.position.x > alex_from.x + 0.8)

	main.choice.one_player = true
	main.play()
	await _wait(0.1)
	await _button(8, JOY_BUTTON_Y)
	_check("Y switches parent in one-player mode", main.game.active == 1)
	_check("hints name gamepad buttons", Controls.pad_in_use)
	await _press(KEY_W)
	_check("until a key is pressed", not Controls.pad_in_use)
	Controls.pretend_pads = []
	main.choice = NightSetup.new()


func _pad_button(pad: int, button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = pad
	event.button_index = button
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)


func _button(pad: int, button: JoyButton) -> void:
	_pad_button(pad, button, true)
	await _wait(0.08)
	_pad_button(pad, button, false)
	await _wait(0.08)


func _stick(pad: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = pad
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


## Towards a floor cell next to a thing, so nobody is put inside furniture.
func _open_side(thing: Node3D) -> Vector3:
	for side: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if House.is_floor(House.to_cell(thing.position) + side):
			return Vector3(side.x, 0, side.y)
	return Vector3.BACK


func _stand(p: Parent, thing: Node3D, offset: Vector3) -> void:
	p.global_position = thing.global_position + offset
	p.global_position.y = 0.0
	p.face(-offset.normalized())


func _check(what: String, passed: bool) -> void:
	print("  ok    " if passed else "  FAIL  ", what)
	failures += 0 if passed else 1


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.device = 16 # what a real keyboard sends
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _press(code: Key) -> void:
	_key(code, true)
	await _wait(0.08)
	_key(code, false)
	await _wait(0.08)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _shoot(label: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, label])


## Every word the code shows is in the Portuguese list, and nothing in that
## list is left over.
func _words() -> void:
	var code := ""
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and file != "lang.gd":
			code += FileAccess.get_file_as_string("res://scripts/" + file)
	var shown := RegEx.create_from_string("(?:Offer\\.(?:yes|no)|tr|popup|_pause|_open|_say|_label|_button|_small|_way|_card|_block|add_score|complete)\\((?:[^\"\\n]*, )?\"([^\"]*[A-Za-z]{2}[^\"]*)\"")
	var missing: Array[String] = []
	for found in shown.search_all(code):
		var text := found.get_string(1).c_unescape()
		if not Lang.PT.has(text) and not Lang.PT_MOODS.has(text) and not text in ["Two Tired", "together", "alone", "online", "burp", "feed", "diaper", "laundry", "cats", "litter", "cook", "tummy", "parcel", "work", "asdfghjkl", "English"]:
			missing.append(text)
	for chore: String in Chores.TYPES:
		missing.append_array([Chores.TYPES[chore].title, Chores.TYPES[chore].steps].filter(func(text: String) -> bool: return not Lang.PT.has(text)))
	_check("everything shown has Portuguese words %s" % [missing], missing.is_empty())
	var unused := (Lang.PT.keys() + Lang.PT_MOODS.keys()).filter(func(text: String) -> bool: return not code.contains("\"%s\"" % text.replace("\n", "\\n")))
	_check("and no words are left over %s" % [unused], unused.is_empty())
	var odd := Lang.PT.keys().filter(func(text: String) -> bool: return text.count("%") != Lang.PT[text].count("%"))
	_check("names and numbers have their place %s" % [odd], odd.is_empty())
	var font: Font = main._title.get_theme_default_font()
	var blank := {}
	for text: String in Lang.PT.values():
		for letter in text:
			if letter != "\n" and not font.has_char(letter.unicode_at(0)):
				blank[letter] = true
	_check("the font has every letter %s" % [blank.keys()], blank.is_empty())


func _portuguese() -> void:
	Controls.pretend_pads = []
	Touch.choose(false)
	main.choice = NightSetup.new()
	main._to_title()
	main._title.language_button.grab_focus()
	await _press(KEY_ENTER)
	_check("the language button puts the title in Portuguese", Lang.is_portuguese() and main._title.language_button.text == "English" and main._title.language_button.has_focus())
	_check("Online still leads down to the small buttons", main._title.ways.online.get_node(main._title.ways.online.focus_neighbor_bottom).text == "How to play")
	Lang.recall()
	_check("and the choice is kept", Lang.is_portuguese())
	await _wait(0.3)
	_check("with room for it", main._panel.size.y <= get_viewport().get_visible_rect().size.y)
	await _shoot("pt_title")
	main._title.shifts[Level.DAY].pressed.emit()
	await _wait(0.3)
	_fits("the day title")
	await _shoot("pt_day_title")
	main.choice = NightSetup.new()
	main.choice.feeding = NightSetup.Feeding.BOTH
	main._show_family()
	await _wait(0.2)
	_fits("the family page")
	await _shoot("pt_family")
	main._show_look(0, false)
	await _wait(0.2)
	_fits("the looks")
	await _shoot("pt_look")
	main._show_look(0, true)
	await _wait(0.2)
	_fits("the cats' looks")
	await _shoot("pt_cat")
	main._show_help()
	await _wait(0.2)
	_fits("the help")
	await _shoot("pt_help")
	main._show_join()
	await _wait(0.2)
	_fits("the code page")
	await _shoot("pt_join")
	main._show_online("No room with that code. Check it with the other player.")
	await _wait(0.2)
	_fits("the online page")
	await _shoot("pt_online")
	main.play()
	var game: Game = main.game
	game.cats._next_prowl = INF
	game.cats._next_nap = INF
	game.cats._next = 99.0
	game.chores._opened = game.chores.opening().size()
	game.chores._next = INF
	game.chores.list.clear()
	for chore: String in Chores.TYPES:
		var lines := _step_lines(game.hud, tr(game.chores.info(chore).steps), 128.0)
		_check("the steps of %s take two lines at most" % chore, lines <= 2)
		if chore != "burp":
			game.chores.add(chore)
	var sam := game.parents[0]
	_stand(sam, game.station("diapers"), Vector3(0, 0, 1))
	await _wait(0.1)
	_check("the rules keep their own words", sam.target_offer.text == "Take a diaper" and sam.target_offer.words() == "Pegar uma fralda")
	game.hud.popup(Vector3(0, 0, 0), "Bad %s!", Hud.RED, "Mango")
	game.add_score(10, Vector3(3, 0, 2), "Nice!")
	_check("pop-ups are in Portuguese", game.hud._popups.map(func(each: Dictionary) -> String: return each.text) == ["Ai, Mango!", "Boa! +10"])
	await _shoot("pt_night")
	main._pause()
	await _wait(0.2)
	_fits("the pause")
	await _shoot("pt_pause")
	main._resume()
	game.stop()
	main._show_results({"stars": 1, "score": 300, "collapsed": false})
	await _wait(1.2)
	_fits("the results")
	await _shoot("pt_results")
	Touch.choose(true)
	main._to_title()
	await _wait(0.3)
	await _shoot("pt_touch_title")
	main.choice.one_player = true
	main.play()
	await _wait(0.3)
	await _shoot("pt_touch_night")
	Touch.choose(false)
	main._to_title()
	Lang.switch()
	main._show_title()
	_check("and back to English", not Lang.is_portuguese() and tr("Done") == "Done")


func _fits(page: String) -> void:
	var view := get_viewport().get_visible_rect().size
	_check("%s fits in Portuguese" % page, main._panel.size.x <= view.x and main._panel.size.y <= view.y)


## Breaks the steps up the way the cards do.
func _step_lines(hud: Hud, steps: String, room: float) -> int:
	var lines := 1
	var x := 0.0
	var words := steps.split(" ")
	for i in words.size():
		if words[i] == ">":
			continue
		var arrow := hud._width(">", 12) + 4.0 if i + 1 < words.size() and words[i + 1] == ">" else 0.0
		var wide := hud._width(words[i], 12, hud._bold)
		if x > 0.0 and x + wide + arrow > room:
			lines += 1
			x = 0.0
		x += wide + 4.0 + (arrow + 4.0 if arrow else 0.0)
	return lines
