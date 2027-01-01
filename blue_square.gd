extends CharacterBody2D

@export_file("*.mp3", "*.ogg", "*.wav") var win_theme_path := ""
const MAX_HP := 100.0
var SPEED := 220.0
var HIT_COOLDOWN := 0.5

var hp := MAX_HP
var last_hit_times: Dictionary = {}
var santa_timer: Timer
var ho_ho_ho: AudioStreamPlayer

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

	ho_ho_ho = AudioStreamPlayer.new()
	ho_ho_ho.stream = preload("res://hohoho.mp3")
	add_child(ho_ho_ho)
	
	santa_timer = Timer.new()
	santa_timer.wait_time = 5.0
	santa_timer.one_shot = false
	santa_timer.timeout.connect(_on_santa_timer_timeout)
	add_child(santa_timer)
	santa_timer.start()

	_on_santa_timer_timeout()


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
		if collider.has_method("handle_impact"):
			collider.handle_impact(self)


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


func _on_santa_timer_timeout() -> void:
	if ho_ho_ho != null:
		ho_ho_ho.play()
	get_tree().create_timer(0.5).timeout.connect(throw_present)


func throw_present() -> void:
	var battle_scene := get_parent()
	if battle_scene != null and battle_scene.get("battle_intro_active") == true:
		return

	var candidates: Array[CharacterBody2D] = []
	for sibling in get_parent().get_children():
		if sibling is CharacterBody2D and sibling != self and sibling.is_inside_tree():
			candidates.append(sibling)
	if candidates.is_empty():
		return

	var target: CharacterBody2D = candidates[randi_range(0, candidates.size() - 1)]
	var present := Area2D.new()
	present.set_script(preload("res://present.gd"))
	present.global_position = global_position
	present.target = target
	present.flight_direction = global_position.direction_to(target.global_position)

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	present.add_child(sprite)

	var collision_shape := CollisionShape2D.new()
	collision_shape.name = "CollisionShape2D"
	present.add_child(collision_shape)
	get_parent().add_child(present)
