# 修仙纯阳 / Immortal Cultivation: Chunyang

A playable top-down 2D pixel-art roguelite prototype built with Godot 4, featuring an infinite procedurally generated world and orbiting weapons. Runs at 1600 × 900 by default.

## Run from source

- Requires **Godot 4.7.2** (standard build, not .NET).
- Open `project.godot` in the editor and press F6, or run `godot --path .`.
- To export a Windows build, install the Godot 4.7.2 export templates and use the included **Windows Desktop** preset.

## Controls

- `WASD` / left stick: move
- Mouse: aim / facing
- The player **has no normal attack**; all damage comes from orbiting blades and auto-firing spirit swords.
- `1` / `2` / `3`: legacy weapon-switch keys; the hand weapon is no longer shown or used
- There is **no hand weapon and no normal attack**; all damage comes from orbiting blades and spirit swords.
- `Space` / LB / B: dash; base cooldown **1.0 s**. Every dash leaves cyan afterimages from the start; 闪避之靴 adds full invincibility during the dash.
- `Esc` in the dungeon opens a pause menu with **继续游戏 / 返回洞府**.
- Right mouse / left trigger: Ember Nova
- Walk over dropped weapons to pick them up
- `M`: toggle the world map
- `R`: restart after the run ends

## Main city

Starting the game now enters the **修炼洞府** city hub, using the painted underground-city background. The player character stands on the central floating platform, gold and materials are shown as icon-only counters in the top-right, and facility buttons are on the right. The current dungeon stage is shown on the lower-right portal button. The city persists between runs through `user://ember_city_save.json`.

- **角色** — spend **灵石** to activate 21 permanent talents, each upgradeable to **5 layers** (dash count, HP, sword drop rate, orbit strength, BOSS damage, spirit-stone drop rate, movement/orbit speed, starting sword counts, crit, lifesteal, damage reduction, chest count, auto-orbit interval, and more). Resetting all talents costs **1000 gold**.
- **法宝** — choose one of six weapons; its appearance changes automatically and it can be upgraded permanently with gold/灵石/玄铁.
- **炼药** — craft 破境丹 from 妖丹 / 灵石; using one raises the realm and permanently improves HP, damage and speed.
- **历练之门** — the stage portal at the bottom-right enters the current dungeon stage.
- Click the right-hand facility buttons to interact; the top-left shows gold and total materials.
- The run starts with **one auto-tracking sword**; 剑灵倍增 doubles the count up to 5 stacks (32 swords).

## Run inventory and materials

- Dungeon enemies, elites, chests and the final BOSS drop **gold and three material types** as physical pickups: 玄铁, 灵石, 妖丹.
- During a dungeon run, material icons and counts (plus gold) are shown in the **top-right** without slot boxes.
- Clear the dungeon: **100%** of carried gold/materials are banked and the **dungeon stage +1**.
- Die in the dungeon: only **50%** of carried gold/materials are banked; the stage stays the same.
- Higher stages increase all enemy stats and spawn pressure; the stage is shown on the city portal and in the dungeon HUD.
- Banked materials are spent on talents, equipment, and pill crafting.

## Training dungeon

- A compact **250 m (left-right) × 25 m (up-down)** route. Each run is generated as an **L-shaped or Z-shaped** rightward passage.
- Outside the route is pure black, built from large **100 px stepped blocks**. Only black space blocks movement; every walkable area is traversable.
- Enemies and chests spawn only on walkable ground, never outside the black boundary.
- Stage layouts differ: stage 1 L/Z, stage 2 a wider three-turn staircase, stage 3+ wider four-turn routes with different terrain tint and edge noise.
- BOSS dash hits also deal extra damage to the player's orbit blades.
- Stage 1 uses **3 mini-BOSSes + the final BOSS**, placed at roughly 28%, 55% and 82% of the route.
- Later stages keep 5 mini-BOSSes.
- Normal enemies are fixed per run: **80 at stage 1, +20 per later stage**. They cover the whole route with increasing density toward the end, plus 3 swordmasters. Killed enemies never respawn.
- Chests are placed at fixed positions when the run starts (8 per run); once opened they never respawn.
- Every 5 seconds the player automatically gains one orbit blade.
- Killing a swordmaster grants a random in-run talent; killing a mini-BOSS also grants a random in-run talent **and forces one level-up choice**.
- Stage 1 swordmasters and BOSSes have **half their normal orbit-blade count**, **two-thirds orbit-blade strength**, and BOSS projectile volleys use a **60% longer cooldown**.
- Every minute enemy stats increase; no new enemies are added.
- Defeating the final BOSS grants the full run reward and advances the stage by 1, then opens a **历练成功** panel with **返回洞府 / 继续下一关**.
- Dying returns to the city with only half the carried loot; the stage stays the same.

