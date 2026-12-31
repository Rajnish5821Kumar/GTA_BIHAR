extends Node
## Achievements. Checked once a second; each pays a reward and shows a notice.

const Levels = preload("res://scripts/levels.gd")
## id: title, how to get it, icon, statistic, amount needed, reward
const LIST := {
	"ride": ["Pehli sawari", "Gaadi se 1 km chalo", "two_wheeler", "km", 1, 50],
	"far": ["Bihar darshan", "Kul 25 km chalo", "map", "km", 25, 400],
	"fast": ["Hawa se baat", "100 km/h ki speed", "speed", "top_speed", 100, 200],
	"job": ["Pehli kamai", "Chacha ka pehla kaam", "chat", "missions", 1, 50],
	"jobs": ["Bharosemand", "Chacha ke 5 kaam", "local_shipping", "missions", 5, 300],
	"shop": ["Naya malik", "Pehla dhandha kharido", "storefront", "shops", 1, 100],
	"shops": ["Bada businessman", "Charon dhandhe kharido", "storefront", "shops", 4, 1000],
	"rich": ["Lakhpati banne chala", "Kul Rs 10,000 kamao", "emoji_events", "earned", 10000, 500],
	"level": ["Pehla zila", "Ek zila jeeto", "flag", "districts", 1, 50],
	"levels": ["Aadha Bihar", "19 zile jeeto", "flag", "districts", 19, 800],
	"bihar": ["Bihar ka raja", "Saare 38 zile jeeto", "emoji_events", "districts", 38, 3000],
	"stars": ["Sitaron ki baarish", "60 star jama karo", "star", "stars", 60, 1000],
	"thief": ["Chor ka dushman", "3 chor pakdo", "local_police", "thieves", 3, 250],
	"six": ["Chhakka maar", "Cricket mein 10 chhakke", "sports_cricket", "sixes", 10, 300],
	"pots": ["Pakka nishana", "30 matki phodo", "gps_fixed", "pots", 30, 250],
	"tuned": ["Mistri", "3 upgrade lagao", "build", "upgrades", 3, 200],
	"style": ["Hero", "3 naye kapde ya saaman", "checkroom", "clothes", 3, 200],
	"gift": ["Roz ka saathi", "7 din lagataar tohfa lo", "card_giftcard", "gift_streak", 7, 700],
}

var _wait := 1.0


static func progress(id: String) -> float:
	match LIST[id][3]:
		"shops":
			return Game.owned.size()
		"districts":
			return Levels.won_count()
		"stars":
			return Levels.star_total()
	return float(Game.stats.get(LIST[id][3], 0.0))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	for id in LIST:
		if not Game.awards.has(id) and progress(id) >= LIST[id][4]:
			Game.awards[id] = true
			Game.add_money(LIST[id][5])
			Game.toast.emit("%s   +Rs %d" % [LIST[id][0], LIST[id][5]], LIST[id][1], LIST[id][2])
			Audio.ding()
			return  # one at a time
