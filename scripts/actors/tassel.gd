extends Node3D
## A sword tassel: a cord, a knot and a silk fringe that hang and swing. Its own +Y runs from the hilt to the fringe's end.
var _tip := Vector3.ZERO
var _was := Vector3.ZERO
var _set := false
const LENGTH := 0.2

func _process(dt: float) -> void:
	if not is_visible_in_tree(): _set = false; return
	var at := global_position
	var size: float = (get_parent() as Node3D).global_basis.y.length()
	var reach := LENGTH * size
	if not _set or _tip.distance_to(at) > reach * 4.0: _tip = at + Vector3.DOWN * reach; _was = _tip; _set = true
	dt = minf(dt, 0.033)
	var next := _tip + (_tip - _was) * exp(-3.2 * dt) + Vector3.DOWN * 9.8 * size * dt * dt
	_was = _tip
	_tip = at + (next - at).normalized() * reach if next.distance_squared_to(at) > 1e-8 else at + Vector3.DOWN * reach
	var y := (_tip - at).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	global_basis = Basis(x, y, x.cross(y)) * size
