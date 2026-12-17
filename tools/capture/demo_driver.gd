extends Node

# Scripted demo for the preview video. It loads the opener, feeds input on a
# timeline, prints what the rules did, and quits. It does nothing in the editor
# until you play tools/capture/capture.tscn. Set DEMO_NO_CAPTIONS=1 to record
# a clean run without the caption bar (used for the header image).

const OPENER := "res://scenes/opener.tscn"

var _clock := 0.0
var _cues: Array = []
var _opener: Node3D
var _caption: Label
var _held_at := Vector3.ZERO
var _failures := 0

func _ready() -> void:
	# Run before the presenter each physics tick and keep going while halted.
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_caption = $Captions/Panel/Caption
	_caption.add_theme_font_override("font", preload("res://assets/font_m5x7/m5x7.ttf"))
	_caption.add_theme_font_size_override("font_size", 32)
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color("#231C37E0")
	bar.border_color = Color("#AD41DE")
	bar.border_width_left = 6
	$Captions/Panel.add_theme_stylebox_override("panel", bar)
	$Captions.visible = OS.get_environment("DEMO_NO_CAPTIONS") != "1"
	_opener = load(OPENER).instantiate()
	get_tree().root.add_child.call_deferred(_opener)
	_set_current.call_deferred()
	_cues = [
		[0.0, _cue_intro],
		[0.8, _cue_leap],
		[1.1, _cue_check_leap],
		[1.8, _cue_head_out],
		[3.4, func(): Input.action_release("stride_south")],
		[3.7, func(): Input.action_release("stride_east")],
		[3.9, _cue_far_shot],
		[4.6, _cue_check_far_shot],
		[5.6, _cue_halt],
		[5.9, func(): _held_at = _walker().global_position],
		[6.9, _cue_check_halt],
		[7.2, _cue_resume],
		[8.9, _cue_stop_near],
		[9.3, _cue_orbit],
		[10.0, _cue_orbit_stop],
		[10.5, _cue_aim],
		[11.0, _cue_click],
		[11.1, _cue_click_up],
		[12.3, _cue_check_yard],
		[15.6, _cue_done],
	]

func _set_current() -> void:
	get_tree().current_scene = _opener
	# Real mouse drags must not turn the view while recording.
	_opener.set("steer_by_mouse", false)

func _physics_process(delta: float) -> void:
	_clock += delta
	while not _cues.is_empty() and _clock >= _cues[0][0]:
		var cue: Callable = _cues.pop_front()[1]
		cue.call()

func _say(text: String) -> void:
	_caption.text = text
	print("[demo %.1fs] %s" % [_clock, text])

func _expect(ok: bool, label: String) -> void:
	print("[demo] %s %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_failures += 1

func _walker() -> CharacterBody3D:
	return _opener.get_node("Walker")

func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)

func _cue_intro() -> void:
	_say("Controller starter: one crossbow bolt, one crate")

func _cue_leap() -> void:
	_say("Space leaps")
	_held_at = _walker().global_position
	_tap("leap")

func _cue_check_leap() -> void:
	_expect(_walker().global_position.y > _held_at.y + 0.3, "leap lifts the walker")

func _cue_head_out() -> void:
	_say("WASD moves. Heading for the far corner")
	Input.action_press("stride_east")
	Input.action_press("stride_south")

func _cue_far_shot() -> void:
	var gap := _walker().global_position.distance_to(_opener.get_node("CrateMark").global_position)
	_say("%.1f m away, reach is 12 m. Press F: refused, the bolt is kept" % gap)
	_expect(gap > 12.0, "walker is out of reach (%.2f m)" % gap)
	_tap("primary")

func _cue_check_far_shot() -> void:
	var rules = _opener.get("rules")
	_expect(rules.crate_points == 1 and rules.rounds_left() == 1, "out-of-reach shot rejected, round kept")

func _cue_halt() -> void:
	_say("Esc pauses. Holding A while paused: nothing moves")
	_press_key(KEY_ESCAPE)
	Input.action_press("stride_west")

func _cue_check_halt() -> void:
	_expect(get_tree().paused, "Esc paused the tree")
	_expect(_walker().global_position.is_equal_approx(_held_at), "walker frozen while paused")

func _cue_resume() -> void:
	_say("Esc again resumes. Walking back into reach")
	_press_key(KEY_ESCAPE)
	Input.action_press("stride_north")

func _cue_stop_near() -> void:
	Input.action_release("stride_west")
	Input.action_release("stride_north")
	var gap := _walker().global_position.distance_to(_opener.get_node("CrateMark").global_position)
	_say("Q/E, the right stick, or a right-button drag orbits the view")
	_expect(not get_tree().paused and gap < 12.0, "resumed and back in reach (%.2f m)" % gap)

func _cue_orbit() -> void:
	_held_at = Vector3(_opener.get("orbit_yaw"), 0, 0)
	Input.action_press("orbit_right")

func _cue_orbit_stop() -> void:
	Input.action_release("orbit_right")
	_expect(float(_opener.get("orbit_yaw")) > _held_at.x + 1.0, "orbit_right turned the view")

func _cue_aim() -> void:
	var gap := _walker().global_position.distance_to(_opener.get_node("CrateMark").global_position)
	_say("%.1f m away, inside the ring. Left click to shoot" % gap)

func _cue_click() -> void:
	_mouse_button(true)

func _cue_click_up() -> void:
	_mouse_button(false)

func _cue_check_yard() -> void:
	var here := get_tree().current_scene
	_expect(here != null and here.name == "Follow", "crate cleared, yard loaded")
	_say("Hit. The yard loads and the bolt refills. Add your next crate here")

func _cue_done() -> void:
	print("[demo] finished, failures=%d" % _failures)
	get_tree().quit(_failures)

func _press_key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)

func _mouse_button(down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = Vector2(640, 360)
	ev.global_position = ev.position
	Input.parse_input_event(ev)
