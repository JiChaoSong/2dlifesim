extends Node2D


# ==============================
# 放置状态机
# ==============================

enum PlacementState {
	INSPECTING,
	PLACING,
	PAINTING
}

var current_state: PlacementState = PlacementState.INSPECTING

# 当前选中的家具
var _active_furniture_item: FurnitureItem = null


# ==============================
# 预览颜色
# ==============================

const VALID_COLOR: Color = Color(0.2, 1.0, 0.2, 0.6)
const INVALID_COLOR: Color = Color(1.0, 0.2, 0.2, 0.6)


# ==============================
# 网格数据
# ==============================

var _occupied_cells: Dictionary = {}


# ==============================
# 节点引用
# ==============================

@export var floor_layer: TileMapLayer
@export var hotkey_hud: Control
@export var furniture_catalog_ui: Control

@onready var _ghost: Sprite2D = $GhostSprite
@onready var _placed: Node2D = $PlacedItems


# ==============================
# 生命周期
# ==============================

func _ready() -> void:
	GameEvents.register_foundation("world")

	# 检查地板节点
	if floor_layer == null:
		push_error("WorldManager: FloorLayer 未绑定")
		set_process(false)
		set_process_unhandled_input(false)
		return

	# 检查家具目录 UI
	if furniture_catalog_ui == null:
		push_error("WorldManager: FurnitureCatalogUI 未绑定")
		set_process(false)
		set_process_unhandled_input(false)
		return

	# 初始化预览精灵
	# 初始化时尚未选择家具，因此纹理为空
	_ghost.texture = null
	_ghost.centered = true
	_ghost.modulate = Color.WHITE
	_ghost.self_modulate = Color.WHITE

	# 设置渲染层级
	_ghost.z_index = 100
	_ghost.z_as_relative = false

	# 默认隐藏预览精灵
	_ghost.hide()

	# 默认隐藏家具目录
	furniture_catalog_ui.hide()

	# 绑定家具选择信号
	furniture_catalog_ui.furniture_item_selected.connect(
		_on_furniture_catalog_item_selected
	)

	_update_hotkey_hud()

	print("WorldManager: Ready.")


func _process(_delta: float) -> void:
	if (
		current_state == PlacementState.PLACING
		and _active_furniture_item != null
		and not furniture_catalog_ui.visible
	):
		_update_ghost()


# ==============================
# 预览精灵
# ==============================

func _update_ghost() -> void:

	# 没有选中家具，不显示预览
	if _active_furniture_item == null:
		_ghost.hide()
		return

	if furniture_catalog_ui.visible:
		_ghost.hide()
		return

	var grid_pos: Vector2i = _get_mouse_grid_pos()

	# 网格坐标转换为全局坐标
	_ghost.global_position = floor_layer.to_global(
		floor_layer.map_to_local(grid_pos)
	)

	# 根据网格是否允许放置切换颜色
	if _can_place_item(grid_pos):
		_ghost.self_modulate = VALID_COLOR
	else:
		_ghost.self_modulate = INVALID_COLOR

	_ghost.show()


# ==============================
# 网格坐标
# ==============================

func _get_mouse_grid_pos() -> Vector2i:
	return floor_layer.local_to_map(
		floor_layer.get_local_mouse_position()
	)


# ==============================
# 输入事件
# ==============================

func _unhandled_input(event: InputEvent) -> void:

	# B：打开或关闭家具目录
	if event.is_action_pressed("open_furniture_catalog"):

		if furniture_catalog_ui.visible:
			# 目录已经打开，关闭并退出
			_exit_current_state()
		else:
			# 清理原有状态
			_exit_current_state()

			# 进入家具选择及放置模式
			_enter_place_mode()

			# 显示家具目录
			furniture_catalog_ui.show()

			_update_hotkey_hud()

		get_viewport().set_input_as_handled()
		return


	# F：打开或关闭地板绘画模式
	if event.is_action_pressed("taggle_paint"):

		if current_state == PlacementState.PAINTING:
			_exit_current_state()
		else:
			_exit_current_state()
			_enter_painting_mode()

		get_viewport().set_input_as_handled()
		return


	# P：取消当前模式
	if event.is_action_pressed("toggle_placement"):

		_exit_current_state()

		get_viewport().set_input_as_handled()
		return


	# 鼠标左键
	if event is InputEventMouseButton:

		# 家具目录打开时，禁止操作场景
		if furniture_catalog_ui.visible:
			return

		var mb: InputEventMouseButton = event

		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:

			match current_state:

				PlacementState.PLACING:
					_try_place_item()
					get_viewport().set_input_as_handled()

				PlacementState.PAINTING:
					# 后续添加地板绘画逻辑
					pass

				PlacementState.INSPECTING:
					# 后续添加物品查看逻辑
					pass


# ==============================
# 状态切换
# ==============================

func _enter_place_mode() -> void:
	current_state = PlacementState.PLACING

	# 如果已经选择家具，则显示预览
	if _active_furniture_item != null:
		_ghost.texture = _active_furniture_item.texture
		_update_ghost()
	else:
		# 等待用户选择家具
		_ghost.hide()

	_update_hotkey_hud()

	print("WorldManager: Enter placing mode.")