## Infinite world

The map is generated deterministically around the camera with no boundaries. The world is divided into **250 × 250 m regions**; each region is one biome, and biome regions are clustered into large patches instead of a random checkerboard.

- **灰烬林地** — forest, winding dirt trails, trees, rocks and flowers
- **潮蚀地牢** — stone halls, pillars, torches, statues and crates

The red forge biome has been removed from generation.

The player uses `assets/player/hero.png` at roughly the same 46 px on-screen height as the previous sprite, about 1 m wide (48 px per metre). The run starts at the **centre of a random cell** within the 21 × 21 world map, never on a boundary. The starting 3 × 3 region block is dungeon terrain; other biomes begin farther out.
Orbit-blade collisions push the target away from the orbit owner, and give the player/rival a slight **recoil** in the opposite direction (about half a small-monster body per burst, with a short cooldown so it does not stack into a launch).
Enemies have a leash: normal enemies chase only within about **520 px**; if they get **750 px** from their spawn they return home instead of chasing forever. Rivals use 700/1000 px and bosses 900/1250 px.

The world is procedurally infinite. Tested at **1,000,000 m (1,000 km)** from origin without errors. Godot uses 32-bit floats, so positional precision starts to degrade around that distance (about 5-6 px of precision at 1,000 km); practical continuous play is safe to roughly 1,000 km, and origin rebasing would push it further.

UI:

- **Top-right minimap** now shows only the **5 × 5 regions** around the player with a gold player dot.
- **M** opens the full-screen world map (21 × 21 regions, about 5.25 km across) and pauses the game; press M again to close.
- The bottom HUD is reduced to just a wide **HP bar** and a thin **XP bar** (with level/XP text); energy, timers, wave and blade/weapon labels are hidden.
- Toast messages appear **above the player**, not over the character.
- The start menu uses a single **开始冒险** button.

## Orbiting weapons

### Weapons and appearances
Weapon appearance is tied to the weapon chosen in the city **法宝** menu; there is no separate in-run skin selector.
- **多宝** — kills have +20% chance to drop 灵石; short gold sword.
- **风剑** — while dashing, orbit-blade spin speed is +50%; at layer 5 this rises to +250%; green naginata.
- **青龙刀** — orbit-blade base HP is doubled; teal long sword.
- **火剑** — orbit and tracking-sword damage is doubled; orange long sword.
- **毒剑** — orbit and tracking hits poison enemies for 5 s; green naginata.
- **雷剑** — tracking swords bounce twice before vanishing; blue tanto.

Each weapon has its own level (max 5). Upgrading increases its values/effect strength; costs gold, 灵石 and 玄铁. The old red forge biome has been removed from world generation.
- Enemy hits play `monster_hit.wav` (trimmed to 0.44 s, throttled) with a simple cross/spark ring effect.
- `sword_hit.wav` plays only for **blade-on-blade** clashes: player orbit blades vs rival/BOSS blades, hostile tracking swords intercepted by orbit blades, and rival-vs-rival blade clashes. It no longer plays for hitting a small monster.
- Initial orbit blades for the player and rivals are **10% larger** visually (player base scale 0.726, rival base 0.605).
- The orbit-rotation loop (`rotate_loop.wav`, 5.2 s loop) only fades in after the player has **10 or more orbit blades**, fades out below 10, pauses with the game, and its pitch follows orbit speed (faster spin = faster loop).
- The weapon's ambient fire/wind/lightning visuals are drawn on the **inner ring only**, regardless of how many rings are unlocked.

