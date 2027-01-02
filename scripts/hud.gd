class_name Hud
extends Control
## Draws everything flat on top of the house: the to-do list, the clock, both
## stress bars, and the prompts and bubbles that float over people and things.

## In English, so each player reads it in their own language.
signal popped(pos: Vector3, text: String, color: Color, who: String, points: int)

## Lowest edge of the to-do cards, plus room for a line of text.
const BELOW_CARDS := 116.0

const INK := Color("2c2433")
const PAPER := Color("fff8ea")
const MUTED := Color("85788f")
const GREEN := Color("4fae74")
const AMBER := Color("efa63a")
const RED := Color("e2504a")
const PINK := Color("f2758a")

var game: Game
var icons: Icons
## A line across the middle, such as "Waiting for Sam".
var notice := ""

var _popups: Array[Dictionary] = []
var _boxes := {}
var _font: Font
var _bold: FontVariation


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	icons = Icons.new()
	add_child(icons)
	_font = bolder(get_theme_default_font(), 450)
	_bold = bolder(get_theme_default_font(), 600)


func popup(pos: Vector3, text: String, color: Color, who := "", points := 0) -> void:
	popped.emit(pos, text, color, who, points)
	var words := tr(text) % who if who else tr(text)
	if points:
		words += " %+d" % points
	# Stack messages that start at the same spot instead of overprinting them.
	var lift := 0.0
	for other in _popups:
		if other.pos.distance_to(pos) < 1.5 and other.age < 0.7:
			lift += 26.0
	_popups.append({"pos": pos, "text": words, "color": color, "age": 0.0, "lift": lift})


func _process(delta: float) -> void:
	for entry in _popups:
		entry.age += delta
	_popups = _popups.filter(func(entry: Dictionary) -> bool: return entry.age < 1.6)
	queue_redraw()


func _draw() -> void:
	_draw_machines()
	_draw_cats()
	_draw_baby()
	for p in game.parents:
		_draw_parent(p)
	_draw_popups()
	_draw_chores()
	_draw_score()
	_draw_clock()
	_draw_hug()
	for p in game.parents:
		_draw_card(p)
	if notice:
		_tag(size * 0.5, notice, INK)
	if game.solo and not Touch.on:
		_text(Vector2(size.x * 0.5, size.y - 16), tr("%s: switch parent") % ("Y" if Controls.pad_in_use else "Tab"), 16, Color(1, 1, 1, 0.75), true)


func _at(pos: Vector3, height: float) -> Vector2:
	return game.camera.unproject_position(pos + Vector3(0, height, 0))


func _draw_machines() -> void:
	for s in game.stations:
		if s.cat:
			continue
		if s.progress() >= 0.0:
			_gauge(_at(s.global_position, 1.5), {"warmer": Items.WARM_BOTTLE, "washer": Items.WET_LAUNDRY, "dryer": Items.CLEAN_LAUNDRY, "stove": Items.MEAL, "desk": Items.LAPTOP}[s.kind], s.progress(), GREEN)
		elif s.danger() >= 0.0:
			var spot := _at(s.global_position, 1.5)
			_gauge(spot, s.item, 1.0 - s.danger(), AMBER if s.danger() < 0.5 else RED)
			_tag(spot - Vector2(0, 27), tr("Ready"), GREEN if s.danger() < 0.5 else RED)
		elif s.kind == "washer" and s.item == Items.WET_LAUNDRY or s.kind == "dryer" and s.item == Items.CLEAN_LAUNDRY:
			_tag(_at(s.global_position, 1.5), tr("Done"), GREEN)
		elif s.kind in ["hamper", "litter", "door"] and s.stock > 0 or s.kind == "desk" and game.chores.active("work") and not s.user or s.kind == "bowl" and game.chores.active("cats"):
			_tag(_at(s.global_position, 1.1), "!", AMBER)


func _draw_cats() -> void:
	for s in game.stations:
		if s.cat and s.cat.paw_progress() >= 0.0:
			var left := 1.0 - s.cat.paw_progress()
			var spot := _at(s.global_position, 2.35)
			spot.y = maxf(spot.y, BELOW_CARDS - 12.0)
			_tag(spot, "%s!" % s.cat.cname, AMBER if left > 0.5 else RED)
			_bar(spot + Vector2(0, 19), 46, left, AMBER if left > 0.5 else RED)
	for cat in game.cats._list:
		if cat.napping():
			_draw_snores(_at(cat.global_position, 0.55))
	if game.cats.fight:
		var left := game.cats.fight.time_left()
		_bar(_at(game.cats.fight.global_position, 1.25), 60, left, AMBER if left > 0.5 else RED)
	for thing in game.dropped:
		if thing.landed:
			_tag(_at(thing.global_position, 0.75), "!", AMBER)


