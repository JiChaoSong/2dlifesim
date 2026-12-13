class_name FurnitureItem

extends Resource

## 创建资源文件.tres
## 每个.tres文件都是一个家具

@export var id: String = ""

@export var label: String = ""

@export var texture: Texture2D = null

@export var size: Vector2i = Vector2i(1, 1)
