class_name GameData
extends RefCounted
## Static design data for fighters, normals, specials and supers.

const MAX_HEALTH := 1000.0
const MAX_METER := 100.0
const ROUND_TIME := 60.0
const ROUNDS_TO_WIN := 2
const GROUND_Y_OFFSET := 150.0
const ARENA_EDGE := 86.0

const COLOR_P1 := "#ff5a36"
const COLOR_P2 := "#3fd8ff"
const COLOR_GOLD := "#ffcf5a"
const COLOR_CREAM := "#fff3e4"
const COLOR_MUTED := "#9aa4c0"
const COLOR_PANEL := "#0b0e1a"
const COLOR_INK := "#05060c"

const NORMALS := {
	"s_l": {
		"label": "Jab", "startup": 0.0833, "active": 0.0667, "recovery": 0.1833,
		"damage": 34.0, "chip": 0.0, "level": "high", "hitstun": 0.32, "blockstun": 0.16,
		"hitstop": 0.042, "push": 150.0, "knockdown": false, "launch": 0.0,
		"box": [84.0, -336.0, 232.0, -236.0], "chain": ["s_l", "s_h", "special", "super"],
		"sfx": "whoosh_light", "hit_sfx": "hit_light", "impact": 0.8, "heavy": false,
	},
	"s_h": {
		"label": "Power Strike", "startup": 0.1833, "active": 0.0667, "recovery": 0.3667,
		"damage": 88.0, "chip": 0.0, "level": "mid", "hitstun": 0.44, "blockstun": 0.24,
		"hitstop": 0.082, "push": 340.0, "knockdown": false, "launch": 0.0,
		"box": [80.0, -328.0, 252.0, -172.0], "chain": ["special", "super"],
		"sfx": "whoosh_heavy", "hit_sfx": "hit_heavy", "impact": 1.35, "heavy": true,
	},
	"c_l": {
		"label": "Low Jab", "startup": 0.0833, "active": 0.05, "recovery": 0.1833,
		"damage": 26.0, "chip": 0.0, "level": "low", "hitstun": 0.28, "blockstun": 0.15,
		"hitstop": 0.038, "push": 120.0, "knockdown": false, "launch": 0.0,
		"box": [78.0, -242.0, 218.0, -148.0], "chain": ["c_l", "c_h", "s_h", "special", "super"],
		"sfx": "whoosh_light", "hit_sfx": "hit_light", "impact": 0.7, "heavy": false,
	},
	"c_h": {
		"label": "Sweep", "startup": 0.20, "active": 0.0667, "recovery": 0.4333,
		"damage": 80.0, "chip": 0.0, "level": "low", "hitstun": 0.5, "blockstun": 0.22,
		"hitstop": 0.085, "push": 300.0, "knockdown": true, "launch": 500.0,
		"box": [66.0, -128.0, 276.0, -4.0], "chain": [],
		"sfx": "whoosh_heavy", "hit_sfx": "hit_heavy", "impact": 1.3, "heavy": true,
	},
	"j_l": {
		"label": "Air Jab", "startup": 0.0833, "active": 0.1167, "recovery": 0.15,
		"damage": 42.0, "chip": 0.0, "level": "overhead", "hitstun": 0.32, "blockstun": 0.18,
		"hitstop": 0.05, "push": 170.0, "knockdown": false, "launch": 0.0,
		"box": [68.0, -272.0, 216.0, -114.0], "chain": [],
		"sfx": "whoosh_light", "hit_sfx": "hit_air", "impact": 0.9, "heavy": false, "air": true,
	},
	"j_h": {
		"label": "Flying Kick", "startup": 0.15, "active": 0.1333, "recovery": 0.2333,
		"damage": 82.0, "chip": 0.0, "level": "overhead", "hitstun": 0.45, "blockstun": 0.22,
		"hitstop": 0.082, "push": 280.0, "knockdown": true, "launch": 420.0,
		"box": [70.0, -248.0, 258.0, -42.0], "chain": [],
		"sfx": "whoosh_heavy", "hit_sfx": "hit_air", "impact": 1.35, "heavy": true, "air": true,
	},
}

