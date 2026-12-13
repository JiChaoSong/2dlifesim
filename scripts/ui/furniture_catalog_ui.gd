extends PanelContainer


signal furniture_item_selected(furniture_item: FurnitureItem)

const BUTTON_SIZE: int = 48

@export var furniture_catalog_data: FurnitureCatalogData


@onready var _grid: GridContainer = $VBoxContainer/ScrollContainer/GridContainer


func _ready() -> void:
	
	hide()
	
	if furniture_catalog_data != null:
		_populate()
	else:
		push_error("FurnitureCatalogUI: No FurnitureCatalogData assigned!")


func _populate() -> void:
	for furniture_item: FurnitureItem in furniture_catalog_data.furniture_items:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
		btn.tooltip_text = furniture_item.label
		btn.icon = furniture_item.texture
		btn.expand_icon = true
		btn.pressed.connect(_on_furniture_item_pressed.bind(furniture_item))
		
		_grid.add_child(btn)

func _on_furniture_item_pressed(furniture_item: FurnitureItem) -> void:
	furniture_item_selected.emit(furniture_item) 
	hide()
	
