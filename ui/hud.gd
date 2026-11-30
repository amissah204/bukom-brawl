extends Control

@export var round_duration: int = 60
var time_remaining: int

@onready var p1_health: ProgressBar = $TopMargin/MainRow/P1Container/P1HealthBar
@onready var p1_stamina: ProgressBar = $TopMargin/MainRow/P1Container/P1StaminaBar
@onready var p2_health: ProgressBar = $TopMargin/MainRow/P2Container/P2HealthBar
@onready var p2_stamina: ProgressBar = $TopMargin/MainRow/P2Container/P2StaminaBar

@onready var timer_label: Label = $TopMargin/MainRow/CenterBox/TimerLabel
@onready var round_timer: Timer = $RoundTimer
@onready var crowd_hype_bar: ProgressBar = $BottomMargin/HypeBox/CrowdHypeBar

func _ready() -> void:
	Events.health_changed.connect(_on_health_changed)
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.crowd_hype_changed.connect(_on_crowd_hype_changed)
	round_timer.timeout.connect(_on_round_timer_timeout)
	
	start_round(round_duration)

func start_round(duration: int) -> void:
	time_remaining = duration
	timer_label.text = str(time_remaining)
	timer_label.modulate = Color.WHITE
	round_timer.start()

func _on_round_timer_timeout() -> void:
	time_remaining -= 1
	timer_label.text = str(time_remaining)
	Events.round_timer_updated.emit(time_remaining)
	
	if time_remaining <= 10:
		timer_label.modulate = Color(0.95, 0.25, 0.25)
		
	if time_remaining <= 0:
		round_timer.stop()
		Events.round_ended.emit("TIME_OVER")

func _on_health_changed(player_id: int, current_hp: float, max_hp: float) -> void:
	var target_bar: ProgressBar = p1_health if player_id == 1 else p2_health
	target_bar.max_value = max_hp
	
	var tween := create_tween()
	tween.tween_property(target_bar, "value", current_hp, 0.15).set_trans(Tween.TRANS_SINE)
	
	if current_hp <= 0.0:
		round_timer.stop()
		var winner := "P2_KO" if player_id == 1 else "P1_KO"
		Events.round_ended.emit(winner)

func _on_stamina_changed(player_id: int, current_stamina: float, max_stamina: float) -> void:
	var target_bar: ProgressBar = p1_stamina if player_id == 1 else p2_stamina
	target_bar.max_value = max_stamina
	target_bar.value = current_stamina

func _on_crowd_hype_changed(current_hype: float, max_hype: float) -> void:
	crowd_hype_bar.max_value = max_hype
	var tween := create_tween()
	tween.tween_property(crowd_hype_bar, "value", current_hype, 0.2)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		var simulated_hp := maxf(0.0, p2_health.value - 15.0)
		Events.health_changed.emit(2, simulated_hp, 100.0)
		Events.stamina_changed.emit(1, maxf(0.0, p1_stamina.value - 20.0), 100.0)
		Events.crowd_hype_changed.emit(minf(100.0, crowd_hype_bar.value + 12.0), 100.0)