const CHARACTERS := [
	{
		"id": "kade", "name": "KADE", "title": "THE CRIMSON RONIN", "style": "kade",
		"tagline": "Honor burns brightest in the dark.",
		"desc": "Balanced rushdown fighter. Fast fireballs and a devastating Solar Flare super.",
		"build": 1.0, "walk": 342.0, "jump": 1170.0, "voice": "kade_wins",
		"colors": {
			"primary": "#b81430", "primary_dark": "#6f0d20", "secondary": "#1a1c28",
			"secondary_dark": "#0f1018", "accent": "#ff8a3a", "glow": "#ff5a2a",
			"skin": "#e6b28a", "skin_dark": "#b9825f", "metal": "#c9ced8",
			"eye": "#ffd27a", "cloth": "#e23a32", "cloth_dark": "#9c1f24",
		},
		"special": {
			"name": "INFERNO BLAST", "style": "fire", "speed": 930.0, "damage": 78.0, "chip": 11.0,
			"radius": 36.0, "startup": 0.24, "active": 0.05, "recovery": 0.38, "level": "mid",
			"push": 360.0, "hitstun": 0.48, "blockstun": 0.26, "hitstop": 0.07,
			"knockdown": false, "launch": 0.0, "sfx": "cast_fire", "voice": "inferno_blast",
			"color": "#ff6a2a", "glow": "#ffe08a", "impact": 1.5,
		},
		"super": {
			"name": "SOLAR FLARE", "style": "fire", "speed": 1450.0, "damage": 205.0, "chip": 24.0,
			"radius": 76.0, "startup": 0.30, "active": 0.06, "recovery": 0.55, "level": "mid",
			"push": 560.0, "hitstun": 0.6, "blockstun": 0.32, "hitstop": 0.15,
			"knockdown": true, "launch": 820.0, "sfx": "cast_super", "voice": "solar_flare",
			"color": "#ff7a2a", "glow": "#fff0a8", "impact": 2.2,
		},
	},
	{
		"id": "volt", "name": "VOLT", "title": "THE LIVE WIRE", "style": "volt",
		"tagline": "Ten thousand volts. Zero mercy.",
		"desc": "Fastest fighter on the roster. Lightning-quick Arc Bolt and screen-crossing Thunder God super.",
		"build": 0.98, "walk": 368.0, "jump": 1200.0, "voice": "volt_wins",
		"colors": {
			"primary": "#0f7aa0", "primary_dark": "#0a4765", "secondary": "#121a2e",
			"secondary_dark": "#0b1020", "accent": "#64f0ff", "glow": "#2ad8ff",
			"skin": "#c7d0e2", "skin_dark": "#8893ad", "metal": "#a9b8cc",
			"eye": "#9ff8ff", "cloth": "#1cc7ea", "cloth_dark": "#0c6b8a",
		},
		"special": {
			"name": "ARC BOLT", "style": "bolt", "speed": 1350.0, "damage": 62.0, "chip": 9.0,
			"radius": 28.0, "startup": 0.18, "active": 0.05, "recovery": 0.34, "level": "mid",
			"push": 300.0, "hitstun": 0.44, "blockstun": 0.24, "hitstop": 0.06,
			"knockdown": false, "launch": 0.0, "sfx": "cast_bolt", "voice": "arc_bolt",
			"color": "#38dcff", "glow": "#e6fdff", "impact": 1.35,
		},
		"super": {
			"name": "THUNDER GOD", "style": "bolt", "speed": 2000.0, "damage": 190.0, "chip": 22.0,
			"radius": 58.0, "startup": 0.24, "active": 0.06, "recovery": 0.5, "level": "mid",
			"push": 520.0, "hitstun": 0.6, "blockstun": 0.32, "hitstop": 0.15,
			"knockdown": true, "launch": 760.0, "sfx": "cast_super", "voice": "thunder_god",
			"color": "#4ae4ff", "glow": "#ffffff", "impact": 2.1,
		},
	},
	{
		"id": "talon", "name": "TALON", "title": "THE JADE HUNTER", "style": "talon",
		"tagline": "Silent wings. Razor edges.",
		"desc": "Technical all-rounder. Blistering Razor Wind pressure and a shredding Emerald Tempest super.",
		"build": 1.0, "walk": 350.0, "jump": 1210.0, "voice": "talon_wins",
		"colors": {
			"primary": "#1f7a4c", "primary_dark": "#0f4a2d", "secondary": "#15231d",
			"secondary_dark": "#0b130f", "accent": "#ffd166", "glow": "#49e08a",
			"skin": "#d9a06b", "skin_dark": "#a36f45", "metal": "#e8c15a",
			"eye": "#ffe07a", "cloth": "#3b9e64", "cloth_dark": "#1d5a3a",
		},
		"special": {
			"name": "RAZOR WIND", "style": "blade", "speed": 1060.0, "damage": 68.0, "chip": 10.0,
			"radius": 34.0, "startup": 0.22, "active": 0.05, "recovery": 0.36, "level": "mid",
			"push": 320.0, "hitstun": 0.46, "blockstun": 0.25, "hitstop": 0.065,
			"knockdown": false, "launch": 0.0, "sfx": "cast_blade", "voice": "razor_wind",
			"color": "#4fe08e", "glow": "#fff3b0", "impact": 1.45,
		},
		"super": {
			"name": "EMERALD TEMPEST", "style": "blade", "speed": 1650.0, "damage": 200.0, "chip": 24.0,
			"radius": 68.0, "startup": 0.28, "active": 0.06, "recovery": 0.55, "level": "mid",
			"push": 560.0, "hitstun": 0.6, "blockstun": 0.32, "hitstop": 0.15,
			"knockdown": true, "launch": 800.0, "sfx": "cast_super", "voice": "emerald_tempest",
			"color": "#45e08c", "glow": "#fff5a8", "impact": 2.15,
		},
	},
	{
		"id": "magma", "name": "MAGMA", "title": "THE IRON VOLCANO", "style": "magma",
		"tagline": "The ground breaks before he does.",
		"desc": "Heavy-hitting powerhouse. Low Magma Wave trips standing blockers and Eruption ends rounds.",
		"build": 1.08, "walk": 292.0, "jump": 1080.0, "voice": "magma_wins",
		"colors": {
			"primary": "#c2481b", "primary_dark": "#762812", "secondary": "#2c2220",
			"secondary_dark": "#191312", "accent": "#ffb23d", "glow": "#ff7a1f",
			"skin": "#7b503f", "skin_dark": "#4e3028", "metal": "#5a4a44",
			"eye": "#ffd35a", "cloth": "#e66524", "cloth_dark": "#8c3414",
		},
		"special": {
			"name": "MAGMA WAVE", "style": "magma", "speed": 760.0, "damage": 90.0, "chip": 14.0,
			"radius": 42.0, "startup": 0.28, "active": 0.05, "recovery": 0.44, "level": "low",
			"push": 340.0, "hitstun": 0.5, "blockstun": 0.28, "hitstop": 0.08,
			"knockdown": false, "launch": 0.0, "sfx": "cast_magma", "voice": "magma_wave",
			"color": "#ff7a1f", "glow": "#ffe27a", "impact": 1.6,
		},
		"super": {
			"name": "ERUPTION", "style": "magma", "speed": 1200.0, "damage": 225.0, "chip": 28.0,
			"radius": 82.0, "startup": 0.34, "active": 0.06, "recovery": 0.6, "level": "mid",
			"push": 600.0, "hitstun": 0.6, "blockstun": 0.32, "hitstop": 0.16,
			"knockdown": true, "launch": 840.0, "sfx": "cast_super", "voice": "eruption",
			"color": "#ff8a24", "glow": "#fff2a0", "impact": 2.3,
		},
	},
]


