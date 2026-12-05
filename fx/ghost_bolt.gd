extends Node3D

const GLOW := preload("res://fx/ghost_bolt_glow.gdshader")
const WAKE := preload("res://fx/ghost_bolt_wake.gdshader")
const THRUST_WARNING := preload("res://fx/thrust_telegraph.gdshader")
const FLASH_TIME := 0.30
const SPEED := 12.0
const LIFE := 1.40
const RADIUS := 0.46
var age := LIFE
var velocity := Vector3.ZERO
var orb := MeshInstance3D.new()
var halo := OmniLight3D.new()
var corona := MeshInstance3D.new()
var burst := MeshInstance3D.new()
var corona_material := ShaderMaterial.new()
var burst_material := ShaderMaterial.new()
var wake_material := ShaderMaterial.new()
var burst_age := FLASH_TIME
var beam := MeshInstance3D.new()
var trail := CPUParticles3D.new()
var line := MeshInstance3D.new()
var bolt_line_material := glow(Color("#ff363795"))
var thrust_line_material := ShaderMaterial.new()

func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.225
	sphere.height = 0.45
	orb.mesh = sphere
	orb.material_override = glow(Color("#d0ffbc"))
	add_child(orb)
	halo.light_color = Color("#85ff8b")
	halo.light_energy = 4.15
	halo.omni_range = 3.45
	orb.add_child(halo)
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(1.57, 1.57)
	corona.mesh = halo_quad
	corona_material.shader = GLOW
	corona.material_override = corona_material
	corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(corona)
	var flash_quad := QuadMesh.new()
	flash_quad.size = Vector2(2.6, 2.6)
	burst.mesh = flash_quad
	burst_material.shader = GLOW
	burst_material.set_shader_parameter("burst", true)
	burst.material_override = burst_material
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	var tail := CylinderMesh.new()
	tail.top_radius = 0.0
	tail.bottom_radius = 0.26
	tail.height = 2.05
	beam.mesh = tail
	wake_material.shader = WAKE
	beam.material_override = wake_material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var warning := PlaneMesh.new()
	warning.size = Vector2.ONE
	line.mesh = warning
	line.material_override = bolt_line_material
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thrust_line_material.shader = THRUST_WARNING
	add_child(line)
	var spark := SphereMesh.new()
	spark.radius = 0.049
	spark.height = 0.098
	trail.mesh = spark
	trail.material_override = glow(Color("#90eaaac0"))
	trail.amount = 64
	trail.lifetime = 0.31
	trail.spread = 26.0
	trail.gravity = Vector3.UP * 1.1
	trail.emitting = false
	add_child(trail)
	clear()

func glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m

func aim(active: bool, origin: Vector3, locked: Vector3, fixed_length := 0.0, width := 0.17, charge := -1.0) -> void:
	line.visible = active
	if not active:
		return
	var direction := locked - origin
	direction.y = 0.0
	var length := fixed_length if fixed_length > 0.0 else clampf(direction.length() + 1.45, 1.8, 8.95)
	direction = direction.normalized()
	line.global_position = Vector3(origin.x, 0.049, origin.z) + direction * length * 0.5
	line.rotation.y = atan2(direction.x, direction.z)
	line.scale = Vector3(width, 1.0, length)
	if charge >= 0.0:
		line.material_override = thrust_line_material
		thrust_line_material.set_shader_parameter("progress", charge)
	else:
		line.material_override = bolt_line_material

func launch(origin: Vector3, direction: Vector3) -> void:
	age = 0.0
	velocity = direction * SPEED
	orb.global_position = origin
	orb.show()
	beam.global_position = origin - direction * 1.025
	var axis := Vector3.UP.cross(direction).normalized()
	beam.global_basis = Basis(axis, PI / 2.0)
	beam.show()
	trail.global_position = origin
	trail.direction = -direction
	trail.restart()
	trail.emitting = true
	trail.show()
	flash_at(origin, 0.95)

func advance(delta: float, target: CharacterBody3D, owner_body: CharacterBody3D) -> bool:
	update_flash(delta)
	if age >= LIFE:
		return false
	var start := orb.global_position
	var end := start + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [target.get_rid(), owner_body.get_rid()]
	var wall_hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall_hit.is_empty():
		flash_at(wall_hit.position, 0.78)
		finish()
		return false
	var center := target.global_position + Vector3.UP * 1.06
	var contact := Geometry3D.get_closest_point_to_segment(center, start, end)
	if contact.distance_squared_to(center) <= RADIUS * RADIUS:
		flash_at(contact, 1.20)
		finish()
		return true
	orb.global_position = end
	beam.global_position += velocity * delta
	trail.global_position = end
	age += delta
	corona_material.set_shader_parameter("phase", age)
	wake_material.set_shader_parameter("phase", age)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		corona.look_at(camera.global_position)
	if age >= LIFE:
		finish()
	return false

func flash_at(point: Vector3, size_factor: float) -> void:
	burst.global_position = point
	burst.scale = Vector3.ONE * size_factor
	burst_age = 0.0
	burst.show()
	update_flash(0.0)

func update_flash(delta: float) -> void:
	burst_age += delta
	if burst_age >= FLASH_TIME:
		burst.hide()
		return
	burst_material.set_shader_parameter("phase", burst_age / FLASH_TIME)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		burst.look_at(camera.global_position)

func finish() -> void:
	age = LIFE
	orb.hide()
	beam.hide()
	trail.emitting = false

func clear() -> void:
	finish()
	trail.hide()
	line.hide()
	burst_age = FLASH_TIME
	burst.hide()
