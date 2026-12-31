extends Node3D
## Village and Patna soundscape. Beds fade by area; the rest are 3D sounds at real places.

var player: CharacterBody3D
var main: Node3D
var city := 0.0  # 0 in the countryside, 1 in Patna
var played := {}  # how often each sound has started (used by the tests)
var _beds := {}
var _loops: Array[AudioStreamPlayer3D] = []
var _spots: Array[Dictionary] = []


func _ready() -> void:
	for bed in ["wind_1", "city_traffic"]:
		var p := AudioStreamPlayer.new()
		p.stream = Audio.sfx(bed, true)
		p.bus = "Ambience"
		p.volume_db = -60.0
		add_child(p)
		_beds[bed] = p
	for at in [Vector3(28, 1.5, -9), Vector3(-80, 1.5, -9)]:
		_loop("crowd_village", at, 45.0, 0.0)
	for at in [Vector3(775, 1.5, -11), Vector3(685, 1.5, 12), Vector3(865, 1.5, -12), Vector3(955, 2, -20)]:
		_loop("crowd_market", at, 60.0, 2.0)
	_loop("tractor", Vector3(150, 1, 25), 90.0, 0.0)
	_spot(["temple_bell"], Vector3(16, 4, 18), 110.0, 22.0, 45.0)
	_spot(["dog_1", "dog_2"], Vector3(-46, 0.5, 30), 80.0, 14.0, 35.0)
	_spot(["dog_3", "dog_1"], Vector3(70, 0.5, -34), 80.0, 18.0, 40.0)
	_spot(["cow_1"], Vector3(-48, 1, 12), 60.0, 25.0, 55.0)
	_spot(["rooster_1"], Vector3(-30, 1, -26), 100.0, 20.0, 45.0, "morning")
	_spot(["birds_1", "birds_2", "birds_3"], Vector3.ZERO, 60.0, 5.0, 13.0, "birds")
	_spot(["cycle_bell"], Vector3(30, 1, 5), 55.0, 16.0, 40.0)
	_spot(["carhorn_1", "horn_bus", "horn_truck"], Vector3(150, 1, 0), 220.0, 20.0, 45.0)
	_spot(["kid_1", "laugh_1", "kid_2", "kid_3"], Vector3(28, 1, 37), 55.0, 4.0, 9.0, "day")
	_spot(["vendor_2"], Vector3(28, 1.6, -9), 45.0, 14.0, 28.0, "day")
	_spot(["vendor_1", "vendor_3", "vendor_2"], Vector3(775, 1.6, -9), 55.0, 9.0, 20.0, "day")
	_spot(["auto_1", "horn_auto"], Vector3(905, 1.5, -9), 65.0, 10.0, 22.0)
	_spot(["chime"], Vector3(955, 7, -25), 170.0, 30.0, 55.0, "station")
	_spot(["train_1"], Vector3(955, 3, -60), 200.0, 35.0, 70.0)
	_spot(["hammer", "drill", "hammer"], Vector3(700, 8, 60), 130.0, 6.0, 14.0, "day")


func _loop(title: String, at: Vector3, reach: float, db: float) -> void:
	var p := Audio.emitter(self, Audio.sfx(title, true), "Ambience", reach, db, 8.0)
	p.position = at
	_loops.append(p)


func _spot(sounds: Array, at: Vector3, reach: float, least: float, most: float, when := "") -> void:
	var p := Audio.emitter(self, null, "Ambience", reach, 2.0, 12.0)
	p.position = at
	_spots.append({"player": p, "sounds": sounds, "least": least, "most": most, "when": when, "reach": reach, "next": randf_range(1.0, least), "turn": 0})


func _physics_process(delta: float) -> void:
	var here := player.global_position
	city = move_toward(city, smoothstep(560.0, 660.0, here.x), delta)
	_beds["wind_1"].volume_db = linear_to_db(maxf(0.0005, 0.35 * (1.0 - city)))
	_beds["city_traffic"].volume_db = linear_to_db(maxf(0.0005, 0.8 * city))
	_run_bed(_beds["wind_1"], city < 0.99)
	_run_bed(_beds["city_traffic"], city > 0.01)
	for p in _loops:
		Audio.keep_loop(p, here)
	var day: bool = main.hour > 5.5 and main.hour < 20.0
	for s in _spots:
		s.next -= delta
		if s.next > 0.0:
			continue
		s.next = randf_range(s.least, s.most)
		var p: AudioStreamPlayer3D = s.player
		match s.when:
			"morning":
				if main.hour < 5.0 or main.hour > 10.0:
					continue
			"day":
				if not day:
					continue
			"birds":
				if not day or city > 0.6:
					continue
				p.position = here + Vector3(randf_range(-16, 16), 5, randf_range(-16, 16))
		if p.position.distance_to(here) > s.reach:
			continue
		var title: String = s.sounds[s.turn % s.sounds.size()]
		s.turn += 1
		var is_voice := ResourceLoader.exists("res://audio/voice/%s.wav" % title)
		if is_voice and Audio.is_speaking():
			continue  # never talk over a conversation
		p.stream = Audio.voice(title) if is_voice else Audio.sfx(title)
		p.play()
		s.next += p.stream.get_length() + (9.0 if s.when == "station" else 0.0)
		played[title] = played.get(title, 0) + 1
		if s.when == "station":
			_announce(p)


func _run_bed(p: AudioStreamPlayer, on: bool) -> void:
	if p.playing != on:
		p.playing = on


func _announce(p: AudioStreamPlayer3D) -> void:
	await p.finished
	p.stream = Audio.voice("station")
	p.play()
	played["station"] = played.get("station", 0) + 1
