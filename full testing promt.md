# SNAKE//SHIFT — COMPLETE ANDROID GAME TESTING, PERFORMANCE OPTIMIZATION, FILE SIZE REDUCTION AND GOOGLE PLAY RELEASE AUDIT

You are a senior Godot 4 game engineer, Android platform engineer, graphics and performance specialist, mobile game QA lead, Google Play release engineer, and AdMob integration specialist.

I have an existing Godot Android game called SNAKE//SHIFT.

I want you to perform the most comprehensive practical testing and optimization of the current project before publishing it worldwide on Google Play.

The most important objectives are:

1. Prevent crashes on different Android manufacturers.
2. Identify and fix delayed startup crashes.
3. Improve game performance and frame pacing.
4. Reduce APK/AAB download and installed size.
5. Reduce memory usage and loading time.
6. Improve low-end phone compatibility.
7. Verify all gameplay mechanics.
8. Verify responsive layouts and Android navigation.
9. Validate banner and rewarded advertisements.
10. Prevent save-data loss.
11. Validate privacy, security, and Android release configuration.
12. Verify Google Play production readiness.

DO NOT rebuild the game.

DO NOT unnecessarily redesign the UI.

DO NOT remove gameplay features.

DO NOT blindly reduce graphics quality.

DO NOT make unmeasured performance claims.

Preserve the cute, clean, attractive, and smooth visual design.

## EXISTING PROJECT FACTS

Read `docs/responsive_report.md` completely before doing anything else.

Previously reported configuration:

- Godot 4.7.2.
- GL Compatibility renderer.
- 720 × 1280 base canvas.
- Android portrait-first game.
- Single Snake game with multiple modes, worlds, and abilities.
- Android AdMob integration.
- Native banner overlays.
- Rewarded advertisements.
- Target SDK 36.
- Minimum SDK 24.
- Previous signed test AAB: approximately 60.8 MB.
- Existing responsive-layout improvements.
- Previous responsive commit: 1ac2d7d.

Previous tests reported:

- 18 simulated layouts passed.
- 13 automated checks passed.
- 582 text contrast checks passed.
- Samsung phone performance approximately 46–59 FPS during one test.
- Occasional frame hitches of approximately 90–145 ms.
- Native memory around 134 MB in one measurement.
- Earlier 540×960 emulator termination was traced to intentional Android Back navigation.

IMPORTANT:

Verify the actual current repository, builds, and configurations. These are historical report results, not guaranteed current facts.

## CRITICAL ADDITIONAL CONTEXT: XIAOMI CRASH

A previous Android game developed by me worked correctly on a Samsung phone but unexpectedly closed on a Xiaomi phone approximately 7 seconds after startup.

The previous game's source code and Xiaomi crash logs may not be available.

Do not assume the current project shares that bug.

However, treat this history as a reason to prioritize delayed initialization, hardware-specific graphics, AdMob, memory, and startup stability testing.

A reproducible crash in the current game is a PUBLIC RELEASE BLOCKER.

---

# PHASE 1 — PROJECT DISCOVERY

Inspect the complete repository.

Identify:

- Every scene and script.
- Gameplay systems.
- Autoload singletons.
- Game modes.
- Worlds.
- Snake abilities.
- Resource management.
- Texture assets.
- Audio assets.
- Fonts.
- Shaders.
- Android plugins.
- Advertising integration.
- Save-data systems.
- Build scripts.
- Test scripts.
- Export presets.
- Android manifests.
- Gradle dependencies.

Review Git status.

Check for uncommitted changes and preserve them.

Read all existing QA reports.

Create an inventory of systems requiring tests.

Find duplicated assets, unused scenes, unused resources, and potential performance hotspots.

Before making major changes, document the baseline configuration and test results.

---

# PHASE 2 — DELAYED CRASH AND STARTUP STABILITY TESTING

Priority: CRITICAL

Test startup stability over the following intervals:

- 0–3 seconds.
- 3–7 seconds.
- 7–15 seconds.
- 15–30 seconds.
- 30–60 seconds.
- 1–5 minutes.
- 5–15 minutes.

For each interval, check:

- App remains alive.
- No exceptions.
- No native crashes.
- No ANRs.
- No unusual memory spikes.
- No invalid callbacks.
- No unexpected activity destruction.
- No graphics failures.
- No audio initialization failures.

Investigate operations occurring after startup, particularly:

- Deferred scene loading.
- AdMob SDK initialization.
- Banner initialization.
- Rewarded-ad preloading.
- Timers.
- Resource loading.
- Texture uploads.
- Shader compilation.
- Save-file reads.
- Network callbacks.
- Signal connections.
- Plugin initialization.

Perform at least 20 repeated cold launches per accessible physical-device configuration when practical.

For each launch, keep the app open for at least 60 seconds.

Run different test conditions:

A. Online, with test ads.

B. Offline.

C. Slow network.

D. Controlled ad-disabled diagnostic build.

E. Game launched directly into gameplay where safely supported.

F. Game left on the main menu.

G. App backgrounded and restored during initialization.

Use temporary diagnostic configurations rather than permanently removing features.

Capture:

- Logcat.
- Android crash reports.
- Native tombstones where available.
- Process exit reasons.
- Godot error logs.
- Memory usage at termination.
- GPU driver errors.

Distinguish intentional exits, crashes, force-stops, ANRs, and low-memory kills.

Do not claim Xiaomi-specific compatibility without testing suitable Xiaomi hardware or obtaining relevant real-device evidence.

---

# PHASE 3 — CROSS-MANUFACTURER COMPATIBILITY

Priority: CRITICAL

Prioritize device families:

1. Xiaomi / Redmi / POCO.
2. Samsung.
3. OPPO.
4. Vivo.
5. Realme.
6. Motorola.
7. Google Pixel.
8. Other available Android manufacturers.

Test different chipsets and GPUs:

- Qualcomm Snapdragon / Adreno.
- MediaTek / Mali where applicable.
- Samsung Exynos / Mali or Xclipse where applicable.
- Other supported chipsets.

Record:

- Manufacturer.
- Model.
- Android version.
- MIUI / HyperOS version where applicable.
- Chipset.
- GPU.
- RAM.
- Screen resolution.
- Navigation mode.
- App version.
- Build fingerprint or identifying non-sensitive build information where useful.

