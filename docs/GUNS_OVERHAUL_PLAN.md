# Guns overhaul: plan for five weapon issues (2026-12-13)

Thread `claude/weapons-overhaul-20fd78`. Investigation only so far: no game code has changed.
Tested in my own Studio window (`guns-work.rbxlx`, built from master b8a1988, the same code as
`builds/ArenaStrike-final.rbxlx` and test35). Pictures are in `docs/screenshots/guns/overhaul/`.

---

## 1. Guns look one-handed to other players

**What I found (two-player local test, Frost Outpost, Player1 looking at Player2):**
- The two-handed hold *is* running on the other player: the weld is found, all 15 joints are found, the rig
  isn't throttled (checked out to 250 studs and looking away), and Stance/AimPitch arrive.
  So it's not a wrong build, a missing joint list, or throttling.
- The problem is the pose itself. The left hand can't reach the front of the rifle, so `LeftSlide` pulls it
  back along the gun until it can. On the AR it ends up 0.2-0.34 studs in front of the receiver, about 0.7 studs
  from the right hand. The two hands bunch together behind the magazine and the front half of the rifle
  sticks out with nothing holding it. From the side or behind, that reads as one hand.
  That matches your screenshot (`owner_report_one_handed.png`): two fists together at the back of the gun.
- Why it can't reach: in the Ready stance the gun sits about 1 stud in front of a point near the right
  shoulder, and the handguard is another 0.9 studs further out. That's further than the left arm reaches from
  the left shoulder.
