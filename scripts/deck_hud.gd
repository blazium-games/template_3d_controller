extends CanvasLayer

# Heads-up display for the opener and the yard: a status panel (bolts and the
# distance to the crate), a notice line for every rule outcome, a pause veil,
# and a small "Made with Blazium" line. Built in code so the scenes stay short.

const FONT := preload("res://assets/font_m5x7/m5x7.ttf")
const BASE := Color("#231C37")
const ACCENT := Color("#AD41DE")
const GOOD := Color("#7EE08A")
const BAD := Color("#FF7A6B")
const HALT_SOUND := preload("res://assets/pixelboy_ninja_adventure/halt_toggle.ogg")

var title_label: Label
var bolt_pips: Array[ColorRect] = []
var gap_label: Label
var notice: Label
var veil: Control
var notice_tween: Tween
var was_halted := false
var chime: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_build_panel()
	notice = _label("", 32, Color.WHITE)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.offset_top = 24
	notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.modulate.a = 0.0
	add_child(notice)
	var made := _label("Made with Blazium", 16, Color(1, 1, 1, 0.7))
	made.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	made.offset_left = -170
	made.offset_top = 14
	add_child(made)
	_build_veil()
	chime = AudioStreamPlayer.new()
	chime.stream = HALT_SOUND
	chime.volume_db = -14.0
	add_child(chime)

func _process(_delta: float) -> void:
	var halted := get_tree().paused
	veil.visible = halted
	if halted != was_halted:
		was_halted = halted
		chime.play()

func _label(text: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _build_panel() -> void:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(BASE, 0.88)
	box.border_color = ACCENT
	box.border_width_left = 6
	box.content_margin_left = 18
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 10
	box.corner_radius_top_right = 6
	box.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(20, 16)
	add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	panel.add_child(rows)
	title_label = _label("CONTROLLER", 32, ACCENT)
	rows.add_child(title_label)
	var bolts := HBoxContainer.new()
	bolts.add_theme_constant_override("separation", 8)
	bolts.add_child(_label("Bolts", 32, Color.WHITE))
	for i in 1:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(26, 12)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = ACCENT
		bolts.add_child(pip)
		bolt_pips.append(pip)
	rows.add_child(bolts)
	gap_label = _label("", 32, GOOD)
	rows.add_child(gap_label)

func _build_veil() -> void:
	veil = ColorRect.new()
	veil.color = Color(BASE, 0.55)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := _label("Paused\nEsc to resume", 48, Color.WHITE)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.add_child(words)
	veil.visible = false
	add_child(veil)

func set_title(text: String) -> void:
	title_label.text = text

func show_bolts(left: int) -> void:
	for i in bolt_pips.size():
		var pip := bolt_pips[i]
		var lit := i < left
		pip.color = ACCENT if lit else Color(1, 1, 1, 0.2)

func pop_bolts() -> void:
	# The refill indicator: the pip flashes white and bounces back to accent.
	for pip in bolt_pips:
		pip.pivot_offset = pip.size / 2.0
		var tw := create_tween()
		pip.color = Color.WHITE
		pip.scale = Vector2(1.8, 1.8)
		tw.tween_property(pip, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(pip, "color", ACCENT, 0.6)

func show_gap(gap: float, reach: float) -> void:
	var inside := gap <= reach
	gap_label.text = "Crate %.1f m  %s" % [gap, "in reach" if inside else "too far"]
	gap_label.add_theme_color_override("font_color", GOOD if inside else BAD)

func hide_gap(text: String) -> void:
	gap_label.text = text
	gap_label.add_theme_color_override("font_color", Color.WHITE)

func say(text: String, tint: Color = Color.WHITE) -> void:
	notice.text = text
	notice.add_theme_color_override("font_color", tint)
	if notice_tween != null:
		notice_tween.kill()
	notice.modulate.a = 1.0
	notice.scale = Vector2(1.08, 1.08)
	notice.pivot_offset = Vector2(notice.size.x / 2.0, 0)
	notice_tween = create_tween()
	notice_tween.tween_property(notice, "scale", Vector2.ONE, 0.2)
	notice_tween.tween_interval(2.2)
	notice_tween.tween_property(notice, "modulate:a", 0.0, 0.6)