func _draw_baby() -> void:
	var needs := game.chores.list.filter(func(chore: Chores.Chore) -> bool: return Chores.TYPES[chore.type].baby)
	var pos := game.baby.global_position
	if game.baby.asleep:
		_draw_snores(_at(pos, 0.5) - Vector2(12, 0))
		return
	var spot := _at(pos, 1.0 if game.baby.place is Station else 2.3)
	spot.y = maxf(spot.y, BELOW_CARDS + 24.0)
	if game.baby.crying:
		spot += Vector2(sin(game.clock * 30.0) * 2.0, 0)
	var width := needs.size() * 40.0 + 8.0
	var rect := Rect2(spot - Vector2(width * 0.5, 44), Vector2(width, 44))
	draw_colored_polygon([spot + Vector2(-7, -2), spot + Vector2(7, -2), spot + Vector2(0, 8)], RED if game.baby.crying else PAPER)
	_panel(rect, PAPER, 12, RED if game.baby.crying else PAPER, 3)
	for i in needs.size():
		draw_texture_rect(icons.of(game.chores.info(needs[i].type).icon), Rect2(rect.position + Vector2(6 + i * 40, 4), Vector2(36, 36)), false)


func _draw_parent(p: Parent) -> void:
	var mine := game.plays(p)
	var pos := p.global_position
	if game.solo and mine:
		var top := _at(pos, 2.0)
		draw_colored_polygon([top + Vector2(-9, -8), top + Vector2(9, -8), top + Vector2(0, 4)], p.color)
	match p.state:
		Parent.State.WORKING:
			_bar(_at(pos, 1.95), 60, 1.0 - p.work_left / p.work_total, p.color)
		Parent.State.BURNED_OUT:
			_tag(_at(pos, 0.9), tr("Burned out"), RED)
			_bar(_at(pos, 0.9) + Vector2(0, 20), 60, p.recovery(), p.color)
		Parent.State.RESTING:
			if p.asleep():
				# Over the head, which is towards the headboard in bed.
				var head := Vector3(p.seat.edge().x, 0, p.seat.edge().y) * -0.4 if p.seat.kind == "bed" else Vector3.ZERO
				_draw_snores(_at(pos + head, 1.0 if p.seat.kind == "bed" else 1.3))
			else:
				_bar(_at(pos, 1.95), 60, p.care_progress(), p.color)
		Parent.State.FREE:
			if p.target and p.target_offer and mine:
				_draw_prompt(p)


func _draw_snores(spot: Vector2) -> void:
	for i in 3:
		var t := fmod(game.clock * 0.6 + i * 0.33, 1.0)
		_text(spot + Vector2(14 + t * 18, -t * 34), "z", 16 + i * 4, Color(1, 1, 1, 1.0 - t), true)


func _draw_prompt(p: Parent) -> void:
	var offer := p.target_offer
	var spot := _at(p.target.global_position, 1.55)
	spot.y += 34.0 * p.index if game.partner(p) and p.target == game.partner(p).target else 0.0
	# Below, when a timer or the baby's wishes are shown above.
	if p.target is Station and (p.target.cat or p.target.progress() >= 0.0) or p.target == game.baby.place and game.chores.baby_needs_something():
		spot = _at(p.target.global_position, 0.2)
	elif p.target == game.baby:
		spot = _at(p.global_position, -0.2)
	var text := offer.words()
	var width := _width(text, 16) + 22.0
	var rect := Rect2(spot - Vector2(width * 0.5, 14), Vector2(width, 28))
	_panel(rect, p.color if offer.ok else Color("4b4257"), 14, PAPER if offer.ok else Color("85788f"), 2)
	_text(spot + Vector2(0, 6), text, 16, Color.WHITE if offer.ok else Color("d9d0e0"), true)


func _draw_popups() -> void:
	for entry in _popups:
		var t: float = entry.age / 1.6
		var spot := _at(entry.pos, 2.0) - Vector2(0, 30.0 * t + entry.lift)
		spot.y = maxf(spot.y, BELOW_CARDS)
		var color: Color = entry.color
		color.a = 1.0 - smoothstep(0.7, 1.0, t)
		draw_string_outline(_bold, spot - Vector2(_width(entry.text, 22, _bold) * 0.5, 0), entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(PAPER, color.a))
		_text(spot, entry.text, 22, color, true, _bold)


