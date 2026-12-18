extends Control

const SpiderFighter = preload("res://scripts/spider_fighter.gd")
const SAVE_PATH = "user://gagamba_wars.cfg"

const SPIDERS: Array[Dictionary] = [
	{"name": "JUMPING SPIDER", "species": "Salticidae", "color": Color("#e66b3d"), "health": 88, "speed": 230.0, "damage": 17.0, "defense": 0.82, "special": "Pounce", "description": "A nimble leap that strikes before rivals can react."},
	{"name": "TARANTULA", "species": "Theraphosidae", "color": Color("#9b6549"), "health": 142, "speed": 135.0, "damage": 27.0, "defense": 1.28, "special": "Earthshaker", "description": "A heavy, armored bruiser with earth-shaking blows."},
	{"name": "WOLF SPIDER", "species": "Lycosidae", "color": Color("#a49b75"), "health": 112, "speed": 185.0, "damage": 21.0, "defense": 1.0, "special": "Hunter's Rush", "description": "A balanced ground hunter with a relentless rush."},
	{"name": "BLACK WIDOW", "species": "Latrodectus", "color": Color("#252632"), "health": 96, "speed": 180.0, "damage": 20.0, "defense": 0.9, "special": "Venom Bite", "description": "A venomous strike that poisons its opponent."},
		{"name": "HUNTSMAN", "species": "Sparassidae", "color": Color("#bd914e"), "health": 100, "speed": 220.0, "damage": 18.0, "defense": 0.88, "special": "Sidewinder", "description": "A fast, wide-legged sprinter built for quick combos."},
	{"name": "ORB-WEAVER", "species": "Araneidae", "color": Color("#d6a53f"), "health": 108, "speed": 165.0, "damage": 19.0, "defense": 1.08, "special": "Web Snare", "description": "A sticky web snare briefly slows its target."}
]

const PALE = Color("#f6f0df")
const MUTED = Color("#aab5c8")
const GOLD = Color("#ffc85a")

var screen_name: String = "main"
var game_mode: String = "ai"
var selection_context: String = "fight"
var selected_spider: int = 0
var opponent_spider: int = 1
var tournament_round: int = 1
var wins: int = 0
var coins: int = 0
var muted: bool = false
var fight_started: bool = false
var countdown: float = 3.0
var time_left: float = 90.0
var energy: Array[float] = [0.0, 0.0]
var health: Array[float] = [100.0, 100.0]
var move_inputs: Array[Dictionary] = [{"left": false, "right": false}, {"left": false, "right": false}]
var touch_inputs: Array[Dictionary] = [{"left": false, "right": false}, {"left": false, "right": false}]
var knockback: Array[float] = [0.0, 0.0]
var attack_cooldowns: Array[float] = [0.0, 0.0]
var jump_height: Array[float] = [0.0, 0.0]
var jump_velocity: Array[float] = [0.0, 0.0]
var control_lock: Array[float] = [0.0, 0.0]
var speed_boost: Array[float] = [0.0, 0.0]
var ai_decision_timer: float = 0.0
var poison_timer: float = 0.0
var poison_target: int = 1
var fighters: Array[SpiderFighter] = []
var player_health_bar: ProgressBar
var rival_health_bar: ProgressBar
var player_energy_bar: ProgressBar
var rival_energy_bar: ProgressBar
var center_status: Label
var timer_label: Label

func _ready() -> void:
	_load_progress()
	_build_main()

