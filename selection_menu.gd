extends Control

const FIGHT_SCENE := "res://node_2d.tscn"

var checkboxes: Array[CheckBox] = []

@onready var list_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/ScrollContainer/ListContainer
@onready var start_button: Button = $CenterContainer/PanelContainer/VBoxContainer/StartButton
@onready var status_label: Label = $CenterContainer/PanelContainer/VBoxContainer/StatusLabel


func _ready() -> void:
	var packed_scene := load(FIGHT_SCENE) as PackedScene
	if packed_scene == null:
		status_label.text = "Could not load the fight scene."
		start_button.disabled = true
		return

	var fight_scene := packed_scene.instantiate()
	var fighters := fight_scene.find_children("*", "CharacterBody2D", true, false)
	for fighter in fighters:
		var checkbox := CheckBox.new()
		checkbox.text = str(fighter.name)
		checkbox.button_pressed = true
		checkbox.set_meta("fighter_name", str(fighter.name))
		checkbox.toggled.connect(_on_checkbox_toggled)
		list_container.add_child(checkbox)
		checkboxes.append(checkbox)
	fight_scene.free()

	_update_selection()


func _on_checkbox_toggled(_pressed: bool) -> void:
	_update_selection()


func _update_selection() -> void:
	var selected_count := 0
	for checkbox in checkboxes:
		if checkbox.button_pressed:
			selected_count += 1

	start_button.disabled = selected_count < 2
	if selected_count < 2:
		status_label.text = "Select at least 2 squares."
	else:
		status_label.text = str(selected_count) + " squares selected."


func _on_start_button_pressed() -> void:
	var selected_names: Array[String] = []
	for checkbox in checkboxes:
		if checkbox.button_pressed:
			selected_names.append(str(checkbox.get_meta("fighter_name")))

	if selected_names.size() < 2:
		_update_selection()
		return

	FightSelection.selected_fighters = selected_names
	get_tree().change_scene_to_file(FIGHT_SCENE)