func _draw_chores() -> void:
	var card := Vector2(188, 78)
	var gap := 8.0
	var total := game.chores.list.size() * (card.x + gap) - gap
	# Keep clear of the score and the clock when all the cards are up.
	var fit := minf(1.0, (size.x - 300.0) / maxf(total, 1.0))
	draw_set_transform(Vector2((size.x - total * fit) * 0.5, 12), 0.0, Vector2(fit, fit))
	for i in game.chores.list.size():
		var chore := game.chores.list[i]
		var info := game.chores.info(chore.type)
		var left := clampf(chore.left / chore.total, 0.0, 1.0)
		var tone := GREEN if left > 0.6 else (AMBER if left > 0.35 else RED)
		var rect := Rect2(Vector2(i * (card.x + gap), 0), card)
		if chore.late:
			rect.position.x += sin(game.clock * 26.0) * 1.5
		_panel(rect, PAPER, 10, RED if chore.late else PAPER, 3)
		draw_texture_rect(icons.of(info.icon), Rect2(rect.position + Vector2(5, 8), Vector2(46, 46)), false)
		var title := tr(info.title)
		var title_size := mini(17, int(17 * (card.x - 62) / _width(title, 17, _bold)))
		_text(rect.position + Vector2(54, 25), title, title_size, INK, false, _bold)
		_draw_steps(rect.position + Vector2(54, 42), tr(info.steps), game.chores.step(chore.type), card.x - 60)
		var track := Rect2(rect.position + Vector2(10, card.y - 13), Vector2(card.x - 20, 6))
		if chore.late:
			_panel(track, RED, 3)
		else:
			_panel(track, Color("e8dcc8"), 3)
			_panel(Rect2(track.position, Vector2(maxf(6.0, track.size.x * left), 6)), tone, 3)
	draw_set_transform(Vector2.ZERO)


## The steps of a chore in a row: done in green, the next one in bold.
func _draw_steps(spot: Vector2, steps: String, next: int, room: float) -> void:
	var at := Vector2.ZERO
	var all := steps.split(" > ")
	for i in all.size():
		var font: Font = _bold if i == next else _font
		var color := GREEN if i < next else (INK if i == next else MUTED)
		var words := all[i].split(" ")
		for n in words.size():
			var last := n == words.size() - 1
			var wide := _width(words[n], 12, font)
			var arrow := _width(">", 12) + 4.0 if last and i < all.size() - 1 else 0.0
			if at.x > 0.0 and at.x + wide + arrow > room:
				at = Vector2(0, at.y + 14)
			_text(spot + at, words[n], 12, color, false, font)
			at.x += wide + 4.0
			if last and i < all.size() - 1:
				_text(spot + at, ">", 12, MUTED)
				at.x += arrow + 4.0


func _draw_score() -> void:
	_panel(Rect2(14, 12, 118, 62), INK, 12)
	_text(Vector2(28, 44), str(game.score), 30, PAPER, false, _bold)
	var next := game.star_goals().filter(func(goal: int) -> bool: return game.score < goal)
	var got := 3 - next.size()
	for i in 3:
		star(self, Vector2(36 + i * 20, 60), 8, Color("f7cf5e") if i < got else Color("574b63"))
	if not next.is_empty():
		_text(Vector2(92, 65), "/ %d" % next[0], 13, Color("b5a9c0"))


func _draw_clock() -> void:
	var minutes := int(game.hour() * 60)
	var hour := (minutes / 60) % 24
	var label := "%d:%02d %s" % [12 if hour % 12 == 0 else hour % 12, minutes % 60 / 10 * 10, "PM" if hour >= 12 else "AM"]
	if Lang.is_portuguese():
		label = "%02d:%02d" % [hour, minutes % 60 / 10 * 10]
	var rect := Rect2(size.x - 132, 12, 118, 62)
	_panel(rect, INK, 12)
	_text(rect.position + Vector2(59, 31), label, 21, PAPER, true, _bold)
	var track := Rect2(rect.position + Vector2(12, 42), Vector2(94, 8))
	_panel(track, Color("574b63"), 4)
	_panel(Rect2(track.position, Vector2(maxf(8.0, track.size.x * game.night()), 8)), Color("f7cf5e"), 4)


## Counts down to the next hug.
func _draw_hug() -> void:
	if game.hug_wait <= 0.0:
		return
	# Touch moves the cards to the middle, out from under the thumbs.
	var spot := Vector2(size.x * 0.5, size.y - (92 if Touch.on else 46))
	_text(spot + Vector2(-58, 6), tr("Next hug"), 15, Color(1, 1, 1, 0.75))
	_bar(spot + Vector2(40, 0), 64, 1.0 - game.hug_wait / Game.HUG_WAIT, PINK)


