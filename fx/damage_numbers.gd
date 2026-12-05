extends CanvasLayer

class CriticalBurst extends Node2D:
	func _draw() -> void:
		var points := PackedVector2Array()
		for i in range(24):
			var angle := float(i) * TAU / 24.0 - PI / 12.0
			var radius := 0.61 if i % 2 == 1 else 0.93 + 0.12 * sin(float(i) * 2.3)
			points.append((Vector2.from_angle(angle) * Vector2(65, 35) * radius).snapped(Vector2(2, 2)))
		draw_colored_polygon(points, Color("#ae2639"))
		points.append(points[0])
		draw_polyline(points, Color("#ff9160"), 3.0)

class DamagePopup:
	var label: Label
	var critical := false
	var burst: CriticalBurst
	var anchor: Vector3
	var age := 0.0
	var lane := 1.0

const LIFETIME := 0.82
var popups: Array[DamagePopup] = []
var numerals := SystemFont.new()
var retro_numerals := SystemFont.new()

func _ready() -> void:
	numerals.font_names = PackedStringArray(["Arial Narrow", "Liberation Sans Narrow", "Arial"])
	numerals.font_weight = 800
	numerals.font_italic = true
	retro_numerals.font_names = PackedStringArray(["Arial Black", "Arial"])
	retro_numerals.font_weight = 900

func show_hit(amount: int, anchor: Vector3, strike: int, received: bool, critical := false) -> void:
	var popup := DamagePopup.new()
	popup.anchor = anchor
	popup.critical = critical
	popup.lane = -1.0 if received or strike in [1, 3] else 1.0
	var label := Label.new()
	popup.label = label
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "-%d" % amount if received else str(amount)
	label.add_theme_font_override("font", numerals if received else retro_numerals)
	label.add_theme_font_size_override("font_size", 46 if received else (44 if strike == 2 else 40))
	label.add_theme_constant_override("outline_size", 10 if received else 7)
	label.add_theme_color_override("font_outline_color", Color("#24121d"))
	label.add_theme_color_override("font_shadow_color", Color("#140c17c0"))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 4)
	var tint := Color("#fffef2")
	if received:
		tint = Color("#ff877b")
	if critical:
		tint = Color("#fff47b")
		label.add_theme_font_size_override("font_size", 56)
		label.add_theme_constant_override("outline_size", 9)
		label.add_theme_color_override("font_outline_color", Color("#441d19"))
		popup.burst = CriticalBurst.new()
		popup.burst.show_behind_parent = true
		label.add_child(popup.burst)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	label.hide()
	popups.append(popup)

func step(delta: float, camera: Camera3D) -> void:
	for index in range(popups.size() - 1, -1, -1):
		var popup := popups[index]
		popup.age += delta
		var duration := 0.90 if popup.critical else LIFETIME
		if popup.age >= duration:
			popup.label.queue_free()
			popups.remove_at(index)
			continue
		var label := popup.label
		label.visible = not camera.is_position_behind(popup.anchor)
		if not label.visible:
			continue
		var progress := popup.age / duration
		var rise := 1.0 - pow(1.0 - progress, 2.0)
		var center := camera.unproject_position(popup.anchor)
		label.pivot_offset = label.size * 0.5
		label.position = center - label.pivot_offset + Vector2(popup.lane * (52.0 + 28.0 * rise), -66.0 * rise)
		label.scale = Vector2.ONE * (1.0 + (0.53 if popup.critical else 0.30) * exp(-popup.age * 16.0))
		if popup.critical:
			popup.burst.position = label.size * 0.5 + Vector2(0, 4)
			popup.burst.scale.x = maxf(1.0, label.size.x / 82.0)
			popup.burst.modulate.a = 1.0 - smoothstep(0.18, 0.67, progress)
		label.modulate.a = 1.0 - smoothstep(0.53, 1.0, progress)

func clear() -> void:
	for popup in popups:
		popup.label.queue_free()
	popups.clear()
