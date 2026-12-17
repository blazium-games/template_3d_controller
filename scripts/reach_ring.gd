extends MeshInstance3D

# A dashed circle on the deck that marks the shot reach around the crate.
# Dashes that would leave the deck are skipped. The presenter tints it.

@export var reach := 12.0
@export var deck_half := 8.0
@export var dash_count := 96

var paint := StandardMaterial3D.new()

func _ready() -> void:
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1, 1, 1, 0.8)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh = _dashes()
	material_override = paint

func _dashes() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := TAU / dash_count
	for i in dash_count:
		var from := i * step
		_dash(tool, from, from + step * 0.55)
	return tool.commit()

func _dash(tool: SurfaceTool, from: float, to: float) -> void:
	var a_in := _rim(from, reach - 0.08)
	var a_out := _rim(from, reach + 0.08)
	var b_in := _rim(to, reach - 0.08)
	var b_out := _rim(to, reach + 0.08)
	if not (_on_deck(a_out) and _on_deck(b_out)):
		return
	for p in [a_in, a_out, b_out, a_in, b_out, b_in]:
		tool.add_vertex(p)

func _rim(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)

func _on_deck(p: Vector3) -> bool:
	var world := global_transform * p
	return absf(world.x) <= deck_half and absf(world.z) <= deck_half

func tint(color: Color) -> void:
	paint.albedo_color = color
