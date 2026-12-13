extends Node2D


var message: String = "Main: Scenes Ready."

func _ready() -> void:
	print(message)


func _input(_event: InputEvent) -> void:
	
	if Input.is_action_just_pressed("quick_save"):
		SaveManager.save()
	elif Input.is_action_just_pressed("quick_load"):
		SaveManager.load_game()
