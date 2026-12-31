# GTA Bihar

An open-world game set in Bihar: *gaon ke ladke se Bihar ke sabse bade businessman tak* (from village boy to Bihar's biggest businessman). Built with Godot 4.8 and GDScript.

**Status: version 0.2, playable.** Stylised low-poly graphics. Every model and sound effect is generated in code.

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
| E | Talk / buy | | Gamepads are also mapped |

Touch controls appear automatically on touchscreens.

Export presets are included for Windows, Web (Chrome) and Android 7.0 or newer. Release signing keys are not stored in this repository.

**First mission:** talk to Ramesh Chacha near your house, take his motorcycle, load milk at the dairy, and reach Gupta Ji's chai stall in Patna within 2 minutes.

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
- [ ] **0.3** Bigger Patna, more vehicles, police, more missions, business management
- [ ] **0.4** Multiplayer prototype
- [ ] **0.5** Android tuning and device testing (a first APK already builds)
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
| `scripts/hud.gd`, `minimap.gd`, `touch.gd` | Interface |

Tests: `GODOT=/path/to/godot tests/run.sh`

## Credits

Character voices are synthetic Hindi speech made with [Piper](https://github.com/OHF-Voice/piper1-gpl) and its `hi_IN-rasa_male` voice, trained on the [AI4Bharat Rasa](https://huggingface.co/datasets/ai4bharat/Rasa) dataset ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Pitch, speed and volume were adjusted.

## Name

"GTA" is a trademark of Take-Two Interactive. This is an unofficial fan project with no connection to them. The game needs its own name before any store release.