Test:

- Cold launch.
- Main menu.
- Gameplay.
- All modes.
- Banner loading.
- Rewarded ads.
- Pause/resume.
- Process restart.
- 15-minute gameplay.
- 30-minute gameplay.
- Longer sessions where practical.

Use physical phones and supported device-testing services when available.

Do not represent generic emulator tests as actual Xiaomi, Samsung, or POCO hardware tests.

If devices are unavailable, report the gap and provide an executable manual test procedure.

---

# PHASE 4 — PERFORMANCE BASELINE AND FRAME HITCH INVESTIGATION

Priority: CRITICAL

The previous Samsung report found occasional frame spikes of 90–145 ms.

Investigate the actual root cause.

Measure:

- Average FPS.
- Median FPS where meaningful.
- Median frame time.
- P95 frame time.
- P99 frame time.
- Maximum frame time.
- CPU frame time.
- GPU frame time.
- Main-thread blocking.
- Script processing time.
- Physics processing time.
- Render time.
- Garbage collection.
- Memory allocation.
- Ad SDK callback timing.

Profile scenarios:

- App startup.
- Main menu.
- Normal Snake gameplay.
- High-speed Snake gameplay.
- Large Snake body.
- Many obstacles.
- Boss battle.
- Power-up activation.
- Heavy particles or visual effects.
- Pause.
- Resume.
- Game over.
- Restart.
- Switching modes.
- Advertisement loading.
- Rewarded-ad return.
- Saving progression.

Investigate potential causes:

- Excessive per-frame allocations.
- Repeated texture creation.
- Shader compilation.
- Synchronous file operations.
- Scene creation and deletion.
- Excessive CanvasItem redraw.
- Expensive particles.
- Resource loading on the main thread.
- Audio decoding.
- Ads SDK activity.
- Garbage collection.
- Unnecessary signal emissions.
- Excessive layout updates.
- Frequent timer callbacks.
- GPU synchronization.

Create a reproducible performance benchmark.

Record baseline metrics before optimization and compare with metrics after each change.

Fix measurable bottlenecks without changing gameplay rules.

Do not blindly remove effects, animations, or graphical detail.

---

# PHASE 5 — GODOT RENDERING OPTIMIZATION

Inspect Compatibility renderer settings.

Evaluate:

- Rendering backend compatibility.
- Sprite batching.
- Texture filtering.
- Texture import settings.
- Sprite atlases.
- CanvasItem redraw behavior.
- Multisampling settings.
- Offscreen rendering.
- Shader complexity.
- Particle complexity.
- Transparency and overdraw.
- Material duplication.
- Render target sizes.
- Texture memory.
- GPU driver behavior.

Check whether the current 4× MSAA or other anti-aliasing configuration provides enough visual improvement to justify its cost.

If beneficial, compare measured alternatives.

Prefer optimization that maintains equivalent appearance.

Before applying visual-quality trade-offs:

1. Capture baseline screenshots.
2. Benchmark current performance.
3. Test the alternative.
4. Compare image quality.
5. Compare performance.
6. Choose the best result.

Do not change the renderer without strong compatibility or performance evidence.

---

# PHASE 6 — FILE SIZE OPTIMIZATION

Priority: HIGH

The previous signed test AAB was approximately 60.8 MB.

My goal is to reduce the game download size and installed storage requirements as much as reasonably possible without compromising visual quality, gameplay, advertisements, or device compatibility.

First, measure actual file-size contributions.

Analyze:

- Base Android application.
- Godot engine libraries.
- Android ABI libraries.
- Gradle dependencies.
- AdMob SDK and transitive dependencies.
- Textures.
- Sprite sheets.
- Audio.
- Fonts.
- Shaders.
- Animations.
- Scenes.
- Scripts.
- Unused resources.
- Duplicated resources.
- Localization resources.
- Android resources.

Generate a file-size breakdown.

Determine which components make the bundle large.

Test safe optimization methods:

### Assets

- Find unused images.
- Find duplicate images.
- Identify oversized textures.
- Evaluate appropriate texture compression.
- Remove unnecessary transparency where useful.
- Review sprite atlas opportunities.
- Use correct import and mipmap settings.
- Avoid oversized source textures in release packages.
- Avoid unnecessary image re-encoding that degrades small pixel-art or illustrated assets.

### Audio

- Find unused audio.
- Find duplicate audio.
- Evaluate Ogg Vorbis and other appropriate codecs.
- Reduce unnecessarily high bitrates.
- Optimize sample rates based on actual playback requirements.
- Review mono versus stereo where appropriate.
- Preserve clear sound and music quality.

### Fonts

- Identify duplicate fonts.
- Remove unused font resources.
- Consider font subsetting only when safe for all languages and required glyphs.
- Avoid breaking fallback glyphs.

### Godot resources

- Audit export filters.
- Exclude test-only scenes from production exports where safe.
- Exclude development-only files.
- Exclude debug assets.
- Remove unused project resources only when proven unused.
- Preserve dynamically loaded resources.

### Android packaging

- Inspect ABI packaging.
- Determine whether unused architectures are included.
- Preserve required 64-bit support and device compatibility.
- Evaluate ABI-targeted Play delivery.
- Inspect dependency duplication.
- Review resources added by Android plugins.
- Use supported Gradle shrinking/resource shrinking only when compatible with Godot and installed plugins.
- Review R8/ProGuard keep rules for Java/Kotlin plugins where applicable.
- Preserve AdMob and required SDK functionality.

### Android App Bundle

Measure separately:

1. AAB file size.
2. Universal APK size where produced.
3. Estimated Play-delivered download size for representative devices.
4. Installed app footprint.
5. Runtime resource usage.

Use bundletool where available to analyze actual device-specific APK sets.

Do not confuse AAB upload size with user download size.

Compare before and after:

- Total AAB size.
- Delivered APK size.
- Installed size.
- Startup time.
- RAM usage.
- Graphics quality.
- Audio quality.
- Supported architectures.

Aim for meaningful reductions without inventing a target percentage.

Never remove essential native libraries or plugins just to reduce size.

