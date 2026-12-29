class_name SharpView
extends Control
## A 3D picture in a menu. The SubViewport you put into it gets as many pixels
## as the picture covers on the screen. (A SubViewportContainer counts in menu
## units, 720 to the height of any screen, and blows the picture up.)

var most := 1200.0           ## pixels high at most
var _vp: SubViewport
var _aa := -1                ## how smooth its edges are, unless the Picture setting is on Low
var _still := false


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_CHILD_ORDER_CHANGED:
			if _vp == null:
				for c in get_children():
					if c is SubViewport:
						_vp = c
						fit.call_deferred()
		NOTIFICATION_READY:
			add_to_group(Picture.SHARP)
			get_window().size_changed.connect(fit, CONNECT_DEFERRED)      # (the same size in menu units, more pixels)
			fit()
		NOTIFICATION_RESIZED:
			fit()
		NOTIFICATION_VISIBILITY_CHANGED:
			_wake()
		NOTIFICATION_DRAW:
			if _vp != null:
				draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, size), false)


## Pixels for the room it has. With the Picture setting on Low that is one to a
## menu unit, and rougher edges.
func fit() -> void:
	if _vp == null or not is_inside_tree() or size.x < 2.0 or size.y < 2.0:
		return
	if _aa < 0:
		_aa = _vp.msaa_3d
	var low := Picture.level() == 0
	var aa := mini(_aa, Viewport.MSAA_2X) if low else _aa
	var k := 1.0 if low else maxf(1.0, get_viewport().get_final_transform().get_scale().x)
	k = minf(k, maxf(1.0, most / size.y))
	var px := Vector2i((size * k).round().max(Vector2(2, 2)))
	if px != _vp.size or aa != _vp.msaa_3d:
		_vp.size = px
		_vp.msaa_3d = aa as Viewport.MSAA
		if _still:
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


## Nothing is drawn while the picture can't be seen.
func _wake() -> void:
	if _vp != null and not _still:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


## Only a still: from here on it keeps the picture it has.
func freeze() -> void:
	_still = true
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


## It moves again.
func thaw() -> void:
	_still = false
	_wake()


## Where a point of the picture (Camera3D.unproject_position) is in this control.
func on_picture(at: Vector2) -> Vector2:
	return at * size / Vector2(_vp.size)
