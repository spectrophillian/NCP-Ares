class_name WaterWheel
extends Node3D
## The wheel at the foot of the terraces: turned by the brook, one round in twelve seconds. Its axle lies along local z
## and local +x points uphill: the water falls on that side and runs out below, so that side sinks (a negative turn).
var speed := -TAU / 12.0
func _process(dt: float) -> void: rotate_object_local(Vector3.BACK, speed * dt)