---

# PHASE 7 — MEMORY OPTIMIZATION

Investigate:

- Texture memory.
- Native heap.
- Java heap.
- Godot object lifetime.
- Scene references.
- Resource cache.
- Audio buffers.
- Temporary allocations.
- Unused nodes.
- Object leaks.
- Advertisement native views.
- Signal connection leaks.
- Shader and render target memory.

Run:

- Repeated restart.
- 30-minute gameplay.
- Repeated scene transitions.
- 100 repeated menu transitions when practical.
- Repeated ad load and hide.
- Background/resume.
- Memory pressure simulation.

Record memory over time.

Identify unbounded memory growth.

Reduce unnecessary retained objects.

Ensure cleanup is correct without prematurely freeing needed resources.

---

# PHASE 8 — BATTERY, THERMAL AND LOW-END PERFORMANCE

Test:

- Normal gameplay battery consumption.
- Background resource usage.
- CPU utilization.
- GPU utilization.
- Heat after 15, 30 and 60 minutes.
- Thermal throttling.
- Battery saver mode.
- Low-memory situations.
- Low-end GPUs.
- Reduced display refresh rates.
- Different screen resolutions.
- High and low device density.

Avoid unnecessary work when gameplay is paused.

Check that the application does not continue expensive rendering or processing when backgrounded unnecessarily.

Optimize without adding excessive complexity.

---

# PHASE 9 — COMPLETE GAMEPLAY TESTING

Inspect every real game mode and gameplay system.

Test:

- Movement.
- Turning.
- Collision.
- Food spawning.
- Obstacle spawning.
- Snake growth.
- Speed.
- Scoring.
- High scores.
- Difficulty.
- Boss mechanics.
- Abilities.
- Power-ups.
- Mission progression.
- Rewards.
- Character unlocks.
- Game over.
- Restart.
- Pause.
- Resume.
- Revive.
- Settings.
- Audio.
- Persistence.

Test edge cases:

- Rapid input.
- Multiple fingers.
- Maximum Snake length.
- Nearly full board.
- Fast movement.
- High scores.
- Repeated restarts.
- Invalid spawns.
- Duplicate events.
- Unexpected app interruptions.

Prevent progression exploits and duplicate rewards.

---

# PHASE 10 — RESPONSIVE UI AND ANDROID NAVIGATION

Rerun the existing layout audit.

Cover:

- Small phones.
- Standard phones.
- Tall phones.
- Tablets.
- Foldables.
- Different Android versions.
- Gesture navigation.
- Traditional three-button navigation.
- Display cut-outs.
- Rounded corners.
- Density changes.
- Edge-to-edge behavior.
- Resizing.
- Landscape large screens where Android permits.

Verify the board, HUD, controller, overlays and ads.

Test real navigation bars, not only immersive emulator mode.

No interactive game control may be inaccessible or hidden by a system UI element or banner.

---

# PHASE 11 — BANNER AD STABILITY AND POLICY TESTING

Verify:

- Load.
- Failure.
- Recovery.
- Refresh.
- Resize.
- Screen transition.
- Background/resume.
- Offline mode.
- Native Android view lifecycle.
- Safe area.
- Navigation bar interaction.
- Banner spacing.

Check accidental click risk near continuously operated Snake controls.

Review actual AdMob placement guidance.

If a persistent gameplay banner introduces unacceptable accidental-click risk, recommend an alternative placement on lower-interaction screens.

Do not claim an arbitrary spacing value guarantees policy compliance.

Never click live ads during testing.

---

# PHASE 12 — REWARDED AD RELIABILITY

Test:

- Loading.
- Success.
- Failure.
- Timeout.
- Offline.
- Cancellation.
- Completed view.
- Background interruptions.
- Closing the ad.
- Repeated taps.
- Duplicate callbacks.
- Reward state.
- Reward persistence.
- Scene restoration.
- Audio restoration.

Verify that every reward is granted only when eligible, and at most once per completed reward event.

Check Android plugin lifecycle handling.

Use test ad units during controlled testing.

---

# PHASE 13 — SAVE DATA INTEGRITY

Test:

- First launch.
- Saving.
- Loading.
- High scores.
- Coins.
- Unlocks.
- Missions.
- Settings.
- Daily rewards.
- App restart.
- Device reboot.
- App update.
- Process termination.
- Storage errors.
- Corrupt files.
- Interrupted writes.

Preserve backward compatibility.

Never uninstall the existing application or clear a real user's data without permission.

Use disposable test profiles where destructive testing is necessary.

---

# PHASE 14 — ANDROID LIFECYCLE

Test:

- Cold start.
- Warm start.
- App switching.
- Background.
- Foreground.
- Screen off.
- Screen on.
- Incoming call.
- Notifications.
- Low memory.
- Process recreation.
- Rotation.
- Window resizing.
- Activity recreation.
- Audio focus.
- Android Back behavior.

Check for crashes, ANRs, lost progress, duplicate initialization, and leaked native views.

---

# PHASE 15 — OFFLINE AND NETWORK STABILITY

Test:

- No internet.
- Airplane mode.
- Slow Wi-Fi.
- Mobile network.
- Network switching.
- Connection loss during ad loading.
- Connection recovery.
- High latency.
- Intermittent connectivity.

Ensure gameplay remains functional without an internet connection when designed to be offline.

Avoid blocking gameplay on advertising network operations.

---

# PHASE 16 — AUDIO TESTING

Test:

- Music.
- Sound effects.
- Pause.
- Mute.
- Volume changes.
- Ad interruption.
- Incoming calls.
- Bluetooth headphones.
- Screen lock.
- Background/foreground.
- Device silent mode and audio focus.

Prevent unintended background audio and sound duplication.

---

# PHASE 17 — ACCESSIBILITY AND USER EXPERIENCE

Verify:

- Touch target sizes.
- Text contrast.
- Text clipping.
- Game instructions.
- Button readability.
- Controller usability.
- Clear error states.
- Color accessibility.
- Game-over messages.
- Reward explanations.
- Navigation clarity.

Validate actual usability on small phones.

Do not rely solely on screenshots.

---

# PHASE 18 — SECURITY AND PRIVACY

Audit:

