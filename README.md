# 一匹羊的冒险 / A Sheep's Adventure

A playable top-down 2D pixel-art roguelite prototype built with Godot 4, featuring an infinite procedurally generated world and orbiting weapons. Runs at 1600 × 900 by default.

## Run from source

- Requires **Godot 4.7.2** (standard build, not .NET).
- Open `project.godot` in the editor and press F6, or run `godot --path .`.
- To export a Windows build, install the Godot 4.7.2 export templates and use the included **Windows Desktop** preset.

## Controls

- `WASD` / left stick: move
- Mouse: aim — the equipped weapon **auto-attacks continuously** toward the mouse
- `1` / `2` / `3`: switch bow / short sword / katana
- Starts with the **弧光战弓** equipped; it fires single bullets at **2× base fire rate** in a straight lane, giving a dense stream of individual bolts. Range is about one third of the screen (540 px at 1600 × 900). Bullets are glowing bolts with a bright core and trail.
- `Space` / LB / B: dash (invulnerability window)
- Right mouse / left trigger: Ember Nova
- Walk over dropped weapons to pick them up
- `M`: toggle the world map
- `R`: restart after the run ends

## Infinite world

The map is generated deterministically around the camera with no boundaries. The world is divided into **1000 × 1000 m regions**; each region is one biome, and biome regions are clustered into large patches instead of a random checkerboard.

- **灰烬林地** — forest, winding dirt trails, trees, rocks and flowers
- **潮蚀地牢** — stone halls, pillars, torches, statues and crates
- **心炉深层** — furnace depths, lava veins, ember pools and core pylons

The player uses `assets/player/hero.png` at roughly the same 46 px on-screen height as the previous sprite, about 1 m wide (48 px per metre). The run starts at the centre of region `(1, 1)`, world position `(1500, 1500) m`. The starting 3 × 3 region block is dungeon terrain; other biomes begin farther out.

The world is procedurally infinite. Tested at **1,000,000 m (1,000 km)** from origin without errors. Godot uses 32-bit floats, so positional precision starts to degrade around that distance (about 5-6 px of precision at 1,000 km); practical continuous play is safe to roughly 1,000 km, and origin rebasing would push it further.

UI:

- **Top-right minimap** shows the 7 × 7 regions around the player with a gold player dot.
- **M** opens the full-screen world map (21 × 21 regions, about 21 km across) and pauses the game; press M again to close.
- HP, XP, level, weapon, blade strength, timers and cooldowns are in a compact **wood-framed panel at the bottom centre**, using the project's Pixel UI wood theme and pixel bars.
- Toast messages appear **above the player**, not over the character.
- The start menu uses a single **开始游戏** button.

## Orbiting weapons

- The character starts with 2 blades on a single inner ring.
- There is **no cap** on the number of orbiting blades; doubles and pickups keep adding more.
- The **外环共鸣** talent adds one outer ring. Blades are split across the active rings and the two rings are angle-offset so they interleave instead of overlapping.
- Each blade deals one damage instance when it touches an enemy (per-blade hit cooldown 0.35 s, so it keeps ticking while the enemy stays in range).
- Each orbiting blade has its own **飞剑强度** (blade strength), shown in the weapon panel.
- Blade strength starts at 30. Collisions with enemy bullets, rival orbit blades and hostile spirit swords reduce it.
- When a blade's strength reaches 0 it breaks off and drops onto the map as a weapon pickup; the HUD shows the average remaining strength.
- **精钢剑胚** raises the strength cap by 35% and refills all blades.
- More collected blades = tighter angular spacing on each ring = more damage.
- Weapon drops come from two sources:
  - random drops found while exploring (every few seconds)
  - enemy deaths
- Every normal enemy has a chance to drop a blade (16% base + wave, elites 55%) **and** a separate chance to drop a talent orb (3% base + wave, elites 8%).
- Bosses drop **6 blades in a ring**, plus **1 guaranteed talent orb with a 50% chance of a second**.
- Rivals drop **3 blades** and have a **60%** talent-orb chance.
- Picking a drop up adds one orbiting blade and updates the HUD counter.