func _physics_process(delta: float) -> void:
	if screen_name != "battle":
		return
	var view_size: Vector2 = get_viewport_rect().size
	if fighters.size() != 2:
		return
	attack_cooldowns[0] = maxf(0.0, attack_cooldowns[0] - delta)
	attack_cooldowns[1] = maxf(0.0, attack_cooldowns[1] - delta)
	control_lock[0] = maxf(0.0, control_lock[0] - delta)
	control_lock[1] = maxf(0.0, control_lock[1] - delta)
	speed_boost[0] = maxf(0.0, speed_boost[0] - delta)
	speed_boost[1] = maxf(0.0, speed_boost[1] - delta)
	energy[0] = minf(100.0, energy[0] + delta * 8.0)
	energy[1] = minf(100.0, energy[1] + delta * 8.0)
	knockback[0] = move_toward(knockback[0], 0.0, delta * 520.0)
	knockback[1] = move_toward(knockback[1], 0.0, delta * 520.0)
	if not fight_started:
		countdown -= delta
		if countdown <= 0.0:
			fight_started = true
			center_status.text = "FIGHT!"
			await get_tree().create_timer(0.8).timeout
			if is_instance_valid(center_status) and screen_name == "battle":
				center_status.text = ""
		else:
			center_status.text = str(int(ceil(countdown)))
	else:
		time_left = maxf(0.0, time_left - delta)
		_read_keyboard()
		if game_mode != "two":
			_update_ai(delta)
		if poison_timer > 0.0:
			poison_timer = maxf(0.0, poison_timer - delta)
			if int(poison_timer * 4.0) != int((poison_timer + delta) * 4.0):
				_apply_damage(poison_target, 2.0, 0.0)
		_update_fighter(0, delta, view_size.x)
		_update_fighter(1, delta, view_size.x)
		_resolve_fighter_collision(view_size.x)
		if health[0] <= 0.0 or health[1] <= 0.0:
			_finish_battle(health[0] > health[1])
		elif time_left <= 0.0:
			_finish_battle(health[0] >= health[1])
	if is_instance_valid(player_health_bar):
		player_health_bar.value = health[0]
		rival_health_bar.value = health[1]
		player_energy_bar.value = energy[0]
		rival_energy_bar.value = energy[1]
		timer_label.text = "%02d" % int(ceil(time_left))
	queue_redraw()

func _draw() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if screen_name == "battle":
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#1b2940"))
		draw_circle(Vector2(viewport_size.x * 0.78, viewport_size.y * 0.16), viewport_size.y * 0.12, Color("#f6c875"))
		draw_rect(Rect2(0, viewport_size.y * 0.55, viewport_size.x, viewport_size.y * 0.45), Color("#31483d"))
		for i in range(7):
			var x: float = float(i) * viewport_size.x / 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 90, viewport_size.y * 0.59), Vector2(x, viewport_size.y * (0.32 + float(i % 3) * 0.08)), Vector2(x + 115, viewport_size.y * 0.59)]), Color("#26394a"))
		draw_rect(Rect2(0, viewport_size.y * 0.70, viewport_size.x, viewport_size.y * 0.30), Color("#565140"))
		draw_rect(Rect2(0, viewport_size.y * 0.70, viewport_size.x, 5), Color("#8d805e"))
		for i in range(18):
			var px: float = fposmod(float(i) * 131.0, viewport_size.x)
			draw_line(Vector2(px, viewport_size.y * 0.70), Vector2(px + 18, viewport_size.y * 0.63 - float(i % 3) * 7), Color("#61724b"), 3)
	else:
		draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#111a2b"))
		draw_circle(Vector2(viewport_size.x * 0.84, viewport_size.y * 0.16), viewport_size.y * 0.14, Color("#26344c"))
		draw_circle(Vector2(viewport_size.x * 0.84, viewport_size.y * 0.16), viewport_size.y * 0.09, Color("#30415d"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, viewport_size.y * 0.78), Vector2(viewport_size.x * 0.24, viewport_size.y * 0.48), Vector2(viewport_size.x * 0.51, viewport_size.y * 0.77), Vector2(viewport_size.x * 0.77, viewport_size.y * 0.43), Vector2(viewport_size.x, viewport_size.y * 0.75), Vector2(viewport_size.x, viewport_size.y), Vector2(0, viewport_size.y)]), Color("#1c3440"))
		for i in range(14):
			var px: float = float(i) * viewport_size.x / 13.0
			draw_line(Vector2(px, viewport_size.y), Vector2(px + 36, viewport_size.y * 0.76), Color("#2d5547"), 4)

func _load_progress() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		coins = int(config.get_value("progress", "coins", 0))
		wins = int(config.get_value("progress", "wins", 0))
		muted = bool(config.get_value("settings", "muted", false))