- Android permissions.
- Signing configuration.
- API credentials.
- Debug logging.
- Third-party SDKs.
- AdMob data collection.
- Privacy policy compatibility.
- Consent handling.
- Data Safety declarations.
- Age-targeting configurations.
- Saved data integrity.
- External links.
- Unnecessary Android components.

Check Google UMP consent behavior for applicable users.

Avoid unnecessary permissions and exposure of secrets.

---

# PHASE 19 — GOOGLE PLAY RELEASE COMPATIBILITY

Verify current official Play requirements where internet access is available.

Check:

- Target SDK.
- Supported minimum SDK.
- AAB format.
- Version code.
- Package name.
- Release signing.
- Play App Signing.
- 64-bit architecture.
- 16 KB native alignment.
- Store metadata.
- Privacy policy.
- Data Safety.
- Content rating.
- Ads declaration.
- Target audience.
- Permissions.
- Third-party licensing.
- Device compatibility.
- Android 15/16 behavior.
- Large-screen compatibility.
- Production AdMob configuration.

Verify that the production export guard behaves correctly.

Do not bypass the guard or embed credentials directly into source code.

---

# PHASE 20 — AUTOMATED AND DEVICE TEST EXECUTION

Run all relevant existing tests:

- check
- sim_test
- ads_test
- scroll_test
- ui_stress
- leak_test
- reset_test
- audio_test
- touch_test
- input_test
- layout_audit
- qa_stress
- contrast_check

Add focused tests for newly discovered issues.

Use Godot headless tests.

Use Android emulators where available.

Use ADB and logcat on authorized connected phones.

Perform repeated-launch tests.

Capture actual evidence.

Do not fabricate hardware coverage.

For unavailable devices, generate a clear human-executable test checklist.

---

# PHASE 21 — FINAL BEFORE/AFTER BENCHMARKS

Compare the original baseline against the optimized result.

Produce this table:

| Metric | Before | After | Improvement |
|---|---|---|---|
| AAB size | measured | measured | calculated |
| Estimated Play download | measured | measured | calculated |
| Installed app size | measured | measured | calculated |
| Cold start | measured | measured | calculated |
| Average FPS | measured | measured | calculated |
| P95 frame time | measured | measured | calculated |
| P99 frame time | measured | measured | calculated |
| Worst frame time | measured | measured | calculated |
| Native memory | measured | measured | calculated |
| Peak memory | measured | measured | calculated |
| Draw calls | measured | measured | calculated |
| Battery/thermal | measured | measured | evidence |
| Startup crash count | measured | measured | calculated |

If a metric cannot be measured, mark it NOT MEASURED.

Do not invent values.

For performance measurements, compare identical scenes, test duration, device configuration, and build type whenever possible.

---

# PHASE 22 — BUG FIXING

Classify defects:

P0: Serious data loss, security issue, or game unusable.

P1: Reproducible crashes, ANRs, major gameplay failure, severe performance defect, ad reward corruption, or likely publishing-policy blocker.

P2: Moderate functionality, compatibility or UX issue.

P3: Minor cosmetic issue.

Fix reproducible critical and high-priority issues within scope.

After each change:

- Re-run relevant tests.
- Check related features.
- Confirm no new regression.
- Compare performance and file-size impact.
- Document results.

Do not introduce speculative fixes without evidence.

Require approval before potentially destructive operations or major architectural changes.

---

# PHASE 23 — COMPLETE REPORT

Create:

`docs/production_readiness_report.md`

Include:

1. Project summary.
2. Current Git state.
3. Configuration findings.
4. Gameplay tests.
5. Cross-device test matrix.
6. Xiaomi/Redmi/POCO compatibility findings.
7. Delayed startup crash tests.
8. Rendering compatibility.
9. Performance baseline.
10. Performance fixes and measurements.
11. File-size breakdown.
12. File-size optimizations.
13. AAB and delivered APK comparisons.
14. Memory optimization.
15. Battery and thermal results.
16. Low-end device testing.
17. AdMob banner validation.
18. Rewarded-ad validation.
19. Save-data validation.
20. Android lifecycle tests.
21. Offline tests.
22. Privacy/security findings.
23. Google Play compliance checklist.
24. Automated regression results.
25. Emulator results.
26. Physical-device results.
27. Bugs found and fixed.
28. Unresolved issues.
29. Release blockers.
30. Final release recommendation.

For every test, mark:

PASS
FAIL
BLOCKED
NOT TESTED
NOT APPLICABLE

Give the actual environment and evidence.

Do not label tests as passed without execution.

---

# PHASE 24 — FINAL DECISION

Choose one:

A. Ready for internal testing.
B. Ready for closed testing.
C. Ready for production review, pending external verification.
D. Ready for public release based on completed evidence.
E. Not ready — critical blockers remain.

Explain the remaining work clearly.

## EXECUTION INSTRUCTIONS

Work in this order:

1. Inspect the project and existing report.
2. Record the baseline build and metrics.
3. Create the full test matrix.
4. Test startup crashes and stability.
5. Investigate performance hitches.
6. Optimize measurable performance bottlenecks.
7. Analyze AAB and APK size.
8. Optimize safe file-size opportunities.
9. Test rendering and memory.
10. Test game mechanics.
11. Test UI and input.
12. Test banners and rewarded ads.
13. Test persistence and lifecycle.
14. Validate Android compatibility.
15. Check privacy and Play requirements.
16. Run available device tests.
17. Re-run full regression tests.
18. Generate comparative benchmarks.
19. Produce the production-readiness report.
20. Clearly identify remaining real-device and Play Console checks.

Do not push or publish anything.

Do not commit unless I approve it.

Do not silently change signing credentials, package identity, game rules, or production monetization settings.

Focus on delivering a stable, efficient, lightweight and professional Android game that can be confidently taken through Google Play closed testing and production review.



# SNAKE//SHIFT — COMPLETE ANDROID GAME TESTING, PERFORMANCE OPTIMIZATION, FILE SIZE REDUCTION AND GOOGLE PLAY RELEASE AUDIT

You are a senior Godot 4 game engineer, Android platform engineer, graphics and performance specialist, mobile game QA lead, Google Play release engineer, and AdMob integration specialist.

