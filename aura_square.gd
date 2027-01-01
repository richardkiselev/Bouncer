extends CharacterBody2D

@export_file("*.mp3", "*.ogg", "*.wav") var win_theme_path := ""
var MAX_HP := 100.0
var SPEED := 220.0
var HIT_COOLDOWN := 0.1
const AURA_DAMAGE := 1.5
const AURA_TICK := 0.1
const AURA_RADIUS := 150.0

var hp := MAX_HP
var last_hit_times: Dictionary = {}
var aura_area: Area2D
var aura_timer: Timer


@onready var hp_bar: ProgressBar = $HPBar


func _ready() -> void:
	hp = MAX_HP
	hp_bar.max_value = MAX_HP
	hp_bar.value = hp
	hp_bar.show_percentage = false
	
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.15, 0.15, 0.15, 1.0)
	hp_bar.add_theme_stylebox_override("background", background)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.2, 0.9, 0.25, 1.0)
	hp_bar.add_theme_stylebox_override("fill", fill)

	var angle := randf_range(0.0, TAU)
	velocity = Vector2.from_angle(angle) * SPEED

	_create_aura()


func _physics_process(delta: float) -> void:
	var collision := move_and_collide(velocity * delta)
	if collision == null:
		return

	velocity = velocity.bounce(collision.get_normal())

	var collider := collision.get_collider()
	if collider is CharacterBody2D:
		collider.velocity = collider.velocity.bounce(collision.get_normal())
		var separation := global_position.direction_to(collider.global_position)
		if separation != Vector2.ZERO:
			global_position -= separation * 4.0
			collider.global_position += separation * 4.0


func _create_aura() -> void:
	aura_area = Area2D.new()
	aura_area.name = "AuraArea"
	aura_area.collision_layer = 0
	aura_area.collision_mask = 1
	aura_area.monitoring = true
	aura_area.monitorable = false
	add_child(aura_area)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = AURA_RADIUS
	shape.shape = circle
	aura_area.add_child(shape)

	var visual := Line2D.new()
	visual.name = "AuraVisual"
	visual.width = 4.0
	visual.default_color = Color(0.2, 0.8, 1.0, 0.8)
	visual.closed = true
	for point_index in 64:
		var angle := TAU * point_index / 64.0
		visual.add_point(Vector2.from_angle(angle) * AURA_RADIUS)
	aura_area.add_child(visual)

	aura_timer = Timer.new()
	aura_timer.wait_time = AURA_TICK
	aura_timer.one_shot = false
	aura_timer.timeout.connect(_on_aura_timer_timeout)
	add_child(aura_timer)
	aura_timer.start()


func _on_aura_timer_timeout() -> void:
	for body in aura_area.get_overlapping_bodies():
		if body == self or not body is CharacterBody2D:
			continue
		if body.has_method("take_damage"):
			body.take_damage(AURA_DAMAGE, get_instance_id(), true)


func take_damage(amount: float, source_id: int, ignore_cooldown := false) -> void:
	if hp <= 0.0:
		return

	var now := Time.get_ticks_msec() / 1000.0
	var last_hit := float(last_hit_times.get(source_id, -HIT_COOLDOWN))
	if not ignore_cooldown and now - last_hit < HIT_COOLDOWN:
		return
	last_hit_times[source_id] = now

	hp = maxf(hp - amount, 0.0)
	hp_bar.value = hp

	if hp <= 0.0:
		preload("res://death_sound_player.gd").play()
		queue_free()
