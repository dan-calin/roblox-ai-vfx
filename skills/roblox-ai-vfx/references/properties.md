# Properties that decide how an effect looks

From the Roblox documentation, read in December 2026: [particle emitters](https://create.roblox.com/docs/effects/particle-emitters),
[ParticleEmitter](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter),
[Beam](https://create.roblox.com/docs/reference/engine/classes/Beam),
[Highlight](https://create.roblox.com/docs/reference/engine/classes/Highlight).
Lines marked "seen" are from tests in Studio, not from the documentation.

## ParticleEmitter

- **Rate**: at most 400 particles per second on a computer and 100 on a phone, for each emitter.
  Bursts look the same everywhere: `Enabled = false` and `Emit(count)`.
- **Lifetime**: 20 seconds at most.
- **Drag**: slows particles down exponentially, the higher the sooner (seen). A fast start with drag
  3 to 6 is what makes a burst feel like an impact. Without it sparks fly on at the same speed.
- **LightEmission**: 0 normal, 1 additive. Additive layers add up to white (seen).
- **LightInfluence**: 1 when inserted by hand in Studio, 0 with `Instance.new`. At 1 a glow is
  black at night.
- **Brightness**: multiplies the light when LightInfluence is 0.
- **ZOffset**: studs nearer to the camera (positive) or further away, the size on screen stays.
- **Orientation**: `FacingCamera`, `FacingCameraWorldUp`, `VelocityParallel`, `VelocityPerpendicular`.
- **Squash**: above 0 narrower and taller, below 0 wider and lower. For streaks along the path
  with `VelocityParallel` use a negative value (seen).
- **Shape**: `Box`, `Sphere`, `Cylinder`, `Disc`. Sphere and Cylinder do not work right under an
  Attachment, use a part. `ShapeStyle` `Surface` emits from the outside only.
- **Flipbooks**: 2x2, 4x4, 8x8 or custom, 30 frames per second at most. Phones that are short of
  memory turn them off, so the first frame has to look right alone.
- **TimeScale**: 0 to 1. At 0 the particles stand still, which is how `Kit.freeze` works.
- `Enabled = false` stops new particles, the old ones finish. `Clear()` removes them at once.

## Beam

- `FaceCamera = false` gives a ribbon that lies in the plane of its attachments, right for
  slashes. `true` is right for lasers and lightning.
- The curve follows the X axis of each attachment.
- **Segments**: 10 by default. A gradient with n colors needs at least n - 1.
- A beam without a texture has hard edges. For soft ones stretch the middle of a round glow along
  it: `TextureMode = Stretch`, `TextureLength = 0.1`, `TextureSpeed = 0`, `SetTextureOffset(0.45)` (seen).

## The rest

- **PointLight**: `Shadows = false` for effects. Range is 60 at most.
- **Highlight**: 255 on one client at once, more are ignored, and disabled ones count too.
- **Neon parts** turn white when they are bright. Put the color into a soft glow around them (seen).
- Parts of an effect: anchored, `CanCollide`, `CanTouch` and `CanQuery` off. Otherwise shots hit
  the effect.

## Built-in textures

All start with `rbxasset://textures/particles/`.

| File | What it is |
|---|---|
| `explosion01_implosion_main.dds` | soft round light, the most useful one. The bright part is less than half of its size |
| `explosion01_core_main.dds` | cloud of flame, already orange |
| `smoke_main.dds` | pale cloud, takes any color. It is thin: for dense smoke start `alpha` near 0 and use several |
| `sparkles_main.dds` | star with eight points |
| `fire_main.dds` | torn flame threads, dark warm brown. Dirty when it is not additive |
| `explosion01_shockwave_main.dds` | thick grey ring |
| `explosion01_smoke_main.dds` | very dark smoke |