## Spirit swords

- **剑灵契约** unlocks auto-flying swords: every 3.5 s a sword launches at the nearest enemy.
- The sword curves along a sine-wave path while homing onto the nearest enemy and retargets every 0.25 s.
- **剑灵分身** adds +1 flying sword per cast (max 5).
- **剑灵疾风** increases cast frequency by 25%.
- **剑灵锋锐** increases flying sword damage by 30%.
- Flying sword talents only enter the level-up pool after 剑灵契约 is unlocked.
- Spirit swords slice through enemy and boss projectiles on contact; the bullet is destroyed and the sword keeps flying.
- **震荡冲击** makes orbiting blades and spirit swords knock enemies back by roughly one body length.

## Destructible enemy projectiles

- Enemy and boss bullets have HP instead of being instantly destroyable.
- Bullet HP scales with the shooter's hidden level: `10 × (1 + (level - 1) × 0.12)`.
  - Level 1 bullet: 10 HP
  - Level 20 bullet: 32.8 HP
- Spirit swords and orbiting blades both damage bullets. Bullets flash white when hit but do not show a health bar.
- Destroyed bullets burst into particles and disappear.

## Rival sword-bearers

- Every 20–28 seconds a wandering sword-bearer can appear (max 2 at once).
- Rivals appear every 10–14 seconds, with up to 4 alive at once.
- Rivals scale with distance from spawn, using the same ring presentation as the player:
  - blade count grows from 2 up to 18
  - orbit rings grow from 1 up to 3, with the same interleaved radial layout
  - hostile flying-sword volley grows from 1 up to 5 swords
  - cast interval shrinks from 2.6 s to 0.9 s
- The rival carries its red blades in the same ring layout as the player and fires hostile curved spirit swords at the player.
- Rivals actively seek dropped weapon pickups and collect them, adding blades to their own orbit (up to 24) and gaining extra rings at 9 and 15 blades.
- Rivals show a boss-style HP bar with their name and level when nearby or damaged.
- Rival orbit blades also damage the player on contact (0.65 s cooldown), so closing in is dangerous.
- When a hostile sword hits the player, up to 2 of the player's orbiting blades are torn off and fall to the map as delayed pickups (1.2 s pickup lock).
- Orbiting blades can intercept hostile spirit swords: the hostile sword is destroyed and drops 1 weapon pickup.
- Body contact with a rival also scatters 1 blade.
- Killing a rival drops 3 blades and has a 60% chance to drop a talent orb.
- Scattered blades are re-collectable, so the loss is temporary but real.

## Treasure chests

- A chest can appear every 11–16 seconds (max 4 at once).
- Orbiting blades and spirit swords can damage it. Orbiting blades deal 80% damage per hit (0.4 s per-blade cooldown).
- Spirit swords prioritize a chest within 440 px, so chests are reliably destructible.
- The chest has 48 HP (about two spirit-sword hits).
- Destroying a chest drops 5–8 blades plus a talent orb (35% chance of a second orb).
- Picking up a talent orb immediately grants a random valid talent with a toast notification.

## Distance-driven danger

The spawn point is the safe origin. Everything gets harsher the farther you travel:

- Enemy spawn cap grows with distance (8 + wave × 2 + 1 per 20 m, capped at 40).
- Spawn interval shrinks with distance.
- Elite chance rises with distance (up to +35%).
- Enemy HP and damage scale with distance (`1 + meters × 0.0035`, i.e. +35% per 100 m).
- HUD shows current distance and the distance of the next lord ring.

Tuning parameters at the top of `scripts/game.gd`:

```gdscript
@export var pixels_per_meter := 64.0
@export var boss_ring_meters := 50.0
@export var max_bosses := 2
@export var distance_power_per_100m := 0.35
```

## Evenly distributed bosses

