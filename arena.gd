extends Node3D

@export var boss_arena := false
@export var endless := false
var challenge_round := 1
const COUNTER_WINDOW_DURATION := 1.05
const PERFECT_DODGE_WINDOW := 0.24
const STAR_WINDOW_DURATION := 0.80
const SKILL_COOLDOWNS := [3.0, 3.0, 4.0]
const ATTACK_HOLD_TIME := 0.20
var attack_hold := -1.0
var skill_cooldowns := [0.0, 0.0, 0.0]
const ROUND_BREAK := 3.0
const BossSet = preload("res://boss_set.gd")
const BOSS_SCENE := "res://boss_arena.tscn"
const FIRST_TIER_HP := 1000
const HP_PER_TIER := 700
const FIRST_TIER_SCALE := 1.0 / 3.0
var difficulty_tier := 1
var harder_button: Button
const BOSS_ATTACK_NAMES := ["Sweep", "Overhead Chop", "Leaping Cleave", "Spinning Axe", "Gravefire Eruption", "Ghost Bolt", "Lunging Thrust"]
const BOSS_ATTACK_RESPONSES := ["Block head-on", "Block head-on", "Side Roll", "Block twice or retreat", "Leave the marked area", "Strafe or Block head-on", "Dodge sideways"]
const BOSS_DAMAGE := [18, 24, 32, 30, 28, 22, 27]
const BossAreaFX = preload("res://fx/boss_area.gd")
var boss_area_fx: Node3D
const GhostBolt = preload("res://fx/ghost_bolt.gd")
var ghost_bolt: Node3D
var boss_area_releases := 0
var boss_thrust_released := false
var boss_thrust_dodged := false
var boss_area_camera := 0.0
var boss_windup_audio: AudioStreamPlayer
var boss_release_audio: AudioStreamPlayer
const BOSS_WINDUP_SFX := [preload("res://fx/audio/boss/spin_charge.wav"), preload("res://fx/audio/boss/grave_chant_cc0.wav")]
const BOSS_RELEASE_SFX := [preload("res://fx/audio/boss/spin_whoosh_cc0.wav"), preload("res://fx/audio/boss/grave_fire_cc0.wav")]
var boss_phase_label: Label
const BOSS_INTRO_KEY := &"t35_greybone_intro_seen"
const BOSS_INTRO_TAUNT_AT := 0.72
const BOSS_INTRO_ROAR_AT := 0.93
const BOSS_INTRO_RETURN_AT := 1.48
const BOSS_INTRO_END := 2.15
const BOSS_APPROACH_SPAWN := Vector3(0, 0, 5.8)
var approach_enabled := false
var boss_intro_pending := false
var boss_intro_time := -1.0
var result_music: AudioStreamPlayer
var demo_result_time := 0.0
var result_time := -1.0
var result_focus := Vector3.ZERO
var result_camera_start: Transform3D
var boss_music: AudioStreamPlayer
var boss_intro_roar := AudioStreamPlayer.new()
var boss_intro_camera_position := Vector3.ZERO
var boss_intro_camera_basis := Basis.IDENTITY
var boss_hud: CanvasLayer
var boss_tell: Label
var combat_emblems: Control
var boss_cast: ProgressBar
var boss_result: Label

const Enemy = preload("res://skeleton_enemy.gd")
var enemy := Enemy.new()
var enemy_mode := false
var enemy_demo := false
var defense_demo := false
var rpg_fight := false
var eleven_audio_preview := false
var medieval_audio_preview := false
var ready_hit_preview := false
var retro_hit_audio := false
const RPG_ENEMY_HP := 130
var rpg_dodge_at := -1.0
var rpg_player_bar: ProgressBar
var rpg_player_label: Label
var dodge_demo := false
var dodge_triggered := false
var evaded_contacts := 0
var player_hp := 100
const DANGER_HP := 30
var danger_border := ColorRect.new()
var danger_material := ShaderMaterial.new()
var danger_level := 0.0
var perfect_dodge_pending := false
var buffered_counter := false
var perfect_block_pending := false
const STAMINA_MAX := 100.0
const DODGE_STAMINA := 18.0
const MOON_COUNTER_STAMINA := 16.0
const STAR_STEP_STAMINA := 20.0
const MOON_ARC_STAMINA := 28.0
const STAMINA_RECOVERY := 32.0
const GUARD_BREAK_DURATION := 0.85
var stamina := STAMINA_MAX
var guard_break_remaining := 0.0
var guard_needs_release := false
var star_window := 0.0
var counter_window := 0.0
var dodge_echo: Skeleton3D
var shield_arc_time := 0.0
var shield_glint: MeshInstance3D
var guard_contacts := 0
var enemy_demo_open := false
var last_guard_time := -1.0
var fight_note := ""
var enemy_spawn := Vector3(0, 0, -3.8)
const Fighter = preload("res://fighter.gd")
const DamageNumbers = preload("res://fx/damage_numbers.gd")
var damage_numbers := DamageNumbers.new()
const CRITICAL_CHANCE := 0.20
const CRITICAL_MULTIPLIER := 1.5
const BLADE_CONTACT := preload("res://fx/audio/blade_contact_warm.wav")
const RETRO_CRITICAL_ACCENT := preload("res://fx/audio/medieval/retro_critical_accent.wav")
const CRITICAL_ACCENT := preload("res://fx/audio/medieval/ready_second.wav")
var critical_random := RandomNumberGenerator.new()
var critical_hits_enabled := true
var critical_audio := AudioStreamPlayer.new()
const BladeFX = preload("res://fx/blade_fx.gd")
var moon_arc := preload("res://fx/moon_arc.gd").new()
var star_wake := preload("res://fx/star_dash.gd").new()
var blade_fx := BladeFX.new()
var axe_trail := BladeFX.new()
var effects_enabled := true
var impact_feel := true
var arc_ice_audio := AudioStreamPlayer.new()
var arc_ice_scatter := AudioStreamPlayer.new()
var ice_contact_audio := AudioStreamPlayer.new()
var audio_available := false
var stop_frames := 0
const GUARD_SLOW_DURATION := 0.27
const GUARD_SLOW_SCALE := 0.42
const COUNTER_SLOW_SCALE := 0.18
var guard_slow_scale := GUARD_SLOW_SCALE
var slow_focus := ColorRect.new()
var slow_focus_material := ShaderMaterial.new()
var slow_focus_weight := 0.0
var guard_slow_remaining := 0.0
const JUMP_SLOW_DURATION := 0.36
const JUMP_SLOW_SCALE := 0.33
var jump_slow_remaining := 0.0
var jump_framing := 0.0
var normal_time_scale := 1.0
var jump_impact := preload("res://fx/jump_impact.gd").new()
var boss_shake := false
var recoil_duration := 0.23
var recoil_age := 1.0
var recoil_size := 0.0
var recoil_direction := Vector3.ZERO
var sounded_swings := 0
var swing_audio := AudioStreamPlayer.new()
const BODY_IMPACT = preload("res://fx/audio/heavy_contact_body.wav")
var heavy_body := AudioStreamPlayer.new()
var wood_audio := AudioStreamPlayer.new()
var sword_contacts: Array[AudioStreamPlayer] = []
var wet_contact_audio := AudioStreamPlayer.new()
const WET_CONTACT = preload("res://fx/audio/medieval/wet_contact.wav")
var axe_audio := AudioStreamPlayer.new()
var roll_audio := AudioStreamPlayer.new()
const MEDIEVAL_SWINGS := [
	preload("res://fx/audio/medieval/sword_1.wav"), preload("res://fx/audio/medieval/sword_2.wav"),
	preload("res://fx/audio/medieval/sword_3.wav")]
const MEDIEVAL_HITS := [
	preload("res://fx/audio/medieval/hit_1.wav"),
	preload("res://fx/audio/medieval/hit_3.wav")]
const READY_FINISHER = preload("res://fx/audio/medieval/ready_finisher.wav")
const MEDIEVAL_AXE = preload("res://fx/audio/medieval/axe.wav")
const ELEVEN_ARMOR = preload("res://fx/audio/eleven_armor.wav")
const ELEVEN_SHIELD = preload("res://fx/audio/eleven_shield.wav")
const SHIELD_BLOCK = preload("res://fx/audio/sword_shield_block.wav")
const ROLL_CLOTH = preload("res://fx/audio/roll_cloth.wav")
const ROLL_LAND = preload("res://fx/audio/roll_land.wav")
const SWING_SOUNDS := [
	preload("res://fx/audio/swing_1.wav"), preload("res://fx/audio/swing_2.wav"), preload("res://fx/audio/swing_3.wav")]
const SKELETON_HITS := [
	preload("res://fx/audio/metal_light.wav"),
	preload("res://fx/audio/metal_finisher.wav")]
const WOOD_SOUNDS := [
	preload("res://fx/audio/wood_1.wav"), preload("res://fx/audio/wood_2.wav"), preload("res://fx/audio/wood_3.wav")]
const HIT_STOP_FRAMES := [2, 3, 5, 2]
const CAMERA_PUSH := [0.018, 0.028, 0.062, 0.022]
const BOSS_CAMERA_PUSH := [0.10, 0.16, 0.31, 0.09]
var player := Fighter.new()
var boss_set: BossSet
var camera := Camera3D.new()
var pivot := Vector3.ZERO
var yaw := 0.0
var pitch := 0.47
var lock_camera_weight := 0.0
var lock_close_weight := 0.0
var zoom := 6.3
var dummy := Node3D.new()
var dummy_hit := 0.0
var dummy_recoil_angle := 0.28
var hits := 0
var health := 100
var targeted := true
var target_ring := MeshInstance3D.new()
var status: Label
var target_label: Label
var health_bar: ProgressBar
var demo := false
var elapsed := 0.0
var comparison := false
var combo_demo := false
var demo_miss := false
var swing_hits := 0
var previous_blade := PackedVector3Array()
var impact := MeshInstance3D.new()
var impact_time := 0.0
const CROSS_CUT := 3
const STRIKE_NUMBER := [1, 3, 4, 2]
const FX_WINDOWS := [Vector2(0.15, 0.33), Vector2(1.10, 1.32), Vector2(1.43, 1.68), Vector2(0.665, 0.77)]
const COMBO_WINDOWS := [Vector2(0.20, 0.32), Vector2(1.15, 1.32), Vector2(1.50, 1.67), Vector2(0.685, 0.75)]
const DUMMY_BODY := AABB(Vector3(-0.33, 0.96, -0.15), Vector3(0.66, 0.56, 0.30))
var motion_label: Label
var demo_attacks := 0
var library: OptionButton
var library_demo := false
var climb_demo := false
var plant_demo := false
var body_review := false
var training_plant_demo := false
var walk_demo := false
var walk_tick := 0
const BODY_REVIEW_CLIPS := [&"Hit_Knockback_RM", &"Slide", &"LayToIdle", &"Sword_Regular_Combo"]
const PLANT_CLIPS := [&"Idle_Shield", &"Sword_Regular_Combo", &"Zombie_Walk_Fwd", &"ClimbUp_1m_RM"]
var climb_wall := Node3D.new()
var demo_clip := 0
var demo_clips: PackedStringArray

