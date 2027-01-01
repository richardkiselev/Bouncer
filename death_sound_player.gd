class_name DeathSoundPlayer
extends RefCounted


static func play() -> void:
	var scene_tree := Engine.get_main_loop() as SceneTree
	if scene_tree == null:
		push_error("Death sound requires an active SceneTree.")
		return

	var player := AudioStreamPlayer.new()
	player.stream = preload("res://bell-toll.mp3")
	scene_tree.root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
