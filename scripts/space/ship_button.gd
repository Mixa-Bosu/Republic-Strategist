class_name ShipButton
extends IconButton
## A picture button with a small 3D model of a ship instead of a line-art
## icon (Casper, v0.21): the squadrons a flight deck can ready. The model holds the
## same view as the side-panel pictures and turns slowly while the ship is selected or hovered.
## Idle buttons stop re-rendering, so a big fleet stays cheap.

var kind := ""
var _vp: SubViewport
var _holder: Node3D
var _warm := 0.25          # seconds of rendering before an idle button rests
var _resting := false


func _init(k := "", tip := "", size_px := 76.0) -> void:
	super("", tip, size_px)
	kind = k


func _ready() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.position = Vector2(3, 3)
	svc.size = custom_minimum_size - Vector2(6, 20)
	add_child(svc)
	_vp = SubViewport.new()
	svc.add_child(_vp)
	_holder = ShipThumbs.stage(_vp, kind, "", false)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _process(delta: float) -> void:
	var spin := active or is_hovered()
	if spin:
		_holder.rotation.y += delta * 0.7
		_warm = 0.25
	if spin or _warm > 0.0:
		_warm -= delta
		if _resting:
			_resting = false
			_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif not _resting:
		_resting = true
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
