extends Control
## The realm map screen (placeholder until the next commit builds it).
signal closed
var desk = null
var remote_kingdom := ""
var account_path := ""


func _init() -> void:
	visible = false


func open(_roster = null, _slot := 0) -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()
