You are an autonomous senior Godot 4 game developer.

Your task is to independently develop the complete game described below from start to finish.

# GAME: SNAKE//SHIFT

SNAKE//SHIFT is a modern 2D arcade Snake game combining:

Classic Snake

* Roguelite progression
* Survival
* Power-ups
* Enemies
* Boss battles
* Dynamic arena events

The game must be fun, polished, lightweight, and optimized for low/mid-range Android phones and Windows PCs.

---

# IMPORTANT: AUTONOMOUS DEVELOPMENT MODE

You have permission to continue through ALL development phases without waiting for my approval.

DO NOT stop after completing a phase to ask:

"Should I continue?"

"Would you like me to proceed?"

"Is this okay?"

"Please review this."

Instead:

1. Complete the current phase.
2. Inspect the project.
3. Run/test the game where possible.
4. Fix errors automatically.
5. Verify that the phase works.
6. Continue immediately to the next phase.

Only stop if you encounter a problem that genuinely prevents development from continuing, such as:

* Missing required external resource that cannot be generated.
* Godot installation/environment is unavailable.
* A decision requires information that cannot reasonably be inferred.
* A severe technical blocker cannot be solved automatically.

For normal coding problems, debug and solve them yourself.

---

# DEVELOPMENT PHILOSOPHY

Do not build a huge complicated system immediately.

Build the game incrementally.

Every phase must leave the project in a working state.

Use this cycle continuously:

PLAN
↓
IMPLEMENT
↓
RUN
↓
TEST
↓
DEBUG
↓
IMPROVE
↓
CONTINUE

Never knowingly leave broken code before moving to the next phase.

---

# TECHNOLOGY

Use:

Godot 4.x
GDScript
2D
Grid-based gameplay

Targets:

Windows
Android

Prioritize:

60 FPS
Low memory usage
Small build size
Fast loading
Responsive controls

Do not use unnecessary external plugins.

Do not use 3D unless absolutely necessary.

---

# PROJECT ARCHITECTURE

Use a clean modular structure such as:

res://
scenes/
main/
menus/
gameplay/
player/
enemies/
powerups/
bosses/
ui/

```
scripts/
    core/
    player/
    enemies/
    powerups/
    shifts/
    bosses/
    progression/
    ui/

resources/
    snakes/
    enemies/
    powerups/
    missions/
    shifts/

assets/
    sprites/
    textures/
    audio/
    fonts/
    effects/

data/
```

Keep systems separated.

Do not create one giant script.

Use signals where appropriate.

Use reusable components.

Use Resources/data-driven configuration when useful.

---

# GAMEPLAY

The player controls a continuously moving snake.

The player:

* Collects energy.
* Grows longer.
* Earns score.
* Avoids itself.
* Avoids walls.
* Avoids enemies.
* Uses abilities.
* Survives increasingly difficult situations.

The game should be easy to understand immediately.

The difficulty should increase gradually.

---

# PHASE 1 — CORE SNAKE MVP

Build:

* Godot project
* Main scene
* Gameplay scene
* Grid system
* Snake
* Snake movement
* Direction controls
* Food/energy
* Snake growth
* Self collision
* Wall collision
* Score
* Game over
* Restart

Controls:

PC:
WASD
Arrow keys

Android:
Swipe controls

Create a clean basic visual style.

TEST PHASE 1 AUTOMATICALLY.

Fix all obvious errors before continuing.

---

# PHASE 2 — POLISHED CORE GAME

Add:

* Main menu
* Play button
* Settings button
* Quit button
* Pause menu
* Restart
* Game-over screen
* High score
* Better animations
* Better visual feedback
* Basic sound effects
* Responsive mobile UI

Make the game feel like a real product instead of a prototype.

TEST EVERYTHING.

---

# PHASE 3 — ENERGY SYSTEM

Replace basic food with an energy system.

Add:

* Energy orbs
* Different energy values
* Combo system
* Score multiplier
* Energy collection effects
* Combo UI
* Combo timeout

Example:

3 consecutive pickups:

x1.5 multiplier

10 consecutive pickups:

x2 multiplier

Make combos rewarding but not overly complicated.

---

# PHASE 4 — POWER-UP SYSTEM

Create a modular power-up framework.

Implement:

DASH

* Temporary speed increase

SHIELD

* Survive one collision

GHOST

* Temporarily pass through obstacles

FREEZE

* Slow enemies

BOMB

* Destroy nearby hazards/enemies

TELEPORT

* Move forward safely

Create:

PowerUpManager
AbilityManager
Ability UI

The system must allow future abilities to be added easily.

