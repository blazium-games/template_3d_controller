extends Node3D

# The yard is the empty follow-on scene. It shows the refill: the bolt pip in
# the HUD pops back and a bolt spins over the deck. Put your next crate here.

const REFILL_SOUND := preload("res://assets/pixelboy_ninja_adventure/bolt_refill.ogg")

var clock := 0.0

@onready var rig_eye: Camera3D = $RigEye
@onready var refill_bolt: Node3D = $RefillBolt
@onready var hud: CanvasLayer = $Hud

func _ready() -> void:
	hud.set_title("YARD")
	hud.show_bolts(1)
	hud.pop_bolts()
	hud.hide_gap("Next crate: yours")
	hud.say("Bolt refilled. Your next crate goes here.", Color("#7EE08A"))
	var chime := AudioStreamPlayer.new()
	chime.stream = REFILL_SOUND
	chime.volume_db = -12.0
	add_child(chime)
	chime.play()
	refill_bolt.scale = Vector3.ONE * 0.01
	create_tween().tween_property(refill_bolt, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	clock += delta
	refill_bolt.rotation.y += delta * 2.0
	refill_bolt.position.y = 1.6 + sin(clock * 3.0) * 0.12
	# A slow drift around the deck so the yard does not feel frozen.
	var angle := sin(clock * 0.3) * 0.5
	rig_eye.position = Vector3(sin(angle) * 8.0, 4.0, cos(angle) * 8.0)
	rig_eye.look_at(Vector3(0, 0.8, -1))
