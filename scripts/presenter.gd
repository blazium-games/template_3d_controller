extends Node3D

const Rules = preload("res://scripts/rules.gd")
const BOLT := preload("res://assets/kaykit_adventurers/arrow_crossbow.gltf")
const SOUNDS := {
	"launch": preload("res://assets/pixelboy_ninja_adventure/bolt_launch.ogg"),
	"burst": preload("res://assets/pixelboy_ninja_adventure/crate_burst.ogg"),
	"reject": preload("res://assets/pixelboy_ninja_adventure/reach_reject.ogg"),
	"hop": preload("res://assets/pixelboy_ninja_adventure/leap_hop.ogg"),
}
const GOOD_RING := Color(0.49, 0.88, 0.54, 0.85)
const BAD_RING := Color(1.0, 0.48, 0.42, 0.85)

var rules = Rules.new()

# Orbit view: Q/E, the right stick, or a right-button mouse drag turn it.
var orbit_yaw := 0.0
var orbit_tilt := -0.46
var orbit_span := 6.7
var steer_by_mouse := true
var leaving := false
var jolt_left := 0.0
var flash_left := 0.0
var sound_bank := {}

@onready var walker: CharacterBody3D = $Walker
@onready var look: Node3D = $Walker/Look
@onready var chase_eye: Camera3D = $ChaseEye
@onready var crate_mark: Node3D = $CrateMark
@onready var ring: MeshInstance3D = $ReachRing
@onready var hud: CanvasLayer = $Hud

func _ready() -> void:
	for key in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = SOUNDS[key]
		player.volume_db = -10.0
		add_child(player)
		sound_bank[key] = player
	hud.show_bolts(rules.rounds_left())
	_orbit(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if steer_by_mouse and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		orbit_yaw -= event.relative.x * 0.006
		orbit_tilt = clampf(orbit_tilt - event.relative.y * 0.004, -1.2, -0.12)

func _physics_process(_delta: float) -> void:
	var wish := Vector2(
		Input.get_action_strength("stride_east") - Input.get_action_strength("stride_west"),
		Input.get_action_strength("stride_south") - Input.get_action_strength("stride_north")
	)
	# Walking is relative to the view, so "up" always walks away from the eye.
	var stride := Vector3(wish.x, 0.0, wish.y).rotated(Vector3.UP, orbit_yaw) * 4.0
	walker.velocity.x = stride.x
	walker.velocity.z = stride.z
	if not walker.is_on_floor():
		walker.velocity.y -= 12.0 * _delta
	walker.move_and_slide()
	look.pose(walker.velocity, walker.is_on_floor(), _delta)
	_orbit(_delta)
	_show_reach()
	if Input.is_action_just_pressed("primary") and not leaving:
		_try_shot()
	if Input.is_action_just_pressed("leap") and walker.is_on_floor():
		walker.velocity.y = 6.0
		sound_bank["hop"].play()
	if rules.may_yard() and not leaving:
		leaving = true
		rules.refill_rounds()
		# A short beat so the hit reads before the yard loads.
		get_tree().create_timer(0.7, false).timeout.connect(_go.bind("res://scenes/yard.tscn"))

func _orbit(delta: float) -> void:
	orbit_yaw += Input.get_axis("orbit_left", "orbit_right") * 2.2 * delta
	orbit_tilt = clampf(orbit_tilt + Input.get_axis("orbit_down", "orbit_up") * 1.4 * delta, -1.2, -0.12)
	var focus := walker.global_position + Vector3(0, 0.6, 0)
	var arm := Basis.from_euler(Vector3(orbit_tilt, orbit_yaw, 0.0)) * Vector3(0, 0, orbit_span)
	chase_eye.global_position = focus + arm
	chase_eye.look_at(focus)
	jolt_left = maxf(jolt_left - delta, 0.0)
	chase_eye.h_offset = randf_range(-1, 1) * jolt_left * 0.5
	chase_eye.v_offset = randf_range(-1, 1) * jolt_left * 0.5

func _gap() -> float:
	return walker.global_position.distance_to(crate_mark.global_position)

func _show_reach() -> void:
	if leaving:
		return
	var gap := _gap()
	hud.show_gap(gap, Rules.REACH)
	var base := GOOD_RING if rules.shot_lands(gap) else BAD_RING
	flash_left = maxf(flash_left - get_physics_process_delta_time(), 0.0)
	ring.tint(base.lerp(Color.WHITE, flash_left / 0.6))

func _try_shot() -> void:
	var gap := _gap()
	look.face(crate_mark.global_position)
	if rules.apply_shot(gap):
		_land_bolt()
		return
	sound_bank["reject"].play()
	if not rules.shot_lands(gap):
		hud.say("Too far: %.1f m. Reach is %d m. Bolt kept." % [gap, int(Rules.REACH)], Color("#FF7A6B"))
		flash_left = 0.6
	else:
		hud.say("No bolt left.", Color("#FF7A6B"))

func _land_bolt() -> void:
	look.fire()
	look.show_bolt(false)
	hud.show_bolts(rules.rounds_left())
	hud.hide_gap("Crate down")
	hud.say("Hit! The crate clears.", Color("#7EE08A"))
	sound_bank["launch"].play()
	var bolt: Node3D = BOLT.instantiate()
	add_child(bolt)
	var from: Vector3 = look.muzzle()
	var to := crate_mark.global_position
	bolt.global_position = from
	bolt.look_at_from_position(from, to)
	bolt.rotate_object_local(Vector3.UP, PI)
	var tw := create_tween()
	tw.tween_property(bolt, "global_position", to, 0.16)
	tw.tween_callback(bolt.queue_free)
	tw.tween_callback(_burst_crate)

func _burst_crate() -> void:
	sound_bank["burst"].play()
	jolt_left = 0.35
	$CrateMark/CrateHit/CrateShape.set_deferred("disabled", true)
	var left := float(rules.crate_points) / 3.0
	var tw := create_tween()
	tw.tween_property(crate_mark, "scale", Vector3.ONE * 1.25, 0.06)
	tw.tween_property(crate_mark, "scale", Vector3.ONE * maxf(left, 0.01), 0.14)
	tw.tween_callback(func(): crate_mark.visible = rules.crate_points > 0)
	_splinters(crate_mark.global_position)

func _splinters(at: Vector3) -> void:
	# Small wooden chips fly out and fall. Tweened meshes show up in Movie Maker.
	var chip := BoxMesh.new()
	chip.size = Vector3(0.22, 0.12, 0.3)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.33, 0.12)
	chip.material = wood
	for i in 10:
		var piece := MeshInstance3D.new()
		piece.mesh = chip
		add_child(piece)
		piece.global_position = at
		var out := Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * randf_range(1.2, 2.4)
		var tw := create_tween().set_parallel()
		tw.tween_property(piece, "global_position:x", at.x + out.x, 0.6)
		tw.tween_property(piece, "global_position:z", at.z + out.z, 0.6)
		tw.tween_property(piece, "global_position:y", at.y + randf_range(0.8, 1.6), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(piece, "global_position:y", 0.06, 0.35).set_delay(0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(piece, "rotation", Vector3(randf() * 6, randf() * 6, 0), 0.6)

func _go(next_path: String) -> void:
	get_tree().change_scene_to_file(next_path)
