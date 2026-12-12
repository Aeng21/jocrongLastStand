class_name HealthComponent
extends Node
## Health berbasis persentase (0-100). Dipakai ulang oleh player, musuh, boss.

signal changed(percent: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0
@export var invulnerability_time: float = 0.0

var current: float = 100.0
var floor_hp := 0.0   # HP tidak bisa turun di bawah ini (mode develop "kebal": kena damage tapi tidak mati)
var _invuln_left: float = 0.0
var dead := false

func _ready() -> void:
	current = max_health

func _process(delta: float) -> void:
	if _invuln_left > 0.0:
		_invuln_left -= delta

func is_invulnerable() -> bool:
	return _invuln_left > 0.0

func grant_invulnerability(t: float) -> void:
	_invuln_left = maxf(_invuln_left, t)

func take_damage(amount: float) -> bool:
	if dead or is_invulnerable():
		return false
	current = maxf(current - amount, floor_hp)
	_invuln_left = invulnerability_time
	damaged.emit(amount)
	changed.emit(current)
	if current <= 0.0:
		dead = true
		died.emit()
	return true

func heal(amount: float) -> void:
	if dead:
		return
	current = minf(current + amount, max_health)
	changed.emit(current)
