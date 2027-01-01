class_name Damager
extends Area2D

@export var damage_amount := 10.0
@export var damage_interval := 0.5
@export var damage_owner := false

var last_hit_times: Dictionary = {}


func _ready() -> void:
	add_to_group("damager")
	collision_layer = 0
	collision_mask = 1


func _physics_process(_delta: float) -> void:
	var owner_character := _find_owner_character()
	var now := Time.get_ticks_msec() / 1000.0

	for body in get_overlapping_bodies():
		if not body is CharacterBody2D:
			continue
		if body == owner_character and not damage_owner:
			continue
		if not body.has_method("take_damage"):
			continue

		var body_id := body.get_instance_id()
		var last_hit := float(last_hit_times.get(body_id, -damage_interval))
		if now - last_hit < damage_interval:
			continue

		last_hit_times[body_id] = now
		body.take_damage(damage_amount, get_instance_id(), true)


func _find_owner_character() -> CharacterBody2D:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is CharacterBody2D:
			return ancestor
		ancestor = ancestor.get_parent()
	return null
