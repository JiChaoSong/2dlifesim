# Suppress UNUSED_SIGNAL warinings - this is an events bus, signal emitted and listened to from other script
@warning_ignore_start("unused_signal")

extends Node

# 核心基础模块 1

## 游戏启动
signal game_started()

## 游戏保存,在游戏启动成功之后
signal game_saved(slot: int)

## 游戏加载
signal game_loaded(slot: int)

## 游戏时钟-分钟
signal minute_passed(minute: int)

## 游戏时钟-小时
signal hour_passed(hour: int)

## 游戏时钟-天
signal day_passed(day: int)

## 游戏时钟-季节
signal season_changed(season: int)

## 游戏时钟-年
signal year_passrd(year: int)

# 核心基础模块 2 
## 世界自定义信号
signal item_placed(item_id: String, grid_pos: Vector2i)
signal item_removed(item_id: String, grid_pos: Vector2i)
signal item_moved(item_id: String, from: Vector2i, to: Vector2i)
signal floor_painted(grid_pos: Vector2i, floor_id: String)


# 调试信号
signal debug_ping(message: String)

# 注册基础模块 3
## 记录当前项目有哪些模块
var active_foundations: Dictionary = {
	"core": true, # always ture
	
}

func _ready() -> void:
	print("GameEvents: AutoLoad Ready.")
	
	debug_ping.connect(_on_debug_ping)
	
	# call_deferred
	call_deferred("_emit_game_started")
	
## 注册功能模块
func register_foundation(foundation_name: String) -> void:
	active_foundations[foundation_name] = true
	print("GameEvents: register foundation '", foundation_name, "'")

## 查找模块是否注册
func is_foundation_active(foundation_name: String) -> bool:
	return active_foundations.get(foundation_name, false)
	

func _on_debug_ping(message: String) -> void:
	print("DEBUG PING: ", message)
	
	
func _emit_game_started() -> void:
	print("GameEvents: emitting game_started")
	game_started.emit()
