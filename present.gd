extends Area2D

const BASE_SPEED := 420.0
const SPEED_ACCELERATION := 40.0
const BASE_DAMAGE := 20.0
const DAMAGE_PER_SECOND := 2.0

var target: CharacterBody2D
var flight_direction := Vector2.ZERO
var flight_time := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.texture = preload("res://present.png")
	sprite.scale = Vector2(0.03, 0.03)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(72.0, 72.0)
	collision.shape = shape


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return

	flight_time += delta
	var current_speed := BASE_SPEED + SPEED_ACCELERATION * flight_time
	global_position += flight_direction * current_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body != target:
		return

	if body.has_method("take_damage"):
		var current_damage := BASE_DAMAGE + DAMAGE_PER_SECOND * flight_time
		body.take_damage(current_damage, get_instance_id())
	queue_free()
