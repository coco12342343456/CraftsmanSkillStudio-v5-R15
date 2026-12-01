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

## ⚠️ Important Notice for Live Games (Publish)

`KeyframeSequenceProvider:RegisterKeyframeSequence()` works **ONLY inside Roblox Studio Playtest**.
Before publishing a live game to Roblox:
1. Right-click each `SkillAnimation_R15` (`KeyframeSequence`) inside `Workspace.ExportedSkills_R15`.
2. Select **Save to Roblox** to publish it as an Animation Asset owned by your account/group.
3. Replace the Studio temporary ID with your published `rbxassetid://<AnimationId>`.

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
