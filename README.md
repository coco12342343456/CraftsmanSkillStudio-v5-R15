# Craftsman Skill Studio v5 (R15 — 50-Player Production Edition)

A lightweight, **< 0.2 KB/cast** R15 Skill & 3D Anime VFX ecosystem for Roblox Studio — built for **50-player servers**, **mobile stability**, and **clean, reliable Roblox AI integration**.

---

## Verified Benchmarks (Playtest)

| Metric | Measured Result |
| :--- | :--- |
| **Network Bandwidth / Cast** | **0.078 KB/cast** (~78 Bytes send, **< 0.2 KB total**) |
| **3D VFX Network Cost** | **0 KB** (100% Client-side rendering + Client `SFX_JSON`) |
| **Part Budget Cap** | **320 Parts** (PC) / **110 Parts** (Mobile) + **Part Pooling** |
| **Distance LOD** | `0–65 studs` (Full) / `65–150 studs` (Reduced) / `> 150 studs` (Culled) |
| **Heartbeat Scheduler** | **1 single central `Heartbeat`** (auto-disconnects when idle) |
| **`GroundDrag` (90-stud Raycast Trench)** | **24 pooled parts** |
| **Memory Leaks (after 20-cast spam)** | **0 leaks** (`ActiveParts = 0`, 100% recycled to pool) |

---

## ✅ Live Server Ready (v5.2 — Zero Animation ID Uploads Required!)

`CraftsmanVFXRenderer v5.2` includes a built-in **Live KeyframeSequence Player** that drives `joint.Transform` on `RunService.Stepped` for **both** modern `AnimationConstraint` R15 avatars and classic `Motor6D` R15 rigs/NPCs.
- Works **100% on Live Roblox Servers** immediately after publishing — no need to manually save 26+ Animation Asset IDs!
- Respects `BoneMask = "UpperBody"` (free movement while casting) and `FullBody`.

---

## Repository Layout

```text
CraftsmanSkillStudio-v5-R15/
├── README.md
├── CraftsmanSkillGenerator_v5_EN.html    # Open in any browser — English R15 Skill JSON Generator
├── CraftsmanSkillStudio_v5_R15.lua       # Drop into %LOCALAPPDATA%\Roblox\Plugins\
├── CraftsmanVFXRenderer.lua              # ReplicatedStorage (ModuleScript, v5.1)
├── SkillConfig.lua                       # ReplicatedStorage (ModuleScript, Auto-Loader)
├── SkillSystemServer.lua                 # ServerScriptService (Script, <0.2 KB/cast)
├── SkillClient.lua                       # StarterPlayerScripts (LocalScript)
└── README_AI_INTEGRATION.lua             # AI Integration Contract (auto-exported by plugin)
```

---

## Anti-Sameness & Custom Identity Features (v5.1)

- **Custom `meshId` & `texId` per layer**: Pass `"meshId": "rbxassetid://..."` and `"texId": "rbxassetid://..."` inside `CraftsmanVFX_JSON` layers to attach custom meshes/textures while keeping full Part Pooling.
- **Archetype Separation**: Split VFX stacks by archetype (`Slash`, `Caster`, `Brawler/GroundDrag`, `Void/Time`) instead of forcing one repeated base stack. Set `"txt": ""` or `false` to disable `MangaText`.
- **Lift-First Anti-Clip Guard**: Automatically lifts `LowerTorso.Y` on steep torso tilts/flips during validation so R15 animations never clip into the ground.
- **`GroundDrag` Brush**: Raycast-grounded rolling fissure & erupting trench slabs up to 130 studs with only ~24 pooled parts.
