# Craftsman Skill Studio v5 — Master Guide

> **Clean, practical reference for developers.**
> Covers what's new in v5.1, the full JSON schema table, how to read & use the ecosystem, the engineering philosophy behind it, and how to extend it into your own game's unique combat identity.

---

## 1. What's New in v5.1 (Update Highlights)

- **< 0.2 KB/cast Network Architecture** (measured **0.078 KB/cast** Client→Server): Server only validates & broadcasts `(character, skillId)`. All 3D VFX and `SFX_JSON` run **100% on the Client**.
- **50-Player Stability Guardrails**:
  - **Part Pooling** (`Part` & `WedgePart` recycled — `0` memory leaks, no GC stutters).
  - **Global Budget Cap**: `320` active VFX parts on PC, `110` on Mobile.
  - **Distance LOD**: `0–65 studs` (Full) → `65–150 studs` (Reduced) → `>150 studs` (Culled).
  - **Single Central `Heartbeat` Scheduler**: All procedural animations run in 1 loop and auto-disconnect when idle.
- **Anti-Sameness & Custom Identity**:
  - **5 Distinct Archetypes**: `Brawler/GroundDrag`, `Slash`, `Caster`, `Void/Time`, `Beam`.
  - **Custom `meshId` & `texId`** per VFX layer (attaches `SpecialMesh` cleanly and clears on recycle).
  - **Optional `MangaText`**: Leave `txt` blank (`""`) or `false` to disable text (no forced `"斬!!"`).
- **Lift-First Anti-Clip Guard**: Automatically lifts `LowerTorso.Y` on steep torso flips/slams so R15 rigs never clip into the ground.
- **New `GroundDrag` Brush**: Raycast-grounded rolling fissure & erupting trench slabs up to `130 studs` using only `~24` pooled parts.
- **Roblox AI-Ready**: Exporting automatically installs `ReplicatedStorage.CraftsmanVFXRenderer` and `Workspace.ExportedSkills_R15.README_AI_INTEGRATION`.

---

## 2. How to Use (Quick Start)

### Step 1: Install the Plugin
Copy `CraftsmanSkillStudio_v5_R15.lua` into your Roblox Studio local plugins folder:
```text
%LOCALAPPDATA%\Roblox\Plugins\
```
Restart Roblox Studio (or click **Reload** in Plugins).

### Step 2: Generate or Customize a Skill JSON
Open `CraftsmanSkillGenerator_v5_EN.html` in any browser:
1. Pick an **Archetype**, **Limb**, **Colors**, **Combat stats**, and optional **Custom `meshId`/`texId`**.
2. Click **Randomize Skill** or **Generate JSON**, then click **Copy JSON**.

### Step 3: Import & Export in Studio
1. Open **Craftsman Skill v4 (R15)** toolbar button in Roblox Studio.
2. Paste the JSON → Preview on the R15 Rig → Click **Export R15**.
3. The plugin creates `Workspace.ExportedSkills_R15.<SkillName>` AND auto-installs `ReplicatedStorage.CraftsmanVFXRenderer` + `README_AI_INTEGRATION`.

### Step 4: Wire Runtime Scripts (or Let Roblox AI Do It)
Drop the 4 files into your place:
- `CraftsmanVFXRenderer.lua` → `ReplicatedStorage` (`ModuleScript`)
- `SkillConfig.lua` → `ReplicatedStorage` (`ModuleScript`)
- `SkillSystemServer.lua` → `ServerScriptService` (`Script`)
- `SkillClient.lua` → `StarterPlayer.StarterPlayerScripts` (`LocalScript`)

> ⚠️ **CRITICAL FOR LIVE GAMES (PUBLISH):**
> `KeyframeSequenceProvider:RegisterKeyframeSequence()` works **ONLY in Roblox Studio Playtest**.
> Before publishing a live game, right-click each `SkillAnimation_R15` → **Save to Roblox** → use your published `rbxassetid://<AnimationId>`.

---

## 3. Complete JSON Schema Table

### A. Root Skill JSON Object

| Field | Type | Example | Purpose |
| :--- | :--- | :--- | :--- |
| `v` | `number` | `4` | Schema version (v4/v5 compatible) |
| `rig` | `string` | `"R15"` | Target rig type (`"R15"` 17-part hierarchy) |
| `name` | `string` | `"Solar_GroundDrag_R15"` | Exported folder name |
| `lifecycle` | `string` | `"Instant"` | `"Instant"`, `"Sustain"`, or `"Toggle"` |
| `locomotion` | `string` | `"Lock"` | `"Lock"` (roots caster briefly) or `"FreeWalk"` |
| `boneMask` | `string` | `"UpperBody"` | `"UpperBody"` (`Action2`) or `"FullBody"` (`Action`) |
| `anchorDir` | `string` | `"Front"` | `"Front"` (forward hitbox), `"Around360"`, `"GroundBelow"` |
| `combat` | `object` | `{dmg, radius, knockback}` | Damage, AOE radius (studs), knockback (`-` pulls target) |
| `sfx` | `object` | `{pre, impact, end}` | Timed client audio (`{id, d (ms), vol, pitch}`) |
| `animation` | `object` | `{frames: [...]}` | Ordered keyframe list |
| `vfx` | `object` | `{Slot_Primary: {...}}` | Named VFX slots mounted on R15 limbs |

### B. Animation Frame & R15 Joint Table

Each frame: `{ n: "Impact", d: 0.28, m: "Snap", v: "R", p: { RT: [x,y,z,rx,ry,rz], ... } }`

