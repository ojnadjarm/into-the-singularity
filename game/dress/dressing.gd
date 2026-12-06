class_name Dressing
extends RefCounted
## What a room's mood is dressed with (T2319), as data over BASE: how thick (density: props at wall feet; walls, floor: each layer's share; mark_k: the marks'),
## how many small things hang in its air, each set's weight (SETS) and each kind's (Props4.KINDS; a mark's: Dress4.MARKS). A room has no placement of its own: the rule places.

## What was left together (a set): at a wall's foot its first kind, others of its kinds to both sides of it, one of its wall kinds over it, its marks on the face.
const SETS := {
	"fall": {"foot": ["rubble", "blocks", "dust", "planks", "rubble"], "wall": [], "marks": ["crack"]},
	"vigil": {"foot": ["candles", "books", "rags", "pots", "candles"], "wall": ["banner"], "marks": ["soot"]},
	"stores": {"foot": ["barrel", "crate", "sacks", "bucket", "barrel"], "wall": ["hook", "shelf"], "marks": ["damp"]},
	"captive": {"foot": ["bones", "chains", "rags", "bucket", "stool"], "wall": ["shackle"], "marks": ["tally"]},
	"works": {"foot": ["ladder", "planks", "crate", "bucket", "blocks"], "wall": ["sconce", "hook"], "marks": ["crack"]},
	"growth": {"foot": ["roots", "moss", "pots", "dust", "moss"], "wall": ["creeper"], "marks": ["lichen", "damp"]},
	"study": {"foot": ["stool", "books", "candles", "pots", "crate"], "wall": ["shelf"], "marks": ["soot"]},
	"arms": {"foot": ["spears", "crate", "blocks", "rags"], "wall": ["banner", "sconce"], "marks": []},
	"rest": {"foot": ["bench", "candles", "pots", "rags", "bucket"], "wall": ["sconce", "banner"], "marks": ["soot"]},
}
const BASE := {
	"density": 1.0, "walls": 1.0, "floor": 1.0, "mark_k": 1.0, "air": 36,
	# crowd: the share of their own width things at a wall keep apart (under 1: grown over each other)
	"crowd": 1.0,
	# the cut (T2327): cut: its share of Dress4.MOST; the chance an edge facing him takes a thing (spill), a crown off an edge (crest), a face a hanging (drape),
	# an underside one (hang), an edge a trail adrift over it (adrift)
	"cut": 1.0, "spill": 1.0, "crest": 0.45, "drape": 0.85, "hang": 0.85, "adrift": 0.6,
	"sets": {"fall": 1.0, "vigil": 0.25, "stores": 0.25, "captive": 0.15, "works": 0.2, "growth": 0.15, "study": 0.15, "arms": 0.1, "rest": 0.15},
	"kinds": {"rubble": 1.0, "dust": 0.9, "blocks": 0.7, "heap": 1.0, "pots": 0.25, "candles": 0.3, "bones": 0.15, "books": 0.1, "stool": 0.08, "bench": 0.05,
		"crate": 0.25, "barrel": 0.25, "bucket": 0.08, "sacks": 0.06, "chains": 0.12, "rags": 0.2, "roots": 0.25, "moss": 0.0, "planks": 0.35, "ladder": 0.15,
		"spears": 0.04, "shelf": 0.35, "banner": 0.5, "shackle": 0.2, "hook": 0.3, "sconce": 0.4, "creeper": 0.35,
		"ledge_candles": 1.0, "ledge_pots": 0.6, "ledge_books": 0.4, "pebbles": 1.0, "straw": 0.0, "bit": 1.0,
		"candelabra": 0.3, "drum": 0.35, "amphora": 0.25, "spill": 1.0, "rafter": 0.6, "stump": 0.8, "crest": 0.3, "vigil": 0.45, "drape": 0.6, "fall": 0.5,
		"chain": 1.0, "tendril": 0.5, "shred": 0.45, "shard": 1.0},
	"marks": {"crack": 1.0, "damp": 0.6, "soot": 0.3, "tally": 0.0, "scuff": 0.8, "lichen": 0.0},
}
const ROOMS := {
	# the landing: lanterns and those who waited under them
	"chamber": {"sets": {"vigil": 1.0, "rest": 0.8, "arms": 0.4}, "kinds": {"candles": 0.8, "pots": 0.6, "banner": 0.7, "bench": 0.3, "books": 0.3, "sconce": 0.5}, "marks": {"soot": 0.8}},
	# the draught: what a cold wind leaves against a wall
	"slide": {"sets": {"fall": 1.2, "rest": 0.5, "arms": 0.4}, "kinds": {"dust": 1.6, "rags": 0.7, "banner": 0.8, "bones": 0.3, "planks": 0.4}, "air": 50},
	# the inverted stair: bone-pale
	"hung": {"density": 1.9, "walls": 1.4, "cut": 1.6, "hang": 1.0, "drape": 1.0, "crest": 0.7, "sets": {"captive": 0.6, "vigil": 0.6},
		"kinds": {"bones": 0.9, "dust": 1.3, "blocks": 1.0, "candles": 0.5, "chain": 1.6, "tendril": 0.9, "shred": 0.8, "drape": 0.9, "vigil": 0.8}},
	# the leaning: rust and stores
	"side": {"sets": {"stores": 1.0, "works": 0.6}, "kinds": {"chains": 0.7, "barrel": 0.7, "crate": 0.5, "hook": 0.6, "shackle": 0.4}, "marks": {"damp": 1.3}},
	# the gaol
	"bar": {"sets": {"captive": 1.6, "fall": 0.5, "vigil": 0.0, "study": 0.0, "arms": 0.3},
		"kinds": {"shackle": 1.4, "chains": 1.0, "bones": 0.9, "straw": 1.0, "bucket": 0.6, "stool": 0.4, "rags": 0.7, "hook": 0.5, "banner": 0.0, "books": 0.0},
		"marks": {"tally": 1.6, "soot": 0.6, "damp": 1.0}},
	# the nave adrift
	"raft": {"sets": {"rest": 1.2, "vigil": 1.2, "fall": 0.8}, "kinds": {"bench": 0.9, "candles": 1.0, "books": 0.6, "banner": 1.0, "pots": 0.4, "rubble": 1.3}, "air": 60},
	# the garden
	"bed": {"sets": {"growth": 1.6, "works": 0.6, "stores": 0.4, "fall": 0.5, "captive": 0.0, "arms": 0.0},
		"kinds": {"roots": 1.4, "moss": 1.4, "pots": 1.0, "bucket": 0.6, "planks": 0.5, "creeper": 1.2, "sacks": 0.4, "ladder": 0.3, "banner": 0.0},
		"marks": {"lichen": 1.2, "damp": 1.0, "soot": 0.0}},
	# the oubliette
	"blink": {"sets": {"captive": 1.5, "fall": 0.8, "growth": 0.0, "study": 0.0, "stores": 0.1},
		"kinds": {"bones": 1.0, "chains": 0.8, "shackle": 1.0, "dust": 1.2, "rags": 0.4, "banner": 0.0, "roots": 0.0, "creeper": 0.0}, "marks": {"tally": 1.0, "soot": 0.0}},
	# the cistern
	"bowl": {"sets": {"stores": 1.0, "growth": 0.9, "works": 0.5, "vigil": 0.0, "study": 0.0, "arms": 0.0},
		"kinds": {"moss": 1.0, "pots": 1.0, "bucket": 1.0, "barrel": 0.8, "chains": 0.5, "hook": 0.5, "banner": 0.0, "books": 0.0}, "marks": {"damp": 1.8, "lichen": 0.8, "soot": 0.0}},
	# the bore: a working left as it was
	"twist": {"sets": {"works": 1.6, "fall": 1.2, "stores": 0.4, "vigil": 0.1, "growth": 0.0},
		"kinds": {"rubble": 1.5, "blocks": 1.2, "dust": 1.3, "planks": 0.9, "ladder": 0.5, "crate": 0.6, "bucket": 0.4, "sacks": 0.3, "banner": 0.0},
		"marks": {"crack": 1.8, "scuff": 1.2, "damp": 0.0}},
	# the sanctum
	"seal": {"sets": {"vigil": 1.6, "study": 1.0, "rest": 0.6, "fall": 0.5, "captive": 0.0, "works": 0.0},
		"kinds": {"candles": 1.4, "books": 1.0, "banner": 1.2, "pots": 0.6, "shelf": 0.7, "rags": 0.1, "ledge_candles": 1.5}, "marks": {"soot": 1.0}},
	# the crypt cell
	"moths": {"sets": {"vigil": 1.2, "captive": 0.8, "study": 0.8, "fall": 0.5}, "kinds": {"bones": 1.0, "candles": 1.0, "rags": 0.8, "books": 0.5, "shelf": 0.6, "pots": 0.5}, "marks": {"soot": 0.9}},
	# the mill pit
	"overturn": {"sets": {"stores": 1.6, "works": 1.0, "rest": 0.3, "captive": 0.0},
		"kinds": {"sacks": 1.2, "barrel": 0.9, "crate": 0.9, "straw": 1.0, "ladder": 0.5, "planks": 0.7, "bucket": 0.5, "banner": 0.0}, "marks": {"scuff": 1.3}},
	# the overgrown
	"thicket": {"density": 2.2, "walls": 2.6, "crowd": 0.4, "cut": 1.6, "hang": 1.0, "drape": 1.0, "crest": 0.8, "sets": {"growth": 2.0, "fall": 1.0, "vigil": 0.0, "study": 0.0, "stores": 0.1, "arms": 0.0},
		"kinds": {"roots": 2.6, "moss": 2.6, "creeper": 4.0, "rubble": 1.2, "banner": 0.0, "books": 0.0, "candles": 0.1, "sconce": 0.05, "hook": 0.0, "shackle": 0.0, "shelf": 0.0,
			"fall": 2.4, "tendril": 2.4, "crest": 1.2, "drape": 0.15, "shred": 0.15, "vigil": 0.0, "rafter": 0.2},
		"marks": {"lichen": 1.4, "damp": 1.2, "soot": 0.0}},
	# the forge gap
	"unfold": {"sets": {"works": 1.2, "arms": 1.0, "stores": 0.6, "growth": 0.0},
		"kinds": {"chains": 0.9, "hook": 1.0, "bucket": 0.6, "barrel": 0.5, "spears": 0.6, "blocks": 1.0, "crate": 0.4, "banner": 0.2}, "marks": {"soot": 1.6}},
}

## The dressing of room id ("" the chamber): BASE with its own over it, weight by weight.
static func of(id: String) -> Dictionary:
	var out := BASE.duplicate(true)
	var own: Dictionary = ROOMS.get("chamber" if id == "" else id, {})
	for k in own:
		if own[k] is Dictionary:
			out[k].merge(own[k], true)
		else:
			out[k] = own[k]
	return out
