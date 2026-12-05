extends RefCounted

static func collect_audio(directory: String, paths: Array[String]) -> void:
	for entry in ResourceLoader.list_directory(directory):
		var path := directory.path_join(entry)
		if entry.ends_with("/"):
			collect_audio(path.trim_suffix("/"), paths)
		elif entry.get_extension() in ["wav", "ogg", "mp3"]:
			paths.append(path)

static func report(percent: int, stage: String) -> void:
	JavaScriptBridge.get_interface("window").lunariaProgress(percent, stage)

# Submit the same materials in the main viewport while the HTML cover is opaque.
static func prepare(arena) -> void:
	var tree: SceneTree = arena.get_tree()
	tree.paused = true
	report(77, "Preparing combat effects")
	await RenderingServer.frame_post_draw
	var stage := Node3D.new()
	arena.camera.add_child(stage)
	stage.position.z = -0.6
	var materials := {}
	for effect in [arena.blade_fx, arena.axe_trail, arena.star_wake, arena.jump_impact,
			arena.moon_arc, arena.ghost_bolt, arena.boss_area_fx, arena.shield_glint, arena.dodge_echo]:
		if not is_instance_valid(effect):
			continue
		var instances: Array = [effect]
		instances.append_array(effect.find_children("*", "GeometryInstance3D", true, false))
		for node in instances:
			var mesh: Mesh
			if node is MeshInstance3D or node is CPUParticles3D:
				mesh = node.mesh
			elif node is MultiMeshInstance3D and node.multimesh:
				mesh = node.multimesh.mesh
			else:
				continue
			var mat: Material = node.material_override
			if not mat and mesh and mesh.get_surface_count() > 0:
				mat = mesh.surface_get_material(0)
			if mat:
				materials[mat] = node is CPUParticles3D or node is MultiMeshInstance3D
	materials[arena.blade_fx.water_material] = false
	if arena.ghost_bolt:
		materials[arena.ghost_bolt.thrust_line_material] = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var submitted := 0
	for mat in materials:
		var probe: GeometryInstance3D
		if materials[mat]:
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = MultiMesh.new()
			batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			batch.multimesh.use_colors = true
			batch.multimesh.mesh = quad
			batch.multimesh.instance_count = 1
			batch.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
			probe = batch
		else:
			var single := MeshInstance3D.new()
			single.mesh = quad
			probe = single
		probe.material_override = mat
		probe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(probe)
		submitted += 1
		if submitted % 8 == 0:
			await RenderingServer.frame_post_draw
			report(77 + floori(10.0 * submitted / materials.size()), "Preparing combat effects")
	arena.slow_focus.show()
	arena.danger_border.show()
	await RenderingServer.frame_post_draw
	report(88, "Preparing audio")
	var paths: Array[String] = []
	collect_audio("res://fx/audio", paths)
	for i in paths.size():
		var stream := load(paths[i]) as AudioStream
		if stream.can_be_sampled() and not AudioServer.is_stream_registered_as_sample(stream):
			AudioServer.register_stream_as_sample(stream)
		if (i + 1) % 6 == 0:
			report(88 + floori(10.0 * (i + 1) / paths.size()), "Preparing audio")
			await RenderingServer.frame_post_draw
	report(99, "Rendering first frame")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	stage.free()
	arena.slow_focus.hide()
	arena.danger_border.hide()
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.lunariaReady()", true)
	while not JavaScriptBridge.eval("window.lunariaPlaying === true", true):
		await tree.process_frame
	tree.paused = false
