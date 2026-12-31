# GTA Bihar

An open-world game set in Bihar: *gaon ke ladke se Bihar ke sabse bade businessman tak* (from village boy to Bihar's biggest businessman). Built with Godot 4.8 and GDScript.

**Status: version 0.4.0, playable.** Textured, semi-realistic graphics made to run on phones and basic laptops. Models are generated in code.

| Village | Highway |
|---|---|
| ![Village](docs/village.jpg) | ![Highway](docs/highway.jpg) |
| **Patna** | **Night** |
| ![Patna](docs/patna.jpg) | ![Night](docs/night.jpg) |

## Play

1. Install [Godot 4.8](https://godotengine.org/download) (standard version).
2. Import `project.godot` and press **F5**.

| Key | Action | Key | Action |
|---|---|---|---|
| W A S D | Move / drive | F | Enter or leave vehicle |
| Mouse | Look | V | First / third person |
| Shift | Run | L / H | Lights / horn |
| Space | Jump / handbrake | Esc | Pause |
| E | Talk / buy | M | Map; gamepads are also mapped |

Touch controls appear automatically on touchscreens.

Export presets are included for Windows, Web (Chrome) and Android 7.0 or newer. Release signing keys are not stored in this repository.

**First mission:** talk to Ramesh Chacha near your house, take his motorcycle, load milk at the dairy, and reach Gupta Ji's chai stall in Patna within 2 minutes.

## New in version 0.4.0: new look and more to do

- **New design** for every screen, inspired by Madhubani painting, with Hindi-friendly lettering and icons
- **Garage:** engine, brake and mileage upgrades, eight paints, and servicing for both vehicles
- **Clothes:** eight kurta colours, sunglasses and a pagdi
- **Map:** press M or open it in the menu; set a marker or take an auto to eight places
- **Achievements:** 18 goals with rewards, and a daily gift that grows for seven days
- **Rain** with thunder, a grey sky and slippery roads
- Speedometer with gear, petrol and condition; phone buttons appear only when they do something

| Main menu | Garage |
|---|---|
| ![Menu](docs/menu.jpg) | ![Garage](docs/garage.jpg) |
| **Map** | **Rain** |
| ![Map](docs/map.jpg) | ![Rain](docs/rain.jpg) |

## New in version 0.3.0: 38 districts, 38 levels

Open **38 Zila - Levels** in the menu. Every district of Bihar has its own small map with a loop road, welcome gate, scenery and a landmark, from the Ashoka Pillar in Vaishali to Golghar in Patna. Five unbeaten districts are open at a time; each gives up to three stars and money.

| Game | What you do |
|---|---|
| Race | Drive through every ring in time |
| Delivery | Load local goods and take them house to house |
| Careful drive | Deliver without breaking anything |
| Taxi | Pick up passengers and drop them |
| Chor pakdo | Chase the thief and stay close |
| Collect | Run and gather litchi, makhana, fish, tea and more |
| Bhainsa run | Dodge a charging buffalo |
| Cricket | Time your shots and reach the target in 12 balls |
| Nishana | Break clay pots with stones |
| Quiz | Stand on the right answer about Bihar |

Landmarks are simple models inspired by the real places.

| Levels menu | Taxi in Gopalganj |
|---|---|
| ![Levels](docs/levels.jpg) | ![Taxi](docs/taxi.jpg) |
| **Cricket in Sheohar** | **Bodh Gaya** |
| ![Cricket](docs/cricket.jpg) | ![Gaya](docs/gaya.jpg) |

## New in version 0.2.2

- Every character line is spoken in Hindi or Bihari style, with Hindi and English subtitles and lip movement
- Ramesh Chacha speaks when you walk up to him; people call out as you ride past
- Motorcycle: kick start, idle, five gears, braking, horn, and different dirt and tarmac sounds
- Village and Patna soundscapes: birds, dogs, temple bell, children, vendors, traffic, station announcements
- Volume sliders for master, dialogue, vehicles, surroundings and music
- Women in sarees and children playing in the village

## New in version 0.2.1

- Photo-based ground, road, brick, plaster and roof textures
- Rebuilt vehicles, people, cows, houses, temple and Patna buildings; windows light up at night
- Leafy trees, toddy palms, crops and grass that move in the wind; clouds and river waves
- Graphics setting in the menu: Low, Medium or High

## New in version 0.2

- **Businesses:** buy and upgrade the Chai Dukan, Sudhir Dairy, a Patna flat and the Petrol Pump; each pays you every game hour (50 seconds)
- **Saving:** automatic every 20 seconds, when pausing, and after missions or purchases; Continue and New Game in the menu
- **Traffic:** cars, autos, buses and trucks that keep left and stop for you
- **People** walking in the village and in Patna
- **Hindi voices** for characters and important messages

## From version 0.1

- Village, highway with farms and petrol pump, and a small Patna with station, Golghar, maidan and Ganga ghat
- Walking, running, jumping, stamina, health, first and third person
- One motorcycle and one SUV with fuel, damage, lights, horn and engine sound
- One repeatable mission with timer and reward
- Day and night cycle, minimap, HUD, main and pause menus

## Roadmap

- [x] **0.1** Village, basic city, motorcycle, SUV, one mission
- [x] **0.2** Save and load, buying a business and property, walking NPCs, traffic
- [x] **0.3** 38 district levels with ten kinds of game
- [x] **0.4** New interface, garage, clothes, map, achievements, rain
- [ ] **0.5** Bigger Patna, more vehicles, police, more story missions
- [ ] **0.6** Multiplayer prototype
- [ ] **0.7** Android tuning and device testing (a first APK already builds)
- [ ] **Later** Full story, more cities, festivals, 100+ missions

## Code

| File | Purpose |
|---|---|
| `scripts/main.gd` | Creates everything; day/night, refuelling, respawn |
| `scripts/game.gd` | Shared money, health and input bindings |
| `scripts/world.gd` | Builds the map |
| `scripts/player.gd`, `human.gd` | Player movement and character model |
| `scripts/vehicle.gd` | Motorcycle and SUV; add vehicles in `SPECS` |
| `scripts/mission.gd` | Mission 1 |
| `scripts/business.gd` | Businesses; add more in `LIST` |
| `scripts/traffic.gd`, `people.gd` | AI vehicles and walkers |
| `scripts/audio.gd`, `chatter.gd`, `ambience.gd` | Speech, roadside comments, surroundings |
| `scripts/districts.gd`, `arena.gd`, `levels.gd` | District list, district maps and the ten games |
| `scripts/ui.gd`, `menu.gd`, `gauge.gd`, `bigmap.gd` | Visual style, menu pages, speedometer, full map |
| `scripts/shop.gd`, `awards.gd`, `weather.gd` | Garage and clothes, achievements, rain |
| `scripts/hud.gd`, `minimap.gd`, `touch.gd` | Interface |

Tests: `GODOT=/path/to/godot tests/run.sh`

## Credits

Ground, road, wall, roof and bark textures are based on [ambientCG](https://ambientcg.com) materials (CC0). The other textures were made for this game.

Character voices are AI-generated Hindi speech made with [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (Apache 2.0). Recorded sound effects are CC0; see [audio/CREDITS.md](audio/CREDITS.md). Text uses [Baloo 2](https://github.com/EkType/Baloo2) (SIL Open Font License, `fonts/OFL-Baloo2.txt`) and icons are from [Material Icons](https://github.com/google/material-design-icons) (Apache 2.0).

## Name

"GTA" is a trademark of Take-Two Interactive. This is an unofficial fan project with no connection to them. The game needs its own name before any store release.