I have an existing Godot Android game called SNAKE//SHIFT.

I want you to perform the most comprehensive practical testing and optimization of the current project before publishing it worldwide on Google Play.

The most important objectives are:

1. Prevent crashes on different Android manufacturers.
2. Identify and fix delayed startup crashes.
3. Improve game performance and frame pacing.
4. Reduce APK/AAB download and installed size.
5. Reduce memory usage and loading time.
6. Improve low-end phone compatibility.
7. Verify all gameplay mechanics.
8. Verify responsive layouts and Android navigation.
9. Validate banner and rewarded advertisements.
10. Prevent save-data loss.
11. Validate privacy, security, and Android release configuration.
12. Verify Google Play production readiness.

DO NOT rebuild the game.

DO NOT unnecessarily redesign the UI.

DO NOT remove gameplay features.

DO NOT blindly reduce graphics quality.

DO NOT make unmeasured performance claims.

Preserve the cute, clean, attractive, and smooth visual design.

## EXISTING PROJECT FACTS

Read `docs/responsive_report.md` completely before doing anything else.

Previously reported configuration:

- Godot 4.7.2.
- GL Compatibility renderer.
- 720 × 1280 base canvas.
- Android portrait-first game.
- Single Snake game with multiple modes, worlds, and abilities.
- Android AdMob integration.
- Native banner overlays.
- Rewarded advertisements.
- Target SDK 36.
- Minimum SDK 24.
- Previous signed test AAB: approximately 60.8 MB.
- Existing responsive-layout improvements.
- Previous responsive commit: 1ac2d7d.

Previous tests reported:

- 18 simulated layouts passed.
- 13 automated checks passed.
- 582 text contrast checks passed.
- Samsung phone performance approximately 46–59 FPS during one test.
- Occasional frame hitches of approximately 90–145 ms.
- Native memory around 134 MB in one measurement.
- Earlier 540×960 emulator termination was traced to intentional Android Back navigation.

IMPORTANT:

Verify the actual current repository, builds, and configurations. These are historical report results, not guaranteed current facts.

## CRITICAL ADDITIONAL CONTEXT: XIAOMI CRASH

A previous Android game developed by me worked correctly on a Samsung phone but unexpectedly closed on a Xiaomi phone approximately 7 seconds after startup.

The previous game's source code and Xiaomi crash logs may not be available.

Do not assume the current project shares that bug.

However, treat this history as a reason to prioritize delayed initialization, hardware-specific graphics, AdMob, memory, and startup stability testing.

A reproducible crash in the current game is a PUBLIC RELEASE BLOCKER.

---

# PHASE 1 — PROJECT DISCOVERY

Inspect the complete repository.

Identify:

- Every scene and script.
- Gameplay systems.
- Autoload singletons.
- Game modes.
- Worlds.
- Snake abilities.
- Resource management.
- Texture assets.
- Audio assets.
- Fonts.
- Shaders.
- Android plugins.
- Advertising integration.
- Save-data systems.
- Build scripts.
- Test scripts.
- Export presets.
- Android manifests.
- Gradle dependencies.

Review Git status.

Check for uncommitted changes and preserve them.

Read all existing QA reports.

Create an inventory of systems requiring tests.

Find duplicated assets, unused scenes, unused resources, and potential performance hotspots.

Before making major changes, document the baseline configuration and test results.

---

# PHASE 2 — DELAYED CRASH AND STARTUP STABILITY TESTING

Priority: CRITICAL

Test startup stability over the following intervals:

- 0–3 seconds.
- 3–7 seconds.
- 7–15 seconds.
- 15–30 seconds.
- 30–60 seconds.
- 1–5 minutes.
- 5–15 minutes.

For each interval, check:

- App remains alive.
- No exceptions.
- No native crashes.
- No ANRs.
- No unusual memory spikes.
- No invalid callbacks.
- No unexpected activity destruction.
- No graphics failures.
- No audio initialization failures.

Investigate operations occurring after startup, particularly:

- Deferred scene loading.
- AdMob SDK initialization.
- Banner initialization.
- Rewarded-ad preloading.
- Timers.
- Resource loading.
- Texture uploads.
- Shader compilation.
- Save-file reads.
- Network callbacks.
- Signal connections.
- Plugin initialization.

Perform at least 20 repeated cold launches per accessible physical-device configuration when practical.

For each launch, keep the app open for at least 60 seconds.

Run different test conditions:

A. Online, with test ads.

B. Offline.

C. Slow network.

D. Controlled ad-disabled diagnostic build.

E. Game launched directly into gameplay where safely supported.

F. Game left on the main menu.

G. App backgrounded and restored during initialization.

Use temporary diagnostic configurations rather than permanently removing features.

Capture:

- Logcat.
- Android crash reports.
- Native tombstones where available.
- Process exit reasons.
- Godot error logs.
- Memory usage at termination.
- GPU driver errors.

Distinguish intentional exits, crashes, force-stops, ANRs, and low-memory kills.

Do not claim Xiaomi-specific compatibility without testing suitable Xiaomi hardware or obtaining relevant real-device evidence.

---

# PHASE 3 — CROSS-MANUFACTURER COMPATIBILITY

Priority: CRITICAL

Prioritize device families:

1. Xiaomi / Redmi / POCO.
2. Samsung.
3. OPPO.
4. Vivo.
5. Realme.
6. Motorola.
7. Google Pixel.
8. Other available Android manufacturers.

Test different chipsets and GPUs:

- Qualcomm Snapdragon / Adreno.
- MediaTek / Mali where applicable.
- Samsung Exynos / Mali or Xclipse where applicable.
- Other supported chipsets.

Record:

- Manufacturer.
- Model.
- Android version.
- MIUI / HyperOS version where applicable.
- Chipset.
- GPU.
- RAM.
- Screen resolution.
- Navigation mode.
- App version.
- Build fingerprint or identifying non-sensitive build information where useful.

Test:

- Cold launch.
- Main menu.
- Gameplay.
- All modes.
- Banner loading.
- Rewarded ads.
- Pause/resume.
- Process restart.
- 15-minute gameplay.
- 30-minute gameplay.
- Longer sessions where practical.