- The character starts with 2 blades on a single inner ring.
- The player has at most **2 orbit rings**. Base capacities are **20 / 30** (50 total); the second ring needs the 外环共鸣 talent.
- 环域扩张 (orbit range) adds **+5% orbit radius and +5% capacity per ring**, up to 5 stacks, for a maximum of 25 + 38 = **63 blades**.
- Player orbit speed starts 10% higher than before (3.3 rad/s).
- Player visual blade size now follows the full 巨剑术 growth, up to **3.05×** at 5 stacks; hit range matches that same size.
- Each blade deals one damage instance when it touches an enemy (per-blade hit cooldown 0.35 s, so it keeps ticking while the enemy stays in range).
- Each orbiting blade has its own **飞剑强度** (blade strength), shown in the weapon panel.
- Blade strength starts at 30 and is **not displayed as a bar**. Hitting an enemy costs the blade **1 HP** (BOSS 2 HP); enemy bullets, rival orbit blades and hostile spirit swords also reduce it.
- When a blade's strength reaches 0 it breaks off: **50%** becomes a weapon pickup, the other **50%** is destroyed on the spot. With 雷电附魔, blade-on-blade clashes can also call lightning on the rival.
- **精钢剑胚** raises the strength cap by 35% and refills all blades.
- More collected blades = tighter angular spacing on each ring = more damage.
- Weapon drops come from two sources:
  - random drops found while exploring (every few seconds)
  - enemy deaths
- Normal enemies patrol within roughly **145 px of their spawn point** when the player is outside aggro range, instead of standing still.
- Off-screen performance LOD: normal enemies pause beyond **1600 px** and despawn beyond **1800 px**; rivals pause/despawn at 2200/2400 px; bosses at 2400/3000 px. Orbit collision checks use a nearby-enemy broadphase instead of scanning the whole map.
- Normal enemies (not rivals or bosses) are staggered for **0.4 s** whenever they take a direct hit; damage-over-time burn ticks do not refresh the stagger.
- Every normal enemy has a **5%** chance to drop a blade (elites 30%) **and** a separate chance to drop a talent orb (3% base + wave, elites 8%).
- Bosses drop **6 blades in a ring**, with only a **0.1%** chance for a talent orb.
- Bosses also carry `10 × 2^bosses` orbiting blades in gold rings (same count logic as rivals); their blades damage the player and can be broken into pickups.
- Weapon pickups are magnetized within `150 + 5 × (player level - 1) + magnet talent × 48` pixels for the player. Rivals/BOSSes use only **55%** of that radius.
- Broken collision blades have a **1-second pickup protection** before they can be magnetized, collected, or targeted by rival AI.
- Rivals drop **3 blades** and no longer drop talent orbs.
- Picking a drop up adds one orbiting blade and updates the HUD counter.

## Spirit swords

- The player starts with **one auto-firing spirit sword**: every 3.5 s it launches at the nearest enemy. No unlock talent is required.
- The sword curves along a sine-wave path while homing onto the nearest enemy and retargets every 0.25 s.
- **剑灵疾风** increases cast frequency by 25%.
- **剑灵锋锐** increases flying sword damage by 30%.
- **剑灵倍增** doubles the current sword count, up to 5 stacks (32 swords max).
- Flying sword talents are available from the first level-up.
- Spirit swords slice through enemy and boss projectiles on contact; the bullet is destroyed and the sword keeps flying.
- **震荡冲击** makes orbiting blades and spirit swords knock small enemies back by roughly **one small-monster body** (26 px). BOSS knockback is heavily reduced (about 35% of that). Without the talent there is no knockback at all.

## Destructible enemy projectiles

- Enemy and boss bullets have HP instead of being instantly destroyable.
- Bullet HP scales with the shooter's hidden level: `10 × (1 + (level - 1) × 0.12)`.
  - Level 1 bullet: 10 HP
  - Level 20 bullet: 32.8 HP