func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	boss_arena = boss_arena or "--boss" in arguments
	boss_shake = boss_arena and "--original-camera" not in arguments
	ready_hit_preview = "--ready-hit-audio" in arguments
	medieval_audio_preview = ready_hit_preview or "--medieval-audio" in arguments
	eleven_audio_preview = "--eleven-audio" in arguments and not medieval_audio_preview
	retro_hit_audio = not ("--legacy-hit-audio" in arguments or medieval_audio_preview or eleven_audio_preview)
	defense_demo = "--defense-demo" in arguments
	dodge_demo = defense_demo and "--dodge" in arguments
	rpg_fight = "--rpg-fight" in arguments or (boss_arena and "--boss-demo" in arguments)
	enemy_demo = "--enemy-demo" in arguments or defense_demo or rpg_fight
	enemy_demo_open = "--unguarded" in arguments
	effects_enabled = "--no-attack-fx" not in arguments
	impact_feel = "--no-impact-feel" not in arguments
	audio_available = DisplayServer.get_name() != "headless"
	add_child(swing_audio)
	heavy_body.stream = BODY_IMPACT
	heavy_body.volume_db = -8
	add_child(heavy_body)
	add_child(wood_audio)
	ice_contact_audio.stream = preload("res://fx/audio/ice_chip_soft.wav")
	ice_contact_audio.volume_db = -5.0
	add_child(ice_contact_audio)
	arc_ice_audio.stream = ice_contact_audio.stream
	add_child(arc_ice_audio)
	arc_ice_scatter.stream = preload("res://fx/audio/moon_arc_ice_scatter.wav")
	arc_ice_scatter.volume_db = -8.0
	add_child(arc_ice_scatter)
	add_child(wet_contact_audio)
	critical_audio.stream = RETRO_CRITICAL_ACCENT if retro_hit_audio else CRITICAL_ACCENT
	critical_audio.volume_db = -6.5 if retro_hit_audio else -8.0
	critical_audio.pitch_scale = 1.0 if retro_hit_audio else 0.88
	add_child(critical_audio)
	wet_contact_audio.stream = WET_CONTACT
	for _index in COMBO_WINDOWS.size():
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -4.0
		add_child(voice)
		sword_contacts.append(voice)
	add_child(axe_audio)
	add_child(roll_audio)
	axe_audio.stream = MEDIEVAL_AXE
	axe_audio.pitch_scale = 0.74
	axe_audio.volume_db = -6.0
	swing_audio.volume_db = -3.0
	wood_audio.volume_db = -4.0
	demo = "--demo" in arguments
	library_demo = "--library-demo" in arguments
	climb_demo = "--climb-demo" in arguments
	plant_demo = "--plant-demo" in arguments
	body_review = "--body-review" in arguments
	player.fit_knockdown_boots = "--knockdown-reference" not in arguments
	player.model.flatten_low_pose_boots = "--low-pose-reference" not in arguments
	player.model.adjust_contacts = "--body-reference" not in arguments
	training_plant_demo = "--training-plant-demo" in arguments
	player.lock_training_feet = "--no-foot-lock" not in arguments
	if training_plant_demo:
		player.position = Vector3(-1.2, 0, 0.1)
	player.model.lock_preview_feet = "--no-foot-lock" not in arguments
	walk_demo = "--walk-demo" in arguments
	player.compare_previous_jog = walk_demo and "--raw-jog" in arguments
	if walk_demo:
		player.position = Vector3(-4.4, 0, 4.6)
	comparison = "--compare" in arguments
	combo_demo = "--combo-demo" in arguments or (comparison and "--ual2" in arguments)
	demo_miss = "--miss" in arguments
	# Existing regression demos assert exact non-critical damage totals.
	critical_hits_enabled = not (enemy_demo or comparison or combo_demo or demo)
	player.use_capture = "--mocap" in arguments
	player.use_ual = combo_demo or "--ual2" in arguments or not (comparison or demo or player.use_capture)
	player.use_ual1 = not ("--original-walk" in arguments or demo or training_plant_demo or combo_demo or comparison)
	player.ual1_speed = player.use_ual1 or walk_demo
	player.use_sprint = not ("--jog-reference" in arguments or player.compare_previous_jog)
	if boss_arena:
		zoom = 4.85
		pitch = 0.33
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#21192b") if boss_arena else Color("#182639")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a8c1de")
	environment.ambient_light_energy = 0.78
	environment.fog_enabled = true
	environment.fog_light_color = environment.background_color
	environment.fog_density = 0.023
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -31, 0)
	sun.light_color = Color("#ffe0ba")
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	add_child(sun)
	var floor_body := StaticBody3D.new()
	add_child(floor_body)
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 0.4, 20)
	floor_shape.shape = box
	floor_shape.position.y = -0.21
	floor_body.add_child(floor_shape)
	if boss_arena:
		boss_set = BossSet.new()
		add_child(boss_set)
	else:
		for x in range(-7, 8):
			for z in range(-7, 8):
				var shade := Color("#354652") if (x + z) % 2 == 0 else Color("#3b4b55")
				player.part(floor_body, Vector3(1.395, 0.15, 1.395), Vector3(x * 1.4, -0.086, z * 1.4), shade)
		for x in [-1, 1]:
			for z in [-1, 1]:
				var pillar := Vector3(x * 5.8, 0, z * 5.8)
				player.part(self, Vector3(0.98, 0.27, 0.98), pillar + Vector3.UP * 0.13, Color("#516575"))
				player.part(self, Vector3(0.62, 2.85, 0.62), pillar + Vector3.UP * 1.43, Color("#455765"))
				player.part(self, Vector3(0.88, 0.25, 0.88), pillar + Vector3.UP * 2.89, Color("#788895"))
	add_child(dummy)
	var spark := SphereMesh.new()
	spark.radius = 0.085
	spark.height = 0.17
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color("#ffd491")
	spark.material = spark_material
	impact.mesh = spark
	impact.hide()
	add_child(impact)
	dummy.position = Vector3(0, 0, -3.8)
	var wood := Color("#8d6342")
	player.part(dummy, Vector3(0.68, 0.14, 0.59), Vector3(0, 0.07, 0), wood)
	player.part(dummy, Vector3(0.15, 1.75, 0.15), Vector3(0, 0.87, 0), wood)
	player.part(dummy, Vector3(0.66, 0.56, 0.30), Vector3(0, 1.24, 0), Color("#aa6d49"))
	player.part(dummy, Vector3(0.28, 0.25, 0.09), Vector3(0, 1.24, 0.19), Color("#e1a45b"))
	player.part(dummy, Vector3(0.27, 0.29, 0.25), Vector3(0, 1.70, 0), wood)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.61
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#efb76e")
	torus.material = glow
	target_ring.visible = not boss_arena
	target_ring.mesh = torus
	target_ring.position = dummy.position + Vector3.UP * 0.04
	add_child(target_ring)
	add_child(player)
	player.contact.connect(on_contact)
	player.roll_sound.connect(play_roll_sound)
	var footsteps := AudioStreamPlayer.new()
	# Both leather recordings peak near -26 dBFS before playback gain.
	footsteps.volume_db = 10.0
	add_child(footsteps)
	player.footstep.connect(func(right: bool):
		if audio_available:
			footsteps.stream = preload("res://fx/audio/step_lth2.ogg") if right else preload("res://fx/audio/step_lth1.ogg")
			footsteps.play()
	)
	add_child(camera)
	camera.fov = 53
	camera.current = true
	pivot = Vector3.UP * 1.1
	update_camera(1.0)
	if not boss_arena:
		build_climb_wall()
	slow_focus_material.shader = preload("res://fx/slow_focus.gdshader")
	slow_focus.material = slow_focus_material
	slow_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slow_focus)
	slow_focus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slow_focus.hide()
	danger_material.shader = preload("res://fx/low_health_border.gdshader")
	danger_border.material = danger_material
	danger_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(danger_border)
	danger_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	danger_border.hide()
	add_child(damage_numbers)
	add_child(blade_fx)
	add_child(star_wake)
	add_child(moon_arc)
	axe_trail.axe_only = true
	add_child(axe_trail)
	add_child(jump_impact)
	add_child(enemy)
	if boss_arena:
		dodge_echo = preload("res://fx/dodge_echo.gd").new()
		add_child(dodge_echo)
		dodge_echo.prepare(player.model.skeleton)
		var shield_mesh := player.shield.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		shield_glint = MeshInstance3D.new()
		shield_glint.mesh = shield_mesh.mesh
		var glint := ShaderMaterial.new()
		glint.shader = preload("res://fx/moon_counter.gdshader")
		shield_glint.material_override = glint
		shield_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shield_mesh.add_child(shield_glint)
		shield_glint.hide()
		boss_area_fx = BossAreaFX.new()
		add_child(boss_area_fx)
		ghost_bolt = GhostBolt.new()
		add_child(ghost_bolt)
		enemy.bolt_release.connect(on_boss_bolt_release)
		enemy.thrust_release.connect(on_boss_thrust_release)
		enemy.area_windup.connect(on_boss_area_windup)
		enemy.area_release.connect(on_boss_area_release)
		boss_windup_audio = AudioStreamPlayer.new()
		boss_windup_audio.volume_db = -10.0
		add_child(boss_windup_audio)
		boss_release_audio = AudioStreamPlayer.new()
		boss_release_audio.volume_db = -4.0
		add_child(boss_release_audio)
	enemy.axe_hit.connect(on_enemy_axe_hit)
	enemy.axe_release.connect(on_enemy_axe_release)
	enemy.jump_apex.connect(on_jump_apex)
	enemy.jump_landed.connect(on_jump_landed)
	if boss_arena:
		boss_music = AudioStreamPlayer.new()
		add_child(boss_music)
		result_music = AudioStreamPlayer.new()
		result_music.volume_db = -9.0
		add_child(result_music)
		var track_path := "res://fx/audio/boss/moonblade_reversal.mp3"
		if ResourceLoader.exists(track_path):
			boss_music.stream = load(track_path)
	if enemy_demo or boss_arena:
		set_enemy_mode(true)
		player.position.z = -0.6
	if rpg_fight or boss_arena:
		build_rpg_hud()
		approach_enabled = boss_arena and not enemy_demo and "--skip-boss-intro" not in arguments
		if approach_enabled:
			prepare_boss_approach()
			boss_intro_roar.stream = load("res://fx/audio/boss/intro_roar.wav")
			boss_intro_roar.volume_db = -1.5
			add_child(boss_intro_roar)
		else:
			boss_intro_roar.free()
	else:
		boss_intro_roar.free()
		build_hud()
	if climb_demo:
		var index := player.model.ual_clips().find(player.model.CLIMB_CLIP) + 1
		library.select(index)
		select_clip(index)
	if library_demo:
		demo_clips = player.model.ual_clips()
	if plant_demo:
		demo_clips = PackedStringArray(PLANT_CLIPS)
	if body_review:
		demo_clips = PackedStringArray(BODY_REVIEW_CLIPS)
		if "--boots" in arguments:
			demo_clips = PackedStringArray(["Sword_Regular_Combo"])
		elif "--low-pose" in arguments:
			demo_clips = PackedStringArray(["Slide", "LayToIdle"])
		elif "--knockdown" in arguments:
			demo_clips = PackedStringArray(["Hit_Knockback", "Hit_Knockback_RM"])
	if "--verify-library" in arguments:
		verify_library.call_deferred()

	if OS.has_feature("web") and JavaScriptBridge.eval("typeof window.lunariaReady === 'function'", true):
		await preload("res://fx/web_warmup.gd").prepare(self)

