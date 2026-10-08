# PREMIUM UI/UX REQUIREMENT

The UI must NOT look like a basic student project or default Godot interface.

Design SNAKE//SHIFT as a polished commercial arcade game.

## VISUAL STYLE

Use a futuristic neon arcade aesthetic:

* Dark background
* Neon cyan/blue/purple accents
* Subtle gradients
* Soft glow effects
* Glass-like panels where appropriate
* Rounded UI elements
* Strong visual hierarchy
* Smooth transitions
* Clean modern typography
* Minimal clutter
* High contrast
* Consistent spacing

The interface should feel inspired by modern premium mobile arcade games, while maintaining its own visual identity.

Do NOT copy the exact UI of another game.

---

# MAIN MENU

Create a visually impressive main menu.

The screen should contain:

SNAKE//SHIFT logo/title

Animated snake or energy element in the background.

Primary:

[ PLAY ]

Secondary:

[ MODES ]
[ SNAKES ]
[ MISSIONS ]
[ COLLECTION ]
[ SETTINGS ]

The PLAY button should be visually dominant.

Use subtle background animation.

Example atmosphere:

Dark futuristic arena
+
slow-moving particles
+
neon grid
+
animated snake silhouette
+
subtle lighting

---

# GAME HUD

The gameplay HUD must be minimal and readable.

Top-left:

SCORE
12,450

Top-center:

SHIFT indicator

Top-right:

pause button

Bottom:

Ability cards/buttons

Energy/combo information should appear without covering the gameplay area.

Do not fill the screen with UI.

---

# SHIFT UI

When a SHIFT is about to happen:

The screen should subtly change.

Example:

```
 ⚡ SHIFT INCOMING
```

Then display:

```
 CHAOS SHIFT
```

Use:

* Screen animation
* Glow
* Short transition
* Clear typography
* Appropriate sound

The player should immediately understand that something important is happening.

---

# POWER-UP UI

Power-ups should look like polished game abilities.

Each ability should have:

* Icon
* Cooldown indicator
* Activation animation
* Short name
* Visual feedback

Avoid plain rectangular buttons.

---

# GAME OVER SCREEN

Do not simply display:

GAME OVER

Create a polished result screen.

Example:

━━━━━━━━━━━━━━━━

RUN COMPLETE

12,450

BEST
15,820

LENGTH
87

COINS
+125

XP
+80

[ RETRY ]

[ MAIN MENU ]

━━━━━━━━━━━━━━━━

Use animated numbers where practical.

---

# SNAKE COLLECTION SCREEN

Create a modern collection interface.

Display:

Large snake preview

Snake name

Description

Ability

Stats

Unlock status

Example:

CYBER SNAKE

★★★★★ SPEED
★★★☆☆ DEFENSE

ABILITY:
DASH

[ SELECT ]

Locked snakes should have attractive locked-state UI rather than simply being hidden.

---

# MISSIONS SCREEN

Use cards.

Example:

┌────────────────────────────┐
│ COLLECTOR                  │
│                            │
│ Collect 50 Energy          │
│                            │
│ ███████████░░░  42 / 50    │
│                            │
│ Reward     +250 COINS      │
└────────────────────────────┘

Cards should have subtle animations and progress indicators.

---

# SETTINGS SCREEN

Use a clean modern settings layout.

Categories:

GAMEPLAY
AUDIO
CONTROLS
GRAPHICS

Use appropriate controls:

Toggle switches
Sliders
Selection buttons

Avoid default Godot controls when custom styling is practical.

---

# ANIMATIONS

UI should feel alive.

Use subtle:

* Fade transitions
* Slide transitions
* Scale animations
* Button hover effects
* Button press effects
* Panel transitions
* Number animations
* Unlock animations

Do NOT over-animate everything.

Animations should improve the experience rather than distract the player.

---

# RESPONSIVE DESIGN

The UI must work correctly on:

Small Android phones
Large Android phones
Tablet-like screens
Windows desktop
Different aspect ratios

Do not hardcode positions that break on different resolutions.

Use Godot Control nodes and appropriate containers/anchors.

---

# UI PERFORMANCE

Beautiful does NOT mean expensive.

Prefer:

* Simple gradients
* Lightweight shaders
* Small textures
* Particles used carefully
* Reusable UI components

Avoid expensive full-screen effects that could reduce FPS on low-end phones.

---

# DESIGN SYSTEM

Create a consistent design system.

Define:

Primary accent
Secondary accent
Background
Panel
Text
Muted text
Success
Warning
Danger

Define consistent:

Corner radius
Button height
Font sizes
Spacing
Margins
Icon sizes
Animation duration

Reuse these throughout the game.

---

# FINAL QUALITY BAR

Before considering the UI complete, ask yourself:

"Would this look embarrassing beside games on Google Play?"

If yes, improve it.

The final UI should look like a real indie commercial game rather than a programming demonstration.

Prioritize:

POLISHED
MODERN
CLEAN
FAST
READABLE
CONSISTENT
MEMORABLE
