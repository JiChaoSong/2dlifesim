extends Control


# 快捷键

@onready var _container: VBoxContainer = $VBoxContainer


func set_hints(hints: Array[String]) -> void:
	
	for child: Node in _container.get_children():
		child.queue_free()
	
	for hint: String in hints:
		var label: Label = Label.new()
		label.text = hint
		_container.add_child(label)
	
