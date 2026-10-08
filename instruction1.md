You are an expert Godot 4 game developer, game designer, UI/UX designer, and gameplay programmer.

I want you to help me develop a polished modern 2D mobile/PC arcade game called:

# SNAKE//SHIFT

## 1. GAME CONCEPT

SNAKE//SHIFT is a modern evolution of the classic Snake game.

The player controls a snake, collects energy, grows longer, avoids hazards, fights enemies, uses special abilities, and survives an arena that periodically changes through "SHIFT" events.

The game should feel:

* Fast
* Addictive
* Modern
* Easy to understand
* Difficult to master
* Visually impressive
* Suitable for low-end Android phones
* Suitable for Windows
* Lightweight
* Smooth at 60 FPS

Do NOT simply make a traditional Snake clone.

The classic Snake mechanic should remain the foundation, but the game should introduce modern arcade mechanics.

---

# 2. TARGET TECHNOLOGY

Use:

* Godot 4.x
* GDScript
* 2D rendering
* Mobile-friendly architecture
* Keyboard controls for PC
* Touch controls for Android
* No unnecessary third-party dependencies
* Keep the project lightweight

Do not use complex 3D systems.

Use clean, modular, maintainable GDScript.

---

# 3. CORE GAMEPLAY

The player controls a snake on a grid-based arena.

Basic gameplay:

1. Snake moves continuously.
2. Player controls its direction.
3. Player collects energy.
4. Snake grows.
5. Player earns score.
6. Player must avoid:

   * Its own body
   * Walls
   * Hazards
   * Enemies
7. Player can collect power-ups.
8. Player can use special abilities.
9. The arena periodically triggers a SHIFT.
10. The game becomes progressively harder.

The game should be easy to understand within the first 10 seconds.

---

# 4. SHIFT SYSTEM

The most important unique feature is the SHIFT system.

Every approximately 20–30 seconds, the arena changes.

Create a modular ShiftManager system.

Initial SHIFT types:

### SHIFT: GRAVITY

Change movement rules temporarily.

### SHIFT: MOVING WALLS

Walls start moving through the arena.

### SHIFT: DARKNESS

The visible area around the player becomes limited.

### SHIFT: TIME FREEZE

Enemies and environmental objects temporarily slow/freeze.

### SHIFT: CHAOS

Movement speed and enemy activity increase.

### SHIFT: ENERGY STORM

Energy objects appear rapidly but hazards also increase.

Each SHIFT should have:

* Warning animation
* Screen/UI notification
* Sound effect placeholder
* Visual effect
* Gameplay effect
* Duration
* Cooldown

Example:

"SHIFT INCOMING..."

Then:

"⚡ CHAOS SHIFT"

The system should be expandable so new SHIFT types can easily be added later.

---

# 5. POWER-UP SYSTEM

Create a reusable PowerUp system.

Initial power-ups:

### DASH

Temporarily increases movement speed.

### SHIELD

Protects the snake from one collision.

### GHOST

Allows the snake to pass through certain obstacles temporarily.

### FREEZE

Slows enemies and hazards.

### BOMB

Destroys nearby enemies/hazards.

### TELEPORT

Moves the player a short distance forward.

The player should have limited ability slots.

Start with 2 ability slots.

Create clean interfaces/classes so additional power-ups can easily be added.

---

# 6. ENEMY SYSTEM

Create an expandable EnemyManager.

Initial enemies:

### HUNTER

Attempts to follow the player's snake.

### VIRUS

Moves unpredictably and creates danger.

### COLLECTOR

Attempts to steal energy.

### SHADOW SNAKE

A computer-controlled snake that competes with the player.

Enemies must have:

* Health where appropriate
* Movement logic
* Collision detection
* Damage handling
* Death behavior
* Score/reward
* Difficulty scaling

Do not make the AI unnecessarily complicated.

Prioritize performance.

---

# 7. BOSS SYSTEM

Create a boss framework.

First boss:

# THE GIANT

A huge enemy snake.

Boss mechanics:

* Large body
* Different movement pattern
* Attacks player
* Creates hazards
* Has health
* Has phases
* Becomes more aggressive at low health

The player must collect special energy and attack the boss.

Create the boss system so additional bosses can be added later.

---

# 8. WORLDS

Create a world/theme system.

Initial worlds:

WORLD 1:
NEON CITY

WORLD 2:
DIGITAL FOREST

WORLD 3:
SPACE STATION

WORLD 4:
VIRUS WORLD

WORLD 5:
AI CORE

For the first playable version, implement only:

NEON CITY

The other worlds should be represented by placeholders/configuration so we can add them later.

---

# 9. GAME MODES

Create the architecture for:

### CLASSIC

Traditional Snake gameplay.

### SURVIVAL

Survive as long as possible.

### INFINITE

Procedurally increasing difficulty.

### BOSS RUSH

Fight bosses.

### DAILY CHALLENGE

A special daily gameplay challenge.

For the first MVP, implement:

CLASSIC
SURVIVAL

Do not implement online multiplayer.

---

# 10. PROGRESSION

Create a progression system.

Player earns:

* Score
* Coins
* XP

XP increases player level.

Coins can unlock:

* Snake skins
* Trail effects
* Arena themes

Do NOT implement real-money purchases in the MVP.

Do NOT implement pay-to-win mechanics.

---

# 11. SNAKE EVOLUTION

Create a framework for different snake types.

Initial examples:

BASIC

* No special ability

SPEED

* Faster movement

GHOST

* Temporary obstacle phasing

FIRE

* Can destroy certain hazards

TIME

* Can slow the environment

For the MVP, only implement BASIC.

Make the architecture ready for future snake types.

---

# 12. MISSIONS

Create a mission system.

Example missions:

"Collect 50 energy orbs."

