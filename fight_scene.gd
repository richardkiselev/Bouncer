extends Node2D

const SELECTION_SCENE := "res://selection_menu.tscn"
const ARENA_MIN := 80.0
const ARENA_MAX := 620.0
const MIN_FIGHTER_DISTANCE := 110.0

var win_screen: CanvasLayer
var winner_shown := false
var battle_intro_active := true

@onready var title: Sprite2D = $Title

func _enter_tree() -> void:
	var selected_names := FightSelection.selected_fighters
	if selected_names.is_empty():
		return

	var selected := {}
	for fighter_name in selected_names:
		selected[fighter_name] = true

	var fighters := find_children("*", "CharacterBody2D", true, false)
	for fighter in fighters:
		if selected.has(str(fighter.name)):
			continue

		var parent := fighter.get_parent()
		parent.remove_child(fighter)
		fighter.free()


func _ready() -> void:
	_randomize_fighters()
	await _run_battle_intro()


func _process(_delta: float) -> void:
	if winner_shown or get_tree().paused:
		return

	var alive_fighters: Array[CharacterBody2D] = []
	for fighter in find_children("*", "CharacterBody2D", true, false):
		if fighter.is_inside_tree():
			alive_fighters.append(fighter)

	if alive_fighters.size() == 1:
		var winner := alive_fighters[0]
		_show_win_screen(str(winner.name), winner)


func _randomize_fighters() -> void:
	var fighters: Array[CharacterBody2D] = []
	for fighter in find_children("*", "CharacterBody2D", true, false):
		if fighter.is_inside_tree():
			fighters.append(fighter)

	var used_positions: Array[Vector2] = []
	for fighter in fighters:
		var candidate := Vector2.ZERO
		for attempt in 20:
			candidate = Vector2(
				randf_range(ARENA_MIN, ARENA_MAX),
				randf_range(ARENA_MIN, ARENA_MAX)
			)
			var has_space := true
			for used_position in used_positions:
				if candidate.distance_to(used_position) < MIN_FIGHTER_DISTANCE:
					has_space = false
					break
			if has_space:
				break

		used_positions.append(candidate)
		fighter.global_position = candidate
		_set_random_velocity(fighter)


func _run_battle_intro() -> void:
	battle_intro_active = true
	var fighters := _get_fighters()
	var frozen_velocities: Dictionary = {}
	for fighter in fighters:
		frozen_velocities[fighter] = fighter.velocity
		fighter.velocity = Vector2.ZERO
		fighter.process_mode = Node.PROCESS_MODE_DISABLED

	var viewport_size := get_viewport_rect().size
	title.position = viewport_size / 2.0
	title.z_index = 100
	title.z_as_relative = false

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(title, "position", Vector2(viewport_size.x / 2.0, -viewport_size.y / 2.0), 0.9)
	tween.pause()

	var bell := AudioStreamPlayer.new()
	bell.process_mode = Node.PROCESS_MODE_ALWAYS
	bell.stream = preload("res://fight-bell.mp3")
	bell.finished.connect(bell.queue_free)
	add_child(bell)
	bell.play()

	for fighter in fighters:
		fighter.process_mode = Node.PROCESS_MODE_INHERIT
		fighter.velocity = frozen_velocities.get(fighter, Vector2.ZERO)
	battle_intro_active = false
	tween.play()

	await bell.finished
	if tween.is_running():
		await tween.finished
	title.hide()


func _get_fighters() -> Array[CharacterBody2D]:
	var fighters: Array[CharacterBody2D] = []
	for fighter in find_children("*", "CharacterBody2D", true, false):
		if fighter.is_inside_tree():
			fighters.append(fighter)
	return fighters


func _set_random_velocity(fighter: CharacterBody2D) -> void:
	var speed_value := 0.0
	var has_speed := false
	for property in fighter.get_property_list():
		if property.name == "SPEED":
			speed_value = float(fighter.get("SPEED"))
			has_speed = true
			break
	if has_speed:
		fighter.velocity = Vector2.from_angle(randf_range(0.0, TAU)) * speed_value


func _show_win_screen(winner_name: String, winner: CharacterBody2D) -> void:
	winner_shown = true
	_play_win_theme(winner)
	win_screen = CanvasLayer.new()
	win_screen.name = "WinScreen"
	win_screen.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(win_screen)

	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.75)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_screen.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_screen.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 260.0)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	panel.add_child(layout)

	var title := Label.new()
	title.text = winner_name + " wins!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	layout.add_child(title)

	var replay := Button.new()
	replay.text = "Play Again"
	replay.pressed.connect(_on_play_again_pressed)
	layout.add_child(replay)

	var back := Button.new()
	back.text = "Back to Selection"
	back.pressed.connect(_on_back_to_selection_pressed)
	layout.add_child(back)

	get_tree().paused = true


func _play_win_theme(winner: CharacterBody2D) -> void:
	var theme_path_value: Variant = winner.get("win_theme_path")
	if theme_path_value == null:
		push_warning(winner.name + " has no win theme path.")
		return

	var theme_path := str(theme_path_value)
	if theme_path.is_empty():
		push_warning(winner.name + " has no win theme path.")
		return

	var stream := load(theme_path) as AudioStream
	if stream == null:
		push_error("Could not load win theme for " + str(winner.name) + ": " + theme_path)
		return

	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = stream
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _on_play_again_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://node_2d.tscn")


func _on_back_to_selection_pressed() -> void:
	get_tree().paused = false
	FightSelection.selected_fighters.clear()
	get_tree().change_scene_to_file(SELECTION_SCENE)