- Spirit swords and orbiting blades both damage bullets. Bullets flash white when hit but do not show a health bar.
- Destroyed bullets burst into particles and disappear.

## Rival sword-bearers

- Every 20–28 seconds a wandering sword-bearer can appear (max 2 at once).
- Rivals appear every **10–14 seconds**, with up to 8 alive at once. Killing one shortens the next rival timer to at most 6 seconds.
- Rivals now target with this priority: **player first** (within 560 px), then other rivals, then small monsters. Pickups always take priority over combat.
- Rival AI compares combat power: stronger rivals hunt weaker ones, weaker rivals try to avoid stronger ones, and equal/stronger ones engage. All rivals also collect dropped blades.
- Rivals keep separation from each other instead of stacking into one blob. After taking **3 rival-blade hits**, a rival that is losing or below 70% HP flees its opponent for ~2.8 seconds.
- Rivals scale with distance from spawn, using the same 2-ring presentation as the player:
  - blade count grows from 2 up to 18
  - orbit rings start at 1; the 外环共鸣 talent unlocks ring 2
  - hostile flying-sword volley only if the rival randomly rolls the 追踪御剑 talent; 追踪剑阵 then doubles the volley count, up to 10 swords
  - cast interval shrinks from 2.6 s to 0.9 s
- The rival carries its red blades in the same ring layout as the player; only rivals with 追踪御剑 fire hostile homing spirit swords.
- Rivals actively seek dropped weapon pickups first, collect them, and add full-strength blades up to the same full-state cap as the player (**63**).
- Each boss kill **doubles every rival's blade count**, and newly spawned rivals start at `10 × 2^bosses` blades, capped at the player's full-state **63**.
- Rival HP and damage are **doubled** compared with the previous version.
- Each boss kill also enlarges every rival's blades by **+30%** (like gaining 巨剑术, but stronger), capped at 10 growth stacks; newly spawned rivals inherit this growth. Rival blade visuals are capped at 1.9×; the player's visual now follows up to 3.05×.
- Rival blade strength is the same as the player's current `飞剑强度`; player blades and rival blades damage each other. Rival blades also wear against **other rivals' blades**; each broken blade has a **50%** chance to drop as a pickup and a **50%** chance to vanish.
- Rivals now display gold orbit rings matching their blades.
- Each rival rolls random player-style talents at spawn: 1 base talent, +1 per 8 hidden levels and +1 per 2 bosses. Talents use the same effects as the player's (blade damage, crit, blade strength, size, speed, HP, spin, outer ring, orbit range +5% up to 5). 追踪御剑 is the only way a rival learns to fire homing spirit swords; 追踪剑阵 doubles the volley, up to 10 swords. Up to 16 talents.
- Every **3 rival deaths**, the surviving rivals each gain one talent and the wave advances by 1. Time-based waves only raise spawn pressure; they no longer grant rival talents or propagate to newly spawned rivals.
- Rivals show a boss-style HP bar with their name and level when nearby or damaged.
- Rival orbit blades also damage the player on contact (0.65 s cooldown), so closing in is dangerous.
- Rival body-contact damage is reduced to **65%** of its previous value.
- When a hostile sword hits the player, up to 2 of the player's orbiting blades are torn off and thrown far away as pickups with a **1.0 s pickup lock**.
- Orbiting blades can intercept hostile spirit swords: the hostile sword is destroyed, plays the sword-clash sound/spark, and drops 1 weapon pickup.
- Body contact with a rival also scatters 1 blade.
- Rival-vs-rival body clashes happen every 1.3 s: both are knocked flying apart, each snaps one orbit blade, with a spark, sword-clash sound and camera shake. Broken blades follow the usual 50% drop / 50% vanish rule. With 雷电附魔, both rivals also take a body lightning strike. Rival blade-on-blade clashes also show sparks at the contact point.
- Killing a rival drops 3 blades and no talent orb; its base XP is raised to **70** (before level scaling).
- Scattered blades are re-collectable, so the loss is temporary but real. Broken blades scatter **70–700 px** (broad random, far and near) and are tossed outward with a fast self-spin before settling.