func build_rpg_hud() -> void:
	var layer := CanvasLayer.new()
	boss_hud = layer
	add_child(layer)
	var enemy_stack := VBoxContainer.new()
	layer.add_child(enemy_stack)
	enemy_stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	enemy_stack.offset_left = -300 if boss_arena else -210
	enemy_stack.offset_right = -enemy_stack.offset_left
	enemy_stack.offset_top = 23
	target_label = Label.new()
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_stack.add_child(target_label)
	health_bar = rpg_health_bar(enemy_stack, 600 if boss_arena else 420, Color("#ca6958"))
	if boss_arena:
		target_label.add_theme_font_size_override("font_size", 23)
		target_label.modulate = Color("#fff0d7")
		target_label.add_theme_constant_override("outline_size", 5)
		boss_phase_label = Label.new()
		boss_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_phase_label.modulate = Color("#e6c2a1")
		enemy_stack.add_child(boss_phase_label)
		boss_tell = Label.new()
		boss_tell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		enemy_stack.add_child(boss_tell)
		boss_cast = rpg_health_bar(enemy_stack, 600, Color("#e8b25e"))
		boss_cast.max_value = 1.0
		boss_cast.step = 0.0
		boss_result = Label.new()
		boss_result.position = Vector2(190, 595)
		boss_result.size = Vector2(900, 120)
		boss_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_result.add_theme_font_size_override("font_size", 32)
		boss_result.add_theme_constant_override("outline_size", 8)
		layer.add_child(boss_result)
		harder_button = Button.new()
		harder_button.position = Vector2(490, 715)
		harder_button.size = Vector2(300, 45)
		harder_button.hide()
		harder_button.pressed.connect(start_harder_fight)
		layer.add_child(harder_button)
		combat_emblems = preload("res://ui/combat_emblems.gd").new()
		combat_emblems.arena = self
		layer.add_child(combat_emblems)
		combat_emblems.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		combat_emblems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var player_stack := VBoxContainer.new()
	layer.add_child(player_stack)
	player_stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	player_stack.offset_left = 84
	player_stack.offset_top = -76
	rpg_player_label = Label.new()
	player_stack.add_child(rpg_player_label)
	rpg_player_bar = rpg_health_bar(player_stack, 288, Color("#4fa6b5"))
	status = Label.new()
	status.modulate = Color("#f2d8a5")
	player_stack.add_child(status)
	status.visible = not boss_arena
	motion_label = Label.new()
	layer.add_child(motion_label)
	motion_label.hide()

func rpg_health_bar(stack: VBoxContainer, width: int, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, 8)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#291e29")
	background.border_color = Color("#aa8d78")
	background.set_border_width_all(1)
	background.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	stack.add_child(bar)
	return bar

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(32, 30)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#131e2beb")
	style.border_color = Color("#647b89")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 13
	style.content_margin_bottom = 13
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "T35  /  Combat Training"
	title.add_theme_font_size_override("font_size", 23)
	title.modulate = Color("#f1c58e")
	stack.add_child(title)
	motion_label = Label.new()
	stack.add_child(motion_label)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 18)
	stack.add_child(status)
	target_label = Label.new()
	stack.add_child(target_label)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(290, 9)
	health_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#d89859")
	fill.set_corner_radius_all(2)
	health_bar.add_theme_stylebox_override("fill", fill)
	stack.add_child(health_bar)
	var modes := HBoxContainer.new()
	stack.add_child(modes)
	for scene_path: String in [BOSS_SCENE, "res://endless_arena.tscn"]:
		var button := Button.new()
		button.text = "Boss Fight" if scene_path == BOSS_SCENE else "∞  Endless Challenge"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(get_tree().change_scene_to_file.bind(scene_path))
		modes.add_child(button)
	library = OptionButton.new()
	library.focus_mode = Control.FOCUS_NONE
	library.add_item("Training")
	var clips := player.model.ual_clips()
	for clip in clips:
		library.add_item(clip)
	library.get_popup().max_size = Vector2i(0, 430)
	library.item_selected.connect(select_clip)
	stack.add_child(library)

func try_dodge(direction: Vector3) -> bool:
	if boss_arena and stamina < DODGE_STAMINA:
		return false
	var reference_yaw := boss_lock_yaw() if boss_camera_locked() else player.visual.rotation.y
	if not player.request_dodge(direction, reference_yaw):
		return false
	star_wake.launch(player.global_position, player.roll_direction)
	if boss_arena:
		stamina -= DODGE_STAMINA
	return true

func can_charge_arc() -> bool:
	return player.first_cut_grace <= 0.0 and stamina >= MOON_ARC_STAMINA and player_hp > 0 and health > 0 and moon_arc.charge < 0 and moon_arc.remaining <= 0 and player.arc_release_pose < 0 and player.preview_clip.is_empty() and player.roll_time < 0 and player.attack_time < 0 and player.hurt_time < 0 and not player.guarded

func can_moon_counter() -> bool:
	return stamina >= MOON_COUNTER_STAMINA and skill_cooldowns[0] <= 0.0 and counter_window > 0.0 and health > 0 and player_hp > 0 and player.attack_time < 0 and player.roll_time < 0 and player.hurt_time < 0 and moon_arc.charge < 0 and player.arc_release_pose < 0

func can_star_step() -> bool:
	return stamina >= STAR_STEP_STAMINA and skill_cooldowns[1] <= 0.0 and boss_camera_locked() and star_window > 0.0 and player.hurt_time < 0 and player.attack_time < 0 and moon_arc.charge < 0 and player.arc_release_pose < 0

func cancel_attack_hold() -> void:
	attack_hold = -1.0
	if moon_arc.charge >= 0:
		moon_arc.cancel_charge()
		player.arc_charge_pose = -1.0

func handle_attack_key(pressed: bool) -> void:
	if not pressed:
		if moon_arc.charge >= 0:
			if stamina < MOON_ARC_STAMINA:
				moon_arc.cancel_charge()
				player.arc_charge_pose = -1.0
				return
			var heading := enemy.global_position - player.global_position if boss_camera_locked() else -player.visual.global_basis.z
			stamina -= MOON_ARC_STAMINA
			moon_arc.launch(player.global_position, heading)
			player.arc_charge_pose = -1.0
			player.arc_release_pose = 0.0
		elif attack_hold >= 0.0:
			player.request_attack(true)
		attack_hold = -1.0
		return
	if not player.preview_clip.is_empty() or (enemy_mode and player_hp <= 0) or (boss_arena and health <= 0) or player.arc_release_pose >= 0 or moon_arc.charge >= 0 or attack_hold >= 0:
		return
	if perfect_block_pending or perfect_dodge_pending:
		buffered_counter = true
		return
	if boss_arena and can_moon_counter():
		counter_window = 0.0
		swing_hits = 0
		sounded_swings = 0
		previous_blade.clear()
		stamina -= MOON_COUNTER_STAMINA
		skill_cooldowns[0] = SKILL_COOLDOWNS[0]
		reset_slow_motion()
		player.start_moon_counter(enemy.global_position - player.global_position)
		fight_note = "Moon Counter"
	elif boss_arena and can_star_step():
		star_window = 0.0
		swing_hits = 0
		sounded_swings = 0
		previous_blade.clear()
		stamina -= STAR_STEP_STAMINA
		skill_cooldowns[1] = SKILL_COOLDOWNS[1]
		reset_slow_motion()
		player.start_star_thrust(enemy.global_position - player.global_position)
		star_wake.launch(player.global_position, player.star_direction)
		if audio_available and impact_feel:
			swing_audio.stream = preload("res://fx/audio/star_dash.wav")
			swing_audio.pitch_scale = 1.0
			swing_audio.play()
		fight_note = "Star Step"
	elif boss_arena and can_charge_arc():
		attack_hold = 0.0
	else:
		player.request_attack(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		cancel_attack_hold()

func _unhandled_input(event: InputEvent) -> void:
	if result_time >= 0.0 and not (event is InputEventKey and event.physical_keycode in [KEY_ENTER, KEY_N, KEY_F6, KEY_F7, KEY_ESCAPE]):
		return
	if boss_intro_time >= 0.0:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_SPACE]:
			finish_boss_intro(true)
		return
	if event is InputEventKey and event.physical_keycode == KEY_J:
		if not event.echo:
			handle_attack_key(event.pressed)
		return
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_SPACE, KEY_K]:
		cancel_attack_hold()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: zoom = maxf(3.4, zoom - 0.45)
				MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(9.0, zoom + 0.45)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not boss_camera_locked():
			yaw -= event.relative.x * 0.006
		pitch = clampf(pitch - event.relative.y * 0.005, 0.13, 1.15)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_P: player.preview_time = 0.0
			KEY_B: player.use_ual1 = not player.use_ual1
			KEY_M:
				if player.attack_time < 0:
					if player.use_ual:
						player.use_ual = false
					elif player.use_capture:
						player.use_capture = false
						player.use_ual = true
					else:
						player.use_capture = true
			KEY_TAB:
				if not boss_arena or (not boss_intro_pending and health > 0 and player_hp > 0):
					targeted = not targeted
			KEY_SPACE:
				var dodge_input := movement_input()
				if (not enemy_mode or player_hp > 0) and try_dodge(dodge_input):
					star_window = 0.0
					fight_note = ""
			KEY_F7:
				if not endless:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					get_tree().change_scene_to_file("res://endless_arena.tscn")
			KEY_F6:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().change_scene_to_file("res://arena.tscn" if boss_arena else BOSS_SCENE)
			KEY_N: start_harder_fight()
			KEY_ENTER:
				if result_time >= 0.0 and (not endless or player_hp <= 0):
					challenge_round = 1
					restart_fight()
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func start_harder_fight() -> void:
	if not boss_arena or endless or result_time < 0.0 or health > 0 or player_hp <= 0:
		return
	difficulty_tier += 1
	restart_fight()

func restart_fight() -> void:
	cancel_attack_hold()
	set_enemy_mode(enemy_mode)
	if boss_arena:
		if approach_enabled:
			prepare_boss_approach()
		else:
			player.position = BOSS_APPROACH_SPAWN
		player.facing = 0.0
		player.visual.rotation.y = 0.0
		player.velocity = Vector3.ZERO

func boss_camera_locked() -> bool:
	return boss_arena and targeted and health > 0 and player_hp > 0

func boss_lock_yaw() -> float:
	var away := (player.position - enemy.position).slide(Vector3.UP)
	return atan2(away.x, away.z) if away.length_squared() > 0.001 else yaw

func movement_input() -> Vector3:
	var x := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var z := int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	return Vector3(x, 0, z).normalized().rotated(Vector3.UP, boss_lock_yaw() if boss_camera_locked() else yaw)

