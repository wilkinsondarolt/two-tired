class_name Mirror
extends RefCounted
## Copies a night from the host's game into the guest's. The host's game runs
## the rules; the guest's only shows them, except that guests walk their own
## parent, so moving feels instant.

var game: Game

var _events: Array = []
var _last_key := 0
## Guest side: the messes and fallen things, by the host's id for them.
var _nodes := {}


func _init(p_game: Game) -> void:
	game = p_game


## Host side: notes the sounds and pop-ups, to pass them on.
func listen() -> void:
	var hear := func(clip: String) -> void: _note([clip])
	game.sfx.played.connect(hear)
	# The sounds outlive the night.
	game.tree_exiting.connect(func() -> void: game.sfx.played.disconnect(hear))
	game.hud.popped.connect(func(pos: Vector3, text: String, color: Color, who: String, points: int) -> void: _note([pos, text, color, who, points]))


func _note(event: Array) -> void:
	if game.running and _events.size() < 40:
		_events.append(event)


## Sends everything the next time, for a guest who just arrived.
func forget() -> void:
	_last_key = 0


func pack() -> Array:
	var things := _pack_things()
	var key := hash(things[0])
	var events := _events
	_events = []
	var fight := game.cats.fight
	var moment := [
		game.elapsed, game.score, game.hug_wait,
		game.parents.map(_pack_parent), game.cats._list.map(_pack_cat),
		[fight.position, fight._until_break] if fight else [],
		events, things if key != _last_key else [],
	]
	_last_key = key
	return moment


func _pack_parent(p: Parent) -> Array:
	return [p.position, p.facing_angle(), p.state, p.held, p.stress, p.moves,
		game.stations.find(p.seat), p.care, p.care_time, p.work_left, p.work_total, p._burnout_left, p.fresh]


func _pack_cat(cat: Cat) -> Array:
	return [cat.position, cat._model.rotation.y, cat.mood, cat._mood_time, cat.fighting,
		not cat.arrived(), cat._speed, game.stations.find(cat.perch)]


## What changes now and then, and next to it the timers inside, which run on
## by themselves and are no reason to send it all again.
func _pack_things() -> Array:
	var chores := game.chores.list
	var dropped := game.dropped
	var place := game.baby.place
	return [
		[
			game.stations.map(func(s: Station) -> Array: return [s.item, s.stock, game.parents.find(s.user), game.cats._list.find(s.cat)]),
			chores.map(func(c: Chores.Chore) -> Array: return [c.type, c.total, c.late]),
			game.messes.map(func(m: Mess) -> Array: return [m.get_instance_id(), m.position, m.of]),
			dropped.map(func(d: Dropped) -> Array: return [d.get_instance_id(), d.item, d._from, d._to, d.landed]),
			[place is Parent, game.parents.find(place) if place is Parent else game.stations.find(place)],
		],
		game.stations.map(func(s: Station) -> float: return s.timer),
		chores.map(func(c: Chores.Chore) -> float: return c.left),
	]


func apply(moment: Array) -> void:
	game.elapsed = moment[0]
	game.score = moment[1]
	game.hug_wait = moment[2]
	# Cats first: one that stops pushing lets go before the thing falls.
	for i in game.cats._list.size():
		_apply_cat(game.cats._list[i], moment[4][i])
	_apply_fight(moment[5])
	if moment[7]:
		_apply_things(moment[7])
	for i in game.parents.size():
		_apply_parent(game.parents[i], moment[3][i])
	for event: Array in moment[6]:
		if event.size() == 1:
			game.sfx.play(event[0])
		else:
			game.hud.popup(event[0], event[1], event[2], event[3], event[4])


func _apply_parent(p: Parent, s: Array) -> void:
	var mine := p.index == game.seat
	var moved: bool = p.moves != s[5]
	p.moves = s[5]
	p.state = s[2]
	if p.held != s[3]:
		p.hold(s[3])
	p.stress = s[4]
	p.seat = _station(s[6])
	p.care = s[7]
	p.care_time = s[8]
	p.work_left = s[9]
	p.work_total = s[10]
	p._burnout_left = s[11]
	p.fresh = s[12]
	p._shape.disabled = p.state in [Parent.State.RESTING, Parent.State.BURNED_OUT]
	p.far_spot = s[0]
	p.far_angle = s[1]
	# My own feet are ahead of the host's news, unless the host moved me.
	if moved or p.state in [Parent.State.RESTING, Parent.State.BURNED_OUT]:
		p.jump_to_far()
	elif mine:
		p.far_spot = p.position


func _apply_cat(cat: Cat, s: Array) -> void:
	if cat.mood == Cat.Mood.PAW and s[2] != Cat.Mood.PAW and cat.perch:
		cat.perch.stop_pushing()
	cat.far_spot = s[0]
	cat.far_angle = s[1]
	cat.mood = s[2]
	cat._mood_time = s[3]
	cat.fighting = s[4]
	cat.walking = s[5]
	cat._speed = s[6]
	cat.perch = _station(s[7])


func _apply_fight(s: Array) -> void:
	var fight := game.cats.fight
	if s.is_empty():
		if fight:
			fight.queue_free()
			game.cats.fight = null
		return
	if not fight:
		fight = Fight.new()
		fight.game = game
		fight.position = s[0]
		game.world.add_child(fight)
		game.cats.fight = fight
	fight._until_break = s[1]


func _apply_things(things: Array) -> void:
	var what: Array = things[0]
	for i in game.stations.size():
		var s := game.stations[i]
		var now: Array = what[0][i]
		if s.item != now[0]:
			s._set_item(now[0])
		if s.stock != now[1]:
			s.stock = now[1]
			s._refresh()
		s.user = game.parents[now[2]] if now[2] >= 0 else null
		s.cat = game.cats._list[now[3]] if now[3] >= 0 else null
		s.timer = things[1][i]
	game.chores.list.clear()
	for i in what[1].size():
		var chore := Chores.Chore.new()
		chore.type = what[1][i][0]
		chore.total = what[1][i][1]
		chore.late = what[1][i][2]
		chore.left = things[2][i]
		game.chores.list.append(chore)
	_apply_loose(what[2], what[3])
	game.baby.place = game.parents[what[4][1]] if what[4][0] else game.stations[what[4][1]]


func _apply_loose(messes: Array, dropped: Array) -> void:
	var seen := {}
	for m: Array in messes:
		seen[m[0]] = true
		if not _nodes.has(m[0]):
			game.add_mess(m[1], m[2])
			_nodes[m[0]] = game.messes.back()
	for d: Array in dropped:
		seen[d[0]] = true
		if not _nodes.has(d[0]):
			var thing := Dropped.new()
			game.world.add_child(thing)
			thing.setup(game, d[1], d[2], d[3])
			game.dropped.append(thing)
			_nodes[d[0]] = thing
		if d[4] and not _nodes[d[0]].landed:
			_nodes[d[0]].settle(d[1])
	for id: int in _nodes.keys():
		if not seen.has(id):
			var gone: Node3D = _nodes[id]
			if gone is Mess:
				game.messes.erase(gone)
			else:
				game.dropped.erase(gone)
			gone.queue_free()
			_nodes.erase(id)


func _station(i: int) -> Station:
	return game.stations[i] if i >= 0 else null
