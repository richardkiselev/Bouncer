extends CharacterBody2D

@export_file("*.mp3", "*.ogg", "*.wav") var win_theme_path := ""
var MAX_HP := 100.0
var DAMAGE := 10.0
var SPEED := 220.0
var HIT_COOLDOWN := 0.5

var hp := MAX_HP
var is_angry := false
var last_hit_times: Dictionary = {}
var last_impact_frame := -1
var punch_sound: AudioStreamPlayer
var angry_sound: AudioStreamPlayer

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

	punch_sound = AudioStreamPlayer.new()
	punch_sound.stream = preload("res://punch.mp3")
	punch_sound.max_polyphony = 8
	add_child(punch_sound)

	angry_sound = AudioStreamPlayer.new()
	angry_sound.stream = preload("res://angry.mp3")
	add_child(angry_sound)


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
		handle_impact(collider)


func handle_impact(target: CharacterBody2D) -> void:
	var physics_frame := Engine.get_physics_frames()
	if last_impact_frame == physics_frame:
		return
	last_impact_frame = physics_frame

	if punch_sound != null:
		punch_sound.play()
	if target.has_method("take_damage"):
		target.take_damage(DAMAGE, get_instance_id())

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

	if hp < (MAX_HP / 2):
		enter_angry_mode()

	if hp <= 0.0:
		preload("res://death_sound_player.gd").play()
		queue_free()


func enter_angry_mode() -> void:
	if is_angry:
		return

	is_angry = true
	DAMAGE *= 2.0
	SPEED *= 1.5
	velocity = velocity.normalized() * SPEED
	scale = Vector2(1.08, 1.08)
	if angry_sound != null:
		angry_sound.play()
	print("grrrrr angy")