"Survive for 3 minutes."

"Destroy 10 enemies."

"Reach a snake length of 50."

"Survive without using Shield."

Missions should provide rewards.

The system must be data-driven so missions can easily be added.

---

# 13. UI/UX

The game should have a polished modern arcade UI.

Main menu:

SNAKE//SHIFT

Buttons:

PLAY
MODES
SNAKES
MISSIONS
SETTINGS

During gameplay display:

Score
Snake length
Energy
Ability slots
Current SHIFT
SHIFT timer
Pause button

Game Over screen:

SCORE
BEST SCORE
SNAKE LENGTH
COINS EARNED

Buttons:

RETRY
MAIN MENU

Use a futuristic neon arcade visual style.

Keep UI readable on small phone screens.

---

# 14. MOBILE CONTROLS

Android controls must be supported.

Implement:

* Swipe controls
* Optional virtual directional controls

Controls must feel responsive.

Avoid accidental 180-degree turns that immediately kill the player.

---

# 15. PC CONTROLS

Support:

Arrow keys
WASD

Optional:

Space = ability
ESC = pause

Make controls configurable later.

---

# 16. AUDIO

Create an AudioManager.

Use placeholder audio resources initially.

Support:

Menu music
Gameplay music
Pickup sound
Collision sound
Power-up sound
SHIFT warning
SHIFT activation
Enemy destruction
Boss music
Victory sound
Game over sound

Do not require copyrighted assets.

---

# 17. VISUAL STYLE

Visual direction:

Dark futuristic arcade environment.

Use:

* Neon-style effects
* Glow-like visuals where practical
* Particles
* Screen effects
* Smooth animations
* Clear contrast

Do not overload the screen with effects.

Performance is more important than visual complexity.

The game should look impressive while remaining lightweight.

---

# 18. PERFORMANCE REQUIREMENTS

This is extremely important.

Target:

60 FPS on low/mid-range Android devices.

Avoid:

* Excessive particles
* Expensive shaders
* Unnecessary physics
* Huge textures
* Constant object creation/destruction

Use:

* Object pooling where appropriate
* Simple collision systems
* Lightweight effects
* Efficient data structures

The final Android build should remain reasonably small.

---

# 19. ARCHITECTURE

Use a clean project structure.

For example:

res://
scenes/
scripts/
player/
enemies/
powerups/
shifts/
bosses/
ui/
systems/
assets/
sprites/
audio/
fonts/
effects/
data/
resources/
shaders/

Use modular scripts.

Avoid putting the entire game into one giant script.

Use signals where appropriate.

Use reusable components.

Use configuration/resources for game data where appropriate.

---

# 20. DEVELOPMENT METHOD

IMPORTANT:

Do NOT try to generate the entire game in one response.

Develop the project in phases.

PHASE 1:
Project setup
Main scene
Game scene
Snake movement
Grid
Food
Growth
Collision
Score
Game over

PHASE 2:
Polished UI
Main menu
Pause
Restart
Mobile controls
PC controls

PHASE 3:
Power-ups
Ability system
Energy system

PHASE 4:
SHIFT system

PHASE 5:
Enemies

PHASE 6:
Progression
Coins
XP
Missions

PHASE 7:
Boss

PHASE 8:
Visual polish
Particles
Animations
Audio

PHASE 9:
Optimization

PHASE 10:
Android export and testing

---

# 21. VERY IMPORTANT CODING RULES

Write production-quality GDScript.

Use meaningful variable and function names.

Avoid unnecessary comments.

Add comments only when they explain something important.

Avoid duplicated code.

Avoid global state unless necessary.

Use signals for communication between systems where appropriate.

Do not create unnecessary singleton/autoload systems.

Keep responsibilities separated.

Before creating a new system, explain:

1. Why it is needed.
2. Which files will be created.
3. How it connects to existing systems.

---

# 22. HOW I WANT YOU TO WORK WITH ME

I am still learning game development.

Therefore, do NOT dump hundreds of files at once.

For each development phase:

1. Explain what we are building.
2. Show the exact folder structure.
3. Tell me exactly which file to create.
4. Give me the complete code for that file.
5. Explain where to attach the script.
6. Explain which Godot nodes/settings to configure.
7. Tell me how to run and test it.
8. Give me a checklist of expected results.
9. Wait for me to confirm that it works before moving to the next major phase.

If an error occurs, help me debug the existing implementation instead of immediately rewriting the whole project.

---

# 23. IMPORTANT DESIGN PRINCIPLE

The game must feel like:

CLASSIC SNAKE
+
ROGUELITE
+
ARCADE ACTION
+
SURVIVAL

But it must remain easy enough for a casual player.

The first 30 seconds should be simple.

After several minutes, the gameplay should become increasingly intense.

Players should think:

"One more run."

That is the primary design goal.

---

# 24. MVP REQUIREMENT

Before implementing advanced systems, create a FUN playable MVP.

The MVP must contain:

* Snake movement
* Grid-based movement
* Food/energy
* Growth
* Score
* Collision
* Game over
* Restart
* Main menu
* Basic neon visual style
* PC controls
* Mobile swipe controls

After the MVP works, we will add advanced systems one by one.

---

# 25. START NOW

Do NOT generate the complete game immediately.

First:

1. Analyze this game concept.
2. Identify any gameplay/design problems.
3. Propose improvements if necessary.
4. Give me the final MVP architecture.
5. Give me the exact Godot project folder structure.
6. Then start PHASE 1.

Remember:

We are building a real playable game, not just demonstrating code.

Prioritize:
FUN > COMPLEXITY
GAMEPLAY > GRAPHICS
PERFORMANCE > EFFECTS
CLEAN CODE > QUICK HACKS
PLAYER RETENTION > UNNECESSARY FEATURES