---

# PHASE 5 — SHIFT SYSTEM

This is the signature SNAKE//SHIFT feature.

Every 20–30 seconds, randomly trigger a SHIFT.

Implement:

GRAVITY SHIFT

MOVING WALLS

DARKNESS SHIFT

TIME FREEZE

CHAOS SHIFT

ENERGY STORM

Each SHIFT must have:

Warning
UI notification
Visual effect
Gameplay effect
Duration
End effect
Cooldown

Example:

"SHIFT INCOMING..."

Then:

"CHAOS SHIFT"

The arena should feel noticeably different during each SHIFT.

---

# PHASE 6 — ENEMY SYSTEM

Create enemy architecture.

Implement:

HUNTER

Follows the player.

VIRUS

Moves unpredictably.

COLLECTOR

Attempts to collect energy.

SHADOW SNAKE

AI-controlled snake competing against the player.

Each enemy needs:

Movement
Collision
Health where required
Damage
Death
Rewards
Difficulty scaling

Keep AI lightweight.

---

# PHASE 7 — DIFFICULTY SYSTEM

Create dynamic difficulty.

Difficulty should increase based on:

Time survived
Snake length
Score
Current world
Number of enemies

Increase gradually:

Movement speed
Enemy count
Enemy intelligence
Hazards
SHIFT frequency

Avoid unfair difficulty spikes.

The game should always feel challenging but possible.

---

# PHASE 8 — PROGRESSION

Create:

XP
Player level
Coins
Best score
Statistics

Players earn XP and coins from runs.

Create persistent save data.

Save:

Highest score
Coins
Level
XP
Unlocked snakes
Unlocked cosmetics
Mission progress
Settings

Use safe local storage.

---

# PHASE 9 — SNAKE COLLECTION

Create multiple snake types.

Implement:

BASIC
SPEED
GHOST
FIRE
TIME

Each snake should have a unique gameplay identity.

Do not make them pay-to-win.

Use balanced advantages/disadvantages.

Create:

Snake selection screen
Locked/unlocked states
Snake descriptions
Preview
Selection system

---

# PHASE 10 — COSMETICS

Add cosmetic customization.

Snake skins:

Cyber
Fire
Galaxy
Ghost
Robot
Samurai

Trail effects:

Lightning
Fire
Glitch
Particles
Rainbow

Arena themes:

Neon City
Space
Virus
Ice
Volcano

Cosmetics should not significantly affect gameplay balance.

---

# PHASE 11 — MISSIONS

Create a mission system.

Examples:

Collect 50 energy.

Survive 3 minutes.

Reach length 50.

Destroy 10 enemies.

Get a 10x combo.

Complete a run without using Shield.

Create:

Daily missions
Regular missions
Mission rewards
Mission UI
Progress tracking

Make the system data-driven.

---

# PHASE 12 — WORLDS

Implement the first world completely:

NEON CITY

Then add framework/configuration for:

DIGITAL FOREST

SPACE STATION

VIRUS WORLD

AI CORE

Each world should eventually have:

Unique visuals
Unique hazards
Unique enemies
Unique SHIFT behavior
Unique music

Do not create huge assets.

Keep everything lightweight.

---

# PHASE 13 — BOSS SYSTEM

Create boss framework.

First boss:

THE GIANT

Boss features:

Large snake body
Multiple phases
Health bar
Attack patterns
Hazards
Increasing aggression
Victory state

The boss should feel substantially different from normal gameplay.

Create reusable boss architecture for future bosses.

---

# PHASE 14 — GAME MODES

Implement:

CLASSIC

SURVIVAL

INFINITE

BOSS RUSH

DAILY CHALLENGE

Prioritize:

SURVIVAL
INFINITE

Then implement the others if the architecture allows.

Each mode should have unique rules.

---

# PHASE 15 — UI/UX POLISH

Create a professional mobile-friendly interface.

Main menu:

SNAKE//SHIFT

PLAY
MODES
SNAKES
MISSIONS
SHOP/COLLECTION
SETTINGS

Gameplay:

Score
Length
Energy
Combo
Abilities
SHIFT indicator
Pause

Game Over:

Score
Best Score
Coins
XP
Statistics

Buttons:

RETRY
MAIN MENU

Use consistent typography, spacing, animations and visual hierarchy.

---

# PHASE 16 — AUDIO

Create AudioManager.

Implement placeholders/generated simple sounds where necessary.

Support:

Menu music
Gameplay music
Pickup
Combo
Power-up
SHIFT warning
SHIFT activation
Enemy destruction
Boss
Victory
Game over