| Field | Values / Meaning |
| :--- | :--- |
| `n` | Frame name (`"Anticipation"`, `"LiftPeak"`, `"Impact"`, `"Follow"`, `"Recover"`) |
| `d` | Duration in seconds (`0.04` – `30.0`) |
| `m` | Easing mood (`"Smooth"`, `"Snap"`, `"Heavy"`, `"Linear"`) |
| `v` | `TriggerVFX` marker: `false` (none), `"L"`, `"R"`, `"T"`, `"LL"`, `"RL"`, `"ALL"` |
| `p` | Pose dictionary mapping joint keys to `[posX, posY, posZ, rotX°, rotY°, rotZ°]` |

| Joint Key | R15 Part | Joint Key | R15 Part | Joint Key | R15 Part |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `RT` | `LowerTorso` (Root) | `LUA` | `LeftUpperArm` | `LUL` | `LeftUpperLeg` |
| `UT` | `UpperTorso` (Waist) | `LLA` | `LeftLowerArm` | `LLL` | `LeftLowerLeg` |
| `NK` | `Head` (Neck) | `LH` | `LeftHand` | `LF` | `LeftFoot` |
| `RUA` | `RightUpperArm` | `RLA` | `RightLowerArm` | `RUL` | `RightUpperLeg` |
| `RH` | `RightHand` | `RLL` | `RightLowerLeg` | `RF` | `RightFoot` |

### C. VFX Layer Schema (`CraftsmanVFX_JSON`)

| Field | Type | Example | Purpose |
| :--- | :--- | :--- | :--- |
| `t` | `string` | `"GroundDrag"` | Brush type (see table below) |
| `d` | `number` | `40` | Delay after `TriggerVFX` in **milliseconds** |
| `dur` | `number` | `1.15` | Effect duration in seconds |
| `sz` | `[min, max]` | `[5.0, 90]` | Size / thickness / reach in studs |
| `c1`, `c2` | `[r,g,b]` | `[255, 90, 20]` | Primary & secondary RGB colors (`0–255`) |
| `em` | `number` | `12` | Count of needles / rocks / bolts / meteors |
| `txt` | `string \| false` | `"CRUSH!"` | `MangaText` label (`""` or `false` disables it) |
| `meshId` | `string` | `"rbxassetid://..."` | Optional custom `SpecialMesh` MeshId |
| `texId` | `string` | `"rbxassetid://..."` | Optional custom `SpecialMesh` TextureId |

**Supported Brushes (`t`):**
`GroundDrag`, `Beam`, `InkSlash`, `SlashArc`, `Crater3D`, `HollowRing`, `Ring`, `NeedleBurst`, `LaserGrid`, `ShatterWeb`, `Meteor`, `Lightning`, `SpiritPillar`, `DomainDome`, `BlackholeLens`, `Orbit`, `Debris`, `InkSplatter`, `ImpactFrame`, `Afterimage`, `MangaText`, `Light`, `Shake`, `SFX`, plus radial accents (`MagicSeal`, `RuneOrbit`, `CrownHalo`, `VortexBlades`, `PhantomBlades`, `VoidTear`, `DragonWave`).

---

## 4. Design Philosophy (How to Think About This System)

1. **Pure Data > Heavy Instances**: Exporting skills as compact JSON (`~0.8 KB`) + KeyframeSequences keeps places lightweight, version-controllable, and easy for both humans and AI to generate or edit.
2. **Server = Truth, Client = Spectacle**: Never replicate temporary VFX parts or Sound holders from the Server. Send 1 tiny RemoteEvent (`~78 bytes`) and let each Client render according to its own distance (LOD) and hardware budget (PC vs Mobile).
3. **Engine, Not a Cookie-Cutter Pack**: Avoid stamping the same 6 layers and `"斬!!"` on every skill. Combine **Archetypes + Lift-First Animation + Custom `meshId`/`texId`** so your game keeps a distinct visual silhouette.
4. **AI-Readable Contracts**: Putting `README_AI_INTEGRATION` and `CraftsmanVFXRenderer` directly inside the DataModel eliminates guesswork when working with Roblox AI Assistant.

---

## 5. How to Extend & Build Upon It

### Add Your Own Custom Brush
Open `CraftsmanVFXRenderer.lua` and add one entry to the `BRUSHES` table using `acquirePart`, `tweenAndRelease`, and `scheduleJob`:
```lua
BRUSHES.MyCustomWave = function(ctx)
	local p = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, toCol(ctx.layer.c1),
		Vector3.new(0.4, 2, 2), ctx.part.CFrame * CFrame.Angles(0, 0, math.rad(90)), 0.1)
	applyCustomMesh(p, ctx.layer)
	tweenAndRelease(p, TweenInfo.new(ctx.dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, 24 * ctx.scale, 24 * ctx.scale), Transparency = 1,
	})
end
```
Then use `"t": "MyCustomWave"` in any JSON — it automatically inherits Part Pooling, Budget Cap, and Distance LOD!

### Trigger a Brush Directly from Any Script
```lua
local CraftsmanVFX = require(game.ReplicatedStorage:WaitForChild("CraftsmanVFXRenderer"))
CraftsmanVFX.PlayBrush(character.HumanoidRootPart, "GroundDrag", {
	dur = 1.1, sz = {5, 90}, c1 = {255, 90, 20}, c2 = {255, 240, 160}
}, 1.0, true)
```

### Scale to a Full RPG / Battlegrounds Game
- Hook `SkillSystemServer` into your own Weapon / Class / Stamina / Blocking / Parrying system.
- Replace `SkillConfig` auto-sorting with unlockable skill trees or weapon-bound loadouts.
- Add swept hitbox raycasts for long-range `GroundDrag` and `Beam` skills so damage arrives in sync with the visual wave.
