class_name RunStats
extends RefCounted

var score := 0
var time := 0.0
var orbs := 0
var kills := 0
var max_length := 0
var max_combo := 0
var powerups_used := 0
var shifts_survived := 0
var bosses_defeated := 0
var shield_used := false
var deaths := 0
var revives := 0
## {skill id: times used} this run, and the skills that levelled up because of it.
var skill_uses: Dictionary = {}
var skill_levelups: Array[Dictionary] = []
var dna_gained := 0
var dna_unlocked := false
var victory := false
var mode_id := ""
var tier := 1
var coins := 0
var bonus_coins := 0
var xp := 0
var new_best := false
var leveled_up := 0


func mission_values() -> Dictionary:
	return {
		"orbs": orbs, "kills": kills, "time": time, "length": max_length, "combo": max_combo,
		"score": score, "powerups": powerups_used, "shifts": shifts_survived, "bosses": bosses_defeated,
		"no_shield_time": 0.0 if shield_used else time,
	}