func _physics_process(delta: float) -> void:
	if boss_intro_time >= 0.0:
		step_boss_intro(delta)
		return
	if boss_intro_pending and player.position.distance_to(enemy.position) <= 2.65:
		if get_tree().root.has_meta(BOSS_INTRO_KEY):
			finish_boss_intro()
		else:
			start_boss_intro()
		return
	var real_delta := delta / Engine.time_scale
	shield_arc_time = maxf(0.0, shield_arc_time - real_delta)
	if dodge_echo:
		dodge_echo.fade_echo(real_delta)
	if attack_hold >= 0.0:
		if not can_charge_arc() or result_time >= 0:
			attack_hold = -1.0
		else:
			attack_hold += real_delta
			if attack_hold >= ATTACK_HOLD_TIME:
				attack_hold = -1.0
				moon_arc.begin()
				player.arc_charge_pose = 0.0
	for i in skill_cooldowns.size():
		skill_cooldowns[i] = move_toward(skill_cooldowns[i], 0.0, real_delta)
	star_window = move_toward(star_window, 0.0, real_delta)
	if not boss_camera_locked() or player.hurt_time >= 0 or player.attack_time >= 0:
		star_window = 0.0
	counter_window = move_toward(counter_window, 0.0, real_delta)
	if player.roll_time >= 0 or player.attack_time >= 0 or health <= 0 or player_hp <= 0:
		counter_window = 0.0
	if perfect_dodge_pending:
		if player.roll_time < 0 or not boss_camera_locked() or player.hurt_time >= 0 or health <= 0 or player_hp <= 0:
			perfect_dodge_pending = false
		elif player.roll_time >= player.ROLL_DURATION * 0.5:
			perfect_dodge_pending = false
			open_star_window()
	if perfect_block_pending:
		if player.roll_time >= 0 or player.attack_time >= 0 or player.hurt_time >= 0 or health <= 0 or player_hp <= 0:
			perfect_block_pending = false
		elif player.guard_impact <= 0.5:
			perfect_block_pending = false
			counter_window = COUNTER_WINDOW_DURATION
			if impact_feel:
				begin_guard_slow(COUNTER_WINDOW_DURATION, COUNTER_SLOW_SCALE)
	if buffered_counter and not (perfect_block_pending or perfect_dodge_pending):
		buffered_counter = false
		if can_moon_counter() or can_star_step():
			handle_attack_key(true)
	if shield_glint != null:
		shield_glint.visible = counter_window > 0.0
	if boss_music != null and boss_music.stream != null:
		if health > 0 and player_hp > 0 and enemy_mode and not boss_intro_pending:
			if not boss_music.playing:
				boss_music.volume_db = -14.0
				boss_music.play(3.0)
		elif boss_music.playing:
			boss_music.volume_db -= real_delta * 24.0
			if boss_music.volume_db < -54.0:
				boss_music.stop()
	if result_music != null and result_music.stream == null and (health <= 0 or player_hp <= 0):
		result_music.stream = preload("res://fx/audio/boss/moonblade_salute.wav") if health <= 0 else preload("res://fx/audio/boss/moonblade_lament.wav")
		result_music.play()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		result_time = 0.0
		player.star_thrust = false
		player.moon_counter = false
		result_camera_start = camera.global_transform
		result_focus = player.model.hand_position("Hips").lerp(player.model.hand_position("Head"), 0.73 if health <= 0 else 0.52)
		player.preview_clip = &"Hit_Knockback" if player_hp <= 0 else (&"Sword_Regular_A_Rec" if player.victory_clip == &"Sword_Regular_A_Rec" else &"Yes")
		player.celebrating = health <= 0
		player.velocity = Vector3.ZERO
		player.attack_time = -1.0
		player.roll_time = -1.0
		player.hurt_time = -1.0
		player.guard_weight = 0.0
		stop_frames = 0
		reset_slow_motion()
	if result_time >= 0.0:
		result_time += real_delta
		if endless and health <= 0 and player_hp > 0 and result_time >= ROUND_BREAK:
			challenge_round += 1
			set_enemy_mode(true)
			player.position = BOSS_APPROACH_SPAWN
			player.facing = 0.0
			player.visual.rotation.y = 0.0
			player.velocity = Vector3.ZERO
			targeted = true
			pivot = player.position + Vector3.UP * 1.1
			update_camera(1.0)
			update_boss_hud()
			return
	if guard_slow_remaining > 0.0 or jump_slow_remaining > 0.0:
		guard_slow_remaining = move_toward(guard_slow_remaining, 0.0, real_delta)
		jump_slow_remaining = move_toward(jump_slow_remaining, 0.0, real_delta)
		if enemy.state != "attack" or enemy.attack_kind != 2 or player_hp <= 0:
			jump_slow_remaining = 0.0
		update_time_scale()
	var framing_target := 1.0 if jump_slow_remaining > 0.0 else 0.0
	if boss_shake and impact_feel and enemy.state == "attack" and enemy.attack_kind == 2:
		var rise := smoothstep(0.22, Enemy.JUMP_APEX, enemy.elapsed)
		var descent := 1.0 - smoothstep(0.57, Enemy.JUMP_LANDING, enemy.elapsed)
		framing_target = maxf(framing_target, rise * descent)
	jump_framing = lerpf(jump_framing, framing_target, 1.0 - exp(-real_delta * 14.0))
	jump_impact.step(delta)
	player.movement = movement_input()
	var sprint_pressed := Input.is_physical_key_pressed(KEY_SHIFT)
	if boss_arena and not enemy_demo and not walk_demo:
		player.running = true
		player.use_sprint = sprint_pressed
	else:
		player.running = sprint_pressed
	player.guarded = Input.is_physical_key_pressed(KEY_K)
	if enemy_demo:
		run_enemy_demo(delta)
	elif walk_demo:
		run_walk_demo(delta)
	elif training_plant_demo:
		run_training_plant_demo(delta)
	elif combo_demo:
		run_combo_demo(delta)
	elif comparison:
		run_comparison(delta)
	elif demo:
		run_demo(delta)
	if boss_arena and result_time < 0:
		guard_break_remaining = move_toward(guard_break_remaining, 0.0, delta)
		if not player.guarded:
			guard_needs_release = false
			if guard_break_remaining <= 0.0 and player.roll_time < 0 and player.attack_time < 0 and moon_arc.charge < 0 and player.arc_release_pose < 0:
				stamina = move_toward(stamina, STAMINA_MAX, STAMINA_RECOVERY * delta)
		if guard_needs_release or guard_break_remaining > 0.0:
			player.guarded = false
	if library_demo or plant_demo or body_review:
		update_library_demo(delta)
	if climb_demo:
		elapsed += delta
		yaw = 1.31
		pitch = 0.22
		zoom = 4.1
		player.preview_time = clampf((elapsed - 0.55) * 0.52, 0.0, 0.6666667) - delta
		if elapsed >= 2.55:
			get_tree().quit()
	place_climb_wall()
	if not player.preview_clip.is_empty():
		var duration: float = player.model.ual_player.get_animation(player.preview_clip).length
		var rate := 0.52 if plant_demo and player.preview_clip == player.model.CLIMB_CLIP else 1.0
		if body_review:
			rate = 0.72
		if result_time >= 0.0:
			player.preview_time = minf(result_time, duration - 0.001)
			player.celebration_time = result_time
			if player_hp <= 0:
				player.model.close_eyes(smoothstep(0.16, 0.55, result_time))
		else:
			player.preview_time = fposmod(player.preview_time + delta * rate, duration + 0.65)
		player.movement = Vector3.ZERO
		player.guarded = false
	if enemy_mode and player_hp <= 0:
		player.movement = Vector3.ZERO
		player.attack_time = -1.0
		player.roll_time = -1.0
		player.guarded = false
	var direction := player.movement
	player.target_lock = boss_camera_locked()
	var face_target := player.target_lock if boss_arena else targeted and (player.attack_time >= 0 or player.guarded)
	if face_target and (player.roll_time < 0.0 or player.target_lock):
		direction = active_target().position - player.position
	if direction.length_squared() > 0.001 and (player.roll_time < 0 or player.target_lock):
		player.facing = atan2(-direction.x, -direction.z)
	var stopped := stop_frames > 0
	if stopped:
		stop_frames -= 1
	else:
		player.step(delta)
	player.position.x = clampf(player.position.x, -player.ARENA_LIMIT, player.ARENA_LIMIT)
	player.position.z = clampf(player.position.z, -player.ARENA_LIMIT, player.ARENA_LIMIT)
	if not stopped:
		dummy_hit = move_toward(dummy_hit, 0, delta * 3.3)
		dummy.rotation.x = -sin(dummy_hit * PI) * dummy_recoil_angle
	recoil_age += delta
	impact_time = move_toward(impact_time, 0, delta)
	impact.visible = impact_time > 0
	if (player.use_ual or player.moon_counter or player.star_thrust) and not stopped:
		check_combo_contact()
	enemy.animator.speed_scale = 0.0 if stopped else 1.0
	if enemy_mode and not boss_intro_pending and not stopped and player.preview_clip.is_empty() and player_hp > 0:
		var body_offset := Vector3.ZERO
		if boss_camera_locked() and player.roll_time >= 0 and player.roll_time <= PERFECT_DODGE_WINDOW:
			body_offset = player.to_local(player.dodge_origin)
		enemy.step(delta, player, body_offset)
	if impact_feel and audio_available:
		update_attack_sound()
	target_ring.visible = not boss_arena and targeted and health > 0
	target_ring.position = active_target().position + Vector3.UP * 0.04
	motion_label.text = "UAL2 · Combo" if player.use_ual else ("CMU Mocap · Swordplay" if player.use_capture else "Original · Procedural Motion")
	status.text = "%s   ·   Hits: %d" % [player.mode, hits]
	if training_plant_demo:
		motion_label.text = "Training · " + ("Foot Planting" if player.lock_training_feet else "Original")
	if walk_demo:
		motion_label.text = ("Sprint · 5.60 m/s" if player.use_sprint else "Jog · 4.40 m/s") if player.use_ual1 else "Original · Procedural Gait"
	if not player.preview_clip.is_empty():
		motion_label.text = String(player.preview_clip)
		status.text = "Animation Preview  %.1f s" % player.preview_time
		if body_review:
			status.text = ("Ground Contact and Cape Correction" if player.model.adjust_contacts and player.fit_knockdown_boots and player.model.flatten_low_pose_boots else "Original") + "  ·  %.1f s" % player.preview_time
		if plant_demo:
			status.text = ("Foot Planting" if player.model.lock_preview_feet else "Original") + "  ·  %.1f s" % player.preview_time
	target_label.text = "Training Dummy  %d / 100" % health if targeted else "Free Aim"
	if enemy_mode:
		target_label.text = "Skeleton Warrior %d / 65    Lunaria %d / 100" % [health, player_hp]
		if not fight_note.is_empty():
			status.text = fight_note
	health_bar.max_value = 65 if enemy_mode else 100
	health_bar.visible = targeted
	health_bar.value = health
	if boss_arena:
		if health <= 0 or player_hp <= 0:
			targeted = false
		update_boss_hud()
		boss_area_fx.step(delta, enemy.global_position)
		if player_hp <= 0 or health <= 0:
			moon_arc.clear()
			player.arc_charge_pose = -1.0
			player.arc_release_pose = -1.0
		elif moon_arc.charge >= 0.0:
			moon_arc.gather(delta, player.weapon)
			player.arc_charge_pose = moon_arc.charge
		if moon_arc.advance(delta, enemy.global_position):
			var contact := enemy.global_position + Vector3.UP * (moon_arc.wave.position.y - enemy.position.y + 0.15)
			var damage := roundi(lerpf(21, 58, moon_arc.strength))
			apply_hit(1, damage)
			blade_fx.hit_at(contact, 1)
			var full := moon_arc.strength >= 1.0
			if full and effects_enabled:
				moon_arc.mark_hit(contact - moon_arc.direction * 0.25, enemy.global_position, camera.global_basis)
			play_confirmed_impact(1, moon_arc.direction, 1.12, BLADE_CONTACT, null, 0.52 if full else 0.0)
			if audio_available and impact_feel:
				arc_ice_audio.volume_db = lerpf(-16.0, -4.5, moon_arc.strength)
				arc_ice_audio.pitch_scale = lerpf(1.18, 0.95, moon_arc.strength)
				arc_ice_audio.play()
				if full:
					arc_ice_scatter.play()
			if full and impact_feel and boss_shake:
				recoil_duration = 0.15

		if not stopped and health > 0 and ghost_bolt.advance(delta, player, enemy) and player_hp > 0:
			resolve_enemy_hit(player.global_position + Vector3.UP * 1.06, Enemy.GHOST_BOLT, -ghost_bolt.velocity.normalized())

	elif rpg_fight:
		health_bar.max_value = RPG_ENEMY_HP
		health_bar.value = health
		target_label.text = "Skeleton Warrior   %d / %d" % [health, RPG_ENEMY_HP]
		rpg_player_label.text = "Lunaria    %d / 100" % player_hp
		rpg_player_bar.value = player_hp
		status.text = fight_note
	var danger_target := 0.0
	if enemy_mode and effects_enabled and player_hp > 0 and player_hp <= DANGER_HP:
		danger_target = lerpf(0.60, 1.0, 1.0 - float(player_hp) / DANGER_HP)
	danger_level = move_toward(danger_level, danger_target, real_delta * 4.6)
	danger_border.visible = danger_level > 0.001
	if danger_border.visible:
		danger_material.set_shader_parameter("danger", danger_level)
	update_camera(delta)
	damage_numbers.step(delta, camera)
	if effects_enabled:
		update_blade_fx(delta)

func boss_tier() -> int:
	return challenge_round if endless else difficulty_tier

func boss_attribute_scale() -> float:
	return minf(1.0, FIRST_TIER_SCALE + 0.10 * (boss_tier() - 1))

func boss_max_health() -> int:
	return FIRST_TIER_HP + HP_PER_TIER * (boss_tier() - 1)

