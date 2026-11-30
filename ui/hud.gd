extends Control

@onready var p1_health: ProgressBar = $TopMargin/MainRow/P1Container/P1HealthBar
@onready var p1_stamina: ProgressBar = $TopMargin/MainRow/P1Container/P1StaminaBar
@onready var p2_health: ProgressBar = $TopMargin/MainRow/P2Container/P2HealthBar
@onready var p2_stamina: ProgressBar = $TopMargin/MainRow/P2Container/P2StaminaBar

@onready var round_label: Label = $TopMargin/MainRow/CenterBox/RoundLabel
@onready var timer_label: Label = $TopMargin/MainRow/CenterBox/TimerLabel
@onready var round_timer: Timer = $RoundTimer
@onready var crowd_hype_bar: ProgressBar = $BottomMargin/HypeBox/CrowdHypeBar

@onready var banner_box: VBoxContainer = $BannerBox
@onready var banner_title: Label = $BannerBox/BannerTitle
@onready var banner_subtitle: Label = $BannerBox/BannerSubtitle

var combat_locked: bool = true

func _ready() -> void:
	banner_box.visible = false
	
	# Combat & Match Signals
	Events.health_changed.connect(_on_health_changed)
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.crowd_hype_changed.connect(_on_crowd_hype_changed)
	Events.round_started.connect(_on_round_started)
	Events.combat_lock_changed.connect(_on_combat_lock_changed)
	Events.announcement_requested.connect(_on_announcement_requested)
	
	round_timer.timeout.connect(_on_round_timer_timeout)

func _on_round_started(round_number: int, duration: int) -> void:
	round_label.text = "ROUND %d" % round_number
	timer_label.text = str(duration)
	timer_label.modulate = Color.WHITE
	round_timer.set_meta("time_left", duration)
	round_timer.start()

func _on_combat_lock_changed(is_locked: bool) -> void:
	combat_locked = is_locked

func _on_announcement_requested(title: String, subtitle: String, duration: float) -> void:
	banner_title.text = title
	banner_subtitle.text = subtitle
	banner_subtitle.visible = subtitle != ""
	banner_box.visible = true
	banner_box.modulate.a = 1.0
	
	await get_tree().create_timer(duration).timeout
	var tween := create_tween()
	tween.tween_property(banner_box, "modulate:a", 0.0, 0.25)
	await tween.finished
	banner_box.visible = false

func _on_round_timer_timeout() -> void:
	var time_remaining: int = round_timer.get_meta("time_left", 60) - 1
	round_timer.set_meta("time_left", time_remaining)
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
	
	if current_hp <= 0.0 and not combat_locked:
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

# Press Spacebar during FIGHT to simulate P1 knocking down P2 across rounds!
func _unhandled_input(event: InputEvent) -> void:
	if combat_locked:
		return
	if event.is_action_pressed("ui_accept"):
		var simulated_hp := maxf(0.0, p2_health.value - 35.0)
		Events.health_changed.emit(2, simulated_hp, 100.0)
		Events.stamina_changed.emit(1, maxf(0.0, p1_stamina.value - 15.0), 100.0)
		Events.crowd_hype_changed.emit(minf(100.0, crowd_hype_bar.value + 15.0), 100.0)
