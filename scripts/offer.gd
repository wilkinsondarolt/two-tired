class_name Offer
extends RefCounted
## What a target lets a parent do right now. Targets (stations, cat fights,
## messes, the other parent) return one from offer(parent), or null for nothing.

var text: String
var ok: bool
var act: Callable
var work: float


static func yes(p_text: String, p_act: Callable, p_work := 0.0) -> Offer:
	var o := Offer.new()
	o.text = p_text
	o.ok = true
	o.act = p_act
	o.work = p_work
	return o


static func no(p_text: String) -> Offer:
	var o := Offer.new()
	o.text = p_text
	return o