func update_boss_hud() -> void:
	health_bar.visible = true
	health_bar.max_value = boss_max_health()
	health_bar.value = health
	target_label.text = "Graybone Warden   %d / %d" % [health, boss_max_health()]
	if endless:
		target_label.text = "Endless · Round %d  ·  " % challenge_round + target_label.text
	var enraged := health * 2 <= boss_max_health()
	enemy.enraged = enraged
	boss_phase_label.text = "Ⅱ  Enraged" if enraged else "Ⅰ"
	boss_phase_label.modulate = Color("#ff997d") if enraged else Color("#e6c2a1")
	combat_emblems.queue_redraw()
	rpg_player_label.text = "Lunaria   %d / 100" % player_hp
	rpg_player_bar.value = player_hp
	var showing_footwork := player.mode.begins_with("Locked") or player.roll_time >= 0.0
	status.text = player.mode if showing_footwork or fight_note.is_empty() else fight_note
	if not endless:
		target_label.text += "  ·  Tier %d" % difficulty_tier
	harder_button.visible = not endless and result_time >= 0.0 and health <= 0 and player_hp > 0
	if harder_button.visible:
		harder_button.text = "Challenge Tier %d  [N]" % (difficulty_tier + 1)
	boss_result.text = ""
	var fighting := player_hp > 0 and health > 0
	if not fighting:
		boss_result.text = ("Graybone Warden Defeated" if health == 0 else "Lunaria Defeated") + "\nPress Enter to retry"
	if endless and not fighting:
		if player_hp <= 0:
			boss_result.text = "Challenge over · Rounds cleared: %d\nPress Enter to restart at round 1" % (challenge_round - 1)
		else:
			boss_result.text = "Round %d cleared\nNext round in %d s · Round %d" % [challenge_round, ceili(ROUND_BREAK - maxf(result_time, 0.0)), challenge_round + 1]
	var attacking := fighting and enemy.state == "attack"
	var release: float = Enemy.RELEASES[enemy.attack_kind]
	var area_attack := attacking and enemy.attack_kind in [Enemy.SPIN, Enemy.GRAVE_FIRE]
	var charging := attacking and (area_attack or enemy.attack_kind == Enemy.THRUST) and enemy.elapsed < release
	boss_area_fx.cast_aura(charging, enemy.global_position, enemy.elapsed / release if charging else 0.0,
		enemy.attack_kind == Enemy.GRAVE_FIRE)
	if attacking and enemy.attack_kind == Enemy.THRUST:
		ghost_bolt.aim(enemy.elapsed < release, enemy.thrust_origin, enemy.thrust_origin + enemy.thrust_direction,
			Enemy.THRUST_DISTANCE + Enemy.THRUST_REACH, Enemy.THRUST_WIDTH, clampf(enemy.elapsed / release, 0.0, 1.0))
	else:
		ghost_bolt.aim(false, Vector3.ZERO, Vector3.ZERO)
	if attacking and enemy.attack_kind == Enemy.JUMP_CHOP:
		boss_area_fx.telegraph(enemy.elapsed < Enemy.JUMP_LANDING, enemy.area_center, Enemy.JUMP_RADIUS,
			clampf(enemy.elapsed / Enemy.JUMP_LANDING, 0.0, 1.0))
	elif area_attack:
		boss_area_fx.telegraph(enemy.elapsed < release, enemy.area_center,
			Enemy.AREA_RADII[enemy.attack_kind - Enemy.SPIN], clampf(enemy.elapsed / release, 0.0, 1.0))
	else:
		boss_area_fx.telegraph(false, Vector3.ZERO, 0.0, 0.0)
		if not attacking or enemy.attack_kind < Enemy.SPIN:
			boss_windup_audio.stop()
	boss_cast.visible = attacking and enemy.elapsed < release
	boss_cast.value = clampf(enemy.elapsed / release, 0, 1) if boss_cast.visible else 0.0
	if boss_intro_pending:
		health_bar.hide()
	boss_tell.visible = boss_cast.visible
	boss_tell.text = BOSS_ATTACK_NAMES[enemy.attack_kind] if boss_cast.visible else ""

func update_attack_sound() -> void:
	if player.star_thrust:
		return
	var time := player.attack_time
	if not (player.use_ual or player.moon_counter or player.star_thrust) or time < 0.0:
		sounded_swings = 0
		return
	for index in FX_WINDOWS.size():
		var window: Vector2 = FX_WINDOWS[index]
		if (sounded_swings & (1 << index)) != 0 or time < window.x or time > window.y:
			continue
		sounded_swings |= 1 << index
		var light_cut := index == 0 or index == CROSS_CUT
		var sound_index := 1 if index == CROSS_CUT or (medieval_audio_preview and light_cut) else index
		swing_audio.pitch_scale = 1.10 if light_cut else 1.0
		swing_audio.stream = MEDIEVAL_SWINGS[sound_index] if medieval_audio_preview else SWING_SOUNDS[sound_index]
		swing_audio.play()

func play_confirmed_impact(index: int, direction: Vector3, pitch_shift := 1.0, sound: AudioStream = null, voice: AudioStreamPlayer = null, boss_strength := 0.0) -> void:
	if not impact_feel:
		return
	stop_frames = maxi(stop_frames, HIT_STOP_FRAMES[index])
	recoil_duration = 0.23
	recoil_age = 0.0
	recoil_size = CAMERA_PUSH[index]
	if boss_shake:
		recoil_size = boss_strength if boss_strength > 0.0 else BOSS_CAMERA_PUSH[index]
	recoil_direction = direction.normalized()
	if audio_available:
		var output := voice if voice != null else wood_audio
		output.pitch_scale = pitch_shift
		output.stream = sound if sound != null else WOOD_SOUNDS[0 if index == CROSS_CUT else index]
		output.play()
		if sound == BLADE_CONTACT and (index == 2 or boss_strength >= 0.25):
			heavy_body.play()

func update_blade_fx(delta: float) -> void:
	var swing := -1
	var time := player.attack_time
	if player.preview_clip == &"Sword_Regular_Combo":
		time = player.preview_time
	if (player.use_ual or player.moon_counter or player.star_thrust) and time >= 0:
		for index in FX_WINDOWS.size():
			var window: Vector2 = FX_WINDOWS[index]
			if time >= window.x and time <= window.y:
				swing = index
				break
	if player.star_thrust:
		swing = 0 if time <= player.STAR_CONTACT.y else -1
	var wake_time := time if player.star_thrust else -1.0
	if player.roll_time >= 0.0 and not player.sidestep_clip.is_empty():
		wake_time = player.roll_time
	star_wake.sample(player.global_position, wake_time, camera.global_position)
	blade_fx.step(delta, swing, player.weapon, camera, player.star_thrust or swing == 2, player.star_thrust)
	var axe_swing := -1
	if enemy_mode and enemy.state == "attack" and enemy.attack_kind <= Enemy.SPIN:
		var window: Vector2 = Enemy.WINDOWS[enemy.attack_kind]
		var trail_start: float = Enemy.JUMP_APEX if enemy.attack_kind == 2 else Enemy.RELEASES[enemy.attack_kind] - 0.09
		if enemy.elapsed >= trail_start and enemy.elapsed <= window.y:
			axe_swing = enemy.attack_kind
	axe_trail.step(delta, axe_swing, enemy.axe, camera)

func on_contact(index: int) -> void:
	var offset := active_target().position - player.position
	var forward := -player.visual.global_transform.basis.z
	if health > 0 and offset.length() <= 2.03 and forward.dot(offset.normalized()) > 0.47:
		if enemy_mode and effects_enabled:
			var outward := -offset.normalized()
			var point := active_target().global_position + Vector3.UP * 1.15 + outward * 0.26
			blade_fx.spray_blood(point, player.visual.global_basis.x, outward, index == 2)
		apply_hit(index)
		if retro_hit_audio and enemy_mode and audio_available and impact_feel:
			wood_audio.stream = BLADE_CONTACT
			wood_audio.pitch_scale = 0.92 if index == 2 else 1.0
			wood_audio.play()

func prepare_boss_approach() -> void:
	if get_tree().root.has_meta(BOSS_INTRO_KEY):
		player.position = BOSS_APPROACH_SPAWN
		pivot = player.position + Vector3.UP * 1.1
		finish_boss_intro()
		return
	boss_intro_pending = true
	player.position = BOSS_APPROACH_SPAWN
	player.combat_ready = false
	targeted = false
	enemy.animator.play(&"Skeleton_Inactive_Standing_Pose")
	target_label.get_parent().hide()
	update_boss_hud()
	pivot = player.position + Vector3.UP * 1.1
	update_camera(1.0)

func start_boss_intro() -> void:
	player.first_cut_grace = 0.0
	cancel_attack_hold()
	boss_intro_pending = false
	boss_intro_time = 0.0
	get_tree().root.set_meta(BOSS_INTRO_KEY, true)
	player.velocity = Vector3.ZERO
	player.attack_time = -1.0
	player.roll_time = -1.0
	player.guarded = false
	var toward := player.position - enemy.position
	enemy.rotation.y = atan2(toward.x, toward.z)
	enemy.animator.play(&"Skeletons_Awaken_Standing", 0.10)
	boss_hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func step_boss_intro(delta: float) -> void:
	var previous := boss_intro_time
	boss_intro_time += delta
	if previous < BOSS_INTRO_TAUNT_AT and boss_intro_time >= BOSS_INTRO_TAUNT_AT:
		enemy.animator.play(&"Taunt", 0.11)
	if previous < BOSS_INTRO_ROAR_AT and boss_intro_time >= BOSS_INTRO_ROAR_AT and audio_available:
		boss_intro_roar.play()
	if boss_intro_time >= BOSS_INTRO_END:
		finish_boss_intro()
		return
	var side := Vector3.RIGHT.rotated(Vector3.UP, enemy.rotation.y)
	var forward := enemy.global_basis.z
	var ease := smoothstep(0.0, BOSS_INTRO_RETURN_AT, boss_intro_time)
	var shake_age := boss_intro_time - BOSS_INTRO_ROAR_AT
	var shake := Vector3.ZERO
	var roll := 0.0
	if shake_age >= 0.0:
		var decay := smoothstep(0.0, 0.036, shake_age) * exp(-shake_age * 5.6)
		shake = (side * 0.15 * sin(shake_age * TAU * 9.0)
			+ Vector3.UP * 0.12 * sin(shake_age * TAU * 12.0)
			+ forward * 0.16 * cos(shake_age * TAU * 7.0)) * decay
		roll = sin(shake_age * TAU * 8.0) * decay * 0.067
	var shot := enemy.position + forward * lerpf(3.4, 2.72, ease) + side * lerpf(-2.08, -1.59, ease)
	shot.y = 0.76
	shot += shake
	var focus := enemy.position + Vector3.UP * 1.53
	var shot_basis := Basis.looking_at(focus - shot) * Basis(Vector3.BACK, roll)
	var return_weight := smoothstep(BOSS_INTRO_RETURN_AT, BOSS_INTRO_END, boss_intro_time)
	if return_weight > 0.0 and previous <= BOSS_INTRO_RETURN_AT:
		update_camera(1.0)
		boss_intro_camera_position = camera.position
		boss_intro_camera_basis = camera.basis
	camera.position = shot.lerp(boss_intro_camera_position, return_weight)
	camera.basis = shot_basis.slerp(boss_intro_camera_basis, return_weight)
	camera.fov = lerpf(43.0, 53.0, return_weight)

func finish_boss_intro(skipped := false) -> void:
	boss_intro_time = -1.0
	boss_intro_pending = false
	player.combat_ready = true
	if skipped:
		boss_intro_roar.stop()
	enemy.state = ""
	enemy.change_state("idle", &"Idle_Combat")
	target_label.get_parent().show()
	boss_hud.show()
	update_camera(1.0)

