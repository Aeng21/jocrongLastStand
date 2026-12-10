extends Node
## Inventory sederhana: item otomatis dikelompokkan per jenis, kapasitas per jenis terbatas.

signal changed

var items := {}

func _ready() -> void:
	for k in GameConfig.ITEMS:
		items[k] = int(GameConfig.START_ITEMS.get(k, 0))
	changed.emit()

func count(type: String) -> int:
	return int(items.get(type, 0))

func capacity(type: String) -> int:
	var extra := int(GameConfig.PERKS.deep_pockets.value) if Progress.has_perk("deep_pockets") else 0
	return int(GameConfig.ITEMS[type].max_stack) + extra

func add(type: String, n := 1) -> bool:
	if not items.has(type) or count(type) >= capacity(type):
		return false
	items[type] = mini(count(type) + n, capacity(type))
	changed.emit()
	return true

func use(type: String) -> bool:
	if count(type) <= 0:
		return false
	items[type] = count(type) - 1
	changed.emit()
	return true
