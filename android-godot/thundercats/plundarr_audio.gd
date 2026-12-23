extends Node

const WEAPONS = [
	preload("res://thundercats/plundarr-audio/sword.wav"),
	preload("res://thundercats/plundarr-audio/staff.wav"),
	preload("res://thundercats/plundarr-audio/chain.wav"),
	preload("res://thundercats/plundarr-audio/whip.wav")
]
const IMPACT = preload("res://thundercats/plundarr-audio/hit.wav")
const HEAVY = preload("res://thundercats/plundarr-audio/slithe-hit.wav")
const WINDUP = preload("res://thundercats/plundarr-audio/slithe-swing.wav")
var engine := AudioStreamPlayer.new()
var weapon := AudioStreamPlayer.new()
var contact := AudioStreamPlayer.new()
var enemy := AudioStreamPlayer.new()

func _ready():
	for voice in [engine,weapon,contact,enemy]: add_child(voice)
	engine.stream = preload("res://thundercats/plundarr-audio/tracks.wav")
	engine.volume_db = -18
	weapon.volume_db = -8
	contact.volume_db = -5
	enemy.volume_db = -7

func depart(seconds: float):
	if seconds>=1.15:
		if engine.playing: engine.stop()
		return
	engine.pitch_scale = 1.0+0.48*smoothstep(0,0.42,seconds)
	engine.volume_db = -18+3*smoothstep(0,0.24,seconds)-38*smoothstep(0.24,1.15,seconds)

func swing(hero: int):
	weapon.stream = WEAPONS[hero]
	weapon.play()

func impact(heavy := false):
	contact.stream = HEAVY if heavy else IMPACT
	contact.play()

func slithe_swing():
	enemy.stream = WINDUP
	enemy.play()

func set_driving(active: bool):
	if active==engine.playing: return
	if active:
		engine.pitch_scale=1.0
		engine.volume_db=-18
		engine.play()
	else:
		engine.stop()
