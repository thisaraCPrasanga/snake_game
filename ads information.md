You are an expert mobile game monetization designer and Godot 4 developer.

You are working on my game:

# SNAKE//SHIFT

SNAKE//SHIFT is a modern 2D arcade Snake game with:

* Classic Snake gameplay
* Roguelite elements
* Power-ups
* Enemies
* SHIFT events
* Boss battles
* Snake collection
* Missions
* Progression
* Cosmetics

The game should be free-to-play.

Your job is to design and implement a polished, player-friendly rewarded-ad system.

==================================================

# CORE MONETIZATION PHILOSOPHY

==================================================

Ads must feel like OPTIONAL gameplay opportunities.

Never make the game feel like:

"Watch an ad or you cannot play."

The player should always be able to continue playing without watching an ad.

Rewarded ads should provide meaningful but balanced benefits.

Priorities:

PLAYER EXPERIENCE

>

RETENTION

>

FAIR REWARDS

>

MONETIZATION

Do NOT sacrifice gameplay quality just to show more ads.

==================================================

# AD TYPES

==================================================

Implement these five primary rewarded-ad opportunities.

---

1. SAVE THE RUN

---

When the player dies during a run, show:

RUN TERMINATED

Score: 12,450
Length: 87

Then provide:

[ ⚡ SAVE RUN ]

"Watch a short video to continue."

If the player watches the rewarded ad successfully:

* Restore the player.
* Restore approximately 70% of the snake's previous length.
* Give a temporary Shield.
* Give approximately 3 seconds of invulnerability.
* Resume the run.
* Do NOT reset the score.
* Do NOT allow unlimited revives.

Maximum:

1 revive per run.

After the revive has been used:

"REVIVE USED"

Do not show another revive option during that run.

---

2. SHIFT OVERRIDE

---

When a particularly difficult SHIFT is about to occur, optionally show:

⚠️ CHAOS SHIFT

"An extreme SHIFT is approaching."

Offer:

[ WATCH → OVERRIDE ]

If the player watches successfully:

* Cancel the current SHIFT.
* Give a small temporary bonus.
* Continue gameplay normally.

Example bonus:

+10% energy collection for 20 seconds.

Do NOT make this available for every SHIFT.

It should feel like a rare emergency option.

---

3. DOUBLE RUN REWARD

---

When a run ends normally:

RUN COMPLETE

Coins earned:
125

XP earned:
80

Offer:

[ ×2 REWARD ]

"Watch a short video to double your run rewards."

If successfully completed:

Coins:
250

XP:
160

The player must explicitly choose this.

Never automatically launch the advertisement.

---

4. DIMENSIONAL PORTAL

---

Occasionally after a run, create a special event:

🌀 UNKNOWN DIMENSION

"An unstable dimension has appeared."

Offer:

[ ENTER PORTAL ]

The player watches a rewarded ad.

After successful completion:

Launch a short 20–30 second bonus challenge.

Example:

COLLECT AS MUCH ENERGY AS POSSIBLE.

The player gets a temporary special environment.

At the end:

Reward coins/XP/cosmetic fragments based on performance.

This should feel like a bonus gameplay event rather than simply receiving currency.

Do not show this after every run.

Use a cooldown.

---

5. DNA FRAGMENT

---

Create a long-term cosmetic collection system.

Example:

SECRET SNAKE DNA

7 / 10 fragments

The player can earn fragments through normal gameplay.

Occasionally allow:

[ WATCH → +1 DNA FRAGMENT ]

The rewarded ad gives one fragment.

Set reasonable daily limits.

When the player reaches the required fragments:

SECRET SNAKE UNLOCKED

This should be cosmetic or side-grade focused.

Do not make it pay-to-win.

==================================================

# OPTIONAL FUTURE AD SYSTEMS

==================================================

Design the architecture so these can be added later:

* Bonus Chest
* AI Prediction
* Time Rewind
* Lucky Reward
* Temporary XP Boost
* Temporary Coin Boost

Do NOT implement all of these now.

Keep the architecture extensible.

==================================================

# AD PLACEMENT RULES

