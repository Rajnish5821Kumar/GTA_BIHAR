extends Node3D
## Mission 1: "Pehli Kamai" (First Earnings). Repeatable afterwards as a milk run.

const Kit = preload("res://scripts/kit.gd")
const World = preload("res://scripts/world.gd")
const TIME_LIMIT := 120.0
const FIRST_REWARD := 500
const REPEAT_REWARD := 200

enum Step { TALK, BIKE, PICKUP, DELIVER, DONE }

var player: CharacterBody3D
var bike: CharacterBody3D
var chacha: Node3D
var step := Step.TALK
var time_left := 0.0
var completed := 0
var _marker: Node3D


func _ready() -> void:
	_marker = Node3D.new()
	add_child(_marker)
	var glow := Kit.mat(Color(1.0, 0.8, 0.1, 0.35), 1.0, 0.0, 0.8)
	Kit.cyl(_marker, 2.2, 2.2, 2.4, Vector3(0, 1.2, 0), glow).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func target() -> Vector3:
	match step:
		Step.TALK, Step.DONE:
			return World.CHACHA
		Step.BIKE:
			return bike.global_position
		Step.PICKUP:
			return World.DAIRY
	return World.CHAI_SHOP


func objective() -> String:
	match step:
		Step.TALK:
			return "Ramesh Chacha se baat karo  (Talk to Ramesh Chacha)"
		Step.BIKE:
			return "Motorcycle par baitho  (Get on the motorcycle)"
		Step.PICKUP:
			return "Dairy se doodh uthao, bike rok kar  (Stop at the dairy to load milk)"
		Step.DELIVER:
			return "Patna mein Gupta Ji ko doodh pahunchao  (Deliver to Gupta Ji)   %d s" % ceili(time_left)
	return "Free roam. Chacha ke paas aur kaam hai  (Chacha has more work)"


func can_talk() -> bool:
	return (step == Step.TALK or step == Step.DONE) and player.vehicle == null \
		and player.global_position.distance_to(World.CHACHA) < 3.2


func talk() -> void:
	if not can_talk():
		return
	if completed == 0:
		Game.say("Chacha: Ka ho babua! Patna mein Gupta Ji ke doodh chaahi. Hamaar motorcycle le ja, paisa mili.\n(Gupta Ji in Patna needs milk. Take my motorcycle, you'll be paid.)", 8.0, "chacha_job")
	else:
		Game.say("Chacha: Phir se doodh pahuncha da, babua!\n(Do another milk run!)", 5.0, "chacha_again")
	step = Step.BIKE
	# If the bike was left far away, bring it back for the job.
	if bike.global_position.distance_to(World.CHACHA) > 60.0:
		bike.park_at(World.BIKE_SPOT, -PI / 2)


func _physics_process(delta: float) -> void:
	_animate_chacha(delta)
	_marker.global_position = target()
	_marker.visible = step == Step.PICKUP or step == Step.DELIVER
	match step:
		Step.BIKE:
			if player.vehicle == bike:
				step = Step.PICKUP
		Step.PICKUP:
			if _bike_stopped_at(World.DAIRY):
				step = Step.DELIVER
				time_left = TIME_LIMIT
				bike.cargo.visible = true
				Game.say("Doodh load ho gaya! Highway se seedha Patna.\n(Milk loaded! Straight down the highway to Patna.)", 5.0, "dairy_loaded")
		Step.DELIVER:
			time_left -= delta
			if _bike_stopped_at(World.CHAI_SHOP):
				_finish()
			elif time_left <= 0.0:
				fail("Doodh phat gaya! Dairy se phir le aao.\n(The milk spoiled! Collect more from the dairy.)", "milk_spoiled")


## Chacha turns to the player and moves his hands while his voice plays.
func _animate_chacha(delta: float) -> void:
	var talking: bool = Game.voice.playing and Game.voice.stream in [Game.VOICES.chacha_job, Game.VOICES.chacha_again]
	var smooth := 1.0 - exp(-8.0 * delta)
	var wave := 0.0
	if talking:
		var to := player.global_position - chacha.global_position
		chacha.rotation.y = lerp_angle(chacha.rotation.y, atan2(-to.x, -to.z), smooth)
		wave = 0.9 + sin(Time.get_ticks_msec() * 0.007) * 0.35
	chacha.arms[1].rotation.x = lerpf(chacha.arms[1].rotation.x, wave, smooth)


func fail(reason: String, line := "") -> void:
	if step == Step.DELIVER:
		step = Step.PICKUP
		bike.cargo.visible = false
		Game.say(reason, 5.0, line)


func _finish() -> void:
	step = Step.DONE
	bike.cargo.visible = false
	var reward := FIRST_REWARD if completed == 0 else REPEAT_REWARD
	completed += 1
	Game.add_money(reward)
	Game.save_wanted.emit()
	Game.say("MISSION PASSED   +Rs %d\nGupta Ji: Bahut badhiya! Saamne khadi gaadi bhi chala ke dekho.\n(Well done! Try the SUV parked nearby.)" % reward, 8.0, "gupta_thanks")


func _bike_stopped_at(place: Vector3) -> bool:
	return player.vehicle == bike and bike.velocity.length() < 2.0 \
		and bike.global_position.distance_to(place) < 5.0
