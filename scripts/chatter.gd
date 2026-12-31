extends Node
## People near the player call out: road-safety comments, greetings and near-miss shouts.

const RIDE := {"road_1": false, "road_2": false, "road_3": false, "road_4": true, "road_5": false, "road_6": true}
const CLOSE := {"near_1": false, "near_2": true}
const GREET := {"hello_1": false, "hello_2": false, "hello_3": true}
const TEXT := {
	"road_1": "अरे बाबू! कहाँ चला रहे हो? सड़क देखकर चलाओ!\n(Where are you driving? Watch the road!)",
	"road_2": "का हो बाबू, धीरे चलाओ! आगे मोड़ है!\n(Go slow! There's a turn ahead!)",
	"road_3": "अरे भाई, रास्ता देखकर गाड़ी चलाओ!\n(Brother, look where you're driving!)",
	"road_4": "बाबू, आगे बाजार है, संभल के जाना!\n(There's a market ahead, go carefully!)",
	"road_5": "बाप रे बाप! कितना तेज चला रहा है!\n(My goodness, he's driving so fast!)",
	"road_6": "ए बाबू! हॉर्न बजा के चलाओ!\n(Use your horn!)",
	"near_1": "अरे! मार दोगे क्या?\n(Hey! Are you trying to kill me?)",
	"near_2": "हे भगवान! बच गए!\n(Oh God! That was close!)",
	"hello_1": "प्रणाम बबुआ! सब ठीक बा?\n(Greetings! Is everything well?)",
	"hello_2": "का हाल बा भइया?\n(How are you, brother?)",
	"hello_3": "राम राम बाबू!\n(Ram Ram!)",
}

var player: CharacterBody3D
var people: Node3D
var _wait := 2.0
var _tick := 0.0
var _recent: Array[String] = []


func _physics_process(delta: float) -> void:
	_wait -= delta
	_tick -= delta
	if _tick > 0.0 or _wait > 0.0 or Audio.is_speaking():
		return
	_tick = 0.2
	var v: CharacterBody3D = player.vehicle
	var fast: float = v.velocity.length() if v else 0.0
	var reach := 17.0 if fast > 3.0 else 3.6
	if v and fast <= 3.0:
		return
	var who: Dictionary = {}
	for w in people.walkers:
		var d: float = w.node.global_position.distance_to(player.global_position)
		if d < reach:
			reach = d
			who = w
	if who.is_empty():
		return
	var lines := GREET
	if v:
		lines = CLOSE if reach < 4.0 and fast > 8.0 else RIDE
	var title := _choose(lines, who.female)
	if title == "":
		return
	Game.say(TEXT[title], 2.0, title, who.node, false)
	_wait = randf_range(4.0, 7.0) if v else randf_range(10.0, 16.0)


## Picks a line for this voice that has not been heard lately.
func _choose(lines: Dictionary, female: bool) -> String:
	var fresh: Array[String] = []
	var any: Array[String] = []
	for title in lines:
		if lines[title] == female:
			any.append(title)
			if title not in _recent:
				fresh.append(title)
	if any.is_empty():
		return ""
	var title: String = fresh[0] if not fresh.is_empty() else any.pick_random()
	_recent.erase(title)
	_recent.append(title)
	if _recent.size() > 6:
		_recent.pop_front()
	return title