- A lord ring exists every **50 m** from the spawn point.
- Crossing into a new ring spawns that ring's lord near the player, up to 2 alive at once.
- Each ring lord is stronger than the last (`+55%` base stats per ring) on top of the global scaling.
- Each ring lord is also physically larger (up to +70% sprite size) and fires more bullets per volley.
- From the second lord onward, bosses gain a dash attack: they charge at the player at high speed on a short cooldown.
- Killing any lord raises the global enemy multiplier by **×1.4** (instead of doubling) and heals the player **25 HP**.
- There is no timed boss and no victory screen; bosses are tied to exploration distance.

## Prototype loop

Explore endlessly, collect orbiting blades, survive escalating enemy waves, choose one of three upgrades on level-up. There is no victory screen: lords guard the map every 50 m, and every lord you defeat raises the global enemy multiplier by ×1.4. Enemies get denser and stronger the farther you wander, so the run ends when the player falls.

## Talents

- **疾速机芯** — attack speed +24%
- **余烬弹芯** — damage +28%
- **连射棱镜** — +1 fire-rate segment (each segment = +100% base attack speed)
- **疾风箭幕** — +2 fire-rate segments, per-shot damage -10%
- **暴雨箭幕** — +3 fire-rate segments, per-shot damage -18%
- **精准速射** — +1 fire-rate segment, per-shot damage +10%
- All player and enemy bullets leave a glowing trail; player bullets are drawn as bright energy bolts with a white core.
- **裂隙针** — projectile pierce +1
- **灼烧契约** — hits apply burn
- **心炉外壳** — max HP +25
- **闪避之心** — dash cooldown -12%
- **千里锋芒** — normal-attack range and melee reach +20%
- **巨剑术** — flying sword size +20%, hit reach scales with it
- **剑轮翻倍** — doubles the current orbiting blade count, up to 24
- **剑灵倍增** — doubles the current auto-firing spirit sword count, up to 10
- **疾风之靴** — movement speed +35
- **疾旋核心** — orbit rotation speed +25%
- **回声虹吸** — 2.5% lifesteal
- **护体圆盘** — +1 orbiting blade
- **外环共鸣** — +1 outer orbit ring
- **剑灵契约** — unlock auto-flying swords
- **剑灵分身** — +1 flying sword
- **剑灵疾风** — flying sword frequency +25%
- **剑灵锋锐** — flying sword damage +30%
- **震荡冲击** — orbiting blades and spirit swords knock enemies back ~one body length
- **刃锋淬火** — orbiting blade damage +25%
- **致命锋刃** — orbiting blade crit chance +10% (crit deals 1.8× damage)

## Leveling

- Killing enemies grants experience; the XP bar and `Lv.N` are shown at the top-left.
- Every level-up opens the three-choice talent screen, so leveling always grants a talent.
- Every level-up also permanently raises flying-sword and normal-attack damage by **5%** and max HP by **6** (healing 6).
- The talent screen **does not pause the game**: combat continues while the cards are shown. Click a card to take it; extra level-ups queue up and appear after the current choice.
- Talent cards are plain black rectangles with a gold 30 px name and white 18 px description, keeping the screen readable while combat continues.
- Enemies have their own hidden level based on spawn distance and global scaling, displayed as `Lv.N` above them.
- Monster level slightly increases the XP they grant (+8% per level), so deeper areas level the player faster.
- Damage talents are weighted more heavily in the level-up pool: blade damage (2.8×), generic damage (2.2×), blade crit (2.0×), spirit sword damage (1.8×).

## Hit feedback

- Enemy sprite shakes on hit, flashes white via a shader overlay, and pops slightly.
- Damage numbers spawn oversized and pop down to normal size while floating up.
- The camera receives a small trauma-based shake on blade hits, kills, boss kills and player damage.
- Boss kills show a center-screen announcement and the HUD tracks the lord count.

## Asset license

The project uses **Kenney Tiny Dungeon 1.0**, created by Kenney, under **CC0 1.0 Universal**. Attribution is optional. The original license is preserved at:

`assets/kenney_tiny_dungeon/License.txt`

Source: https://kenney.nl/assets/tiny-dungeon

The Verdant 16×16 terrain pack and Pixel UI wood theme included by the project owner are also used for the world and interface. All scripts and procedural visual effects created for this prototype may be used with the project.
