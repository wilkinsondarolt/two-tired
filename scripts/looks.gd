class_name Looks
## What the parents and cats can look like. A look maps each part to an index
## in its list of choices; only the parts a player changed are stored.

const SKINS: Array[Color] = [Color("fbdcc4"), Color("f2c3a0"), Color("dba27a"), Color("b97a52"), Color("8d5638"), Color("6b4230")]
const HAIR_COLORS: Array[Color] = [Color("6b3f2a"), Color("2f2a3d"), Color("b5622e"), Color("d9b062"), Color("a5a3ad"), Color("c85a8a"), Color("4f7fc4")]
const SHIRTS: Array[Color] = [Color("f0705a"), Color("35a79c"), Color("8f6fd0"), Color("4a86d8"), Color("d95f95"), Color("cf9226"), Color("6b9e4a"), Color("6b7488")]
const FURS: Array[Color] = [Color("f0954a"), Color("5a5468"), Color("f4ead8"), Color("9a9aa6"), Color("8a5f42"), Color("302c3a"), Color("dcb588"), Color("76634a"), Color("583e32")]
const MARKINGS: Array[Color] = [Color("fff0d9"), Color("e8e4ee"), Color("3a3340"), Color("8a5a34"), Color("f0954a"), Color("9b98a8"), Color("2e2220")]
const COLLARS: Array[Color] = [Color.TRANSPARENT, Color("e2504a"), Color("4a86d8"), Color("4fae74"), Color("f7cf5e"), Color("f2758a")]
## The first one is the plain dark eye.
const EYES: Array[Color] = [Color("2c2433"), Color("93a558"), Color("e8a534"), Color("f7cf5e"), Color("7fbbe6"), Color("9db4c6")]
const HAIRS: Array[String] = ["Bun", "Long", "Short", "Curly", "Bald"]
const FACES: Array[String] = ["Plain", "Beard", "Moustache", "Glasses"]
const PATTERNS: Array[String] = ["Light belly", "Solid", "Stripes", "Patches", "Points", "Tabby", "Tuxedo", "Sialata"]

const NURSES: Array[String] = ["No", "Yes"]

## Each part: its label on the looks screen and its choices.
const PARENT_PARTS := {
	"skin": ["Skin", SKINS], "hair": ["Hair", HAIRS], "hair_color": ["Hair color", HAIR_COLORS],
	"face": ["Face", FACES], "shirt": ["Shirt", SHIRTS], "nurses": ["Can breastfeed", NURSES],
}
const CAT_PARTS := {
	"fur": ["Fur", FURS], "pattern": ["Coat", PATTERNS], "marks": ["Markings", MARKINGS],
	"eyes": ["Eyes", EYES], "collar": ["Collar", COLLARS],
}


## How a parent looks until somebody changes it.
static func usual_parent(i: int, role: String) -> Dictionary:
	var dad := role == "dad"
	return {
		"skin": 1, "hair": 2 if dad else i, "hair_color": i,
		"face": i + 1 if dad else 0, "shirt": i,
		"nurses": 0 if dad else 1,
	}


static func usual_cat(i: int) -> Dictionary:
	return {"fur": i, "pattern": 0, "marks": i, "eyes": 0, "collar": 0}


static func parts(is_cat: bool) -> Dictionary:
	return CAT_PARTS if is_cat else PARENT_PARTS


## Drops anything a saved look has that isn't a choice here.
static func cleaned(saved: Variant, is_cat: bool) -> Dictionary:
	var look := {}
	if saved is Dictionary:
		for part: String in parts(is_cat):
			var picked: Variant = saved.get(part)
			if picked is int and picked >= 0 and picked < parts(is_cat)[part][1].size():
				look[part] = picked
	return look


## Halfway between the parents.
static func baby_skin(looks: Array) -> Color:
	var skin: Color = SKINS[looks[0].skin]
	return skin.lerp(SKINS[looks[1].skin], 0.5) if looks.size() > 1 else skin
