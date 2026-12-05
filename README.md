# Lunaria

![Lunaria and the Graybone Warden](artwork/lunaria-cover.png)

A third-person sword-and-shield duel in Godot. Approach the Graybone Warden, read the axe wind-up, and turn a well-timed defense into a counterattack.

**[Play in your browser](https://eric-schecter.github.io/lunaria/)** · Desktop keyboard and mouse. Click the cover once loading finishes.

![Lunaria sidesteps a leaping cleave, counters with sword and shield, and trades ranged skills with the Warden](docs/combat.gif)

## How to Play

- **WASD** to move. **Tab** locks onto the Warden or returns to free aim.
- **J** to slash. Tap again to continue the combo. Hold and release **J** to send a charged Moon Arc across the floor.
- **K** to guard. Time the block and tap **J** at the gold prompt for Moon Counter.
- **Direction + Space** to dodge. Evade sideways just before a hit and tap **J** at the violet prompt for Star Step.
- Guarding, dodging and skills spend stamina. Leave enough to escape the next red warning area.
- Approach the Warden to start the first duel. After a victory, choose a higher tier. Retries and subsequent rounds start at the arena entrance with combat active.

## Run Locally

Open `project.godot` in Godot 4.7.2 and press **F6** on `boss_arena.tscn`, or run `godot --path .`. For automatic successive rounds, run `godot --path . endless_arena.tscn`.

With matching Web export templates, FFmpeg and Python 3 installed, run `./tools/export_web.sh`, then `python3 -m http.server 8080 --directory build/web` and open [localhost:8080](http://localhost:8080/).

## Asset Credits

- **Skeleton warrior and axe** by Kay Lousberg, CC0. [KayKit Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0) · [Bundled notice](assets/kaykit/LICENSE.txt)
- **Universal Animation Library and UAL2** by Quaternius, CC0. Locomotion and combat clips were retargeted to Lunaria. [Locomotion source and edits](assets/ual1_locomotion.source.txt) · [UAL2 notice](assets/ual2_license.txt)
- **Swordplay motion capture** from the Carnegie Mellon Graphics Lab, subject 02, trial 07, for the comparison mode. [Source, usage terms and conversion](assets/sword_mocap.source.md)
- **Combat Foley** includes artisticdude’s CC0 sword swishes, HaelDB’s footsteps, loganzsound’s concrete impacts, and recordings from OpenGameArt and Freesound. Vinish.Dev recordings use CC BY 4.0. Source links, licenses and edits are listed in the [combat Foley credits](fx/audio/CC0-SOURCES.md), [melee credits](fx/audio/medieval/CREDITS.md), [Boss credits](fx/audio/boss/CREDITS.md) and [shield recording notice](sword-shield-open-CREDITS.txt).
- **Project assets** include the Lunaria character from the preceding character prototype, the cover, and project-specific music and sound design. The third-party licenses above apply to the credited assets individually.
