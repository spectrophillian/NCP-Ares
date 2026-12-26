class_name WaterWheel
extends Node3D
## The wheel at the foot of the terraces: turned by the brook, one round in twelve seconds. Its axle lies along local z.
var speed := TAU / 12.0
func _process(dt: float) -> void: rotate_object_local(Vector3.BACK, speed * dt)