func _save_progress() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "coins", coins)
	config.set_value("progress", "wins", wins)
	config.set_value("settings", "muted", muted)
	var error: int = config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save Gagamba Wars progress: %s" % error_string(error))

func _play_sound(frequency: float, duration: float) -> void:
	if muted:
		return
	var sample_rate: int = 22050
	var sample_count: int = int(float(sample_rate) * duration)
	var samples: PackedByteArray = PackedByteArray()
	samples.resize(sample_count * 2)
	for index in range(sample_count):
		var time: float = float(index) / float(sample_rate)
		var envelope: float = pow(1.0 - float(index) / float(sample_count), 2.0)
		var value: float = sin(TAU * frequency * time) * envelope * 0.17
		samples.encode_s16(index * 2, int(value * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = samples
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _clear_screen() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	fighters.clear()
	player_health_bar = null
	rival_health_bar = null
	player_energy_bar = null
	rival_energy_bar = null
	center_status = null
	timer_label = null
	queue_redraw()

func _make_label(parent: Control, text: String, font_size: int, color: Color = PALE) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _make_button(parent: Control, text: String, callback: Callable, button_size: Vector2 = Vector2(220, 58), font_size: int = 21) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PALE)
	button.add_theme_color_override("font_hover_color", GOLD)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("#28364b")
	normal.border_color = Color("#61738c")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#394e68")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	parent.add_child(button)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button

func _focus_first_button() -> void:
	for child: Node in find_children("*", "Button", true, false):
		if child is Button and child.is_visible_in_tree() and child.focus_mode != Control.FOCUS_NONE:
			child.grab_focus()
			return

func _build_main() -> void:
	screen_name = "main"
	_clear_screen()
	var content: VBoxContainer = VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 115
	content.offset_top = 38
	content.offset_right = -115
	content.offset_bottom = -34
	content.add_theme_constant_override("separation", 13)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(content)
	_make_label(content, "GAGAMBA WARS", 54, GOLD)
	_make_label(content, "SPIDER ARENA  •  CHOOSE YOUR FIGHT", 17, MUTED)
	_make_label(content, "%d COINS     •     %d WINS" % [coins, wins], 17, PALE)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	_make_button(grid, "FIGHT vs AI", func(): _open_selection("ai"), Vector2(270, 58))
	_make_button(grid, "TWO PLAYERS", func(): _open_selection("two"), Vector2(270, 58))
	_make_button(grid, "TOURNAMENT", func(): _open_selection("tournament"), Vector2(270, 58))
	_make_button(grid, "SPIDER COLLECTION", func(): _open_selection("collection"), Vector2(270, 58))
	_make_button(grid, "SETTINGS", _build_settings, Vector2(270, 58))
	_make_button(grid, "EXIT GAME", func(): get_tree().quit(), Vector2(270, 58))
	_make_label(content, "Original spider fighters • Fast rounds • Local progress saved on this device", 14, MUTED)
	_focus_first_button()

func _open_selection(mode: String) -> void:
	game_mode = mode
	selection_context = mode
	selected_spider = 0
	tournament_round = 1
	_build_selection()

func _build_selection() -> void:
	screen_name = "selection"
	_clear_screen()
	var content: VBoxContainer = VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 50
	content.offset_top = 18
	content.offset_right = -50
	content.offset_bottom = -18
	content.add_theme_constant_override("separation", 8)
	add_child(content)
	var heading: String = "SPIDER COLLECTION" if selection_context == "collection" else "CHOOSE YOUR FIGHTER"
	_make_label(content, heading, 36, GOLD)
	if selection_context != "collection":
		_make_label(content, "Select a spider • %s" % ("Player 1 picks first; Player 2 uses Huntsman." if game_mode == "two" else "Your opponent will be selected for you."), 16, MUTED)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for i in range(SPIDERS.size()):
		var spider: Dictionary = SPIDERS[i]
		var title: String = "%s\n%s   ♥ %d   ⚔ %d\n%s" % [spider.name, spider.species, spider.health, int(spider.damage), spider.special]
		var button: Button = _make_button(grid, title, _select_spider.bind(i), Vector2(345, 105), 17)
		if i == selected_spider:
			button.add_theme_color_override("font_color", GOLD)
	var info: Dictionary = SPIDERS[selected_spider]
	_make_label(content, "%s  —  %s" % [info.name, info.description], 16, PALE)
	var stats: String = "HEALTH %d     SPEED %d     DAMAGE %d     DEFENSE %d%%" % [info.health, int(info.speed), int(info.damage), int((info.defense - 1.0) * 100.0)]
	_make_label(content, stats, 15, MUTED)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	content.add_child(actions)
	_make_button(actions, "BACK", _build_main, Vector2(170, 52), 18)
	if selection_context != "collection":
		var action_text: String = "START TOURNAMENT" if game_mode == "tournament" else ("START MATCH" if game_mode == "two" else "FIGHT!")
		_make_button(actions, action_text, _start_battle, Vector2(250, 52), 18)
	_focus_first_button()

func _select_spider(index: int) -> void:
	selected_spider = index
	_build_selection()

func _build_settings() -> void:
	screen_name = "settings"
	_clear_screen()
	var content: VBoxContainer = VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	content.offset_left = -260
	content.offset_top = -170
	content.offset_right = 260
	content.offset_bottom = 170
	content.add_theme_constant_override("separation", 18)
	add_child(content)
	_make_label(content, "SETTINGS", 38, GOLD)
	_make_label(content, "Landscape controls: touch buttons or keyboard.", 18, PALE)
	_make_label(content, "Player 1: A / D move • W jump • F attack • G special", 16, MUTED)
	_make_label(content, "Player 2: ← / → move • ↑ jump • J attack • K special", 16, MUTED)
	_make_button(content, "SOUND: %s" % ("OFF" if muted else "ON"), func(): muted = not muted; _save_progress(); _build_settings(), Vector2(300, 58))
	_make_button(content, "BACK TO MENU", _build_main, Vector2(300, 58))
	_focus_first_button()

func _start_battle() -> void:
	opponent_spider = (selected_spider + 1 + (tournament_round - 1) % (SPIDERS.size() - 1)) % SPIDERS.size()
	if game_mode == "two":
		opponent_spider = 4
	screen_name = "battle"
	_clear_screen()
	fight_started = false
	countdown = 3.0
	time_left = 90.0
	health[0] = float(SPIDERS[selected_spider].health)
	health[1] = float(SPIDERS[opponent_spider].health)
	energy = [0.0, 0.0]
	knockback = [0.0, 0.0]
	attack_cooldowns = [0.0, 0.0]
	jump_height = [0.0, 0.0]
	jump_velocity = [0.0, 0.0]
	poison_timer = 0.0
	control_lock = [0.0, 0.0]
	speed_boost = [0.0, 0.0]
	move_inputs = [{"left": false, "right": false}, {"left": false, "right": false}]
	touch_inputs = [{"left": false, "right": false}, {"left": false, "right": false}]
	var left_fighter: SpiderFighter = SpiderFighter.new()
	left_fighter.configure(SPIDERS[selected_spider])
	left_fighter.position = Vector2(size.x * 0.34, size.y * 0.67)
	left_fighter.facing = 1
	add_child(left_fighter)
	var right_fighter: SpiderFighter = SpiderFighter.new()
	right_fighter.configure(SPIDERS[opponent_spider])
	right_fighter.position = Vector2(size.x * 0.66, size.y * 0.67)
	right_fighter.facing = -1
	add_child(right_fighter)
	fighters = [left_fighter, right_fighter]
	_build_battle_ui()

func _build_battle_ui() -> void:
	var hud: HBoxContainer = HBoxContainer.new()
	hud.anchor_left = 0.06
	hud.anchor_top = 0.025
	hud.anchor_right = 0.94
	hud.anchor_bottom = 0.17
	hud.add_theme_constant_override("separation", 18)
	add_child(hud)
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(left_box)
	_make_label(left_box, SPIDERS[selected_spider].name, 20, GOLD)
	player_health_bar = _make_health_bar(left_box)
	player_energy_bar = _make_energy_bar(left_box)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.custom_minimum_size.x = 100
	hud.add_child(middle)
	timer_label = _make_label(middle, "90", 34, PALE)
	center_status = _make_label(middle, "3", 24, GOLD)
	var right_box: VBoxContainer = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(right_box)
	_make_label(right_box, SPIDERS[opponent_spider].name, 20, GOLD)
	rival_health_bar = _make_health_bar(right_box)
	rival_energy_bar = _make_energy_bar(right_box)
	_add_touch_button("◀", 0.015, 0.77, 0.09, 0.96, _hold_move.bind(0, "left", true), _hold_move.bind(0, "left", false))
	_add_touch_button("▶", 0.105, 0.77, 0.18, 0.96, _hold_move.bind(0, "right", true), _hold_move.bind(0, "right", false))
	_add_touch_button("JUMP", 0.195, 0.77, 0.285, 0.96, _jump.bind(0), Callable(), 16)
	_add_touch_button("ATTACK", 0.30, 0.77, 0.42, 0.96, _attack.bind(0), Callable(), 16)
	_add_touch_button("SKILL", 0.425, 0.77, 0.50, 0.96, _special.bind(0), Callable(), 16)
	if game_mode == "two":
		_add_touch_button("SKILL", 0.535, 0.77, 0.625, 0.96, _special.bind(1), Callable(), 16)
		_add_touch_button("ATTACK", 0.63, 0.77, 0.73, 0.96, _attack.bind(1), Callable(), 16)
		_add_touch_button("JUMP", 0.74, 0.77, 0.82, 0.96, _jump.bind(1), Callable(), 16)
		_add_touch_button("◀", 0.83, 0.77, 0.90, 0.96, _hold_move.bind(1, "left", true), _hold_move.bind(1, "left", false))
		_add_touch_button("▶", 0.91, 0.77, 0.985, 0.96, _hold_move.bind(1, "right", true), _hold_move.bind(1, "right", false))
	else:
		_add_touch_button("JUMP", 0.72, 0.77, 0.81, 0.96, _jump.bind(0), Callable(), 16)
		_add_touch_button("ATTACK", 0.82, 0.77, 0.91, 0.96, _attack.bind(0), Callable(), 16)
		_add_touch_button("SKILL", 0.92, 0.77, 0.99, 0.96, _special.bind(0), Callable(), 16)
	_make_button(self, "MENU", _build_main, Vector2(84, 38), 15).position = Vector2(12, 12)
	_focus_first_button()

func _make_health_bar(parent: Control) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 150
	bar.value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = 20
	var background: StyleBoxFlat = StyleBoxFlat.new()
	background.bg_color = Color("#442c38")
	background.set_corner_radius_all(8)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("#69d681")
	fill.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar

func _make_energy_bar(parent: Control) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	var background: StyleBoxFlat = StyleBoxFlat.new()
	background.bg_color = Color("#28364b")
	background.set_corner_radius_all(5)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color("#65c8ee")
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar

func _add_touch_button(text: String, left: float, top: float, right: float, bottom: float, pressed: Callable, released: Callable, font_size: int = 20) -> void:
	var button: Button = _make_button(self, text, Callable(), Vector2.ZERO, font_size)
	button.anchor_left = left
	button.anchor_top = top
	button.anchor_right = right
	button.anchor_bottom = bottom
	button.offset_left = 2
	button.offset_top = 2
	button.offset_right = -2
	button.offset_bottom = -2
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if pressed.is_valid():
		button.button_down.connect(pressed)
	if released.is_valid():
		button.button_up.connect(released)

func _hold_move(player: int, direction: String, active: bool) -> void:
	touch_inputs[player][direction] = active

func _jump(player: int) -> void:
	if not fight_started or control_lock[player] > 0.0 or jump_height[player] > 0.0:
		return
	jump_velocity[player] = 440.0
	fighters[player].play_animation("jump")
	_play_sound(480.0, 0.09)

func _attack(player: int) -> void:
	if not fight_started or control_lock[player] > 0.0 or attack_cooldowns[player] > 0.0:
		return
	attack_cooldowns[player] = 0.56 if player == 0 else 0.72
	fighters[player].play_animation("attack")
	_play_sound(210.0, 0.10)
	var distance: float = absf(fighters[player].position.x - fighters[1 - player].position.x)
	if distance < 112.0 and jump_height[player] < 34.0:
		var attacker: Dictionary = SPIDERS[selected_spider if player == 0 else opponent_spider]
		var defender: Dictionary = SPIDERS[opponent_spider if player == 0 else selected_spider]
		var damage: float = float(attacker.damage) * 0.68 / maxf(0.72, float(defender.defense))
		_apply_damage(1 - player, damage, 210.0)
		energy[player] = minf(100.0, energy[player] + 20.0)
	else:
		energy[player] = minf(100.0, energy[player] + 5.0)

func _special(player: int) -> void:
	if not fight_started or control_lock[player] > 0.0 or energy[player] < 55.0 or attack_cooldowns[player] > 0.0:
		return
	energy[player] -= 55.0
	attack_cooldowns[player] = 0.9
	fighters[player].play_animation("special")
	_play_sound(390.0, 0.20)
	var distance: float = absf(fighters[player].position.x - fighters[1 - player].position.x)
	if distance < 205.0:
		var attacker: Dictionary = SPIDERS[selected_spider if player == 0 else opponent_spider]
		var defender_index: int = 1 - player
		var defender: Dictionary = SPIDERS[opponent_spider if player == 0 else selected_spider]
		var damage_scale: float = 1.45
		var knockback_force: float = 330.0
		match attacker.name:
			"TARANTULA":
				damage_scale = 1.8
				knockback_force = 460.0
				control_lock[defender_index] = 0.45
			"WOLF SPIDER":
				damage_scale = 1.55
				fighters[player].position.x = move_toward(fighters[player].position.x, fighters[defender_index].position.x, 75.0)
			"BLACK WIDOW":
				poison_timer = 2.5
				poison_target = defender_index
			"HUNTSMAN":
				speed_boost[player] = 2.3
			"ORB-WEAVER":
				control_lock[defender_index] = 1.1
			"JUMPING SPIDER":
				fighters[player].position.x = move_toward(fighters[player].position.x, fighters[defender_index].position.x, 145.0)
		var damage: float = (float(attacker.damage) * damage_scale + 7.0) / maxf(0.72, float(defender.defense))
		_apply_damage(defender_index, damage, knockback_force)

func _apply_damage(target: int, amount: float, push: float) -> void:
	if jump_height[target] > 52.0:
		return
	health[target] = maxf(0.0, health[target] - amount)
	knockback[target] += push * (1.0 if target == 1 else -1.0)
	fighters[target].play_animation("hit")
	_play_sound(125.0, 0.12)

func _read_keyboard() -> void:
	move_inputs[0].left = touch_inputs[0].left or Input.is_action_pressed("p1_move_left")
	move_inputs[0].right = touch_inputs[0].right or Input.is_action_pressed("p1_move_right")
	if game_mode == "two":
		move_inputs[1].left = touch_inputs[1].left or Input.is_action_pressed("p2_move_left")
		move_inputs[1].right = touch_inputs[1].right or Input.is_action_pressed("p2_move_right")
	else:
		move_inputs[1].left = false
		move_inputs[1].right = false
	if Input.is_action_just_pressed("p1_jump"):
		_jump(0)
	if game_mode == "two" and Input.is_action_just_pressed("p2_jump"):
		_jump(1)
	if Input.is_action_just_pressed("p1_attack"):
		_attack(0)
	if Input.is_action_just_pressed("p1_special"):
		_special(0)
	if game_mode == "two" and Input.is_action_just_pressed("p2_attack"):
		_attack(1)
	if game_mode == "two" and Input.is_action_just_pressed("p2_special"):
		_special(1)

func _update_ai(delta: float) -> void:
	ai_decision_timer -= delta
	if control_lock[1] > 0.0:
		move_inputs[1].left = false
		move_inputs[1].right = false
		return
	var distance: float = fighters[0].position.x - fighters[1].position.x
	var gap: float = absf(distance)
	move_inputs[1].left = false
	move_inputs[1].right = false
	if gap > 92.0:
		move_inputs[1].left = distance < 0.0
		move_inputs[1].right = distance > 0.0
	if ai_decision_timer <= 0.0:
		ai_decision_timer = randf_range(0.22, 0.55)
		if gap < 115.0 and attack_cooldowns[1] <= 0.0 and randf() < 0.78:
			_attack(1)
		elif gap < 190.0 and energy[1] >= 55.0 and attack_cooldowns[1] <= 0.0 and randf() < 0.34:
			_special(1)
		elif randf() < 0.16 and jump_height[1] <= 0.0:
			_jump(1)

func _update_fighter(player: int, delta: float, view_width: float) -> void:
	var fighter: SpiderFighter = fighters[player]
	var direction: float = float(int(move_inputs[player].right) - int(move_inputs[player].left))
	if control_lock[player] > 0.0:
		direction = 0.0
	if jump_height[player] > 0.0 or jump_velocity[player] > 0.0:
		jump_height[player] += jump_velocity[player] * delta
		jump_velocity[player] -= 1100.0 * delta
		if jump_height[player] <= 0.0:
			jump_height[player] = 0.0
			jump_velocity[player] = 0.0
	var data: Dictionary = SPIDERS[selected_spider if player == 0 else opponent_spider]
	var movement_speed: float = float(data.speed) * (1.55 if speed_boost[player] > 0.0 else 1.0)
	fighter.position.x += direction * movement_speed * delta + knockback[player] * delta
	fighter.position.x = clampf(fighter.position.x, 58.0, view_width - 58.0)
	fighter.position.y = size.y * 0.67 - jump_height[player]
	var opponent: SpiderFighter = fighters[1 - player]
	fighter.facing = 1 if opponent.position.x > fighter.position.x else -1
	if attack_cooldowns[player] <= 0.0:
		fighter.set_idle_pose(direction != 0.0, jump_height[player] > 0.0)

func _resolve_fighter_collision(view_width: float) -> void:
	var separation: float = fighters[1].position.x - fighters[0].position.x
	var gap: float = absf(separation)
	if gap >= 64.0:
		return
	var direction: float = 1.0 if separation >= 0.0 else -1.0
	var correction: float = (64.0 - gap) * 0.5
	fighters[0].position.x = clampf(fighters[0].position.x - direction * correction, 58.0, view_width - 58.0)
	fighters[1].position.x = clampf(fighters[1].position.x + direction * correction, 58.0, view_width - 58.0)

func _finish_battle(player_won: bool) -> void:
	if screen_name != "battle":
		return
	screen_name = "results"
	if player_won:
		wins += 1
		var reward: int = 25 if game_mode == "tournament" else 15
		if game_mode == "tournament":
			reward += tournament_round * 10
		coins += reward
		_save_progress()
		_show_results(true, reward)
	else:
		_save_progress()
		_show_results(false, 0)

func _show_results(player_won: bool, reward: int) -> void:
	_clear_screen()
	var content: VBoxContainer = VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	content.offset_left = -300
	content.offset_top = -205
	content.offset_right = 300
	content.offset_bottom = 205
	content.add_theme_constant_override("separation", 16)
	add_child(content)
	_make_label(content, "VICTORY!" if player_won else "DEFEAT", 52, GOLD if player_won else Color("#ff8b82"))
	_make_label(content, "%s defeated %s" % [SPIDERS[selected_spider].name, SPIDERS[opponent_spider].name], 20, PALE)
	if player_won:
		_make_label(content, "+%d COINS     •     TOTAL %d" % [reward, coins], 22, GOLD)
		if game_mode == "tournament":
			_make_label(content, "ROUND %d CLEARED — %d / 3" % [tournament_round, min(tournament_round, 3)], 18, MUTED)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	content.add_child(actions)
	if player_won and game_mode == "tournament" and tournament_round < 3:
		_make_button(actions, "NEXT ROUND", func(): tournament_round += 1; _start_battle(), Vector2(210, 58))
	_make_button(actions, "REMATCH", _start_battle, Vector2(180, 58))
	_make_button(actions, "MAIN MENU", _build_main, Vector2(180, 58))
	_focus_first_button()