==================================================

NEVER show a rewarded ad:

* Immediately when the player opens the game.
* During active gameplay without player interaction.
* Immediately after another advertisement.
* When the player is in the middle of an important action.
* In a way that blocks normal gameplay.

Do not interrupt the player unexpectedly.

Rewarded ads must always require an explicit user action.

==================================================

# AD COOLDOWN SYSTEM

==================================================

Create a central:

AdManager

It should manage:

* Whether an ad is available.
* Ad loading.
* Ad showing.
* Reward callbacks.
* Failed ads.
* Ad cooldowns.
* Daily limits.
* Session limits.
* Reward validation.
* Platform integration.

Do not put ad logic directly inside gameplay scripts.

Gameplay systems should communicate with AdManager through clean interfaces/signals.

==================================================

# REWARD VALIDATION

==================================================

IMPORTANT:

Never give a reward simply because the player pressed:

"Watch Ad"

The reward must only be granted after the advertising SDK reports that the rewarded advertisement was successfully completed.

Handle:

SUCCESS
FAILED
CANCELLED
NOT AVAILABLE
LOAD ERROR
SHOW ERROR

If the advertisement fails:

Do NOT remove anything from the player.

Do NOT punish the player.

Simply return them to the game.

==================================================

# DAILY LIMITS

==================================================

Create configurable limits.

Example initial configuration:

Save Run:
1 per run

Double Reward:
3 per day

Dimensional Portal:
2 per day

DNA Fragment:
2 per day

SHIFT Override:
2 per day

Make all limits configurable from one configuration file.

Do not hardcode limits into individual gameplay scripts.

==================================================

# AD FREQUENCY

==================================================

Do not aggressively push ads.

Use cooldowns.

Example:

Minimum time between rewarded-ad opportunities:
approximately 60 seconds.

However, gameplay context should take priority.

The player should never feel trapped in an advertising loop.

==================================================

# AD UI DESIGN

==================================================

The rewarded-ad buttons must match the game's visual identity.

Use the SNAKE//SHIFT futuristic neon style.

Do NOT create ugly generic buttons saying:

WATCH AD

Instead use contextual UI.

Example:

⚡ SAVE THE RUN

Continue your run with:

70% LENGTH

* SHIELD
  + 3 SEC INVULNERABILITY

[ WATCH & CONTINUE ]

[ END RUN ]

Another example:

DOUBLE REWARD

125 COINS

↓

250 COINS

[ WATCH & DOUBLE ]

[ CONTINUE ]

Make the value immediately understandable.

==================================================

# REWARD PREVIEW

==================================================

Always tell the player what they will receive BEFORE they choose to watch.

Never use misleading wording.

Good:

"Watch a rewarded video to receive +250 coins."

Bad:

"Watch to see what happens!"

The player should understand the benefit.

==================================================

# AD SDK ARCHITECTURE

==================================================

Do not tightly couple the game to one advertising provider.

Create an abstraction layer.

Example conceptual architecture:

AdManager
↓
RewardedAdProvider
↓
Platform implementation

This allows the advertising provider to be changed later.

The core game should not need major changes if the advertising SDK changes.

For development/testing:

Create a mock/test advertisement provider.

This allows the entire reward system to be tested without real advertisements.

==================================================

# DEVELOPMENT MODE

==================================================

Create:

DevelopmentAdProvider

It should simulate:

Ad loaded
Ad started
Ad completed
Ad failed
Ad cancelled

This is extremely important.

I need to be able to test all reward flows without waiting for real advertisements.

Clearly separate:

DEVELOPMENT
and
PRODUCTION

Do not accidentally use test/mock rewards in the production build.

==================================================

# PLATFORM SUPPORT

==================================================

Architecture should support:

Android
Windows

However:

Prioritize Android rewarded advertisements.

For Windows, use a mock/no-ad implementation unless a compatible advertising provider is explicitly configured.

Never break the Windows version because an Android ad SDK is unavailable.

==================================================

# ANALYTICS ARCHITECTURE

==================================================

Create an optional analytics interface.

Track events conceptually such as:

