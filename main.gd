extends Node3D
signal game_finished()

@onready var player2: CharacterBody3D = $Cubio2

func _ready() -> void:
	# By default, all nodes in server inherit from master,
	# while all nodes in clients inherit from puppet.
	# set_multiplayer_authority is tree-recursive by default.
	if multiplayer.is_server():
		# For the server, give control of player 2 to the other peer.
		player2.set_multiplayer_authority(multiplayer.get_peers()[0])
		$Cubio.get_node("Target/Camera3D").make_current()
		$Cubio.set_transparency(0.1);
	else:
		# For the client, give control of player 2 to itself.
		player2.set_multiplayer_authority(multiplayer.get_unique_id())
		$Cubio2.get_node("Target/Camera3D").make_current()
		$Cubio2.set_transparency(0.1);

	$Cubio.set_color(Color.RED)
	$Cubio2.set_color(Color.BLUE)

	print("Unique id: ", multiplayer.get_unique_id())

#@rpc("any_peer", "call_local")
#func update_score(add_to_left: int) -> void:

func _on_exit_game_pressed() -> void:
	game_finished.emit()