Use physical phones and supported device-testing services when available.

Do not represent generic emulator tests as actual Xiaomi, Samsung, or POCO hardware tests.

If devices are unavailable, report the gap and provide an executable manual test procedure.

---

# PHASE 4 — PERFORMANCE BASELINE AND FRAME HITCH INVESTIGATION

Priority: CRITICAL

The previous Samsung report found occasional frame spikes of 90–145 ms.

Investigate the actual root cause.

Measure:

- Average FPS.
- Median FPS where meaningful.
- Median frame time.
- P95 frame time.
- P99 frame time.
- Maximum frame time.
- CPU frame time.
- GPU frame time.
- Main-thread blocking.
- Script processing time.
- Physics processing time.
- Render time.
- Garbage collection.
- Memory allocation.
- Ad SDK callback timing.

Profile scenarios:

- App startup.
- Main menu.
- Normal Snake gameplay.
- High-speed Snake gameplay.
- Large Snake body.
- Many obstacles.
- Boss battle.
- Power-up activation.
- Heavy particles or visual effects.
- Pause.
- Resume.
- Game over.
- Restart.
- Switching modes.
- Advertisement loading.
- Rewarded-ad return.
- Saving progression.

Investigate potential causes:

- Excessive per-frame allocations.
- Repeated texture creation.
- Shader compilation.
- Synchronous file operations.
- Scene creation and deletion.
- Excessive CanvasItem redraw.
- Expensive particles.
- Resource loading on the main thread.
- Audio decoding.
- Ads SDK activity.
- Garbage collection.
- Unnecessary signal emissions.
- Excessive layout updates.
- Frequent timer callbacks.
- GPU synchronization.

Create a reproducible performance benchmark.

Record baseline metrics before optimization and compare with metrics after each change.

Fix measurable bottlenecks without changing gameplay rules.

Do not blindly remove effects, animations, or graphical detail.

---

# PHASE 5 — GODOT RENDERING OPTIMIZATION

Inspect Compatibility renderer settings.

Evaluate:

- Rendering backend compatibility.
- Sprite batching.
- Texture filtering.
- Texture import settings.
- Sprite atlases.
- CanvasItem redraw behavior.
- Multisampling settings.
- Offscreen rendering.
- Shader complexity.
- Particle complexity.
- Transparency and overdraw.
- Material duplication.
- Render target sizes.
- Texture memory.
- GPU driver behavior.

Check whether the current 4× MSAA or other anti-aliasing configuration provides enough visual improvement to justify its cost.

If beneficial, compare measured alternatives.

Prefer optimization that maintains equivalent appearance.

Before applying visual-quality trade-offs:

1. Capture baseline screenshots.
2. Benchmark current performance.
3. Test the alternative.
4. Compare image quality.
5. Compare performance.
6. Choose the best result.

Do not change the renderer without strong compatibility or performance evidence.

---

# PHASE 6 — FILE SIZE OPTIMIZATION

Priority: HIGH

The previous signed test AAB was approximately 60.8 MB.

My goal is to reduce the game download size and installed storage requirements as much as reasonably possible without compromising visual quality, gameplay, advertisements, or device compatibility.

First, measure actual file-size contributions.

Analyze:

- Base Android application.
- Godot engine libraries.
- Android ABI libraries.
- Gradle dependencies.
- AdMob SDK and transitive dependencies.
- Textures.
- Sprite sheets.
- Audio.
- Fonts.
- Shaders.
- Animations.
- Scenes.
- Scripts.
- Unused resources.
- Duplicated resources.
- Localization resources.
- Android resources.

Generate a file-size breakdown.

Determine which components make the bundle large.

Test safe optimization methods:

### Assets

- Find unused images.
- Find duplicate images.
- Identify oversized textures.
- Evaluate appropriate texture compression.
- Remove unnecessary transparency where useful.
- Review sprite atlas opportunities.
- Use correct import and mipmap settings.
- Avoid oversized source textures in release packages.
- Avoid unnecessary image re-encoding that degrades small pixel-art or illustrated assets.

### Audio

- Find unused audio.
- Find duplicate audio.
- Evaluate Ogg Vorbis and other appropriate codecs.
- Reduce unnecessarily high bitrates.
- Optimize sample rates based on actual playback requirements.
- Review mono versus stereo where appropriate.
- Preserve clear sound and music quality.

### Fonts

- Identify duplicate fonts.
- Remove unused font resources.
- Consider font subsetting only when safe for all languages and required glyphs.
- Avoid breaking fallback glyphs.

### Godot resources

- Audit export filters.
- Exclude test-only scenes from production exports where safe.
- Exclude development-only files.
- Exclude debug assets.
- Remove unused project resources only when proven unused.
- Preserve dynamically loaded resources.

### Android packaging

- Inspect ABI packaging.
- Determine whether unused architectures are included.
- Preserve required 64-bit support and device compatibility.
- Evaluate ABI-targeted Play delivery.
- Inspect dependency duplication.
- Review resources added by Android plugins.
- Use supported Gradle shrinking/resource shrinking only when compatible with Godot and installed plugins.
- Review R8/ProGuard keep rules for Java/Kotlin plugins where applicable.
- Preserve AdMob and required SDK functionality.

### Android App Bundle

Measure separately:

1. AAB file size.
2. Universal APK size where produced.
3. Estimated Play-delivered download size for representative devices.
4. Installed app footprint.
5. Runtime resource usage.

Use bundletool where available to analyze actual device-specific APK sets.

Do not confuse AAB upload size with user download size.

Compare before and after:

- Total AAB size.
- Delivered APK size.
- Installed size.
- Startup time.
- RAM usage.
- Graphics quality.
- Audio quality.
- Supported architectures.

Aim for meaningful reductions without inventing a target percentage.

Never remove essential native libraries or plugins just to reduce size.

---

# PHASE 7 — MEMORY OPTIMIZATION

Investigate:

- Texture memory.
- Native heap.
- Java heap.
- Godot object lifetime.
- Scene references.
- Resource cache.
- Audio buffers.
- Temporary allocations.
- Unused nodes.
- Object leaks.
- Advertisement native views.
- Signal connection leaks.
- Shader and render target memory.

