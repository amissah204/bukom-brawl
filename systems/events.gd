extends Node

# Combat & Fighter Signals
signal health_changed(player_id: int, current_hp: float, max_hp: float)
signal stamina_changed(player_id: int, current_stamina: float, max_stamina: float)
signal crowd_hype_changed(current_hype: float, max_hype: float)

# Match Flow Signals
signal round_timer_updated(seconds_left: int)
signal round_ended(reason: String)