func _enter_painting_mode() -> void:
	current_state = PlacementState.PAINTING

	# 清理家具状态
	_active_furniture_item = null

	# 隐藏家具目录
	furniture_catalog_ui.hide()

	# 隐藏并清理家具预览
	_ghost.hide()
	_ghost.texture = null

	_update_hotkey_hud()

	print("WorldManager: Enter painting mode.")


func _exit_current_state() -> void:
	current_state = PlacementState.INSPECTING

	# 清除当前选中的家具
	_active_furniture_item = null

	# 隐藏并清除预览精灵
	_ghost.hide()
	_ghost.texture = null

	# 隐藏家具目录
	furniture_catalog_ui.hide()

	_update_hotkey_hud()

	print("WorldManager: Enter inspecting mode.")


# ==============================
# 家具目录选择
# ==============================

func _on_furniture_catalog_item_selected(
	furniture_item: FurnitureItem
) -> void:

	_set_active_furniture_item(furniture_item)


func _set_active_furniture_item(
	furniture_item: FurnitureItem
) -> void:

	# 检查家具资源
	if furniture_item == null:
		push_warning("WorldManager: 家具资源为空")
		return

	# 检查家具纹理
	if furniture_item.texture == null:
		push_error(
			"WorldManager: 家具纹理为空: %s"
			% furniture_item.id
		)
		return

	# 设置当前选中的家具
	_active_furniture_item = furniture_item

	# 将家具纹理赋值给预览精灵
	_ghost.texture = furniture_item.texture

	# 重置预览颜色
	_ghost.modulate = Color.WHITE
	_ghost.self_modulate = Color.WHITE

	# 隐藏家具目录
	furniture_catalog_ui.hide()

	# 进入放置模式
	current_state = PlacementState.PLACING

	# 显示预览精灵
	_ghost.show()

	# 立即刷新预览位置及颜色
	_update_ghost()

	_update_hotkey_hud()

	print(
		"WorldManager: Selected furniture '%s'."
		% furniture_item.id
	)


# ==============================
# 放置条件检测
# ==============================

func _can_place_item(grid_pos: Vector2i) -> bool:

	# 检查是否已经选择家具
	if _active_furniture_item == null:
		return false

	# 检查家具纹理
	if _active_furniture_item.texture == null:
		return false

	# 检查目标网格是否存在地板
	if floor_layer.get_cell_source_id(grid_pos) == -1:
		return false

	# 检查目标网格是否已被占用
	if _occupied_cells.has(grid_pos):
		return false

	return true


# ==============================
# 物品放置
# ==============================

func _try_place_item() -> void:

	# 检查当前家具
	if _active_furniture_item == null:
		return

	var grid_pos: Vector2i = _get_mouse_grid_pos()

	# 检查是否可以放置
	if not _can_place_item(grid_pos):
		print(
			"WorldManager: Cannot place item at ",
			grid_pos
		)
		return

	# 创建家具实例
	_place_item_id(grid_pos)

	# 放置成功后立即刷新预览颜色
	_update_ghost()


func _place_item_id(grid_pos: Vector2i) -> void:

	# 获取当前家具
	var furniture_item: FurnitureItem = _active_furniture_item

	if furniture_item == null:
		return

	# 获取家具纹理
	var texture: Texture2D = furniture_item.texture

	if texture == null:
		return

	# 获取网格对应的全局坐标
	var world_pos: Vector2 = floor_layer.to_global(
		floor_layer.map_to_local(grid_pos)
	)

	# 创建静态物理节点
	var body: StaticBody2D = StaticBody2D.new()

	# 创建家具精灵
	var sprite: Sprite2D = Sprite2D.new()

	sprite.texture = texture
	sprite.centered = true

	# 正式放置的家具不使用预览颜色
	sprite.modulate = Color.WHITE

	# 创建碰撞体
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()

	rect.size = texture.get_size()
	shape.shape = rect

	# 设置家具节点名称
	body.name = "Place_%d_%d" % [
		grid_pos.x,
		grid_pos.y
	]

	# 组装家具节点
	body.add_child(sprite)
	body.add_child(shape)

	# 添加到家具容器
	_placed.add_child(body)

	# 设置全局坐标
	body.global_position = world_pos

	# 记录网格占用状态
	_occupied_cells[grid_pos] = furniture_item.id

	# 发送家具放置事件
	GameEvents.item_placed.emit(
		furniture_item.id,
		grid_pos
	)

	print(
		"WorldManager: Placed '%s' at %s."
		% [furniture_item.id, grid_pos]
	)


# ==============================
# 快捷键 HUD
# ==============================

func _update_hotkey_hud() -> void:

	if hotkey_hud == null:
		return

	var hints: Array[String] = []

	match current_state:

		PlacementState.INSPECTING:

			hints = [
				"B: Furniture Catalog",
				"F: Floor Paint",
			]

		PlacementState.PLACING:

			if furniture_catalog_ui.visible:

				hints = [
					"LMB: Select Furniture",
					"B or P: Cancel",
				]

			elif _active_furniture_item != null:

				hints = [
					"LMB: Place",
					"B: Change Furniture",
					"P: Cancel",
				]

			else:

				hints = [
					"B: Furniture Catalog",
					"P: Cancel",
				]

		PlacementState.PAINTING:

			hints = [
				"LMB: Paint",
				"P or F: Cancel",
			]

	hotkey_hud.set_hints(hints)