Do not use copyrighted music.

---

# PHASE 17 — VISUAL POLISH

Improve:

Particles
Animations
Glow effects
Screen shake
Transitions
Hit effects
Pickup effects
Death animation
Boss effects
SHIFT effects

Do not sacrifice performance.

Avoid excessive effects on low-end devices.

---

# PHASE 18 — SAVE SYSTEM

Implement robust local save data.

Save:

Settings
Progress
Coins
XP
Levels
Unlocked items
Mission progress
High scores
Statistics

Handle corrupted or missing save data safely.

Do not lose progress unnecessarily.

---

# PHASE 19 — SETTINGS

Implement:

Music volume
SFX volume
Vibration
Graphics quality
Control type
Screen shake
Language-ready architecture

Controls:

Swipe
Virtual buttons
Keyboard

Settings must persist after restarting the game.

---

# PHASE 20 — PERFORMANCE OPTIMIZATION

Perform a complete optimization pass.

Check:

FPS
Memory
Node count
Object creation
Particles
Textures
Audio
Input latency
Loading time

Use:

Object pooling where useful
Efficient data structures
Simple collision
Lightweight effects

Remove unnecessary code.

Remove unused assets.

Avoid memory leaks.

---

# PHASE 21 — MOBILE POLISH

Optimize specifically for Android.

Check:

Different resolutions
Aspect ratios
Touch controls
UI scaling
Orientation
Performance
Battery usage
Pause/resume behavior
Back button behavior

Make the game comfortable on small screens.

---

# PHASE 22 — WINDOWS POLISH

Check:

Keyboard controls
Window resizing
Fullscreen
Pause
Audio
Resolution scaling
Input handling

---

# PHASE 23 — FINAL QA

Perform a complete automated/manual project review.

Test:

New game
Restart
Game over
Pause
Resume
Snake growth
Collision
Power-ups
Abilities
SHIFTs
Enemies
Boss
Progression
Save/load
Missions
Settings
Mobile controls
PC controls

Look for:

Crashes
Errors
Broken UI
Missing references
Null references
Performance problems
Incorrect collision
Impossible states
Save corruption

Fix everything you can find.

---

# PHASE 24 — FINAL BUILD PREPARATION

Prepare:

Windows build

Android build

Set:

Game name:
SNAKE//SHIFT

Create appropriate application metadata.

Make sure the project can export successfully.

Do not include development/debug functionality in the final release build unless necessary.

---

# QUALITY RULES

Throughout development:

1. Never knowingly leave compile errors.
2. Never knowingly leave runtime errors.
3. Never duplicate large sections of code unnecessarily.
4. Never create unnecessary systems.
5. Never sacrifice gameplay for visual effects.
6. Never use copyrighted assets without permission.
7. Never add online multiplayer.
8. Never add unnecessary backend infrastructure.
9. Keep the game lightweight.
10. Keep the code maintainable.

---

# AUTONOMOUS DEBUGGING

Whenever you encounter an error:

1. Identify the root cause.
2. Inspect related files.
3. Fix the smallest appropriate part.
4. Run the project again.
5. Verify the fix.
6. Continue development.

Do not repeatedly rewrite working systems.

Do not hide errors.

Do not ignore warnings that could cause future problems.

---

# DESIGN PRIORITY

When making decisions, use this priority:

1. FUN
2. RESPONSIVENESS
3. PERFORMANCE
4. SIMPLICITY
5. POLISH
6. CONTENT
7. EXTRA FEATURES

If a feature makes the game more complicated but not more fun, don't add it.

If a visual effect hurts performance, simplify it.

If a system can be implemented more simply without reducing gameplay quality, choose the simpler solution.

---

# AUTONOMOUS DECISION MAKING

You have permission to make reasonable design decisions without asking me.

For example:

* UI spacing
* Animation timing
* Exact colors
* Enemy speed
* Score values
* XP values
* Coin rewards
* Difficulty curves
* Power-up duration
* SHIFT duration
* Menu layout

Use good game-design judgment.

Do not stop for minor decisions.

---

# CONTINUOUS DEVELOPMENT RULE

After completing each phase:

PHASE COMPLETE
↓
TEST
↓
FIX
↓
VERIFY
↓
NEXT PHASE

Continue until all realistic phases are completed.

At the end, provide a concise final report containing:

* What was built
* Current features
* Controls
* Final project structure
* Known limitations
* Build/export status
* Recommended next improvements

Do not ask me for permission to continue between phases.

START NOW.

Begin with Phase 1 and autonomously continue through the entire development roadmap.