Run:

- Repeated restart.
- 30-minute gameplay.
- Repeated scene transitions.
- 100 repeated menu transitions when practical.
- Repeated ad load and hide.
- Background/resume.
- Memory pressure simulation.

Record memory over time.

Identify unbounded memory growth.

Reduce unnecessary retained objects.

Ensure cleanup is correct without prematurely freeing needed resources.

---

# PHASE 8 — BATTERY, THERMAL AND LOW-END PERFORMANCE

Test:

- Normal gameplay battery consumption.
- Background resource usage.
- CPU utilization.
- GPU utilization.
- Heat after 15, 30 and 60 minutes.
- Thermal throttling.
- Battery saver mode.
- Low-memory situations.
- Low-end GPUs.
- Reduced display refresh rates.
- Different screen resolutions.
- High and low device density.

Avoid unnecessary work when gameplay is paused.

Check that the application does not continue expensive rendering or processing when backgrounded unnecessarily.

Optimize without adding excessive complexity.

---

# PHASE 9 — COMPLETE GAMEPLAY TESTING

Inspect every real game mode and gameplay system.

Test:

- Movement.
- Turning.
- Collision.
- Food spawning.
- Obstacle spawning.
- Snake growth.
- Speed.
- Scoring.
- High scores.
- Difficulty.
- Boss mechanics.
- Abilities.
- Power-ups.
- Mission progression.
- Rewards.
- Character unlocks.
- Game over.
- Restart.
- Pause.
- Resume.
- Revive.
- Settings.
- Audio.
- Persistence.

Test edge cases:

- Rapid input.
- Multiple fingers.
- Maximum Snake length.
- Nearly full board.
- Fast movement.
- High scores.
- Repeated restarts.
- Invalid spawns.
- Duplicate events.
- Unexpected app interruptions.

Prevent progression exploits and duplicate rewards.

---

# PHASE 10 — RESPONSIVE UI AND ANDROID NAVIGATION

Rerun the existing layout audit.

Cover:

- Small phones.
- Standard phones.
- Tall phones.
- Tablets.
- Foldables.
- Different Android versions.
- Gesture navigation.
- Traditional three-button navigation.
- Display cut-outs.
- Rounded corners.
- Density changes.
- Edge-to-edge behavior.
- Resizing.
- Landscape large screens where Android permits.

Verify the board, HUD, controller, overlays and ads.

Test real navigation bars, not only immersive emulator mode.

No interactive game control may be inaccessible or hidden by a system UI element or banner.

---

# PHASE 11 — BANNER AD STABILITY AND POLICY TESTING

Verify:

- Load.
- Failure.
- Recovery.
- Refresh.
- Resize.
- Screen transition.
- Background/resume.
- Offline mode.
- Native Android view lifecycle.
- Safe area.
- Navigation bar interaction.
- Banner spacing.

Check accidental click risk near continuously operated Snake controls.

Review actual AdMob placement guidance.

If a persistent gameplay banner introduces unacceptable accidental-click risk, recommend an alternative placement on lower-interaction screens.

Do not claim an arbitrary spacing value guarantees policy compliance.

Never click live ads during testing.

---

# PHASE 12 — REWARDED AD RELIABILITY

Test:

- Loading.
- Success.
- Failure.
- Timeout.
- Offline.
- Cancellation.
- Completed view.
- Background interruptions.
- Closing the ad.
- Repeated taps.
- Duplicate callbacks.
- Reward state.
- Reward persistence.
- Scene restoration.
- Audio restoration.

Verify that every reward is granted only when eligible, and at most once per completed reward event.

Check Android plugin lifecycle handling.

Use test ad units during controlled testing.

---

# PHASE 13 — SAVE DATA INTEGRITY

Test:

- First launch.
- Saving.
- Loading.
- High scores.
- Coins.
- Unlocks.
- Missions.
- Settings.
- Daily rewards.
- App restart.
- Device reboot.
- App update.
- Process termination.
- Storage errors.
- Corrupt files.
- Interrupted writes.

Preserve backward compatibility.

Never uninstall the existing application or clear a real user's data without permission.

Use disposable test profiles where destructive testing is necessary.

---

# PHASE 14 — ANDROID LIFECYCLE

Test:

- Cold start.
- Warm start.
- App switching.
- Background.
- Foreground.
- Screen off.
- Screen on.
- Incoming call.
- Notifications.
- Low memory.
- Process recreation.
- Rotation.
- Window resizing.
- Activity recreation.
- Audio focus.
- Android Back behavior.

Check for crashes, ANRs, lost progress, duplicate initialization, and leaked native views.

---

# PHASE 15 — OFFLINE AND NETWORK STABILITY

Test:

- No internet.
- Airplane mode.
- Slow Wi-Fi.
- Mobile network.
- Network switching.
- Connection loss during ad loading.
- Connection recovery.
- High latency.
- Intermittent connectivity.

Ensure gameplay remains functional without an internet connection when designed to be offline.

Avoid blocking gameplay on advertising network operations.

---

# PHASE 16 — AUDIO TESTING

Test:

- Music.
- Sound effects.
- Pause.
- Mute.
- Volume changes.
- Ad interruption.
- Incoming calls.
- Bluetooth headphones.
- Screen lock.
- Background/foreground.
- Device silent mode and audio focus.

Prevent unintended background audio and sound duplication.

---

# PHASE 17 — ACCESSIBILITY AND USER EXPERIENCE

Verify:

- Touch target sizes.
- Text contrast.
- Text clipping.
- Game instructions.
- Button readability.
- Controller usability.
- Clear error states.
- Color accessibility.
- Game-over messages.
- Reward explanations.
- Navigation clarity.

Validate actual usability on small phones.

Do not rely solely on screenshots.

---

# PHASE 18 — SECURITY AND PRIVACY

Audit:

- Android permissions.
- Signing configuration.
- API credentials.
- Debug logging.
- Third-party SDKs.
- AdMob data collection.
- Privacy policy compatibility.
- Consent handling.
- Data Safety declarations.
- Age-targeting configurations.
- Saved data integrity.
- External links.
- Unnecessary Android components.

Check Google UMP consent behavior for applicable users.

