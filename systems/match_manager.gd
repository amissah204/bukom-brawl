extends Node

enum MatchState { PRE_ROUND, FIGHTING, ROUND_OVER, MATCH_OVER }

@export var max_rounds: int = 3
@export var rounds_to_win: int = 2
@export var round_duration: int = 60

var current_state: MatchState = MatchState.PRE_ROUND
var current_round: int = 1
var p1_round_wins: int = 0
var p2_round_wins: int = 0

# Track latest HP so we can judge a winner if the 60s timer hits 0
var p1_current_hp: float = 100.0
var p2_current_hp: float = 100.0

func _ready() -> void:
	Events.health_changed.connect(_on_health_changed)
	Events.round_ended.connect(_on_round_ended)
	
	# Give the scene 0.5s to finish loading before starting Round 1
	await get_tree().create_timer(0.5).timeout
	begin_round(1)

func begin_round(round_num: int) -> void:
	current_round = round_num
	current_state = MatchState.PRE_ROUND
	p1_current_hp = 100.0
	p2_current_hp = 100.0
	
	# Freeze fighter controls during the intro announcement
	Events.combat_lock_changed.emit(true)
	
	# Reset both fighters' HUD bars to full
	Events.health_changed.emit(1, 100.0, 100.0)
	Events.health_changed.emit(2, 100.0, 100.0)
	Events.stamina_changed.emit(1, 100.0, 100.0)
	Events.stamina_changed.emit(2, 100.0, 100.0)
	
	Events.announcement_requested.emit("ROUND %d" % current_round, "GET READY...", 1.5)
	await get_tree().create_timer(1.5).timeout
	
	Events.announcement_requested.emit("FIGHT!", "", 0.8)
	current_state = MatchState.FIGHTING
	Events.combat_lock_changed.emit(false)
	Events.round_started.emit(current_round, round_duration)

func _on_health_changed(player_id: int, current_hp: float, _max_hp: float) -> void:
	if player_id == 1:
		p1_current_hp = current_hp
	elif player_id == 2:
		p2_current_hp = current_hp

func _on_round_ended(reason: String) -> void:
	if current_state != MatchState.FIGHTING:
		return
		
	current_state = MatchState.ROUND_OVER
	Events.combat_lock_changed.emit(true)
	
	var round_winner: int = 0
	var title_text: String = "K.O.!"
	var subtitle_text: String = ""
	
	match reason:
		"P1_KO":
			round_winner = 1
			subtitle_text = "BUKOM BOMBER TAKES THE ROUND"
		"P2_KO":
			round_winner = 2
			subtitle_text = "JAMESTOWN VIPER TAKES THE ROUND"
		"TIME_OVER":
			title_text = "TIME OVER!"
			if p1_current_hp > p2_current_hp:
				round_winner = 1
				subtitle_text = "BUKOM BOMBER WINS BY DECISION"
			elif p2_current_hp > p1_current_hp:
				round_winner = 2
				subtitle_text = "JAMESTOWN VIPER WINS BY DECISION"
			else:
				round_winner = 0
				subtitle_text = "DRAW ROUND!"
	
	if round_winner == 1:
		p1_round_wins += 1
	elif round_winner == 2:
		p2_round_wins += 1
		
	Events.announcement_requested.emit(title_text, subtitle_text, 2.5)
	await get_tree().create_timer(2.8).timeout
	
	# Check if someone won the match (First to 2 rounds)
	if p1_round_wins >= rounds_to_win:
		end_match(1)
	elif p2_round_wins >= rounds_to_win:
		end_match(2)
	elif current_round >= max_rounds:
		# Sudden death tiebreaker or overall HP winner
		var overall := 1 if p1_round_wins >= p2_round_wins else 2
		end_match(overall)
	else:
		begin_round(current_round + 1)

func end_match(winner_id: int) -> void:
	current_state = MatchState.MATCH_OVER
	var champ_name := "BUKOM BOMBER" if winner_id == 1 else "JAMESTOWN VIPER"
	Events.announcement_requested.emit("%s WINS!" % champ_name, "FINAL SCORE: %d - %d" % [p1_round_wins, p2_round_wins], 4.0)
	Events.match_ended.emit(winner_id, p1_round_wins, p2_round_wins)