rewarded_ad_offer
rewarded_ad_started
rewarded_ad_completed
rewarded_ad_failed
save_run_used
double_reward_used
portal_used
dna_reward_used
shift_override_used

Do not collect unnecessary personal information.

Keep analytics modular so a provider can be connected later.

==================================================

# ECONOMY BALANCE

==================================================

Do not allow rewarded advertisements to destroy the game's economy.

Example:

If normal gameplay gives:

100 coins

A rewarded ad can give:

+100 coins

But players should still be able to progress normally without advertisements.

The player should never need to watch ads just to unlock basic gameplay.

Ads should accelerate progression, not replace gameplay.

==================================================

# COSMETIC MONETIZATION

==================================================

The game should primarily monetize through:

Optional rewarded ads
+
Cosmetics

Avoid pay-to-win mechanics.

Possible cosmetic rewards:

Snake skins
Trail effects
Arena themes
Death effects
Spawn effects
Profile decorations

Do not lock the basic game behind monetization.

==================================================

# FUTURE IAP SUPPORT

==================================================

Do not implement purchases yet.

However, structure the economy so future additions are possible:

Remove Ads
Premium cosmetic packs
Special cosmetic bundles

Do not create the purchase UI now.

==================================================

# UX REQUIREMENTS

==================================================

Every rewarded-ad interaction should follow:

PLAYER ACTION
↓
CLEAR REWARD PREVIEW
↓
PLAYER CONFIRMS
↓
AD
↓
SUCCESS/FAILURE
↓
REWARD OR NO REWARD
↓
CLEAR FEEDBACK

Example:

Player taps:

[ WATCH & DOUBLE ]

Then:

"Advertisement starting..."

Advertisement completes.

Then:

"REWARD RECEIVED!"

+250 COINS
+80 XP

Use a short satisfying animation.

==================================================

# IMPORTANT EDGE CASES

==================================================

Handle all of these:

* Internet unavailable
* Ad not loaded
* Ad loading
* Player closes ad
* Ad fails
* App loses focus
* Player backgrounds the app
* Player returns to the game
* Player dies while an ad is loading
* Player tries to claim the same reward twice
* Game restarts after ad completion
* App crashes during reward flow
* Daily limit reached

Never duplicate rewards.

Never lose earned rewards unnecessarily.

==================================================

# IMPLEMENTATION ORDER

==================================================

Implement in this order:

PHASE A
AdManager architecture

PHASE B
Mock rewarded-ad provider

PHASE C
Save the Run

PHASE D
Double Run Reward

PHASE E
SHIFT Override

PHASE F
Dimensional Portal

PHASE G
DNA Fragment

PHASE H
Cooldowns and daily limits

PHASE I
Analytics interface

PHASE J
UI polish

PHASE K
Production advertising provider abstraction

PHASE L
Final testing

After every phase:

1. Inspect the implementation.
2. Run the game.
3. Test success.
4. Test failure.
5. Test cancellation.
6. Test unavailable ads.
7. Test duplicate reward prevention.
8. Fix problems.
9. Continue automatically.

Do NOT wait for my approval between phases.

==================================================

# FINAL QUALITY STANDARD

==================================================

The final monetization system should feel like:

"Here's an optional opportunity that helps me."

NOT:

"This game keeps asking me to watch advertisements."

The player should be able to play SNAKE//SHIFT for a long session without being forced to watch anything.

Rewarded advertisements should feel like part of the game's futuristic world.

For example:

Instead of:

WATCH AD

Use:

⚡ SIGNAL DETECTED

"An emergency recovery signal is available."

[ ACCEPT SIGNAL ]

This is the experience we want.

==================================================

# FINAL TASK

==================================================

Inspect the existing SNAKE//SHIFT project.

Do not rewrite working gameplay unnecessarily.

Integrate this monetization architecture into the existing project.

Create clean reusable systems.

Use mock advertisements during development.

Test every reward path.

Fix all errors automatically.

Continue until the complete rewarded-ad system is implemented and tested.

Do not stop after one phase.

Do not ask me for permission to continue.

Start now.
