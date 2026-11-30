extends Node3D

@onready var p1: Node3D = $Player1Dummy
@onready var ai_boxer: Node3D = $AIBoxerDummy
@onready var ai_brain: AIController = $AIController

var move_dir := Vector2.ZERO
var p1_hp := 100.0
var ai_stamina := 100.0

func _ready() -> void:
	ai_brain.ai_move_input.connect(func(dir: Vector2): move_dir = dir)
	ai_brain.ai_attack_requested.connect(_on_ai_attack)
	ai_brain.ai_block_changed.connect(_on_ai_block)

func _physics_process(delta: float) -> void:
	# Allow you to move Player 1 with Left/Right arrow keys to test AI spacing!
	var p1_input := Input.get_axis("ui_left", "ui_right")
	p1.position.x = clampf(p1.position.x + p1_input * 3.0 * delta, -4.5, 4.5)
	
	# Move AI toward/away from P1 based on AIController signals
	var to_p1 := signf(p1.position.x - ai_boxer.position.x)
	ai_boxer.position.x = clampf(ai_boxer.position.x + (to_p1 * move_dir.y * 2.6 * delta), -4.5, 4.5)
	ai_boxer.position.z = clampf(ai_boxer.position.z + (move_dir.x * 1.5 * delta), -2.0, 2.0)
	
	# Regenerate AI stamina slowly
	ai_stamina = minf(100.0, ai_stamina + 8.0 * delta)
	Events.stamina_changed.emit(2, ai_stamina, 100.0)

func _on_ai_attack(attack_type: String) -> void:
	var dmg := 12.0 if attack_type == "heavy" else 6.0
	ai_stamina = maxf(0.0, ai_stamina - (dmg * 1.5))
	Events.stamina_changed.emit(2, ai_stamina, 100.0)
	
	if ai_boxer.global_position.distance_to(p1.global_position) <= 2.1:
		p1_hp = maxf(0.0, p1_hp - dmg)
		Events.health_changed.emit(1, p1_hp, 100.0)
		Events.crowd_hype_changed.emit(minf(100.0, (100.0 - p1_hp)), 100.0)

func _on_ai_block(is_blocking: bool) -> void:
	ai_boxer.scale.y = 0.85 if is_blocking else 1.0 # Visual crouch/guard cue
	Events.round_started.connect(func(_round_num: int, _dur: int):
		p1_hp = 100.0
		ai_stamina = 100.0
	)
