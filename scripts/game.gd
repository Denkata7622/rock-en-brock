extends Node
# THe whole game logic
# has all the "state" logc + timers and room progression

signal room_changed
signal game_over
signal game_won
signal hit_taken(amount)

const ROOM_COUNT := 4
const MAX_HP := 3
const MAX_STAMINA := 40.0
const REGEN := 6.0          # stamina recovery (per second)
const REGEN_DELAY := 0.8    # time before recovery starts
const DIAL_LOCK := 5.0 	# "Exhaustion" effect  
const MAX_DIAL := 11

var room := 0
var hp := MAX_HP
var stamina := MAX_STAMINA
var dial := 1
var has_key := false
var exhausted := 0.0
var running := true
var _idle := 99.0


func _ready() -> void:
	reset()
	
	
# heals the player, removes exhaustion effect, recovers all stamina
func prep_player() -> void:
	hp = MAX_HP
	stamina = MAX_STAMINA
	has_key = false
	exhausted = 0.0
	dial = 1


# (re)start a level
func reset() -> void:
	room = 0
	prep_player()
	running = true
	_idle = 99.0


# per-frame call
func _process(delta: float) -> void:
	if not running:
		return
		
	if exhausted > 0.0:
		exhausted = exhausted - delta
		if exhausted < 0:
			exhausted = 0
		return
		
	_idle += delta
	
	if _idle >= REGEN_DELAY and stamina < MAX_STAMINA:
		stamina = stamina + REGEN * delta
		if stamina > MAX_STAMINA:
			stamina = MAX_STAMINA


#########################
# Info Calls #
#########################

func max_hp() -> int:
	return MAX_HP

func max_stamina() -> float:
	return MAX_STAMINA

func max_dial() -> int:
	return MAX_DIAL

func dial_lock_time() -> float:
	return DIAL_LOCK

func is_full_hp() -> bool:
	if hp == MAX_HP:
		return true
	else:
		return false 


####################### 
# health #
#######################

# deal damage to the player (used by Enemy)
func damage_player(damageDealt: int) -> void:
	if hp <= 0 or not running:
		return
		
	hp = hp - damageDealt
	if hp < 0:
		hp = 0
		
	hit_taken.emit(damageDealt)
	if hp <= 0:
		running = false # fixes a bug with running
		game_over.emit()

# Heal the player (from health bottles)
func heal(damageHealed: int) -> void:
	hp = hp + damageHealed
	if hp > MAX_HP:
		hp = MAX_HP


####################
# Power Dial #
####################
func dial_damage() -> int:
	return dial

# 2 stamina per 1 damage
func dial_cost() -> int:
	return 2 * dial

# ups dial by 1 (circles from 1 to 11)
func crank() -> void:
	dial = dial + 1
	if dial > MAX_DIAL:
		dial = 1

# charge stamina for actions
func trySpend(staminaCost: int) -> void:
	if stamina >= staminaCost:
		stamina = stamina - staminaCost
	else:
		# Do nothing
		return
		
	if stamina < 0:
		stamina = 0;
	_idle = 0.0
	

###################
# Room Logic #
###################

# loads next room
func next_room() -> void:
	room += 1
	if room >= ROOM_COUNT:
		running = false
		game_won.emit()
		return
	
	prep_player()
	room_changed.emit()
	

# restarts the room (done with X or by Death)
func restart_room() -> void:
	if room >= ROOM_COUNT:
		reset()
	else:
		prep_player()
		running = true
	room_changed.emit()
