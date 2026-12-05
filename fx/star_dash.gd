extends MeshInstance3D

const FADE_END := 0.32
# Lateral offset, height, tail length and half-width of each slipstream.
const LANES := [Vector4(-0.29, 0.93, 0.88, 0.036), Vector4(0.33, 0.72, 0.72, 0.028),
	Vector4(-0.18, 0.44, 0.61, 0.021), Vector4(0.13, 1.20, 0.73, 0.025),
	Vector4(0.02, 0.10, 0.50, 0.027)]
var strips := ImmediateMesh.new()
var start := Vector3.ZERO
var forward := Vector3.FORWARD

func _ready() -> void:
	mesh = strips
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func launch(origin: Vector3, direction: Vector3) -> void:
	start = origin
	forward = direction

func sample(origin: Vector3, time: float, camera_position: Vector3) -> void:
	visible = time > 0 and time < FADE_END
	if not visible:
		return
	var side := forward.cross(Vector3.UP)
	var width := forward.cross(camera_position - origin).normalized()
	var alpha := 1.0 - smoothstep(0.12, FADE_END, time)
	strips.clear_surfaces()
	strips.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for lane: Vector4 in LANES:
		var head := origin + side * lane.x + Vector3.UP * lane.y
		var length := minf(2.1, start.distance_to(origin) + lane.z)
		var tail := head - forward * length + side * lane.x * 0.65
		var mid := tail.lerp(head, 0.78)
		for point in [tail, mid - width * lane.w, head, tail, head, mid + width * lane.w]:
			var color := Color(0.54, 0.88, 1.0, alpha)
			if point == tail:
				color = Color(0.18, 0.49, 1.0, 0.0)
			strips.surface_set_color(color)
			strips.surface_add_vertex(to_local(point))
	strips.surface_end()