func update_camera(delta: float) -> void:
	if result_time >= 0.0:
		var won := health <= 0
		var hips := player.model.hand_position("Hips")
		var head := player.model.hand_position("Head")
		result_focus = result_focus.lerp(hips.lerp(head, 0.73 if won else 0.52), 1.0 - exp(-delta * 12.0))
		var side := player.visual.global_basis.x
		var front := -player.visual.global_basis.z
		var offset := side * (1.65 if won else 1.85) + front * (1.55 if won else 0.22)
		# Ease into a steady orbit while the close-up blends in.
		var orbit_time := result_time - 0.55 * (1.0 - exp(-result_time / 0.55))
		offset = offset.rotated(Vector3.UP, deg_to_rad(9.0 if won else -6.0) * orbit_time)
		var endpoint := Transform3D(Basis.IDENTITY, result_focus + offset + Vector3.UP * (0.13 if won else 1.22))
		endpoint = endpoint.looking_at(result_focus)
		var blend := smoothstep(0.0, 0.85, result_time)
		camera.global_transform = result_camera_start.interpolate_with(endpoint, blend)
		camera.fov = lerpf(camera.fov, 43.0, 1.0 - exp(-delta * 5.0))
		return
	var slowing := guard_slow_remaining > 0.0 or jump_slow_remaining > 0.0
	var real_step := delta / Engine.time_scale
	slow_focus_weight = move_toward(slow_focus_weight, 1.0 if slowing else 0.0, real_step * (12.0 if slowing else 6.0))
	slow_focus.visible = slow_focus_weight > 0.0
	if slow_focus.visible:
		slow_focus_material.set_shader_parameter("weight", slow_focus_weight)
	delta *= lerpf(1.0, 0.48, slow_focus_weight)
	var focus := player.position + Vector3.UP * 1.1
	var locked := boss_camera_locked()
	if locked:
		yaw = lerp_angle(yaw, boss_lock_yaw(), 1.0 - exp(-delta * 17.0))
	lock_camera_weight = lerpf(lock_camera_weight, 1.0 if locked else 0.0, 1.0 - exp(-delta * 12.0))
	var spacing := (player.position - enemy.position).slide(Vector3.UP).length()
	var close_target := 1.0 - smoothstep(1.10, 2.65, spacing) if locked else 0.0
	lock_close_weight = lerpf(lock_close_weight, close_target, 1.0 - exp(-delta * 8.0))
	camera.fov = lerpf(53.0 + lock_camera_weight * 2.0, 49.0, jump_framing)
	if locked or rpg_fight:
		focus = focus.lerp(enemy.position + Vector3.UP * 1.25, 0.46 if locked else 0.23)
	elif enemy_demo:
		focus = focus.lerp(enemy.position + Vector3.UP * 1.44, 0.36)
	if boss_arena:
		var show_area := (locked or rpg_fight) and enemy.state == "attack" and enemy.attack_kind >= Enemy.SPIN
		boss_area_camera = lerpf(boss_area_camera, 1.0 if show_area else 0.0, 1.0 - exp(-delta * 5.0))
		focus = focus.lerp(enemy.area_center + Vector3.UP * 0.9, boss_area_camera * 0.33)
	if player.preview_clip == player.model.CLIMB_CLIP:
		focus += player.visual.global_basis * Vector3(0, 0.3, -0.78)
	if body_review and not player.preview_clip.is_empty():
		var hips := player.model.hand_position("Hips")
		focus = Vector3(hips.x, 0.74 if demo_clip < 3 else 1.0, hips.z)
	focus = focus.lerp(enemy.position + Vector3.UP * 2.65, jump_framing * 0.72)
	pivot = pivot.lerp(focus, 1.0 - exp(-delta * (19.0 if body_review else 8.0 + jump_framing * 12.0)))
	var camera_pitch := lerpf(pitch, maxf(0.12, pitch - 0.19), lock_camera_weight)
	var distance := zoom - lock_camera_weight * 0.92 + 1.25 * boss_area_camera
	var offset := Vector3(0, sin(camera_pitch), cos(camera_pitch)).rotated(Vector3.UP, yaw) * distance
	# Keep the same shoulder through the orbit so the close-up does not flip sides.
	var shoulder_width := lerpf(0.80 if rpg_fight or boss_arena else 0.47, 1.45, lock_camera_weight)
	shoulder_width += 1.65 * lock_close_weight
	var shoulder := Vector3.RIGHT.rotated(Vector3.UP, yaw) * shoulder_width
	var camera_kick := Vector3.ZERO
	var camera_roll := 0.0
	if boss_shake and recoil_age < recoil_duration:
		var decay := pow(1.0 - recoil_age / recoil_duration, 2.5)
		var pressure := recoil_size * decay
		var right := shoulder.normalized()
		var lateral := recoil_direction.dot(right)
		var side := -1.0 if lateral < -0.08 else 1.0
		var rebound := cos(recoil_age * TAU * 11.0)
		var rise := cos(recoil_age * TAU * 13.0)
		camera_kick = pressure * (recoil_direction * 0.54 + right * side * rebound * 0.65 + Vector3.UP * rise * 0.38)
		camera_roll = side * pressure * rebound * 0.12
	elif not boss_shake and recoil_age < 0.18:
		var t := recoil_age / 0.18
		camera_kick = recoil_direction * recoil_size * sin(t * PI * 2.2) * pow(1.0 - t, 2)
	camera.position = pivot + offset + shoulder + camera_kick
	var aim := pivot + shoulder
	if locked:
		aim.x = enemy.position.x
		aim.z = enemy.position.z
		aim += shoulder.normalized() * (0.26 * lock_close_weight)
		aim.y -= 0.11 * lock_camera_weight * (1.0 - jump_framing)
	camera.look_at(aim + camera_kick * (0.12 if boss_shake else 0.46))
	if camera_roll != 0.0:
		camera.rotate_object_local(Vector3.BACK, camera_roll)

func run_demo(delta: float) -> void:
	elapsed += delta
	yaw = 0.75 + smoothstep(0.0, 5.8, elapsed) * 0.89
	zoom = 4.7 - smoothstep(1.3, 2.8, elapsed) * 1.2
	pitch = 0.36
	if elapsed > 0.65 and elapsed < 1.01:
		player.movement = Vector3.FORWARD
	elif elapsed > 1.25 and elapsed < 1.55:
		player.running = true
		player.movement = Vector3.FORWARD
	elif elapsed > 1.90 and elapsed < 2.55:
		player.guarded = true
	var click_times := [2.68, 3.11, 3.75]
	if demo_attacks < click_times.size() and elapsed >= click_times[demo_attacks]:
		player.request_attack()
		demo_attacks += 1
	if elapsed > 5.8:
		print("Demo result: %d hits, %d HP, final action: %s" % [hits, health, player.mode])
		get_tree().quit(0 if hits == 3 and health == 35 and player.mode == "Idle" else 1)

func run_comparison(delta: float) -> void:
	elapsed += delta
	player.position = Vector3(0, 0, -2.35)
	yaw = 1.82
	pitch = 0.24
	zoom = 3.35
	pivot = player.position + Vector3.UP * 1.1
	if elapsed >= 0.6 and demo_attacks == 0:
		player.request_attack()
		demo_attacks = 1
	if elapsed >= 2.75:
		print("Comparison result: UAL2=%s, capture=%s, hits=%d, HP=%d" % [player.use_ual, player.use_capture, hits, health])
		get_tree().quit(0 if hits == 1 and health == 85 else 1)

func apply_hit(index: int, skill_damage := 0) -> void:
	if health <= 0:
		return
	var base_damage: int = [10, 20, 30, 5][index] if player.use_ual and enemy_mode else [15, 20, 30, 5][index]
	if player.moon_counter:
		base_damage = 45
	elif player.star_thrust:
		base_damage = 33
	if skill_damage > 0:
		base_damage = skill_damage
	var critical := critical_hits_enabled and critical_random.randf() < CRITICAL_CHANCE
	var rolled_damage := roundi(base_damage * CRITICAL_MULTIPLIER) if critical else base_damage
	if boss_arena:
		rolled_damage = roundi(rolled_damage / boss_attribute_scale())
	var damage := mini(health, rolled_damage)
	health -= damage
	damage_numbers.show_hit(damage, active_target().global_position + Vector3.UP * 1.85, index, false, critical)
	if critical and audio_available and impact_feel:
		critical_audio.play()
	hits += 1
	if enemy_mode:
		var away := enemy.global_position - player.global_position
		away.y = 0.0
		enemy.take_hit(health == 0, away, index)
		fight_note = "Skeleton Defeated" if health == 0 else ""
		return
	dummy_hit = 0.70
	dummy_recoil_angle = [0.21, 0.28, 0.39, 0.19][index] if impact_feel and player.use_ual else 0.28
	dummy.rotation.x = -sin(dummy_hit * PI) * dummy_recoil_angle

func check_combo_contact() -> void:
	if player.attack_time < 0:
		swing_hits = 0
		previous_blade.clear()
		return
	var blade := PackedVector3Array([
		player.weapon.to_global(Vector3(0, 0.15, 0)),
		player.weapon.to_global(Vector3(0, 0.95, 0)),
	])
	if previous_blade.is_empty():
		previous_blade = blade
	if health > 0:
		for index in COMBO_WINDOWS.size():
			if player.star_thrust and index != 0:
				continue
			var window: Vector2 = player.STAR_CONTACT if player.star_thrust else COMBO_WINDOWS[index]
			if (swing_hits & (1 << index)) != 0 or player.attack_time < window.x or player.attack_time > window.y:
				continue
			for i in range(1, 6):
				var fraction := i / 5.0
				var start := previous_blade[0].lerp(blade[0], fraction)
				var tip := previous_blade[1].lerp(blade[1], fraction)
				var target := active_target()
				var body := Enemy.BODY if enemy_mode else DUMMY_BODY
				var point: Variant = body.intersects_segment(target.to_local(start), target.to_local(tip))
				if point is Vector3:
					swing_hits |= 1 << index
					var contact := target.to_global(point)
					if effects_enabled:
						blade_fx.hit_at(contact, index)
						if player.star_thrust or index == 2:
							blade_fx.splash_at(contact, (player.global_position - target.global_position).slide(Vector3.UP))
						if enemy_mode:
							var outward := (player.global_position - target.global_position).normalized()
							blade_fx.spray_blood(contact, tip - previous_blade[1], outward, index == 2)
					else:
						impact.global_position = contact
						impact_time = 0.10
						impact.show()
					apply_hit(index)
					var sound: AudioStream
					var finisher := index == 2
					var sound_index := int(finisher)
					var use_ready_hit := ready_hit_preview and enemy_mode and finisher
					if enemy_mode:
						sound = ELEVEN_ARMOR if eleven_audio_preview else SKELETON_HITS[sound_index]
						if retro_hit_audio:
							sound = BLADE_CONTACT
						elif use_ready_hit:
							sound = READY_FINISHER
						elif medieval_audio_preview:
							sound = MEDIEVAL_HITS[sound_index]
					var voice := sword_contacts[index] if enemy_mode else null
					var pitch_shift := 0.92 if retro_hit_audio and enemy_mode and finisher else 1.0
					var skill_kick := 0.38 if player.moon_counter else (0.26 if player.star_thrust else 0.0)
					play_confirmed_impact(index, tip - previous_blade[1], pitch_shift, sound, voice, skill_kick)
					if impact_feel and boss_arena and (finisher or skill_kick > 0.0):
						stop_frames = maxi(stop_frames, 6 if finisher else 4)
					if enemy_mode and audio_available and impact_feel:
						if finisher or player.star_thrust or player.moon_counter:
							ice_contact_audio.play()
						if not use_ready_hit and not retro_hit_audio:
							wet_contact_audio.volume_db = -4.0 if finisher else -6.0
							wet_contact_audio.pitch_scale = 0.87 if finisher else 1.10
							wet_contact_audio.play()
						if rpg_fight:
							print("Sword audio: strike=%d t=%.3f clip=%s" % [STRIKE_NUMBER[index], elapsed, sound.resource_path])
					if combo_demo or enemy_demo:
						print("Blade contact %d at %.3fs, HP=%d" % [STRIKE_NUMBER[index], player.attack_time, health])
					break
	previous_blade = blade

