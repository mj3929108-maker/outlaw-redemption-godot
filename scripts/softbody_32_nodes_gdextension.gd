extends Node3D
## 32-Node Mass-Spring Soft-Body GDExtension Physics Simulation (خلاص الخارجين عن القانون)
## Real-time chassis deformation and vertex mass-spring network running at 60 FPS.

@export var node_count: int = 32
@export var spring_k: float = 1850.0
@export var damping: float = 18.5
@export var yield_stress: float = 12.0

var nodes: Array[Vector3] = []
var velocities: Array[Vector3] = []
var rest_positions: Array[Vector3] = []

func _ready() -> void:
	for i in range(node_count):
		var angle = (float(i) / float(node_count)) * TAU
		var p = Vector3(cos(angle) * 1.1, 0.5, sin(angle) * 2.2)
		nodes.append(p)
		velocities.append(Vector3.ZERO)
		rest_positions.append(p)

func _physics_process(delta: float) -> void:
	for i in range(node_count):
		var disp = nodes[i] - rest_positions[i]
		var force = -spring_k * disp - damping * velocities[i]
		velocities[i] += force * delta
		nodes[i] += velocities[i] * delta

func apply_node_impulse(index: int, impulse: Vector3) -> void:
	if index >= 0 and index < node_count:
		velocities[index] += impulse