Avoid unnecessary permissions and exposure of secrets.

---

# PHASE 19 — GOOGLE PLAY RELEASE COMPATIBILITY

Verify current official Play requirements where internet access is available.

Check:

- Target SDK.
- Supported minimum SDK.
- AAB format.
- Version code.
- Package name.
- Release signing.
- Play App Signing.
- 64-bit architecture.
- 16 KB native alignment.
- Store metadata.
- Privacy policy.
- Data Safety.
- Content rating.
- Ads declaration.
- Target audience.
- Permissions.
- Third-party licensing.
- Device compatibility.
- Android 15/16 behavior.
- Large-screen compatibility.
- Production AdMob configuration.

Verify that the production export guard behaves correctly.

Do not bypass the guard or embed credentials directly into source code.

---

# PHASE 20 — AUTOMATED AND DEVICE TEST EXECUTION

Run all relevant existing tests:

- check
- sim_test
- ads_test
- scroll_test
- ui_stress
- leak_test
- reset_test
- audio_test
- touch_test
- input_test
- layout_audit
- qa_stress
- contrast_check

Add focused tests for newly discovered issues.

Use Godot headless tests.

Use Android emulators where available.

Use ADB and logcat on authorized connected phones.

Perform repeated-launch tests.

Capture actual evidence.

Do not fabricate hardware coverage.

For unavailable devices, generate a clear human-executable test checklist.

---

# PHASE 21 — FINAL BEFORE/AFTER BENCHMARKS

Compare the original baseline against the optimized result.

Produce this table:

| Metric | Before | After | Improvement |
|---|---|---|---|
| AAB size | measured | measured | calculated |
| Estimated Play download | measured | measured | calculated |
| Installed app size | measured | measured | calculated |
| Cold start | measured | measured | calculated |
| Average FPS | measured | measured | calculated |
| P95 frame time | measured | measured | calculated |
| P99 frame time | measured | measured | calculated |
| Worst frame time | measured | measured | calculated |
| Native memory | measured | measured | calculated |
| Peak memory | measured | measured | calculated |
| Draw calls | measured | measured | calculated |
| Battery/thermal | measured | measured | evidence |
| Startup crash count | measured | measured | calculated |

If a metric cannot be measured, mark it NOT MEASURED.

Do not invent values.

For performance measurements, compare identical scenes, test duration, device configuration, and build type whenever possible.

---

# PHASE 22 — BUG FIXING

Classify defects:

P0: Serious data loss, security issue, or game unusable.

P1: Reproducible crashes, ANRs, major gameplay failure, severe performance defect, ad reward corruption, or likely publishing-policy blocker.

P2: Moderate functionality, compatibility or UX issue.

P3: Minor cosmetic issue.

Fix reproducible critical and high-priority issues within scope.

After each change:

- Re-run relevant tests.
- Check related features.
- Confirm no new regression.
- Compare performance and file-size impact.
- Document results.

Do not introduce speculative fixes without evidence.

Require approval before potentially destructive operations or major architectural changes.

---

# PHASE 23 — COMPLETE REPORT

Create:

`docs/production_readiness_report.md`

Include:

1. Project summary.
2. Current Git state.
3. Configuration findings.
4. Gameplay tests.
5. Cross-device test matrix.
6. Xiaomi/Redmi/POCO compatibility findings.
7. Delayed startup crash tests.
8. Rendering compatibility.
9. Performance baseline.
10. Performance fixes and measurements.
11. File-size breakdown.
12. File-size optimizations.
13. AAB and delivered APK comparisons.
14. Memory optimization.
15. Battery and thermal results.
16. Low-end device testing.
17. AdMob banner validation.
18. Rewarded-ad validation.
19. Save-data validation.
20. Android lifecycle tests.
21. Offline tests.
22. Privacy/security findings.
23. Google Play compliance checklist.
24. Automated regression results.
25. Emulator results.
26. Physical-device results.
27. Bugs found and fixed.
28. Unresolved issues.
29. Release blockers.
30. Final release recommendation.

For every test, mark:

PASS
FAIL
BLOCKED
NOT TESTED
NOT APPLICABLE

Give the actual environment and evidence.

Do not label tests as passed without execution.

---

# PHASE 24 — FINAL DECISION

Choose one:

A. Ready for internal testing.
B. Ready for closed testing.
C. Ready for production review, pending external verification.
D. Ready for public release based on completed evidence.
E. Not ready — critical blockers remain.

Explain the remaining work clearly.

## EXECUTION INSTRUCTIONS

Work in this order:

1. Inspect the project and existing report.
2. Record the baseline build and metrics.
3. Create the full test matrix.
4. Test startup crashes and stability.
5. Investigate performance hitches.
6. Optimize measurable performance bottlenecks.
7. Analyze AAB and APK size.
8. Optimize safe file-size opportunities.
9. Test rendering and memory.
10. Test game mechanics.
11. Test UI and input.
12. Test banners and rewarded ads.
13. Test persistence and lifecycle.
14. Validate Android compatibility.
15. Check privacy and Play requirements.
16. Run available device tests.
17. Re-run full regression tests.
18. Generate comparative benchmarks.
19. Produce the production-readiness report.
20. Clearly identify remaining real-device and Play Console checks.

Do not push or publish anything.

Do not commit unless I approve it.

Do not silently change signing credentials, package identity, game rules, or production monetization settings.

Focus on delivering a stable, efficient, lightweight and professional Android game that can be confidently taken through Google Play closed testing and production review.




Rename my Android game from "SNAKE//SHIFT" to "Snake Shift" throughout the project.

Requirements:
- Update the displayed app name on Android and Google Play.
- Update the game title on the main menu, loading screen, and other UI screens.
- Update relevant documentation and user-facing text.
- Update the Android app label and relevant app metadata.
- Preserve the existing package name/application ID to avoid breaking app updates.
- Preserve saved data, gameplay, advertisements, and all other functionality.
- Do not change the signing keys.
- Update branding assets containing the old name where necessary.
- Verify the new name displays correctly after exporting and installing the Android build.
- Run regression tests after the rename.

The official game name must be exactly: **Snake Shift**.

Do not use "SNAKE//SHIFT" in any new user-facing content.