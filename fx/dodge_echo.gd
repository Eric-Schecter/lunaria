extends Skeleton3D

const LIFETIME := 0.30
var remaining := 0.0
var tint := ShaderMaterial.new()

func prepare(source: Skeleton3D) -> void:
	tint.shader = preload("res://fx/dodge_echo.gdshader")
	for i in source.get_bone_count():
		add_bone(source.get_bone_name(i))
		set_bone_parent(i, source.get_bone_parent(i))
		set_bone_rest(i, source.get_bone_rest(i))
	for original in source.find_children("*", "MeshInstance3D", true, false):
		var body := original as MeshInstance3D
		if body.skin == null or body.mesh == null or not body.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = body.mesh
		copy.skin = body.skin
		copy.material_override = tint
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copy)
		copy.transform = source.global_transform.affine_inverse() * body.global_transform
	hide()

func capture(source: Skeleton3D) -> void:
	global_transform = source.global_transform
	for i in get_bone_count():
		set_bone_pose(i, source.get_bone_pose(i))
	remaining = LIFETIME
	tint.set_shader_parameter("strength", 1.0)
	show()

func fade_echo(delta: float) -> void:
	if not visible:
		return
	remaining = maxf(0.0, remaining - delta)
	tint.set_shader_parameter("strength", remaining / LIFETIME)
	visible = remaining > 0.0
