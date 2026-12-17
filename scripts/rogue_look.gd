extends Node3D

# The Walker's look: the KayKit Rogue with a crossbow in the right hand, turned
# toward the way it moves. Clips come from the KayKit Rig_Medium libraries (same
# skeleton as the Rogue). Only looks live here. WalkerHit is still what collides.

const MOVES := "res://assets/kaykit_adventurers/Rig_Medium_MovementBasic.glb"
const GENERAL := "res://assets/kaykit_adventurers/Rig_Medium_General.glb"
const CROSSBOW := "res://assets/kaykit_adventurers/crossbow_1handed.gltf"
const BOLT := "res://assets/kaykit_adventurers/arrow_crossbow.gltf"
const LOOPED: PackedStringArray = ["general/Idle_A", "move/Running_A", "move/Jump_Idle"]

var clips: AnimationPlayer
var heading := 0.0
var loaded_bolt: Node3D
var firing_left := 0.0

func _ready() -> void:
	var body: Node3D = get_child(0)
	clips = AnimationPlayer.new()
	body.add_child(clips)
	clips.root_node = NodePath("..")
	clips.add_animation_library("move", _clip_library(MOVES))
	clips.add_animation_library("general", _clip_library(GENERAL))
	for clip in LOOPED:
		clips.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	clips.play("general/Idle_A")
	_arm(body)

func _clip_library(path: String) -> AnimationLibrary:
	# The library .glb files carry a mannequin mesh too; only the clips are kept.
	var holder: Node = load(path).instantiate()
	var source: AnimationPlayer = holder.find_child("AnimationPlayer", true, false)
	var library: AnimationLibrary = source.get_animation_library("")
	source.remove_animation_library("")
	holder.free()
	return library

func _arm(body: Node3D) -> void:
	# Crossbow on the right hand slot, with a bolt loaded while a round is left.
	var bones: Skeleton3D = body.find_child("Skeleton3D", true, false)
	if bones == null:
		return
	var hand := BoneAttachment3D.new()
	hand.bone_name = "handslot.r"
	bones.add_child(hand)
	var bow: Node3D = load(CROSSBOW).instantiate()
	# Point the bow along the hand (forward) with its top facing up.
	bow.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	hand.add_child(bow)
	loaded_bolt = load(BOLT).instantiate()
	loaded_bolt.position = Vector3(0, 0.12, 0.25)
	bow.add_child(loaded_bolt)

func muzzle() -> Vector3:
	if loaded_bolt == null:
		return global_position + Vector3.UP
	return loaded_bolt.global_position

func show_bolt(ready_to_fire: bool) -> void:
	if loaded_bolt != null:
		loaded_bolt.visible = ready_to_fire

func face(point: Vector3) -> void:
	var flat := Vector2(point.x - global_position.x, point.z - global_position.z)
	if flat.length() > 0.01:
		heading = atan2(flat.x, flat.y)

func fire() -> void:
	firing_left = 0.45
	clips.play("general/Throw", 0.05)

func pose(motion: Vector3, grounded: bool, delta: float) -> void:
	var flat := Vector2(motion.x, motion.z)
	if flat.length() > 0.1:
		heading = atan2(flat.x, flat.y)
	rotation.y = lerp_angle(rotation.y, heading, minf(1.0, delta * 12.0))
	firing_left -= delta
	if firing_left > 0.0:
		return
	var clip := "general/Idle_A"
	if not grounded:
		clip = "move/Jump_Idle"
	elif flat.length() > 0.1:
		clip = "move/Running_A"
	if clips.current_animation != clip:
		clips.play(clip, 0.15)