- Pictures: `before_grip_front.jpg`, `before_grip_back_left.jpg`, `before_grip_side.jpg`. The test bodies
  showed black (this Studio can't load avatar assets), so I tinted Player2 locally to make the arms visible.
  Smooth bodies didn't load either, so their arm length is untested.

**Proposed fix:**
- A (Config only): pull the gun closer and more central (stock into the shoulder), turn the shoulders a bit
  more, and point the left elbow down. Moderate numbers, easy to undo.
- B (recommended: A plus a small code change): when the left hand can't reach, slide the *gun* back toward the
  body (up to a limit) before sliding the hand. The support hand stays out on the handguard, the way people
  really hold a rifle. Pistols are unchanged.

**Config the son can tune:** `GunHold.Ready/Aim/Sprint.Pos` and `Twist` (already there), new
`GunHold.LeftReachSlack` (how far the left arm may stretch) and `GunHold.GunPullBack` (how far the gun may move
toward the body to let the left hand reach).
**Two-player check:** yes, standing, aiming, running and shooting, from front, side and behind.
**Size:** medium.

---

## 2. AR 4x scope looks like the sniper scope

**What I found:** `Weapons.luau` treats the 4x exactly like the sniper (`wantScope = Sniper or Optic == "Scope4x"`):
the gun disappears and the full black sniper mask comes up (`before_4x_scope_overlay.jpg`). The zoom is
`ADSFov x 0.55` (AR: 55 -> 30 degrees), which is about 2.4x compared with hip view, not 4x.

**Proposed fix:** the 4x becomes a scope you look *through*. The gun stays on screen and the eye lines up with
the scope tube, the tube's eyepiece frames the view as a thin dark ring, a reticle is drawn on the lens
(SurfaceGui lines, no images), and the screen zooms in. No full-screen black mask. The sniper stays as it is.
- Option A (recommended): plain zoom with the scope body visible around the edge.
- Option B: as A, plus a soft dark vignette outside the eyepiece.

**Config:** `Optics.Scope4x.Fov` (zoom while aimed, default about 25 degrees, which is roughly 3x; 20 = true 4x),
`Optics.Scope4x.Reticle` ("Cross", "Chevron", "Dot"), reticle colour, lens tint.
**Two-player check:** no. **Size:** medium.

---

## 3. Iron sights: post too tall, shots land in the middle of it

**What I found (measured in play):** while standing still and aimed, the top of the front post is exactly on
screen centre on every gun. The problem is the viewmodel kick: each shot pushes the gun model up and tilts it
2.5 degrees, so the post jumps up and the centre lands partway down the post. It settles back about 0.1 s later,
but with full auto it's up most of the time. Numbers at a 1080p-tall screen:

| Gun | Post height on screen | Post top just after a shot | Where the centre sits on the post |
|---|---|---|---|
| AR | 55 px | 33 px above centre | 57% of the way down |
| SMG | 60 px | 25 px above | 39% down |
| Shotgun | 37 px | 29 px above | 73% down |
| Pistol | 14 px | 20 px above | below the post |
| Revolver | 47 px | 28 px above | 56% down |

(Recorded frame by frame on the AR: -34, -25, -18, -14, -8, ... -1, 0 px after each shot.)
Picture: `before_ar_aimed.jpg`.

**Proposed fix:**
- While aiming, the kick goes mostly straight back toward your eye instead of tipping up, so the post top stays
  on the centre (target: within 3 px). The view still climbs from recoil as now.
- Shorter front post: the tall stalk becomes a short post on a small base block, about half the height
  (AR 0.15 -> about 0.07 studs).
- Measure every iron-sight gun before and after, at rest and during firing.

**Config:** `ADSKickLift` (0 = sights stay put while aiming), `Iron.PostHeight` per gun.
**Two-player check:** no. **Size:** small.

---

## 4. Higher-quality textures for guns, grips and attachments

Skins recolour every part by role (main, accent, dark). Whatever we choose must keep that working.

| Option | Looks | Skins | Cost |
|---|---|---|---|
| A. Better materials per part (matte receiver, metal barrel, rubber/fabric grips) plus small detail parts (screws, grip ridges, rail notches, edge strips) | clear step up, still clean and blocky | keep working | small to medium, no uploads |
| B. Textures generated in code (EditableImage turned into MaterialVariants: brushed metal, grip stipple) | close to real textures | keep working (part colour tints the texture) | medium. Unproven: my quick test took the texture but didn't visibly show it. Uses client memory. Needs a proof first. |
| C. 3-4 texture images the owner uploads, used as MaterialVariants | best | keep working (part colour tints them) | small for me; needs the owner to upload |
| D. SurfaceAppearance or meshes | best | breaks skins and every anchor point | large; it's "Route B", not recommended |

Built-in Roblox material textures don't help at gun size: on a 0.3-stud part, Metal looks flat (I checked).
**Recommendation:** A now, then B as a short experiment if the son wants more. C if you're happy to upload a few
images. **Config:** `GunLook.Materials` (material per role), `GunLook.Details` (on/off).
**Two-player check:** no. **Size:** A is medium, B is medium.

---

## 5. Red dot in the spirit of a modern reflex/holo sight

**What I found:** the current red dot is a dark box hood with a 0.012-stud neon ball (`before_reddot_aimed.jpg`).

**Proposed fix (an original design):** a compact housing with a slightly slanted front hood, a thin frame around
a wide, lightly tinted glass pane, and a crisp reticle drawn on the glass with SurfaceGui frames (no images).
The reticle sits exactly on the sight line, so its centre is screen centre.
Reticle shapes to choose from: Dot, Circle-dot, Chevron, Cross.

**Config:** `Optics.RedDot.Reticle`, `ReticleColor`, `ReticleSize`, `GlassTint`, `GlassTransparency`.
**Two-player check:** no (others see the housing only). **Size:** small to medium.

---

## Build order (one at a time, before/after pictures each, son approves each)
1. Iron sights (3): small, measurable, quick to judge.
2. Grip (1): needs a two-player look.
3. Red dot (5), then 4x scope (2): they share the optic code.
4. Textures (4): biggest taste call, last.

Then one build `builds/ArenaStrike-test36-guns.rbxlx` with everything, and a section in PROGRESS.md.

## Item numbers (to confirm with the coordinator)
Suggested: new items 25 (grip), 26 (4x scope), 27 (iron sights), 28 (gun textures), 29 (red dot), rather
than reopening 5 and 19.
