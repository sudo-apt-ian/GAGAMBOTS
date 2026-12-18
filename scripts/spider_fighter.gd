extends Node2D

var spider_data: Dictionary = {}
var facing: int = 1
var animation: String = "idle"
var animation_time: float = 0.0
var clock: float = 0.0

func configure(data: Dictionary) -> void:
	spider_data = data
	queue_redraw()

func play_animation(animation_name: String) -> void:
	animation = animation_name
	animation_time = 0.0
	queue_redraw()

func set_idle_pose(walking: bool, jumping: bool) -> void:
	if animation in ["hit", "attack", "special"]:
		if animation_time < 0.24:
			return
	if jumping:
		animation = "jump"
	elif walking:
		animation = "walk"
	else:
		animation = "idle"

func _process(delta: float) -> void:
	clock += delta
	animation_time += delta
	if animation in ["hit", "attack", "special"] and animation_time >= 0.32:
		animation = "idle"
	queue_redraw()

func _draw() -> void:
	if spider_data.is_empty():
		return
	var body_color: Color = spider_data.color
	var dark: Color = body_color.darkened(0.35)
	var light: Color = body_color.lightened(0.24)
	var bob: float = sin(clock * 5.0) * 2.0 if animation == "idle" else 0.0
	var lunge: float = 0.0
	if animation == "attack":
		lunge = sin(minf(animation_time / 0.32, 1.0) * PI) * 15.0
	elif animation == "special":
		lunge = sin(minf(animation_time / 0.32, 1.0) * PI) * 24.0
	elif animation == "hit":
		lunge = -sin(minf(animation_time / 0.32, 1.0) * PI) * 8.0
	draw_set_transform(Vector2(lunge, -12.0 + bob), 0.0, Vector2(float(facing), 1.0))
	var stride: float = sin(clock * 13.0) * 7.0 if animation == "walk" else sin(clock * 8.0) * 2.0
	for side in [-1, 1]:
		for leg in range(4):
			var spread: float = 8.0 + float(leg) * 7.0
			var forward: float = (float(leg) - 1.4) * 11.0
			var gait: float = stride * (1.0 if leg % 2 == 0 else -1.0)
			var shoulder: Vector2 = Vector2(forward, float(side) * spread * 0.5)
			var knee: Vector2 = Vector2(forward + (float(leg) - 1.5) * 16.0 + gait, float(side) * (27.0 + float(leg % 2) * 2.0))
			var foot: Vector2 = Vector2(forward + (float(leg) - 1.4) * 29.0 + gait * 1.3, float(side) * 39.0)
			draw_line(shoulder, knee, dark, 6.0, true)
			draw_line(knee, foot, body_color, 5.0, true)
			draw_circle(knee, 3.2, light)
			draw_circle(foot, 2.5, dark)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var center: Vector2 = Vector2(lunge * float(facing) + 1.0, -12.0 + bob)
	draw_set_transform(center, 0.0, Vector2(1.28, 0.82))
	draw_circle(Vector2(-12.0, 0.0), 21.0, dark)
	draw_circle(Vector2(-12.0, -1.0), 17.0, body_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(center + Vector2(12.0 * float(facing), -2.0), 13.0, dark)
	draw_circle(center + Vector2(12.0 * float(facing), -4.0), 10.0, body_color.lightened(0.08))
	var species_name: String = spider_data.name
	if species_name == "BLACK WIDOW":
		draw_circle(center + Vector2(-14.0, 5.0), 6.0, Color("#e24151"))
		draw_line(center + Vector2(-14.0, 1.0), center + Vector2(-14.0, 9.0), Color("#fff1db"), 2.0)
	elif species_name == "JUMPING SPIDER":
		draw_circle(center + Vector2(-17.0, -4.0), 5.0, light)
	elif species_name == "TARANTULA":
		for mark in range(5):
			var x: float = -24.0 + float(mark) * 7.0
			draw_line(center + Vector2(x, -6.0), center + Vector2(x - 2.0, 5.0), light, 2.0)
	elif species_name == "ORB-WEAVER":
		for mark in range(4):
			draw_circle(center + Vector2(-23.0 + float(mark) * 7.0, -2.0), 2.0, Color("#f4d875"))
	for eye in range(4):
		var eye_offset: Vector2 = Vector2(float(facing) * (16.0 + float(eye % 2) * 4.0), -10.0 + float(eye) / 2.0 * 7.0)
		draw_circle(center + eye_offset, 3.5, Color("#fff5db"))
		draw_circle(center + eye_offset + Vector2(float(facing), 0.0), 1.6, Color("#17202d"))
	if animation == "special":
		for spark in range(5):
			var angle: float = clock * 4.0 + float(spark) * TAU / 5.0
			var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * 36.0
			draw_circle(point, 3.0, Color("#91e6db"))
