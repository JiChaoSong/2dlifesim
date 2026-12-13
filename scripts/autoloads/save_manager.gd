extends Node

# 已注册的自动加载脚本
## 主要是遍历saveable group


# Constants
const SAVEABLE_GROUP: StringName = &"saveable"
const SAVE_VERSION: int = 1
const SAVE_DIR: String = "user://save/"
const SAVE_FILE: String = "save_%d.json"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	
	print("SaveManager: Ready, Save Directory: ", SAVE_DIR)
	print("存档的真实路径是: ", ProjectSettings.globalize_path("user://"))


# 存档函数，game slot 默认是0
func save(slot: int = 0) -> void:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
	}
	
	for node: Node in get_tree().get_nodes_in_group(SAVEABLE_GROUP):
		if node.has_method("save_data") and node.has_method("get_save_id"):
			var id: String = node.get_save_id()
			print("SaveManager: Save ID: %s" % id)
			data[id] = node.save_data()
			
	var path: String = SAVE_DIR + (SAVE_FILE % slot) # save_0.json
	
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	
	if file == null:
		push_error("SaveManager: Could not open '%s' for writing." % path)
		return
	
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	
	print("SaveManager: Save to slot %d ." % slot)
	GameEvents.game_saved.emit(slot)

# 游戏读档
func load_game(slot: int = 0) -> void:
	var path: String = SAVE_DIR + (SAVE_FILE % slot) 
	if not FileAccess.file_exists(path):
		print("SaveManager: No save file ad '%s', " % slot)
		return
		
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Could not open '%s' for reading." % path)
		return	
		
	var raw: String = file.get_as_text()
	file.close()
	
	var parsed: Variant = JSON.parse_string(raw)
	
	if parsed == null:
		push_error("SaveManager: JSON parse failed for '%s'." % path)
		return	
	
	var data: Dictionary = parsed as Dictionary
	
	var version: int = data.get("version", 0)
	
	if version < SAVE_VERSION:
		_migrate(data, version)
		
	
	for node: Node in get_tree().get_nodes_in_group(SAVEABLE_GROUP):
		if node.has_method("load_data") and node.has_method("get_save_id"):
			var id: String = node.get_save_id()
			if data.has(id):
				node.load_data(data[id])
	
	print("SaveManager: Loaded from slot '%d'." % slot)
	GameEvents.game_loaded.emit(slot)

# 旧存档迁移到当前版本
func _migrate(_data: Dictionary, from_version: int) -> void:
	print("SaveManager: Migrating from version v%d to v%d" % [from_version, SAVE_VERSION])
	
	# Future: data["new_field"] = default_value
	pass
