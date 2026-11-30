extends Node

# Combat & Fighter Signals (Emitted by Edward's fighter scripts)
signal health_changed(player_id: int, current_hp: float, max_hp: float)
signal stamina_changed(player_id: int, current_stamina: float, max_stamina: float)
signal crowd_hype_changed(current_hype: float, max_hype: float)
signal fighter_attack_started(attacker_id: int, attack_type: String)

# Round & Timer Signals (Emitted by HUD / MatchManager)
signal round_timer_updated(seconds_left: int)
signal round_ended(reason: String) # "P1_KO", "P2_KO", or "TIME_OVER"

# Match Flow Commands (Emitted by MatchManager -> Listened to by HUD & Fighters)
signal round_started(round_number: int, duration: int)
signal combat_lock_changed(is_locked: bool)
signal announcement_requested(title: String, subtitle: String, duration: float)
signal match_ended(winner_id: int, p1_rounds: int, p2_rounds: int)
