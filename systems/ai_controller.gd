extends Node
class_name AIController

enum AIState { IDLE, STALK, ATTACK, DEFEND, RECOVER }

# Output signals that Edward's Fighter scene will connect to
signal ai_move_input(direction: Vector2) # X = strafe, Y = forward/back (-1 to 1)
signal ai_attack_requested(attack_type: String) # "jab", "cross", "heavy"
signal ai_block_changed(is_blocking: bool)
signal ai_dodge_requested(dodge_dir: float) # -1.0 left, 1.0 right

@export_group("Fighter References")
@export var self_fighter: Node3D
@export var target_fighter: Node3D
@export var player_id: int = 2

@export_group("Bukom AI Tuning")
@export var optimal_range: float = 1.8
@export var reaction_time: float = 0.22
@export var aggression: float = 0.65 # 0.0 = defensive, 1.0 = relentless brawler

var current_state: AIState = AIState.IDLE
var combat_locked: bool = true
var current_stamina: float = 100.0
var current_hp: float = 100.0
var decision_timer: float = 0.0
var attack_cooldown: float = 0.0
var strafe_dir: float = 1.0

func _ready() -> void:
	Events.combat_lock_changed.connect(_on_combat_lock_changed)
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.health_changed.connect(_on_health_changed)
	Events.fighter_attack_started.connect(_on_fighter_attack_started)

func _physics_process(delta: float) -> void:
	if combat_locked or self_fighter == null or target_fighter == null:
		ai_move_input.emit(Vector2.ZERO)
		return
		
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	decision_timer -= delta
	
	if decision_timer <= 0.0:
		decision_timer = reaction_time
		_evaluate_state()
		
	_execute_state(delta)

func _evaluate_state() -> void:
	var distance := self_fighter.global_position.distance_to(target_fighter.global_position)
	
	# 1. Low stamina -> retreat and recover
	if current_stamina < 25.0:
		_change_state(AIState.RECOVER)
		return
		
	# 2. Out of punching range -> stalk forward
	if distance > optimal_range + 0.3:
		_change_state(AIState.STALK)
		return
		
	# 3. Inside striking range -> decide between attacking, defending, or angling
	if attack_cooldown <= 0.0 and randf() < aggression:
		_change_state(AIState.ATTACK)
	elif randf() < 0.35:
		_change_state(AIState.DEFEND)
	else:
		strafe_dir = -1.0 if randf() < 0.5 else 1.0
		_change_state(AIState.STALK)

func _execute_state(_delta: float) -> void:
	var distance := self_fighter.global_position.distance_to(target_fighter.global_position)
	
	match current_state:
		AIState.IDLE:
			ai_block_changed.emit(false)
			ai_move_input.emit(Vector2.ZERO)
			
		AIState.STALK:
			ai_block_changed.emit(false)
			var forward := 1.0 if distance > optimal_range else 0.0
			ai_move_input.emit(Vector2(strafe_dir * 0.4, forward))
			
		AIState.ATTACK:
			ai_block_changed.emit(false)
			ai_move_input.emit(Vector2.ZERO)
			if attack_cooldown <= 0.0:
				_throw_punch()
				
		AIState.DEFEND:
			ai_move_input.emit(Vector2(strafe_dir * 0.25, -0.3))
			ai_block_changed.emit(true)
			
		AIState.RECOVER:
			ai_block_changed.emit(true)
			# Backpedal if opponent is too close
			var back_move := -0.8 if distance < optimal_range + 1.2 else 0.0
			ai_move_input.emit(Vector2(strafe_dir * 0.5, back_move))

func _throw_punch() -> void:
	var roll := randf()
	if roll < 0.55:
		ai_attack_requested.emit("jab")
		attack_cooldown = 0.55
	elif roll < 0.85:
		ai_attack_requested.emit("cross")
		attack_cooldown = 0.85
	else:
		ai_attack_requested.emit("heavy")
		attack_cooldown = 1.25
	
	# Notify HUD/Events so P1 or crowd hype can react
	Events.fighter_attack_started.emit(player_id, "punch")
	_change_state(AIState.STALK)

func _change_state(new_state: AIState) -> void:
	if current_state == new_state:
		return
	current_state = new_state

func _on_combat_lock_changed(is_locked: bool) -> void:
	combat_locked = is_locked
	if is_locked:
		_change_state(AIState.IDLE)
		ai_block_changed.emit(false)

func _on_stamina_changed(id: int, stamina: float, _max_stamina: float) -> void:
	if id == player_id:
		current_stamina = stamina

func _on_health_changed(id: int, hp: float, _max_hp: float) -> void:
	if id == player_id:
		current_hp = hp
		# Become slightly more aggressive when hurt ("Bukom pride")
		if current_hp < 35.0:
			aggression = 0.85

func _on_fighter_attack_started(attacker_id: int, _attack_type: String) -> void:
	if attacker_id == player_id or combat_locked:
		return
	# React to Player 1 throwing a punch: block or slip!
	if randf() < 0.55 and current_stamina > 20.0:
		_change_state(AIState.DEFEND)
		decision_timer = 0.45
	elif randf() < 0.25:
		ai_dodge_requested.emit(-1.0 if randf() < 0.5 else 1.0)