func run_combo_demo(delta: float) -> void:
	elapsed += delta
	player.position = Vector3(0, 0, -1.6 if demo_miss else -2.6)
	yaw = 1.68
	pitch = 0.29
	zoom = 3.75
	pivot = player.position + Vector3.UP * 1.1
	if elapsed >= 0.55 and demo_attacks == 0:
		player.request_attack()
		demo_attacks = 1
	if elapsed >= 4.05:
		print("UAL2 combo result: hits=%d, HP=%d" % [hits, health])
		var expected := hits == 0 and health == 100 if demo_miss else hits == 3 and health == 35
		get_tree().quit(0 if expected else 1)

func select_clip(index: int) -> void:
	player.preview_clip = StringName(library.get_item_text(index)) if index > 0 else &""
	player.preview_time = 0.0
	player.attack_time = -1.0
	player.velocity = Vector3.ZERO

func update_library_demo(delta: float) -> void:
	if demo_clip >= demo_clips.size():
		return
	if player.preview_clip.is_empty():
		select_demo_clip()
	yaw = 2.18
	pitch = 0.27
	zoom = 4.7
	if plant_demo:
		yaw = 1.31
		pitch = 0.22
		zoom = 4.1 if player.preview_clip == player.model.CLIMB_CLIP else 3.55
	if body_review:
		yaw = 1.41 if demo_clip < 3 else 1.01
		pitch = 0.21
		zoom = 3.15
	elapsed += delta
	var duration: float = player.model.ual_player.get_animation(demo_clips[demo_clip]).length
	if body_review:
		duration /= 0.72
	if plant_demo and player.preview_clip == player.model.CLIMB_CLIP:
		duration *= 1.9
	if elapsed >= duration + 0.35:
		demo_clip += 1
		if demo_clip == demo_clips.size():
			print("Catalog playback complete: %d clips" % demo_clips.size())
			get_tree().quit()
			return
		elapsed = 0.0
		select_demo_clip()

func select_demo_clip() -> void:
	player.preview_clip = demo_clips[demo_clip]
	player.preview_time = 0.0
	if library_demo:
		print("Catalog %02d | frame %d | %s" % [demo_clip + 1, Engine.get_process_frames(), player.preview_clip])
	var index := player.model.ual_clips().find(player.preview_clip) + 1
	library.select(index)

func verify_library() -> void:
	var clips := player.model.ual_clips()
	for clip in clips:
		var duration: float = player.model.ual_player.get_animation(clip).length
		var sample_count := maxi(1, ceili(duration * 24.0))
		for frame in range(sample_count + 1):
			player.preview_clip = clip
			player.preview_time = duration * frame / sample_count
			player.animate(1.0 / 60.0, 0.0)
			if clip != "A_TPose" and clip != player.model.CLIMB_CLIP:
				var clearance := player.model.preview_support(clip)
				var expected := player.model.preview_clearance(clip)
				if absf(clearance - expected) > 0.055:
					push_error("Incorrect floor clearance in " + clip)
					get_tree().quit(1)
					return
			for index in player.model.skeleton.get_bone_count():
				if not player.model.skeleton.get_bone_global_pose(index).is_finite():
					push_error("Invalid retargeted pose: " + clip)
					get_tree().quit(1)
					return
	print("Verified %d UAL2 clips on Lunaria" % clips.size())
	get_tree().quit(0 if clips.size() == 43 else 1)

func build_climb_wall() -> void:
	add_child(climb_wall)
	var height: float = player.model.CLIMB_HEIGHT
	var face: float = player.model.CLIMB_FACE
	var depth := 1.76
	var center := face - depth / 2.0
	player.part(climb_wall, Vector3(1.55, height - 0.08, depth),
		Vector3(0, (height - 0.08) / 2.0, center), Color("#566674"))
	player.part(climb_wall, Vector3(1.55, 0.08, depth),
		Vector3(0, height - 0.04, center), Color("#94a4ad"))
	for level in [0.31, 0.63]:
		player.part(climb_wall, Vector3(1.54, 0.012, 0.008),
			Vector3(0, level, face + 0.005), Color("#354653"))
	climb_wall.hide()

func place_climb_wall() -> void:
	climb_wall.visible = player.preview_clip == player.model.CLIMB_CLIP
	if climb_wall.visible:
		climb_wall.position = player.position
		climb_wall.rotation.y = player.visual.rotation.y

func run_training_plant_demo(delta: float) -> void:
	elapsed += delta
	yaw = 1.21
	pitch = 0.26
	zoom = 4.5
	if elapsed > 0.30 and elapsed <= 0.69:
		player.movement = Vector3.RIGHT
	elif elapsed > 0.69 and elapsed <= 1.56:
		player.movement = Vector3.FORWARD
	if elapsed > 1.95 and demo_attacks == 0:
		player.request_attack()
		demo_attacks = 1
	if elapsed >= 5.6:
		print("Training comparison: lock=%s, position=%s, hits=%d, HP=%d" % [
			player.lock_training_feet, player.position, hits, health])
		get_tree().quit(0 if hits == 3 and health == 35 else 1)

func run_walk_demo(delta: float) -> void:
	walk_tick += 1
	elapsed += delta
	yaw = 1.38
	pitch = 0.19
	zoom = 3.7
	if walk_tick >= 28 and walk_tick <= 240:
		player.movement = Vector3.FORWARD
	player.running = walk_tick >= 147
	if walk_tick >= 303:
		print("Walk comparison: UAL1=%s, position=%s" % [player.use_ual1, player.position])
		get_tree().quit()

func active_target() -> Node3D:
	return enemy if enemy_mode else dummy

func open_star_window() -> void:
	if boss_camera_locked() and stamina >= STAR_STEP_STAMINA and skill_cooldowns[1] <= 0.0:
		counter_window = 0.0
		star_window = STAR_WINDOW_DURATION
		if impact_feel:
			begin_guard_slow(STAR_WINDOW_DURATION, COUNTER_SLOW_SCALE)

func begin_guard_slow(duration := GUARD_SLOW_DURATION, rate := GUARD_SLOW_SCALE) -> void:
	if guard_slow_remaining <= 0.0 and jump_slow_remaining <= 0.0:
		normal_time_scale = Engine.time_scale
	guard_slow_scale = minf(guard_slow_scale, rate) if guard_slow_remaining > 0.0 else rate
	guard_slow_remaining = maxf(guard_slow_remaining, duration)
	update_time_scale()

func update_time_scale() -> void:
	var guard_rate := guard_slow_scale if guard_slow_remaining > 0.0 else 1.0
	var jump_rate := JUMP_SLOW_SCALE if jump_slow_remaining > 0.0 else 1.0
	Engine.time_scale = normal_time_scale * minf(guard_rate, jump_rate)

func reset_slow_motion() -> void:
	slow_focus_weight = 0.0
	slow_focus.hide()
	if guard_slow_remaining > 0.0 or jump_slow_remaining > 0.0:
		guard_slow_remaining = 0.0
		jump_slow_remaining = 0.0
		update_time_scale()
	jump_framing = 0.0

func _exit_tree() -> void:
	reset_slow_motion()

func set_enemy_mode(active: bool) -> void:
	buffered_counter = false
	shield_arc_time = 0.0
	if dodge_echo:
		dodge_echo.hide()
	player.first_cut_grace = 0.0
	if harder_button != null:
		harder_button.hide()
	stamina = STAMINA_MAX
	guard_break_remaining = 0.0
	guard_needs_release = false
	perfect_block_pending = false
	perfect_dodge_pending = false
	skill_cooldowns.fill(0.0)
	moon_arc.hit_mark.hide()
	moon_arc.clear()
	player.arc_charge_pose = -1.0
	player.arc_release_pose = -1.0
	star_window = 0.0
	player.star_thrust = false
	counter_window = 0.0
	player.moon_counter = false
	if boss_music != null:
		if result_time >= 0.0:
			player.preview_clip = &""
			player.celebrating = false
			player.model.clear_result_pose()
			result_time = -1.0
		boss_music.stop()
		result_music.stop()
		result_music.stream = null
		demo_result_time = 0.0
	boss_intro_pending = false
	reset_slow_motion()
	if boss_arena:
		targeted = false
	jump_impact.clear()
	player.hurt_time = -1.0
	player.thrust_knockdown = false
	boss_area_releases = 0
	boss_thrust_released = false
	boss_thrust_dodged = false
	if boss_area_fx != null:
		boss_area_fx.clear()
		ghost_bolt.clear()
		boss_windup_audio.stop()
		boss_release_audio.stop()
	damage_numbers.clear()
	blade_fx.clear_blood()
	axe_trail.clear_trail()
	enemy_mode = active
	player.combat_ready = active
	player.ready_weight = 0.0
	dummy.visible = not active
	if active:
		enemy.boss_poise = boss_arena
		enemy.varied_attacks = rpg_fight or boss_arena
		enemy.enraged = false
		enemy.restart(enemy_spawn)
	enemy.set_active(active)
	health = (boss_max_health() if boss_arena else (RPG_ENEMY_HP if rpg_fight else 65)) if active else 100
	player_hp = 100
	danger_level = 0.0
	danger_border.hide()
	hits = 0
	guard_contacts = 0
	fight_note = ""
	if not active:
		dummy_hit = 0.0
	stop_frames = 0
	recoil_age = 1.0
	swing_hits = 0
	previous_blade.clear()
	player.attack_time = -1.0
	player.roll_time = -1.0
	player.guard_weight = 0.0
	player.guard_impact = 0.0
	if active:
		player.use_ual = true
		player.use_capture = false

func play_roll_sound(landing: bool) -> void:
	if impact_feel and audio_available:
		roll_audio.stream = ROLL_LAND if landing else ROLL_CLOTH
		roll_audio.volume_db = -10.0 if landing else -4.0
		roll_audio.play()

func on_jump_apex() -> void:
	if not boss_shake or not impact_feel:
		return
	if guard_slow_remaining <= 0.0:
		normal_time_scale = Engine.time_scale
	jump_slow_remaining = JUMP_SLOW_DURATION
	update_time_scale()

func on_jump_landed(point: Vector3, direction: Vector3) -> void:
	if effects_enabled:
		jump_impact.burst(point)
	if audio_available and impact_feel and boss_release_audio:
		boss_release_audio.stream = preload("res://fx/audio/boss/jump_stone_break.wav")
		boss_release_audio.pitch_scale = 1.0
		boss_release_audio.play()
	if impact_feel:
		recoil_duration = 0.38
		recoil_age = 0.0
		recoil_size = 0.90
		recoil_direction = direction

func on_enemy_axe_release() -> void:
	if impact_feel and audio_available:
		axe_audio.play()

func on_boss_area_windup(kind: int) -> void:
	if audio_available and impact_feel:
		boss_windup_audio.stream = BOSS_WINDUP_SFX[0 if kind in [Enemy.SPIN, Enemy.THRUST] else 1]
		boss_windup_audio.play()

func on_boss_area_release(kind: int, center: Vector3, hit: bool) -> void:
	boss_area_releases |= 1 << (kind - Enemy.SPIN)
	boss_area_fx.burst(center, Enemy.AREA_RADII[kind - Enemy.SPIN], kind == Enemy.GRAVE_FIRE)
	if audio_available and impact_feel:
		boss_windup_audio.stop()
		boss_release_audio.pitch_scale = 1.0
		boss_release_audio.stream = BOSS_RELEASE_SFX[kind - Enemy.SPIN]
		boss_release_audio.play()
	if hit:
		on_enemy_axe_hit(player.global_position + Vector3.UP * 0.93)
	else:
		fight_note = "Out of Spin Range" if kind == Enemy.SPIN else "Gravefire Evaded"
	if enemy_demo:
		print("Area release: %s, overlap=%s, player HP=%d" % [BOSS_ATTACK_NAMES[kind], hit, player_hp])