static func character_count() -> int:
	return CHARACTERS.size()


static func character(index: int) -> Dictionary:
	return CHARACTERS[clampi(index, 0, CHARACTERS.size() - 1)]


static func get_move(char_data: Dictionary, key: String) -> Dictionary:
	if key == "special" or key == "super":
		var d: Dictionary = char_data[key].duplicate(true)
		d["projectile"] = true
		d["chain"] = []
		d["is_super"] = key == "super"
		d["label"] = d["name"]
		d["heavy"] = true
		if key == "super":
			d["invuln"] = d["startup"]
		return d
	return NORMALS.get(key, {})


static func move_duration(move: Dictionary) -> float:
	return float(move.get("startup", 0.0)) + float(move.get("active", 0.0)) + float(move.get("recovery", 0.0))


static func move_active_start(move: Dictionary) -> float:
	return float(move.get("startup", 0.0))


static func move_active_end(move: Dictionary) -> float:
	return float(move.get("startup", 0.0)) + float(move.get("active", 0.0))


static func color_of(char_data: Dictionary, key: String) -> Color:
	return Color(str(char_data["colors"].get(key, "#ffffff")))


static func stage_for(p1_char: int, p2_char: int, fight_index: int) -> int:
	if fight_index >= 0:
		return fight_index % 2
	return (p1_char + p2_char) % 2
