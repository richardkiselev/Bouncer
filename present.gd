extends Area2D

const SPEED := 420.0
const DAMAGE := 10.0

var target: CharacterBody2D
var flight_direction := Vector2.ZERO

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

	global_position += flight_direction * SPEED * delta


func _on_body_entered(body: Node2D) -> void:
	if body != target:
		return

	if body.has_method("take_damage"):
		body.take_damage(DAMAGE, get_instance_id())
	queue_free()
