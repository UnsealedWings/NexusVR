# TACZ VR Bridge

A NeoForge 1.21.1 client mod that attaches **TACZ (Timeless and Classics Zero)** guns to your **Vivecraft** VR hands, inheriting controller rotation while leaving flatscreen and all non-gun items untouched.

## What it does
TACZ renders guns through vanilla `ItemInHandRenderer` (via its `KeepingItemRenderer` interface) and cancels the per-hand `RenderHandEvent` to draw the gun itself. Vivecraft's own item-positioning mixin never sees that path, so guns render in the wrong spot.

This mod hooks the same `RenderHandEvent` at a **higher priority** (runs before TACZ) and, for any `IGun` item, calls Vivecraft's public API:

```java
VRRenderingAPI.instance().setupRenderingAtHand(hand, poseStack);
```

That positions the gun at the VR hand/controller. Flatscreen (`isVanillaRenderPass()`) and non-gun items are skipped entirely.

## Building
Requirements: JDK 21, Gradle 8.10+.

1. Put these two JARs in a `libs/` folder next to `build.gradle`:
   - `vivecraft-1.21.1-1.3.15-neoforge.jar`
   - `tacz-neoforge-1.21.1-1.2.0-hotfix.jar`
2. Run:
   ```
   gradle build
   ```
3. Output: `build/libs/taczvr-bridge-1.0.0.jar`

## Deploy
Drop `taczvr-bridge-1.0.0.jar` into the instance `mods/` folder alongside Vivecraft and TACZ.