func _draw_card(p: Parent) -> void:
	var wide := 262.0
	var left := 14.0 if p.index == 0 else size.x - wide - 14
	if Touch.on:
		left = size.x * 0.5 + (-wide * 0.5 if game.parents.size() == 1 else (-wide - 4.0 if p.index == 0 else 4.0))
	var rect := Rect2(left, size.y - 72, wide, 58)
	var lit := game.plays(p)
	_panel(rect, INK, 14, p.color if lit else Color("574b63"), 3)
	draw_circle(rect.position + Vector2(31, 29), 20, p.color)
	if p.held != Items.NONE:
		draw_texture_rect(icons.of(p.held), Rect2(rect.position + Vector2(13, 11), Vector2(36, 36)), false)
	else:
		_text(rect.position + Vector2(31, 37), p.pname[0], 22, Color.WHITE, true, _bold)
	var mood := tr("Fine, really")
	if p.state == Parent.State.BURNED_OUT:
		mood = tr("Burned out")
	elif p.state == Parent.State.RESTING:
		mood = tr({"feed": "Breastfeeding", "burp": "Burping", "cuddle": "Rocking", "eat": "Eating", "tub": "In the bath", "toilet": "Do not disturb"}.get(p.care, "Resting"), "mood")
	elif p.stress > Parent.FRAZZLED:
		mood = tr("Needs a rest!")
	elif p.stress > 45.0:
		mood = tr("Getting stressed")
	elif p.fresh > 0.0:
		mood = tr("Fresh")
	var room := wide - 14 - _width(mood, 14) - 60 - 8
	var name_size := mini(17, int(17 * room / _width(p.pname, 17, _bold)))
	_text(rect.position + Vector2(60, 24), p.pname, name_size, PAPER, false, _bold)
	_text(rect.position + Vector2(wide - 14 - _width(mood, 14), 23), mood, 14, RED.lightened(0.25) if p.stress > Parent.FRAZZLED else Color("b5a9c0"))
	var track := Rect2(rect.position + Vector2(60, 34), Vector2(wide - 74, 12))
	_panel(track, Color("574b63"), 6)
	var tone := GREEN if p.stress < 45.0 else (AMBER if p.stress < Parent.FRAZZLED else RED)
	if p.stress > Parent.FRAZZLED and fmod(game.clock, 0.5) < 0.25:
		tone = tone.lightened(0.35)
	_panel(Rect2(track.position, Vector2(maxf(12.0, track.size.x * p.stress / 100.0), 12)), tone, 6)


func _bar(spot: Vector2, width: float, value: float, color: Color) -> void:
	var rect := Rect2(spot - Vector2(width * 0.5, 6), Vector2(width, 12))
	_panel(rect, INK, 6)
	var inner := rect.grow(-3)
	_panel(Rect2(inner.position, Vector2(maxf(6.0, inner.size.x * clampf(value, 0, 1)), inner.size.y)), color, 3)


## A bar with a picture of what is being made.
func _gauge(spot: Vector2, item: int, value: float, color: Color) -> void:
	var rect := Rect2(spot - Vector2(54, 16), Vector2(108, 32))
	rect.position.x = clampf(rect.position.x, 6.0, size.x - rect.size.x - 6.0)
	_panel(rect, PAPER, 16, INK, 2)
	draw_texture_rect(icons.of(item), Rect2(rect.position + Vector2(5, 2), Vector2(28, 28)), false)
	_bar(rect.position + Vector2(68, 16), 62, value, color)


func _tag(spot: Vector2, text: String, color: Color) -> void:
	var width := _width(text, 15, _bold) + 18.0
	_panel(Rect2(spot - Vector2(width * 0.5, 12), Vector2(width, 24)), color, 12)
	_text(spot + Vector2(0, 5), text, 15, Color.WHITE, true, _bold)


func _panel(rect: Rect2, color: Color, radius: int, border := Color.TRANSPARENT, border_width := 0) -> void:
	var key := [color, radius, border, border_width]
	if not _boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.set_border_width_all(border_width)
		style.border_color = border
		_boxes[key] = style
	draw_style_box(_boxes[key], rect)


func _width(text: String, font_size: int, font: Font = null) -> float:
	return (font if font else _font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _text(spot: Vector2, text: String, font_size: int, color: Color, centered := false, font: Font = null) -> void:
	var use := font if font else _font
	if centered:
		spot.x -= _width(text, font_size, use) * 0.5
	draw_string(use, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func bolder(font: Font, weight: int) -> FontVariation:
	var heavy := FontVariation.new()
	heavy.base_font = font
	heavy.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return heavy


static func star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var reach := radius if i % 2 == 0 else radius * 0.48
		points.append(center + Vector2.UP.rotated(i * TAU / 10.0) * reach)
	canvas.draw_colored_polygon(points, color)