## Treasure chests

- A chest can appear every 11–16 seconds (max 4 at once).
- Orbiting blades and spirit swords can damage it. Orbiting blades deal 80% damage per hit (0.4 s per-blade cooldown).
- Spirit swords prioritize a chest within 440 px, so chests are reliably destructible.
- The chest has 48 HP (about two spirit-sword hits).
- Chest hits now show a white flash, shake/scale pop, gold damage number, hit particles, and a low-pitched impact sound.
- Destroying a chest drops **1–5 blades**, with a **5%** chance for a talent orb.
- Picking up a talent orb immediately grants a random valid talent with a toast notification.

## Distance-driven danger

The spawn point is the safe origin. Everything gets harsher the farther you travel:

- Enemy spawn cap doubles every **3 minutes** (off-screen spawn ring), up to a hard cap of **400**; base formula is `16 + wave × 4 + 1 per 10 m`.
- Every **6 minutes** the simultaneous boss cap doubles: 2 → 4 → 8. Extra bosses are spawned far off-screen instead of being simulated near the player.
- Spawn interval shrinks with distance and with the monster-count multiplier.
- Elite chance rises with distance (up to +35%).
- Enemy HP and damage scale with distance (`1 + meters × 0.0035`, i.e. +35% per 100 m) and with the player's level: monsters spawn at roughly the player's level plus a distance bonus, with **HP growing 4% per level** and damage growing more slowly.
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
- From the second lord onward, bosses gain a telegraphed dash: **1.05 s windup**, **+50% dash distance** and **half dash-contact damage**.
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
- **巨剑术** — orbiting blade size and hit range +25%, spirit sword size +5%; max 5 stacks, up to 3.05× visual
- **环域扩张** — orbit radius +5% and per-ring capacity +5%; max 5 stacks
- **引力扩容** — flying-sword pickup magnet range +1 m (48 px) per stack
- **嗜战锋芒** — every enemy killed grants +0.1% damage permanently
- **旋风永动** — every enemy killed grants +0.1% orbit rotation speed permanently
- **猎风疾行** — every enemy killed grants +0.1% movement speed permanently
- **火焰附魔** — orbit hits apply 3 s burn; inner-ring fire visual
- **风压剑** — orbit hits knock enemies back (BOSS reduced); inner-ring wind visual
- **雷电附魔** — 22% chance per orbit hit to call lightning; inner-ring lightning visual
- **暴击引雷** — orbit crits always call lightning
- **追击引雷** — spirit-sword hits call lightning
- **闪避引雷** — dashing calls lightning on the nearest enemy within 300 px
- **连续闪避** — +1 no-cooldown chained dash per stack (max 5)
- **轻盈步伐** — dash cooldown halved per stack (down to 25%)
- **疾影距离** — +10% dash distance per stack (max 5)
- **剑轮翻倍** — doubles the current orbiting blade count, up to the current ring capacity
- **外环共鸣** — unlock the second orbit ring (max 2 rings)
- **剑灵倍增** — doubles the current auto-firing spirit sword count, up to 5 stacks (32 swords max)
- **闪避之靴** — dash is fully invincible and leaves cyan afterimages
- **疾旋核心** — orbit rotation speed +25%
- **回声虹吸** — 2.5% lifesteal
- **剑灵疾风** — flying sword frequency +25%
- **剑灵锋锐** — flying sword damage +30%
- **震荡冲击** — knock small enemies back ~one small body; heavily reduced on bosses
- **刃锋淬火** — orbiting blade damage +25%
- **致命锋刃** — orbiting blade crit chance +10% (crit deals 1.8× damage)

## Leveling

- Killing enemies grants experience; the XP bar and `Lv.N` are shown at the top-left.
- Every level-up opens the three-choice talent screen, so leveling always grants a talent.
- Every level-up also permanently raises flying-sword and normal-attack damage by **5%** and max HP by **6** (healing 6).
- The talent screen **pauses the game** while cards are shown. Click a card to take it; extra level-ups queue up and appear after the current choice, and the game resumes only after the last queued choice is made.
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
