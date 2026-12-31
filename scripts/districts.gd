extends RefCounted
## The 38 districts of Bihar, one level each, ordered as a journey that ends in Patna.
## Columns: id, English, Hindi, game, landmark model, landmark name, scenery, vehicle, hour, item

const KINDS := {
	"race": "Race", "delivery": "Delivery", "collect": "Collect", "taxi": "Taxi", "fragile": "Careful drive",
	"chase": "Chor pakdo", "bull": "Bhainsa run", "cricket": "Cricket", "target": "Nishana", "quiz": "Quiz",
}
const LIST := [
	["vaishali", "Vaishali", "वैशाली", "delivery", "pillar", "Ashoka Pillar, Kolhua", "fields", "bike", 8.0, "kele (bananas)"],
	["muzaffarpur", "Muzaffarpur", "मुज़फ़्फ़रपुर", "collect", "orchard", "Shahi Litchi Bagan", "forest", "", 9.0, "litchi"],
	["saran", "Saran", "सारण", "bull", "mela", "Sonepur Mela", "fields", "", 16.0, ""],
	["siwan", "Siwan", "सिवान", "quiz", "palace", "Dr Rajendra Prasad House, Ziradei", "fields", "", 10.0, ""],
	["gopalganj", "Gopalganj", "गोपालगंज", "taxi", "temple", "Thawe Mandir", "fields", "suv", 7.0, ""],
	["west_champaran", "West Champaran", "पश्चिम चंपारण", "race", "pillar", "Lauriya Nandangarh Pillar", "forest", "bike", 9.0, ""],
	["east_champaran", "East Champaran", "पूर्वी चंपारण", "target", "stupa", "Kesariya Stupa", "fields", "", 11.0, ""],
	["sheohar", "Sheohar", "शिवहर", "cricket", "temple", "Deokuli Dham", "fields", "", 15.0, ""],
	["sitamarhi", "Sitamarhi", "सीतामढ़ी", "fragile", "temple", "Janaki Mandir", "fields", "bike", 8.0, "mitti ke diye"],
	["madhubani", "Madhubani", "मधुबनी", "delivery", "palace", "Madhubani Painting Centre", "ponds", "bike", 10.0, "paintings"],
	["darbhanga", "Darbhanga", "दरभंगा", "collect", "fort", "Darbhanga Raj Fort", "ponds", "", 9.0, "makhana"],
	["samastipur", "Samastipur", "समस्तीपुर", "cricket", "palace", "Pusa Agricultural University", "fields", "", 16.0, ""],
	["begusarai", "Begusarai", "बेगूसराय", "race", "factory", "Barauni Refinery", "city", "suv", 17.0, ""],
	["khagaria", "Khagaria", "खगड़िया", "collect", "temple", "Katyayani Sthan", "river", "", 8.0, "machhli (fish)"],
	["saharsa", "Saharsa", "सहरसा", "bull", "temple", "Ugratara Sthan, Mahishi", "river", "", 10.0, ""],
	["supaul", "Supaul", "सुपौल", "fragile", "barrage", "Kosi Barrage", "river", "bike", 11.0, "mitti ke ghade"],
	["madhepura", "Madhepura", "मधेपुरा", "chase", "temple", "Singheshwar Sthan", "river", "bike", 15.0, ""],
	["araria", "Araria", "अररिया", "delivery", "palace", "Renu Gaon, Aurahi Hingna", "fields", "bike", 9.0, "patsan (jute)"],
	["kishanganj", "Kishanganj", "किशनगंज", "collect", "orchard", "Chai Bagan", "tea", "", 7.0, "chai patti"],
	["purnia", "Purnia", "पूर्णिया", "race", "temple", "Puran Devi Mandir", "forest", "bike", 16.0, ""],
	["katihar", "Katihar", "कटिहार", "taxi", "train", "Katihar Junction", "city", "suv", 17.3, ""],
	["bhagalpur", "Bhagalpur", "भागलपुर", "chase", "ruins", "Vikramshila Ruins", "river", "bike", 10.0, ""],
	["banka", "Banka", "बांका", "race", "hill", "Mandar Hill", "hills", "bike", 8.0, ""],
	["munger", "Munger", "मुंगेर", "target", "fort", "Munger Fort", "river", "", 14.0, ""],
	["lakhisarai", "Lakhisarai", "लखीसराय", "bull", "temple", "Ashok Dham", "hills", "", 9.0, ""],
	["sheikhpura", "Sheikhpura", "शेखपुरा", "fragile", "hill", "Girihinda Pahad", "hills", "suv", 12.0, "sheesha (glass)"],
	["jamui", "Jamui", "जमुई", "chase", "hill", "Simultala Hills", "hills", "bike", 17.2, ""],
	["nawada", "Nawada", "नवादा", "race", "waterfall", "Kakolat Waterfall", "hills", "bike", 10.0, ""],
	["nalanda", "Nalanda", "नालंदा", "quiz", "ruins", "Nalanda Mahavihara", "fields", "", 9.0, ""],
	["gaya", "Gaya", "गया", "taxi", "bodhi", "Mahabodhi Mandir, Bodh Gaya", "hills", "suv", 7.0, ""],
	["jehanabad", "Jehanabad", "जहानाबाद", "target", "cave", "Barabar Caves", "hills", "", 11.0, ""],
	["arwal", "Arwal", "अरवल", "cricket", "barrage", "Son Canal", "river", "", 16.0, ""],
	["aurangabad", "Aurangabad", "औरंगाबाद", "collect", "temple", "Deo Surya Mandir", "fields", "", 6.8, "Chhath ke phal"],
	["rohtas", "Rohtas", "रोहतास", "delivery", "tomb", "Sher Shah Suri Tomb, Sasaram", "hills", "suv", 9.0, "chawal (rice)"],
	["kaimur", "Kaimur", "कैमूर", "race", "hill", "Mundeshwari Dham", "hills", "suv", 15.0, ""],
	["buxar", "Buxar", "बक्सर", "cricket", "fort", "Buxar Fort", "river", "", 17.0, ""],
	["bhojpur", "Bhojpur", "भोजपुर", "quiz", "fort", "Veer Kunwar Singh Fort, Jagdishpur", "fields", "", 14.0, ""],
	["patna", "Patna", "पटना", "race", "golghar", "Golghar", "city", "suv", 17.7, ""],
]
## Question, right answer, two wrong answers.
const QUIZ := [
	["Bihar ki rajdhani?", "Patna", "Gaya", "Ranchi"],
	["Bharat ke pehle Rashtrapati Dr Rajendra Prasad kis zile se the?", "Siwan", "Patna", "Buxar"],
	["Chhath mein kiski puja hoti hai?", "Surya", "Chandra", "Ganga"],
	["Shahi litchi kahan ki mashhoor hai?", "Muzaffarpur", "Munger", "Arwal"],
	["Bihar mein kitne zile hain?", "38", "28", "48"],
	["Nalanda kis liye prasiddh hai?", "Prachin university", "Coal mine", "Port"],
	["Buddha ko gyan kahan mila?", "Bodh Gaya", "Patna", "Purnia"],
	["Patna ka purana naam?", "Pataliputra", "Mithila", "Anga"],
	["'Bihar ka shok' kis nadi ko kehte hain?", "Kosi", "Son", "Phalgu"],
	["Guru Gobind Singh ji ka janm kahan hua?", "Patna", "Gaya", "Rohtas"],
	["Veer Kunwar Singh ka gaon?", "Jagdishpur", "Rajgir", "Raxaul"],
	["Gandhi ji ka 1917 ka satyagraha?", "Champaran", "Bhagalpur", "Jamui"],
	["Sher Shah Suri ka maqbara kahan hai?", "Sasaram", "Siwan", "Supaul"],
	["Bihar, Bengal se alag kab hua?", "1912", "1947", "2000"],
	["'Silk City' kaun sa shahar hai?", "Bhagalpur", "Arrah", "Chhapra"],
]


static func info(index: int) -> Dictionary:
	var r: Array = LIST[index]
	return {"id": r[0], "name": r[1], "hindi": r[2], "game": r[3], "landmark": r[4], "place": r[5],
		"scenery": r[6], "vehicle": r[7], "hour": r[8], "item": r[9], "hard": index / 37.0}