func on_boss_bolt_release(origin: Vector3, direction: Vector3) -> void:
	ghost_bolt.launch(origin, direction)
	if boss_shake and impact_feel:
		recoil_duration = 0.23
		recoil_age = 0.0
		recoil_size = 0.22
		recoil_direction = direction
	if audio_available and impact_feel:
		boss_windup_audio.stop()
		boss_release_audio.pitch_scale = 1.38
		boss_release_audio.stream = BOSS_RELEASE_SFX[1]
		boss_release_audio.play()
	if enemy_demo:
		print("Ghost bolt launched")

func on_boss_thrust_release(direction: Vector3) -> void:
	boss_thrust_released = true
	if effects_enabled:
		boss_area_fx.start_thrust_wake(enemy.global_position, direction)
	if boss_shake and impact_feel:
		recoil_duration = 0.23
		recoil_age = 0.0
		recoil_size = 0.34
		recoil_direction = direction
	if audio_available and impact_feel:
		boss_windup_audio.stop()
		boss_release_audio.pitch_scale = 1.16
		boss_release_audio.stream = BOSS_RELEASE_SFX[0]
		boss_release_audio.play()
	if enemy_demo:
		print("Boss thrust released")

func on_enemy_axe_hit(point: Vector3) -> void:
	resolve_enemy_hit(point, enemy.attack_kind, (enemy.global_position - player.global_position).normalized())

func resolve_enemy_hit(point: Vector3, kind: int, incoming: Vector3) -> void:
	if player.dodge_invulnerable():
		evaded_contacts += 1
		if player.roll_time >= 0.0 and player.roll_time <= PERFECT_DODGE_WINDOW and star_window <= 0.0:
			var lateral := player.roll_direction.rotated(Vector3.UP, -boss_lock_yaw()).x
			if absf(lateral) > 0.69 and boss_camera_locked() and skill_cooldowns[1] <= 0.0:
				if boss_arena and not perfect_dodge_pending:
					dodge_echo.capture(player.model.skeleton)
				perfect_dodge_pending = true
		fight_note = "Evaded"
		if enemy_demo:
			print("Enemy axe contact ignored by dodge, player_hp=%d" % player_hp)
		return
	var facing := -player.visual.global_basis.z
	var blockable := not boss_arena or kind < 2 or kind in [Enemy.SPIN, Enemy.GHOST_BOLT]
	var can_brace := player.hurt_time < 0 and player.preview_clip.is_empty() and moon_arc.charge < 0 and player.arc_release_pose < 0
	var blocked := blockable and can_brace and player.guard_weight >= 0.30 and player.guarded and player.roll_time < 0 and player.attack_time < 0 and facing.dot(incoming) >= 0.55
	var precise := player.guard_time <= 0.38
	var guard_broken := false
	if boss_arena and blocked:
		var cost := 52.0 if kind == Enemy.SPIN else (40.0 if kind == 1 else 32.0)
		stamina -= (8.0 if precise else cost) * boss_attribute_scale()
		if stamina <= 0.0:
			stamina = 0.0
			guard_break_remaining = GUARD_BREAK_DURATION
			guard_needs_release = true
			perfect_block_pending = false
			player.guarded = false
			guard_broken = true
			blocked = false
	if blocked:
		player.react_to_block()
		if boss_arena and precise and stamina >= MOON_COUNTER_STAMINA and skill_cooldowns[0] <= 0.0:
			shield_arc_time = 0.19
			perfect_block_pending = true
			if effects_enabled:
				var shield_point := player.shield.to_global(Vector3(0, 0, -0.07))
				blade_fx.splash_at(shield_point, incoming, true)
		point = player.shield.to_global(Vector3(0, 0, -0.07))
		guard_contacts += 1
		last_guard_time = elapsed
		fight_note = "Shield Block"
	else:
		var damage: int = BOSS_DAMAGE[kind] if boss_arena else 18
		if boss_arena:
			damage = roundi(damage * (0.25 + 0.25 * (boss_tier() - 1)))
		damage = mini(player_hp, damage)
		player_hp -= damage
		counter_window = 0.0
		moon_arc.cancel_charge()
		player.arc_charge_pose = -1.0
		player.arc_release_pose = -1.0
		player.react_to_hit(-incoming, damage, boss_arena and kind == Enemy.THRUST and player_hp > 0)
		if player_hp == 0:
			player.combat_ready = false
		if damage > 0:
			damage_numbers.show_hit(damage, player.global_position + Vector3.UP * 1.5, -1, true)
		fight_note = "Lunaria Defeated" if player_hp == 0 else ("Guard Broken" if guard_broken else "Lunaria Hit")
	if effects_enabled:
		blade_fx.hit_at(point, 0, blocked)
		if not blocked and kind not in [Enemy.GRAVE_FIRE, Enemy.GHOST_BOLT]:
			blade_fx.spray_blood(point, -incoming, incoming, kind == 2)
	if impact_feel:
		var shield_sound := ELEVEN_SHIELD if eleven_audio_preview else SHIELD_BLOCK
		play_confirmed_impact(0, -incoming, 1.0, shield_sound if blocked else preload("res://fx/audio/boss/axe_body_hit.wav"), null, 0.17 if blocked else 0.19)
		if not blocked and kind not in [Enemy.GRAVE_FIRE, Enemy.GHOST_BOLT]:
			wet_contact_audio.volume_db = -2.0
			wet_contact_audio.pitch_scale = 0.94
			wet_contact_audio.play()
	if enemy_demo:
		print("Enemy axe contact: blocked=%s, player_hp=%d, kind=%d, attack_t=%.2f" % [blocked, player_hp, kind, enemy.elapsed])

func run_enemy_demo(delta: float) -> void:
	elapsed += delta
	if rpg_fight:
		run_rpg_fight(delta)
		return
	yaw = 1.18
	pitch = 0.28
	zoom = 4.85
	if defense_demo:
		player.guarded = not dodge_demo and elapsed >= 0.36
		if dodge_demo and not dodge_triggered and enemy.state == "attack" and enemy.elapsed >= 0.10:
			dodge_triggered = try_dodge(Vector3.LEFT)
		if elapsed >= 2.55:
			print("Defense review: rolls=%s, blocks=%d, evaded contacts=%d, player HP=%d" % [
				dodge_triggered, guard_contacts, evaded_contacts, player_hp])
			var success := player_hp == 100 and (evaded_contacts > 0 if dodge_demo else guard_contacts > 0)
			get_tree().quit(0 if success else 1)
		return
	player.guarded = not enemy_demo_open and (guard_contacts == 0 or elapsed < last_guard_time + 0.23)
	if not enemy_demo_open and guard_contacts > 0 and elapsed >= last_guard_time + 0.23 and demo_attacks == 0:
		player.request_attack()
		demo_attacks = 1
	if elapsed >= 6.4:
		print("KayKit review: blocks=%d, hits=%d, skeleton HP=%d, Lunaria HP=%d" % [guard_contacts, hits, health, player_hp])
		var success := guard_contacts >= 1 and hits == 4 and health == 0 and player_hp == 100
		if enemy_demo_open:
			success = guard_contacts == 0 and player_hp < 100 and hits == 0
		get_tree().quit(0 if success else 1)

func run_rpg_fight(delta: float) -> void:
	var offset := enemy.position - player.position
	var heading := atan2(-offset.x, -offset.z)
	yaw = lerp_angle(yaw, clampf(heading, -0.55, 0.55) + 0.12, 1.0 - exp(-delta * 3.5))
	pitch = 0.33
	zoom = 4.45
	if enemy.state == "attack" and enemy.elapsed < 0.08:
		fight_note = "Skeleton · " + BOSS_ATTACK_NAMES[enemy.attack_kind]
	if boss_arena:
		run_boss_demo_actions(offset, heading)
		if health <= 0 or player_hp <= 0:
			demo_result_time += delta
			if demo_result_time >= 5.8:
				print("Boss result: HP=%d, player=%d, hits=%d" % [health, player_hp, hits])
				get_tree().quit()
		return
	if demo_attacks == 0:
		player.guarded = enemy.attack_count == 2 and guard_contacts == 0
		if guard_contacts > 0 and elapsed - last_guard_time >= 0.32:
			player.facing = heading
			player.request_attack()
			demo_attacks = 1
	elif demo_attacks == 1 and player.attack_time < 0:
		if not dodge_triggered and enemy.attack_kind == 2 and enemy.state == "attack" and enemy.elapsed >= 0.64:
			dodge_triggered = try_dodge(Vector3.LEFT)
			rpg_dodge_at = elapsed
			fight_note = "Side Dodge"
		if dodge_triggered and elapsed - rpg_dodge_at >= 0.64:
			if offset.length() > 1.12:
				player.movement = offset.normalized()
			else:
				fight_note = "Dodge Counter"
				player.facing = heading
				player.request_attack()
				demo_attacks = 2
	if elapsed >= 12.5:
		print("RPG fight: enemy attacks=%d, blocks=%d, dodge=%s, evaded contacts=%d, combo hits=%d, enemy HP=%d, player HP=%d" % [
			enemy.attack_count, guard_contacts, dodge_triggered, evaded_contacts, hits, health, player_hp])
		var success := enemy.attack_count >= 3 and guard_contacts > 0 and dodge_triggered and hits == 8 and health == 0 and player_hp in range(1, 100)
		get_tree().quit(0 if success else 1)

func demo_skill_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	_unhandled_input(event)

func run_boss_demo_actions(offset: Vector3, heading: float) -> void:
	if health <= 0 or player_hp <= 0:
		return
	targeted = true
	player.facing = heading
	if can_moon_counter() or (can_star_step() and enemy.attack_kind != Enemy.SPIN):
		demo_skill_key(KEY_J, true)
		return
	if moon_arc.charge >= 0:
		if moon_arc.charge >= moon_arc.FULL_CHARGE:
			demo_skill_key(KEY_J, false)
		return
	if player.attack_time >= 0 or player.roll_time >= 0 or player.hurt_time >= 0:
		return
	if enemy.state == "attack":
		var kind := enemy.attack_kind
		if kind in [0, 1]:
			player.guarded = enemy.elapsed >= (0.07 if kind == 0 else 0.39)
		elif kind == Enemy.SPIN:
			player.movement = -offset.normalized()
			player.running = true
			if enemy.elapsed >= 0.63 and enemy.elapsed < Enemy.RELEASES[kind] and offset.length() < 2.8:
				try_dodge(-offset)
		elif kind == Enemy.GHOST_BOLT:
			player.guarded = true
			if enemy.elapsed > 0.45:
				player.guarded = false
				player.movement = -offset.normalized()
		elif kind in [2, Enemy.THRUST] and enemy.elapsed >= Enemy.RELEASES[kind] - 0.13 and enemy.elapsed < Enemy.RELEASES[kind]:
			var side := offset.cross(Vector3.UP).normalized()
			try_dodge(side)
		elif kind == Enemy.GRAVE_FIRE and enemy.elapsed < Enemy.RELEASES[kind]:
			player.movement = -offset.normalized()
			player.running = true
		elif kind == Enemy.GRAVE_FIRE and can_charge_arc():
			demo_skill_key(KEY_J, true)

	elif offset.length() > 1.12:
		player.movement = offset.normalized()
	else:
		player.guarded = true


func _process(delta: float) -> void:
	if boss_set != null:
		boss_set.update_occlusion(camera.global_position, player.global_position + Vector3.UP, enemy.global_position + Vector3.UP * 1.35, delta / Engine.time_scale)
