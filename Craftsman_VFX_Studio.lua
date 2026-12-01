-- Craftsman VFX Studio v1.0 (Modular & Bulletproof Architecture)
-- Companion plugin to Craftsman Director Studio
-- 4 Clean Modules: VFXState | VFXPresets | VFXEngine | VFXUI
-- 100% Pure JSON Safe Share Code (Zero scripts/viruses, AI-compatible)

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Guaranteed Safe Toolbar (Created FIRST so button ALWAYS appears)
local toolbar = plugin:CreateToolbar("Craftsman Suite")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_VFX",
	"เปิด/ปิด Craftsman VFX Studio v1.0",
	"rbxassetid://6031094678"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 395, 680, 330, 440
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_VFX_Studio_v1", widgetInfo)
widget.Title = "Craftsman VFX Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. VFXState (Single Source of Truth) =================
local VFXState = {
	lang = "TH",
	activeTab = "Build",
	selectedCat = "Fire",
	targetPart = nil,
	layers = {}, -- { {t="Particle"|"Light"|"Ring", on=true, d=0, emit=25, c1={r,g,b}, c2={r,g,b}, sz={1.2,0}, spd={8,18}, life={0.2,0.45}, spr=180, glow=1, tex="Spark", br=5, rng=16, dur=0.25} }
	selectedLayerIdx = nil,
	masterScale = 1.0,
	timeScale = 1.0, -- 1.0 (Normal), 0.5 (Slow), 0.2 (Ultra Slow-Mo)
	isFrozen = false,
	stackMode = false, -- false = Replace, true = Stack multiple VFX layers together!
	activeParticles = {},
	activeTweens = {},
	loopMode = false,
	isLooping = false,
	lastHoverTime = 0,
	savedLibrary = {},
	activeBundle = nil,
	activeBundleSlot = nil,
}

-- ================= 2. VFXPresets (6 Textures + 20 Pro VFX Presets) =================
-- 100% Official Roblox Built-in rbxasset:// Textures (NEVER fail to load!)
local TEXTURES = {
	Spark = {label = "✨Spark", id = "rbxasset://textures/particles/sparkles_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Smoke = {label = "☁️Smoke", id = "rbxasset://textures/particles/smoke_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Ring  = {label = "⭕Glow",  id = "rbxasset://textures/particles/fire_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Bolt  = {label = "⚡Bolt",  id = "rbxasset://textures/particles/sparkles_main.dds", squash = 1.8, orient = Enum.ParticleOrientation.VelocityParallel},
	Flare = {label = "🌟Flare", id = "rbxasset://textures/particles/fire_sparks_main.dds", squash = 0.8, orient = Enum.ParticleOrientation.VelocityParallel},
	Pixel = {label = "⬜Pixel", id = "rbxasset://textures/whiteSquare.png", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
}
local TEX_ORDER = {"Spark", "Smoke", "Ring", "Bolt", "Flare", "Pixel"}

local PRESETS = {
	-- Fire / Explosion
	FireBurst = {
		{t="Particle", on=true, d=0, emit=32, c1={255,220,70}, c2={255,60,15}, sz={1.6,0}, spd={10,22}, life={0.25,0.5}, spr=180, glow=1, tex="Smoke"},
		{t="Particle", on=true, d=0, emit=24, c1={255,245,160}, c2={255,120,20}, sz={0.5,0}, spd={14,30}, life={0.2,0.45}, spr=180, glow=1, tex="Spark"},
		{t="Light", on=true, d=0, c1={255,140,40}, br=7, rng=20, dur=0.28},
		{t="Ring", on=true, d=30, c1={255,160,40}, sz={1,11}, dur=0.28},
	},
	Fireball = {
		{t="Particle", on=true, d=0, emit=28, c1={255,235,90}, c2={230,45,10}, sz={2.2,0.3}, spd={4,10}, life={0.3,0.55}, spr=45, glow=1, tex="Smoke"},
		{t="Light", on=true, d=0, c1={255,110,25}, br=6, rng=16, dur=0.35},
	},
	Embers = {
		{t="Particle", on=true, d=0, emit=40, c1={255,200,70}, c2={255,60,10}, sz={0.4,0}, spd={6,16}, life={0.5,1.1}, spr=90, glow=1, tex="Spark"},
	},
	NukeBlast = {
		{t="Ring", on=true, d=0, c1={255,230,120}, sz={2,22}, dur=0.45},
		{t="Particle", on=true, d=0, emit=55, c1={255,240,150}, c2={255,70,20}, sz={3.2,0.5}, spd={16,35}, life={0.4,0.85}, spr=180, glow=1, tex="Smoke"},
		{t="Light", on=true, d=0, c1={255,200,90}, br=12, rng=35, dur=0.5},
	},

	-- Lightning / Energy
	ThunderHit = {
		{t="Particle", on=true, d=0, emit=30, c1={220,245,255}, c2={60,175,255}, sz={1.4,0}, spd={14,28}, life={0.15,0.32}, spr=180, glow=1, tex="Bolt"},
		{t="Light", on=true, d=0, c1={110,210,255}, br=8, rng=22, dur=0.18},
		{t="Ring", on=true, d=0, c1={130,220,255}, sz={1,10}, dur=0.22},
	},
	PlasmaOrb = {
		{t="Particle", on=true, d=0, emit=24, c1={170,120,255}, c2={60,210,255}, sz={2.0,0.1}, spd={3,8}, life={0.35,0.65}, spr=180, glow=1, tex="Flare"},
		{t="Light", on=true, d=0, c1={130,140,255}, br=6, rng=18, dur=0.4},
	},
	SuperCharge = {
		{t="Particle", on=true, d=0, emit=36, c1={255,240,90}, c2={255,195,20}, sz={0.8,0}, spd={12,24}, life={0.25,0.5}, spr=60, glow=1, tex="Spark"},
		{t="Ring", on=true, d=0, c1={255,230,70}, sz={1,14}, dur=0.32},
		{t="Light", on=true, d=0, c1={255,220,80}, br=8, rng=22, dur=0.35},
	},
	VoidPulse = {
		{t="Ring", on=true, d=0, c1={175,60,255}, sz={1,14}, dur=0.38},
		{t="Particle", on=true, d=40, emit=35, c1={190,80,255}, c2={30,10,60}, sz={1.8,0}, spd={8,20}, life={0.35,0.7}, spr=180, glow=0.8, tex="Smoke"},
		{t="Light", on=true, d=0, c1={165,65,255}, br=7, rng=20, dur=0.35},
	},

	-- Ice / Magic
	FrostShatter = {
		{t="Particle", on=true, d=0, emit=34, c1={220,250,255}, c2={90,195,255}, sz={1.2,0}, spd={12,24}, life={0.25,0.55}, spr=180, glow=0.9, tex="Pixel"},
		{t="Ring", on=true, d=0, c1={165,235,255}, sz={1,10}, dur=0.3},
		{t="Light", on=true, d=0, c1={150,230,255}, br=6, rng=16, dur=0.28},
	},
	Blizzard = {
		{t="Particle", on=true, d=0, emit=45, c1={235,250,255}, c2={150,215,255}, sz={1.6,0.4}, spd={8,18}, life={0.5,1.0}, spr=120, glow=0.4, tex="Smoke"},
	},
	ArcaneCircle = {
		{t="Ring", on=true, d=0, c1={255,110,220}, sz={1,13}, dur=0.4},
		{t="Particle", on=true, d=60, emit=30, c1={255,160,240}, c2={140,80,255}, sz={0.9,0}, spd={6,14}, life={0.4,0.8}, spr=90, glow=1, tex="Flare"},
	},
	PoisonMist = {
		{t="Particle", on=true, d=0, emit=32, c1={110,255,90}, c2={35,140,40}, sz={2.4,0.8}, spd={3,9}, life={0.6,1.2}, spr=180, glow=0.5, tex="Smoke"},
	},

	-- Slash / Combat Impact
	PunchImpact = {
		{t="Ring", on=true, d=0, c1={255,235,170}, sz={0.8,8}, dur=0.18},
		{t="Particle", on=true, d=0, emit=24, c1={255,245,200}, c2={255,150,50}, sz={0.7,0}, spd={15,28}, life={0.12,0.28}, spr=180, glow=1, tex="Spark"},
		{t="Light", on=true, d=0, c1={255,220,140}, br=6, rng=14, dur=0.14},
	},
	SwordSlash = {
		{t="Particle", on=true, d=0, emit=28, c1={255,255,255}, c2={90,190,255}, sz={1.1,0}, spd={18,32}, life={0.14,0.26}, spr=35, glow=1, tex="Flare"},
		{t="Ring", on=true, d=0, c1={170,230,255}, sz={1,9}, dur=0.16},
	},
	GroundSlam = {
		{t="Ring", on=true, d=0, c1={230,210,175}, sz={1.5,16}, dur=0.35},
		{t="Particle", on=true, d=0, emit=38, c1={190,175,155}, c2={100,90,80}, sz={2.2,0.6}, spd={10,22}, life={0.35,0.75}, spr=110, glow=0, tex="Smoke"},
		{t="Particle", on=true, d=0, emit=22, c1={255,220,120}, c2={255,120,40}, sz={0.6,0}, spd={14,26}, life={0.2,0.4}, spr=140, glow=1, tex="Pixel"},
	},
	ParryFlash = {
		{t="Particle", on=true, d=0, emit=20, c1={255,250,150}, c2={255,200,40}, sz={1.8,0}, spd={14,24}, life={0.1,0.2}, spr=180, glow=1, tex="Flare"},
		{t="Light", on=true, d=0, c1={255,245,160}, br=10, rng=20, dur=0.12},
	},

	-- Heal / Aura
	HealBurst = {
		{t="Particle", on=true, d=0, emit=30, c1={140,255,170}, c2={60,220,120}, sz={0.9,0}, spd={5,12}, life={0.45,0.9}, spr=75, glow=1, tex="Spark"},
		{t="Ring", on=true, d=0, c1={120,255,165}, sz={1,10}, dur=0.35},
		{t="Light", on=true, d=0, c1={110,255,160}, br=5, rng=16, dur=0.35},
	},
	GoldenAura = {
		{t="Particle", on=true, d=0, emit=32, c1={255,235,120}, c2={255,175,30}, sz={1.3,0}, spd={4,10}, life={0.5,1.0}, spr=90, glow=1, tex="Flare"},
		{t="Light", on=true, d=0, c1={255,215,85}, br=5, rng=15, dur=0.45},
	},
	LevelUp = {
		{t="Ring", on=true, d=0, c1={255,240,120}, sz={1,14}, dur=0.4},
		{t="Particle", on=true, d=0, emit=42, c1={255,250,180}, c2={100,220,255}, sz={1.0,0}, spd={10,20}, life={0.45,0.85}, spr=65, glow=1, tex="Spark"},
		{t="Light", on=true, d=0, c1={255,245,170}, br=9, rng=24, dur=0.4},
	},
	SmokePoof = {
		{t="Particle", on=true, d=0, emit=36, c1={235,235,240}, c2={140,145,155}, sz={2.4,0.8}, spd={6,14}, life={0.4,0.85}, spr=180, glow=0, tex="Smoke"},
	},
}

local CATEGORIES = {
	{id = "Fire",   th = "🔥ไฟ/ระเบิด", en = "🔥Fire",   color = Color3.fromRGB(215, 85, 45),  list = {"FireBurst", "Fireball", "Embers", "NukeBlast"}},
	{id = "Energy", th = "⚡สายฟ้า",    en = "⚡Energy", color = Color3.fromRGB(55, 145, 225), list = {"ThunderHit", "PlasmaOrb", "SuperCharge", "VoidPulse"}},
	{id = "Magic",  th = "❄️น้ำแข็ง/เวท",en = "❄️Magic",  color = Color3.fromRGB(90, 175, 210), list = {"FrostShatter", "Blizzard", "ArcaneCircle", "PoisonMist"}},
	{id = "Combat", th = "⚔️ปะทะ/ฟัน",  en = "⚔️Combat", color = Color3.fromRGB(195, 70, 85),  list = {"PunchImpact", "SwordSlash", "GroundSlam", "ParryFlash"}},
	{id = "Aura",   th = "✨ฮีล/ออร่า", en = "✨Aura",   color = Color3.fromRGB(55, 170, 115), list = {"HealBurst", "GoldenAura", "LevelUp", "SmokePoof"}},
}

-- ================= 3. VFXEngine (Preview, Sequencer, Attach, JSON Codec) =================
local VFXEngine = {}
do
	local function cloneLayer(l)
		local c = {}
		for k, v in pairs(l) do
			if type(v) == "table" then
				local t = {}
				for i, x in ipairs(v) do t[i] = x end
				c[k] = t
			else
				c[k] = v
			end
		end
		return c
	end
	VFXEngine.cloneLayers = function(list)
		local out = {}
		for i, l in ipairs(list) do out[i] = cloneLayer(l) end
		return out
	end

	local function toColor3(arr)
		if type(arr) ~= "table" then return Color3.new(1, 1, 1) end
		return Color3.fromRGB(
			math.clamp(tonumber(arr[1]) or 255, 0, 255),
			math.clamp(tonumber(arr[2]) or 255, 0, 255),
			math.clamp(tonumber(arr[3]) or 255, 0, 255)
		)
	end

	VFXEngine.getOrSpawnTarget = function(bringToCam)
		local cam = Workspace.CurrentCamera
		if VFXState.targetPart and VFXState.targetPart.Parent then
			if bringToCam and VFXState.targetPart.Name == "VFX_PreviewPad" and cam then
				VFXState.targetPart.Position = cam.CFrame.Position + cam.CFrame.LookVector * 15
			end
			return VFXState.targetPart
		end
		local existing = Workspace:FindFirstChild("VFX_PreviewPad")
		if existing and existing:IsA("BasePart") then
			VFXState.targetPart = existing
			if bringToCam and cam then
				existing.Position = cam.CFrame.Position + cam.CFrame.LookVector * 15
			end
			return existing
		end
		local p = Instance.new("Part")
		p.Name = "VFX_PreviewPad"
		p.Size = Vector3.new(1.2, 1.2, 1.2)
		p.Shape = Enum.PartType.Ball
		p.Position = cam and (cam.CFrame.Position + cam.CFrame.LookVector * 15) or Vector3.new(0, 4, 0)
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 0.65
		p.Color = Color3.fromRGB(80, 180, 255)
		p.Material = Enum.Material.Neon
		p.Parent = Workspace
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman VFX Spawn Pad") end)
		VFXState.targetPart = p
		return p
	end

	local function getTempFolder()
		local f = Workspace:FindFirstChild("_CraftsmanVFX_Temp")
		if not f then
			f = Instance.new("Folder")
			f.Name = "_CraftsmanVFX_Temp"
			f.Archivable = false -- NEVER saved into user's place file!
			f.Parent = Workspace
		end
		return f
	end

	local function getPreviewAtt(part)
		local att = part:FindFirstChild("_CraftsmanVFX_Preview")
		if not att then
			att = Instance.new("Attachment")
			att.Name = "_CraftsmanVFX_Preview"
			att.Archivable = false
			att.Parent = part
		end
		return att
	end

	VFXEngine.clearPreview = function()
		if VFXState.targetPart and VFXState.targetPart.Parent then
			local att = VFXState.targetPart:FindFirstChild("_CraftsmanVFX_Preview")
			if att then att:Destroy() end
		end
		local tf = Workspace:FindFirstChild("_CraftsmanVFX_Temp")
		if tf then tf:Destroy() end
		for _, c in ipairs(Workspace:GetChildren()) do
			if c.Name:sub(1, 14) == "_CraftsmanVFX_" then c:Destroy() end
		end
	end

	local function buildParticleInstance(l, parent, scale)
		local texInfo = TEXTURES[l.tex] or TEXTURES.Spark
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "VFX_Particle_" .. tostring(l.tex or "Spark")
		pe.Enabled = false
		pe.Texture = texInfo.id
		pe.Orientation = texInfo.orient or Enum.ParticleOrientation.FacingCamera
		if texInfo.squash and texInfo.squash ~= 0 then
			pe.Squash = NumberSequence.new(texInfo.squash)
		end
		pe.TimeScale = VFXState.isFrozen and 0 or (VFXState.timeScale or 1.0)
		pe.Color = ColorSequence.new(toColor3(l.c1), toColor3(l.c2 or l.c1))
		local s0 = math.max(0.05, (tonumber(l.sz and l.sz[1]) or 1.2) * scale)
		local s1 = math.max(0, (tonumber(l.sz and l.sz[2]) or 0) * scale)
		pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, s0), NumberSequenceKeypoint.new(1, s1)})
		local sp0 = math.max(0.5, (tonumber(l.spd and l.spd[1]) or 8) * scale)
		local sp1 = math.max(sp0, (tonumber(l.spd and l.spd[2]) or 18) * scale)
		pe.Speed = NumberRange.new(sp0, sp1)
		local lf0 = math.clamp(tonumber(l.life and l.life[1]) or 0.2, 0.05, 5)
		local lf1 = math.clamp(tonumber(l.life and l.life[2]) or 0.5, lf0, 6)
		pe.Lifetime = NumberRange.new(lf0, lf1)
		local spr = math.clamp(tonumber(l.spr) or 180, 0, 180)
		pe.SpreadAngle = Vector2.new(spr, spr)
		pe.LightEmission = math.clamp(tonumber(l.glow) or 1, 0, 1)
		pe.Drag = 3.5
		pe:SetAttribute("EmitCount", math.clamp(math.floor(tonumber(l.emit) or 25), 1, 200))
		pe:SetAttribute("DelayMs", math.clamp(math.floor(tonumber(l.d) or 0), 0, 5000))
		pe.Parent = parent
		table.insert(VFXState.activeParticles, pe)
		return pe
	end

	VFXEngine.applyTimeScaleToLive = function()
		local ts = VFXState.isFrozen and 0 or (VFXState.timeScale or 1.0)
		for i = #VFXState.activeParticles, 1, -1 do
			local pe = VFXState.activeParticles[i]
			if pe and pe.Parent then
				pe.TimeScale = ts
			else
				table.remove(VFXState.activeParticles, i)
			end
		end
		for i = #VFXState.activeTweens, 1, -1 do
			local tw = VFXState.activeTweens[i]
			if tw and tw.PlaybackState ~= Enum.PlaybackState.Completed and tw.PlaybackState ~= Enum.PlaybackState.Cancelled then
				if VFXState.isFrozen then tw:Pause() else tw:Play() end
			else
				table.remove(VFXState.activeTweens, i)
			end
		end
	end

	-- Hard Anti-Crash Safety Limits (NEVER freeze or crash Studio even on wild AI JSON!)
	local MAX_LAYERS = 12
	local MAX_EMIT = 80
	local MAX_PARTS_BUDGET = 36
	local STYLE_MAP = {
		Neon = Enum.Material.Neon,
		Glass = Enum.Material.Glass,
		ForceField = Enum.Material.ForceField,
		Slate = Enum.Material.Slate,
		Smooth = Enum.Material.SmoothPlastic,
	}
	local function getOffsetCF(part, l, scale)
		if type(l.pos) == "table" then
			local ox = math.clamp(tonumber(l.pos[1]) or 0, -25, 25) * scale
			local oy = math.clamp(tonumber(l.pos[2]) or 0, -25, 25) * scale
			local oz = math.clamp(tonumber(l.pos[3]) or 0, -25, 25) * scale
			return part.CFrame * CFrame.new(ox, oy, oz)
		end
		return part.CFrame
	end

	VFXEngine.emitLayers = function(layerList, partOverride)
		local part = partOverride or VFXEngine.getOrSpawnTarget()
		if not part or not part.Parent then return end
		local att = getPreviewAtt(part)
		local scale = math.clamp(VFXState.masterScale or 1.0, 0.2, 3.0)
		local partsUsed = 0

		for idx, l in ipairs(layerList) do
			if idx > MAX_LAYERS then break end
			if l.on ~= false then
				local ts = math.max(0.15, VFXState.timeScale or 1.0)
				local delaySec = (math.clamp(tonumber(l.d) or 0, 0, 5000) / 1000) / ts
				task.delay(delaySec, function()
					if not part or not part.Parent then return end
					local baseCF = getOffsetCF(part, l, scale)
					local mat = STYLE_MAP[l.style] or Enum.Material.Neon
					local blinkHz = math.clamp(tonumber(l.blink) or 0, 0, 20)

					if l.t == "Particle" then
						local pe = buildParticleInstance(l, att, scale)
						-- Wait 1 Heartbeat so Studio Edit-mode particle renderer registers pe before Emit!
						RunService.Heartbeat:Wait()
						if pe and pe.Parent then
							pe:Emit(math.clamp(pe:GetAttribute("EmitCount") or 25, 1, MAX_EMIT))
							task.delay(((pe.Lifetime.Max or 0.8) / ts) + 2.5, function()
								while VFXState.isFrozen do task.wait(0.2) end
								if pe and pe.Parent then pe:Destroy() end
							end)
						end
					elseif l.t == "Light" then
						local pl = Instance.new("PointLight")
						pl.Color = toColor3(l.c1)
						local maxBr = math.clamp(tonumber(l.br) or 6, 0.5, 20)
						pl.Brightness = maxBr
						pl.Range = math.clamp((tonumber(l.rng) or 18) * scale, 2, 50)
						pl.Parent = att
						local dur = math.clamp(tonumber(l.dur) or 0.25, 0.05, 4) / ts
						if blinkHz > 0 then
							task.spawn(function()
								local el = 0
								while el < dur and pl and pl.Parent do
									local dt = RunService.Heartbeat:Wait()
									if not VFXState.isFrozen then
										el += dt
										local fade = 1 - (el / dur)
										pl.Brightness = maxBr * fade * (0.5 + 0.5 * math.sin(el * blinkHz * math.pi * 2))
									end
								end
								if pl and pl.Parent then pl:Destroy() end
							end)
						else
							local tw = TweenService:Create(pl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0})
							table.insert(VFXState.activeTweens, tw)
							if not VFXState.isFrozen then tw:Play() end
							task.delay(dur + 0.1, function()
								while VFXState.isFrozen do task.wait(0.2) end
								if pl and pl.Parent then pl:Destroy() end
							end)
						end
					elseif l.t == "Ring" then
						if partsUsed >= MAX_PARTS_BUDGET then return end
						partsUsed += 1
						local ring = Instance.new("Part")
						ring.Name = "_CraftsmanVFX_Ring"
						ring.Shape = Enum.PartType.Cylinder
						ring.Anchored = true; ring.CanCollide = false; ring.CastShadow = false
						ring.Material = mat
						ring.Color = toColor3(l.c1)
						ring.Transparency = 0.2
						local s0 = math.clamp((tonumber(l.sz and l.sz[1]) or 1) * scale, 0.2, 40)
						local s1 = math.clamp((tonumber(l.sz and l.sz[2]) or 10) * scale, s0 + 0.2, 45)
						ring.Size = Vector3.new(0.25 * scale, s0, s0)
						ring.CFrame = baseCF * CFrame.Angles(0, 0, math.pi / 2)
						ring.Archivable = false
						ring.Parent = getTempFolder()
						local dur = math.clamp(tonumber(l.dur) or 0.3, 0.05, 4) / ts
						local rotSpd = math.clamp(tonumber(l.rot) or 0, -1080, 1080)
						local tw = TweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = Vector3.new(0.1 * scale, s1, s1),
							Transparency = (blinkHz > 0) and 0.2 or 1,
						})
						table.insert(VFXState.activeTweens, tw)
						if not VFXState.isFrozen then tw:Play() end
						task.spawn(function()
							local el = 0
							while el < dur and ring and ring.Parent and part and part.Parent do
								local dt = RunService.Heartbeat:Wait()
								if not VFXState.isFrozen then
									el += dt
									local followCF = getOffsetCF(part, l, scale) * CFrame.Angles(0, 0, math.pi / 2)
									if rotSpd ~= 0 then followCF *= CFrame.Angles(math.rad(rotSpd * el), 0, 0) end
									ring.CFrame = followCF
									if blinkHz > 0 then
										local fade = el / dur
										ring.Transparency = math.clamp(fade + 0.45 * (0.5 + 0.5 * math.sin(el * blinkHz * math.pi * 2)), 0, 1)
									end
								end
							end
							if ring and ring.Parent then ring:Destroy() end
						end)
					elseif l.t == "Orbit" then
						local allow = math.min(math.clamp(math.floor(tonumber(l.cnt) or 6), 2, 12), MAX_PARTS_BUDGET - partsUsed)
						if allow <= 0 then return end
						partsUsed += allow
						local rad = math.clamp((tonumber(l.rad) or 4) * scale, 0.5, 22)
						local dur = math.clamp(tonumber(l.dur) or 0.8, 0.1, 4.5) / ts
						local spd = math.clamp(tonumber(l.spd) or 360, -1080, 1080) * ts
						local orbs = {}
						for i = 1, allow do
							local o = Instance.new("Part")
							o.Name = "_CraftsmanVFX_Orb"
							o.Shape = Enum.PartType.Ball
							o.Size = Vector3.one * math.clamp((tonumber(l.sz and l.sz[1]) or 0.7) * scale, 0.2, 3.5)
							o.Material = mat; o.Color = toColor3(l.c1)
							o.Anchored = true; o.CanCollide = false; o.CastShadow = false; o.Archivable = false
							o.Parent = getTempFolder()
							table.insert(orbs, o)
						end
						task.spawn(function()
							local el = 0
							while el < dur and part and part.Parent do
								local dt = RunService.Heartbeat:Wait()
								if not VFXState.isFrozen then
									el += dt
									local pRatio = el / dur
									local curRad = rad * (0.4 + 0.8 * pRatio)
									local curBase = getOffsetCF(part, l, scale)
									for i, o in ipairs(orbs) do
										if o and o.Parent then
											local ang = math.rad(el * spd + (360 / allow) * i)
											o.CFrame = curBase * CFrame.new(math.cos(ang) * curRad, math.sin(ang * 2) * (curRad * 0.25), math.sin(ang) * curRad)
											local bAdd = (blinkHz > 0) and (0.4 * (0.5 + 0.5 * math.sin(el * blinkHz * math.pi * 2))) or 0
											o.Transparency = math.clamp(pRatio ^ 2 + bAdd, 0, 1)
										end
									end
								end
							end
							for _, o in ipairs(orbs) do if o and o.Parent then o:Destroy() end end
						end)
					elseif l.t == "Debris" then
						local allow = math.min(math.clamp(math.floor(tonumber(l.cnt) or 10), 3, 14), MAX_PARTS_BUDGET - partsUsed)
						if allow <= 0 then return end
						partsUsed += allow
						local rad = math.clamp((tonumber(l.rad) or 6) * scale, 1, 22)
						local dur = math.clamp(tonumber(l.dur) or 0.7, 0.15, 4) / ts
						for i = 1, allow do
							local rock = Instance.new("Part")
							rock.Name = "_CraftsmanVFX_Debris"
							local rsz = math.clamp((tonumber(l.sz and l.sz[1]) or 1.2) * scale, 0.3, 4.5) * (0.6 + math.random() * 0.7)
							rock.Size = Vector3.new(rsz, rsz * 0.7, rsz)
							rock.Material = STYLE_MAP[l.style] or Enum.Material.Slate
							rock.Color = toColor3(l.c1 or {110, 105, 100})
							rock.Anchored = true; rock.CanCollide = false
							local ang = (math.pi * 2 / allow) * i + (math.random() - 0.5) * 0.4
							local startPos = baseCF.Position + Vector3.new(math.cos(ang) * (rad * 0.25), -1.5, math.sin(ang) * (rad * 0.25))
							local endPos = baseCF.Position + Vector3.new(math.cos(ang) * rad, math.random(1, 4) * scale, math.sin(ang) * rad)
							rock.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random()*6, math.random()*6, math.random()*6)
							rock.Archivable = false
							rock.Parent = getTempFolder()
							local tw = TweenService:Create(rock, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
								CFrame = CFrame.new(endPos) * CFrame.Angles(math.random()*6, math.random()*6, math.random()*6),
								Transparency = 1,
							})
							table.insert(VFXState.activeTweens, tw)
							if not VFXState.isFrozen then tw:Play() end
							task.delay(dur + 0.1, function()
								while VFXState.isFrozen do task.wait(0.2) end
								if rock and rock.Parent then rock:Destroy() end
							end)
						end
					end
				end)
			end
		end
	end

	-- Export to Character Hand/Torso as "VFX_Impact" (auto-finds rig if none selected, moves preview target & fires live!)
	VFXEngine.attachToSelectedRig = function(slot) -- "Right" | "Left" | "Torso"
		if #VFXState.layers == 0 then return false, "No layers! Pick a VFX or import JSON first." end
		local sel = Selection:Get()[1]
		local rig = sel and (sel:IsA("Model") and sel or sel:FindFirstAncestorOfClass("Model"))
		if not rig or not rig:FindFirstChildOfClass("Humanoid") then
			-- Auto-find Actor_1 / R6_TestRig / any Humanoid rig in Workspace!
			rig = Workspace:FindFirstChild("Actor_1") or Workspace:FindFirstChild("R6_TestRig")
			if not rig then
				for _, m in ipairs(Workspace:GetChildren()) do
					if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then rig = m; break end
				end
			end
		end
		if not rig or not rig:FindFirstChildOfClass("Humanoid") then
			return false, "ไม่พบหุ่น R6/R15 ในแมพ! เสกหุ่นก่อนนะครับ"
		end
		local isR15 = rig:FindFirstChild("UpperTorso") ~= nil
		local partName = (slot == "Right") and (isR15 and "RightHand" or "Right Arm")
			or ((slot == "Left") and (isR15 and "LeftHand" or "Left Arm")
			or (isR15 and "UpperTorso" or "Torso"))
		local target = rig:FindFirstChild(partName)
		if not target then return false, "Missing part: " .. partName end

		local old = target:FindFirstChild("VFX_Impact")
		if old then old:Destroy() end
		local att = Instance.new("Attachment")
		att.Name = "VFX_Impact"
		att.Position = (slot ~= "Torso" and not isR15) and Vector3.new(0, -1, 0) or Vector3.zero
		att:SetAttribute("CraftsmanVFX_JSON", VFXEngine.encodeJSON())
		att:SetAttribute("CraftsmanVFX_Limb", slot)
		att.Parent = target

		local scale = VFXState.masterScale or 1.0
		for _, l in ipairs(VFXState.layers) do
			if l.on ~= false and l.t == "Particle" then
				buildParticleInstance(l, att, scale)
			end
		end
		-- Remove stray floating preview pad when attaching onto a character's hand!
		local strayPad = Workspace:FindFirstChild("VFX_PreviewPad")
		if strayPad then strayPad:Destroy() end

		-- Switch preview target directly to that hand & fire live preview!
		VFXState.targetPart = target
		VFXEngine.emitLayers(VFXState.layers, target)
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman VFX Attach") end)
		Selection:Set({rig})
		return true, "ติด VFX ที่ " .. rig.Name .. "." .. partName .. " แล้ว!"
	end

	VFXEngine.exportToWorkspace = function()
		if #VFXState.layers == 0 then return false, "No layers!" end
		local folder = Workspace:FindFirstChild("ExportedVFX") or Instance.new("Folder")
		folder.Name = "ExportedVFX"
		folder.Parent = Workspace

		local holder = Instance.new("Part")
		holder.Name = "CraftsmanVFX_" .. tostring(math.random(100, 999))
		holder.Size = Vector3.new(1, 1, 1)
		holder.Anchored = true; holder.CanCollide = false; holder.Transparency = 1
		holder.Position = Vector3.new(0, 4, 0)
		holder.Parent = folder

		local att = Instance.new("Attachment")
		att.Name = "VFX_Impact"
		att.Parent = holder
		for _, l in ipairs(VFXState.layers) do
			if l.on ~= false and l.t == "Particle" then
				buildParticleInstance(l, att, VFXState.masterScale or 1.0)
			end
		end
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman VFX Export") end)
		Selection:Set({holder})
		return true, "Exported to Workspace.ExportedVFX." .. holder.Name
	end

	VFXEngine.encodeJSON = function()
		return HttpService:JSONEncode({v = 1, scale = VFXState.masterScale, layers = VFXState.layers})
	end

	local function sanitizeLayerList(rawLayers)
		local clean = {}
		if type(rawLayers) ~= "table" then return clean end
		for _, rl in ipairs(rawLayers) do
			if type(rl) == "table" and (rl.t == "Particle" or rl.t == "Light" or rl.t == "Ring" or rl.t == "Orbit" or rl.t == "Debris") then
				rl.on = (rl.on ~= false)
				if rl.em and not rl.emit then rl.emit = rl.em end
				table.insert(clean, cloneLayer(rl))
				if #clean >= 12 then break end
			end
		end
		return clean
	end

	VFXEngine.selectBundleSlot = function(slotName)
		if not VFXState.activeBundle or type(VFXState.activeBundle.vfx) ~= "table" then return false end
		local slotData = VFXState.activeBundle.vfx[slotName]
		if type(slotData) ~= "table" then return false end
		local clean = sanitizeLayerList(slotData.layers)
		if #clean == 0 then return false end
		VFXState.activeBundleSlot = slotName
		VFXState.layers = clean
		VFXState.masterScale = math.clamp(tonumber(slotData.scale) or 1.0, 0.3, 3.0)
		VFXState.selectedLayerIdx = 1
		return true
	end

	VFXEngine.updateActiveBundleJSON = function()
		if not VFXState.activeBundle or not VFXState.activeBundleSlot then
			return VFXEngine.encodeJSON()
		end
		local slot = VFXState.activeBundle.vfx[VFXState.activeBundleSlot] or {limb = "Right"}
		slot.scale = VFXState.masterScale or 1.0
		slot.layers = VFXEngine.cloneLayers(VFXState.layers)
		VFXState.activeBundle.vfx[VFXState.activeBundleSlot] = slot
		return HttpService:JSONEncode(VFXState.activeBundle)
	end

	VFXEngine.decodeJSON = function(raw)
		local s = (raw or "")
		local a = s:find("{")
		local b = s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then
			return false, "Invalid VFX JSON!"
		end
		-- Unified Craftsman Skill Bundle (format == "craftsman_bundle" or contains dec.vfx)
		if dec.format == "craftsman_bundle" or type(dec.vfx) == "table" then
			local vfxMap = dec.vfx
			if type(vfxMap) ~= "table" then return false, "Bundle has no vfx section!" end
			-- AI Shorthand: vfx = {scale=1, layers=[...]} -> auto-wrap as Slot_Right
			if type(vfxMap.layers) == "table" then
				vfxMap = {Slot_Right = {limb = "Right", scale = tonumber(vfxMap.scale) or 1.0, layers = vfxMap.layers}}
				dec.vfx = vfxMap
			end
			local slotNames = {}
			for k, v in pairs(vfxMap) do
				if type(v) == "table" and type(v.layers) == "table" and #v.layers > 0 then
					table.insert(slotNames, k)
				end
			end
			table.sort(slotNames)
			if #slotNames == 0 then return false, "No valid VFX slots in Bundle!" end
			VFXState.activeBundle = dec
			VFXEngine.selectBundleSlot(slotNames[1])
			return true, string.format("Bundle '%s' (%d Slots)", tostring(dec.name or "Skill"), #slotNames), true
		end
		-- Standalone VFX JSON (v1)
		if type(dec.layers) ~= "table" then
			return false, "Invalid VFX JSON!"
		end
		local clean = sanitizeLayerList(dec.layers)
		if #clean == 0 then return false, "No valid layers in JSON!" end
		VFXState.activeBundle = nil
		VFXState.activeBundleSlot = nil
		VFXState.layers = clean
		VFXState.masterScale = math.clamp(tonumber(dec.scale) or 1.0, 0.3, 3.0)
		VFXState.selectedLayerIdx = 1
		return true, #clean, false
	end

	VFXEngine.loadLibrary = function()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_VFXLib_v1") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then VFXState.savedLibrary = dec end
		end
	end
	VFXEngine.saveLibrary = function()
		pcall(function() plugin:SetSetting("Craftsman_VFXLib_v1", HttpService:JSONEncode(VFXState.savedLibrary)) end)
	end
	VFXEngine.loadLibrary()
end

plugin.Unloading:Connect(function()
	VFXState.isLooping = false
	pcall(VFXEngine.clearPreview)
end)

-- ================= 4. VFXUI (Clean 3-Tab UX @ 395px) =================
do
	local root = Instance.new("ScrollingFrame")
	root.Size = UDim2.fromScale(1, 1)
	root.CanvasSize = UDim2.new(0, 0, 0, 900)
	root.AutomaticCanvasSize = Enum.AutomaticSize.Y
	root.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	root.BorderSizePixel = 0
	root.ScrollBarThickness = 5
	root.Parent = widget
	local rp = Instance.new("UIPadding", root); rp.PaddingTop = UDim.new(0, 8); rp.PaddingBottom = UDim.new(0, 16); rp.PaddingLeft = UDim.new(0, 10); rp.PaddingRight = UDim.new(0, 10)
	local rl = Instance.new("UIListLayout", root); rl.Padding = UDim.new(0, 7); rl.SortOrder = Enum.SortOrder.LayoutOrder

	local i18n = {}
	local function regT(obj, th, en)
		table.insert(i18n, {o = obj, th = th, en = en})
		obj.Text = (VFXState.lang == "EN") and en or th
		return obj
	end

	local function stroke(p, col, th)
		local st = Instance.new("UIStroke", p); st.Color = col or Color3.fromRGB(48, 55, 72); st.Thickness = th or 1; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		return st
	end
	local function mkLbl(txt, par, ord, h, col)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, h or 18); l.BackgroundTransparency = 1; l.Text = txt
		l.TextColor3 = col or Color3.fromRGB(215, 224, 240); l.Font = Enum.Font.GothamBold; l.TextSize = 11
		l.TextXAlignment = Enum.TextXAlignment.Left
		if ord then l.LayoutOrder = ord end
		l.Parent = par
		return l
	end
	local function mkBtn(txt, par, col, sz)
		local b = Instance.new("TextButton")
		b.Size = sz or UDim2.new(1, 0, 0, 26); b.BackgroundColor3 = col or Color3.fromRGB(52, 112, 205)
		b.Text = txt; b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamSemibold; b.TextSize = 11
		b.Parent = par
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		stroke(b, Color3.new(1, 1, 1), 0.5).Transparency = 0.85
		return b
	end

	-- Pinned Top Brand Bar
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 30); topBar.BackgroundColor3 = Color3.fromRGB(26, 30, 42); topBar.LayoutOrder = 0; topBar.Parent = root
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(220, 130, 45), 1)

	local brand = Instance.new("TextLabel")
	brand.Size = UDim2.new(0.56, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "✨ CRAFTSMAN VFX v1.0"; brand.TextColor3 = Color3.fromRGB(255, 200, 95); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar

	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.18, -2, 0, 22)); langBtn.Position = UDim2.new(0.58, 0, 0.5, -11)
	local guideBtn = mkBtn("? คู่มือ", topBar, Color3.fromRGB(65, 115, 175), UDim2.new(0.22, -4, 0, 22)); guideBtn.Position = UDim2.new(0.77, 2, 0.5, -11)

	-- Guide + Safe Reset Panel
	local guideBox = Instance.new("Frame")
	guideBox.Size = UDim2.new(1, 0, 0, 128); guideBox.BackgroundColor3 = Color3.fromRGB(24, 28, 38); guideBox.Visible = false; guideBox.LayoutOrder = 1; guideBox.Parent = root
	Instance.new("UICorner", guideBox).CornerRadius = UDim.new(0, 6); stroke(guideBox, Color3.fromRGB(70, 130, 210), 1)
	local guideTxt = Instance.new("TextLabel")
	guideTxt.Size = UDim2.new(1, -12, 1, -34); guideTxt.Position = UDim2.new(0, 6, 0, 5); guideTxt.BackgroundTransparency = 1; guideTxt.TextWrapped = true
	guideTxt.TextXAlignment = Enum.TextXAlignment.Left; guideTxt.TextYAlignment = Enum.TextYAlignment.Top; guideTxt.Font = Enum.Font.Gotham; guideTxt.TextSize = 10; guideTxt.TextColor3 = Color3.fromRGB(220, 232, 248); guideTxt.Parent = guideBox
	guideTxt.Text = "📖 วิธีใช้ Craftsman VFX:\n1. ชี้เมาส์บนการ์ดเพื่อพรีวิว -> คลิกเพื่อเลือก VFX -> เปลี่ยนสี/ขนาดทั้งชุดด้านบน\n2. ไปแท็บ '2.แต่งละเอียด' เพื่อเปลี่ยน Texture (ประกาย/ควัน/สายฟ้า) และปรับ Emit/Size/Delay\n3. ไปแท็บ '3.AI & Export' กดติดมือหุ่น (VFX_Impact) เพื่อใช้คู่กับ Craftsman Director Studio!"
	local safeResetBtn = mkBtn("🛡️ Safe Reset", guideBox, Color3.fromRGB(165, 65, 65), UDim2.new(1, -12, 0, 22)); safeResetBtn.Position = UDim2.new(0, 6, 1, -26)
	guideBtn.MouseButton1Click:Connect(function() guideBox.Visible = not guideBox.Visible end)

	local statusLbl = mkLbl("Ready — เลือกการ์ด VFX เพื่อพรีวิวทันที!", root, 2, 18, Color3.fromRGB(255, 205, 100))

	-- Pinned Play & Target Bar
	local playBar = Instance.new("Frame")
	playBar.Size = UDim2.new(1, 0, 0, 30); playBar.BackgroundTransparency = 1; playBar.LayoutOrder = 3; playBar.Parent = root
	local pbl = Instance.new("UIListLayout", playBar); pbl.FillDirection = Enum.FillDirection.Horizontal; pbl.Padding = UDim.new(0, 4)

	local emitBtn = mkBtn("▶ Emit Test", playBar, Color3.fromRGB(45, 175, 95), UDim2.new(0.32, -3, 1, 0))
	local loopBtn = mkBtn("Loop:OFF", playBar, Color3.fromRGB(60, 66, 80), UDim2.new(0.22, -3, 1, 0))
	local usePartBtn = mkBtn("🎯ใช้Part", playBar, Color3.fromRGB(55, 120, 200), UDim2.new(0.24, -3, 1, 0))
	local clearBtn = mkBtn("ล้าง", playBar, Color3.fromRGB(155, 60, 60), UDim2.new(0.22, -3, 1, 0))

	-- Slow-Mo / Freeze Frame / Inspect Zoom Bar (for inspecting VFX details in real-time!)
	local inspectBar = Instance.new("Frame")
	inspectBar.Size = UDim2.new(1, 0, 0, 24); inspectBar.BackgroundTransparency = 1; inspectBar.LayoutOrder = 3; inspectBar.Parent = root
	local ibrl = Instance.new("UIListLayout", inspectBar); ibrl.FillDirection = Enum.FillDirection.Horizontal; ibrl.Padding = UDim.new(0, 4)

	local speedBtn = mkBtn("⏱ 1.0x ปกติ", inspectBar, Color3.fromRGB(52, 62, 82), UDim2.new(0.34, -3, 1, 0))
	local freezeBtn = mkBtn("⏸ หยุดภาพ", inspectBar, Color3.fromRGB(58, 66, 84), UDim2.new(0.33, -3, 1, 0))
	local zoomBtn = mkBtn("🔍 ซูมดูใกล้", inspectBar, Color3.fromRGB(65, 125, 175), UDim2.new(0.33, -3, 1, 0))

	speedBtn.MouseButton1Click:Connect(function()
		if VFXState.timeScale == 1.0 then
			VFXState.timeScale = 0.5
			speedBtn.Text = "🐢 0.5x ช้า"
			speedBtn.BackgroundColor3 = Color3.fromRGB(185, 125, 40)
		elseif VFXState.timeScale == 0.5 then
			VFXState.timeScale = 0.2
			speedBtn.Text = "🐌 0.2x สโลว์"
			speedBtn.BackgroundColor3 = Color3.fromRGB(195, 75, 75)
		else
			VFXState.timeScale = 1.0
			speedBtn.Text = "⏱ 1.0x ปกติ"
			speedBtn.BackgroundColor3 = Color3.fromRGB(52, 62, 82)
		end
		VFXEngine.applyTimeScaleToLive()
	end)

	freezeBtn.MouseButton1Click:Connect(function()
		VFXState.isFrozen = not VFXState.isFrozen
		freezeBtn.Text = VFXState.isFrozen and "▶ เล่นต่อ" or "⏸ หยุดภาพ"
		freezeBtn.BackgroundColor3 = VFXState.isFrozen and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(58, 66, 84)
		VFXEngine.applyTimeScaleToLive()
	end)

	zoomBtn.MouseButton1Click:Connect(function()
		local p = VFXEngine.getOrSpawnTarget()
		local cam = Workspace.CurrentCamera
		if p and cam then
			local dir = (cam.CFrame.Position - p.Position)
			if dir.Magnitude < 0.1 then dir = Vector3.new(0, 1, -6) end
			cam.CFrame = CFrame.lookAt(p.Position + dir.Unit * 6.5 + Vector3.new(0, 1, 0), p.Position)
		end
	end)

	-- 3 Main Tabs Bar
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 28); tabBar.BackgroundColor3 = Color3.fromRGB(24, 27, 36); tabBar.LayoutOrder = 4; tabBar.Parent = root
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 6); stroke(tabBar, Color3.fromRGB(52, 62, 84), 1)
	local tbl = Instance.new("UIListLayout", tabBar); tbl.FillDirection = Enum.FillDirection.Horizontal; tbl.Padding = UDim.new(0, 3)
	local tbp = Instance.new("UIPadding", tabBar); tbp.PaddingTop = UDim.new(0, 3); tbp.PaddingBottom = UDim.new(0, 3); tbp.PaddingLeft = UDim.new(0, 3); tbp.PaddingRight = UDim.new(0, 3)

	local TAB_DEFS = {
		{id = "Build",  th = "1.คลัง & ปรับเร็ว", en = "1.Build",     col = Color3.fromRGB(215, 115, 40)},
		{id = "Tune",   th = "2.แต่งละเอียด",     en = "2.Tune",      col = Color3.fromRGB(55, 130, 210)},
		{id = "Export", th = "3.AI & Export",     en = "3.AI/Export", col = Color3.fromRGB(50, 155, 115)},
	}
	local tabBtns = {}

	-- Tab Page Containers
	local pageBuild = Instance.new("Frame"); pageBuild.Size = UDim2.new(1, 0, 0, 10); pageBuild.AutomaticSize = Enum.AutomaticSize.Y; pageBuild.BackgroundTransparency = 1; pageBuild.LayoutOrder = 5; pageBuild.Parent = root
	Instance.new("UIListLayout", pageBuild).Padding = UDim.new(0, 6)

	local pageTune = Instance.new("Frame"); pageTune.Size = UDim2.new(1, 0, 0, 10); pageTune.AutomaticSize = Enum.AutomaticSize.Y; pageTune.BackgroundTransparency = 1; pageTune.Visible = false; pageTune.LayoutOrder = 5; pageTune.Parent = root
	Instance.new("UIListLayout", pageTune).Padding = UDim.new(0, 6)

	local pageExport = Instance.new("Frame"); pageExport.Size = UDim2.new(1, 0, 0, 10); pageExport.AutomaticSize = Enum.AutomaticSize.Y; pageExport.BackgroundTransparency = 1; pageExport.Visible = false; pageExport.LayoutOrder = 5; pageExport.Parent = root
	Instance.new("UIListLayout", pageExport).Padding = UDim.new(0, 6)

	local refreshLayerStack, refreshTuneUI, refreshPresetCards, refreshSavedLibUI

	-- ================= TAB 1: BUILD (Master Controls Pinned Top + Search + 20 Presets + Layer Stack) =================
	local masterBox = Instance.new("Frame")
	masterBox.Size = UDim2.new(1, 0, 0, 62); masterBox.BackgroundColor3 = Color3.fromRGB(26, 30, 40); masterBox.Parent = pageBuild
	Instance.new("UICorner", masterBox).CornerRadius = UDim.new(0, 6); stroke(masterBox)
	local mbp = Instance.new("UIPadding", masterBox); mbp.PaddingTop = UDim.new(0, 5); mbp.PaddingLeft = UDim.new(0, 6); mbp.PaddingRight = UDim.new(0, 6)
	local mbl = Instance.new("UIListLayout", masterBox); mbl.Padding = UDim.new(0, 5)

	local colorRow = Instance.new("Frame"); colorRow.Size = UDim2.new(1, 0, 0, 22); colorRow.BackgroundTransparency = 1; colorRow.Parent = masterBox
	local crl = Instance.new("UIListLayout", colorRow); crl.FillDirection = Enum.FillDirection.Horizontal; crl.Padding = UDim.new(0, 4)
	local QUICK_COLS = {
		{n = "ไฟ", en = "Fire", c1 = {255,210,60}, c2 = {255,55,15}, bg = Color3.fromRGB(220,85,35)},
		{n = "ฟ้า", en = "Blue", c1 = {160,235,255}, c2 = {40,145,255}, bg = Color3.fromRGB(50,150,230)},
		{n = "ม่วง", en = "Void", c1 = {215,120,255}, c2 = {95,35,210}, bg = Color3.fromRGB(150,70,210)},
		{n = "เขียว", en = "Heal", c1 = {140,255,160}, c2 = {35,185,95}, bg = Color3.fromRGB(50,175,100)},
		{n = "ทอง", en = "Gold", c1 = {255,240,140}, c2 = {235,170,25}, bg = Color3.fromRGB(215,165,35)},
	}
	for _, qc in ipairs(QUICK_COLS) do
		local cb = regT(mkBtn(qc.n, colorRow, qc.bg, UDim2.new(0.16, -3, 1, 0)), qc.n, qc.en)
		cb.MouseButton1Click:Connect(function()
			for _, l in ipairs(VFXState.layers) do l.c1 = {qc.c1[1], qc.c1[2], qc.c1[3]}; l.c2 = {qc.c2[1], qc.c2[2], qc.c2[3]} end
			VFXEngine.emitLayers(VFXState.layers)
		end)
	end
	regT(mkBtn("🎲สี", colorRow, Color3.fromRGB(115, 75, 165), UDim2.new(0.20, -3, 1, 0)), "🎲สี", "🎲Mix").MouseButton1Click:Connect(function()
		local c1 = Color3.fromHSV(math.random(), 0.85, 1)
		local c2 = Color3.fromHSV(math.random(), 0.9, 0.7)
		for _, l in ipairs(VFXState.layers) do
			l.c1 = {math.floor(c1.R*255), math.floor(c1.G*255), math.floor(c1.B*255)}
			l.c2 = {math.floor(c2.R*255), math.floor(c2.G*255), math.floor(c2.B*255)}
		end
		VFXEngine.emitLayers(VFXState.layers)
	end)

	local scaleRow = Instance.new("Frame"); scaleRow.Size = UDim2.new(1, 0, 0, 22); scaleRow.BackgroundTransparency = 1; scaleRow.Parent = masterBox
	local srl = Instance.new("UIListLayout", scaleRow); srl.FillDirection = Enum.FillDirection.Horizontal; srl.Padding = UDim.new(0, 4)
	local scaleLbl = Instance.new("TextLabel"); scaleLbl.Size = UDim2.new(0.28, -3, 1, 0); scaleLbl.BackgroundTransparency = 1; scaleLbl.Text = "ขนาด: 1.0x"; scaleLbl.TextColor3 = Color3.fromRGB(215, 225, 240); scaleLbl.Font = Enum.Font.GothamBold; scaleLbl.TextSize = 10; scaleLbl.TextXAlignment = Enum.TextXAlignment.Left; scaleLbl.Parent = scaleRow
	for _, sc in ipairs({0.5, 1.0, 1.5, 2.0}) do
		mkBtn(tostring(sc) .. "x", scaleRow, Color3.fromRGB(52, 60, 78), UDim2.new(0.18, -3, 1, 0)).MouseButton1Click:Connect(function()
			VFXState.masterScale = sc
			scaleLbl.Text = string.format("ขนาด: %.1fx", sc)
			VFXEngine.emitLayers(VFXState.layers)
		end)
	end

	-- Search Bar + Replace/Stack Mode Toggle
	local searchRow = Instance.new("Frame"); searchRow.Size = UDim2.new(1, 0, 0, 24); searchRow.BackgroundTransparency = 1; searchRow.Parent = pageBuild
	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(0.64, -4, 1, 0); searchBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	searchBox.PlaceholderText = "🔍 ค้นหา VFX..."; searchBox.Text = ""; searchBox.TextColor3 = Color3.new(1, 1, 1); searchBox.Font = Enum.Font.Gotham; searchBox.TextSize = 10; searchBox.ClearTextOnFocus = false; searchBox.Parent = searchRow
	Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 5); stroke(searchBox)

	local stackToggleBtn = mkBtn("โหมด: แทนที่", searchRow, Color3.fromRGB(58, 66, 82), UDim2.new(0.36, 0, 1, 0))
	stackToggleBtn.Position = UDim2.new(0.64, 0, 0, 0)
	stackToggleBtn.MouseButton1Click:Connect(function()
		VFXState.stackMode = not VFXState.stackMode
		local en = (VFXState.lang == "EN")
		stackToggleBtn.Text = VFXState.stackMode and (en and "+ Stack ON" or "➕ ซ้อน Layer") or (en and "Mode: Replace" or "โหมด: แทนที่")
		stackToggleBtn.BackgroundColor3 = VFXState.stackMode and Color3.fromRGB(48, 155, 110) or Color3.fromRGB(58, 66, 82)
	end)

	-- 5 Category Tabs
	local catRow = Instance.new("Frame"); catRow.Size = UDim2.new(1, 0, 0, 24); catRow.BackgroundTransparency = 1; catRow.Parent = pageBuild
	local catrl = Instance.new("UIListLayout", catRow); catrl.FillDirection = Enum.FillDirection.Horizontal; catrl.Padding = UDim.new(0, 3)
	local catBtns = {}

	local presetGrid = Instance.new("Frame"); presetGrid.Size = UDim2.new(1, 0, 0, 56); presetGrid.AutomaticSize = Enum.AutomaticSize.Y; presetGrid.BackgroundTransparency = 1; presetGrid.Parent = pageBuild
	local pgl = Instance.new("UIGridLayout", presetGrid); pgl.CellSize = UDim2.new(0.49, -2, 0, 26); pgl.CellPadding = UDim2.new(0, 4, 0, 4)

	regT(mkLbl("Layer Stack (คลิกแถวเพื่อไปแต่งในแท็บ 2):", pageBuild, nil, 16, Color3.fromRGB(165, 205, 245)), "Layer Stack (คลิกแถวเพื่อไปแต่งในแท็บ 2):", "Layer Stack (Click a row to tune in Tab 2):")
	local layerBox = Instance.new("ScrollingFrame")
	layerBox.Size = UDim2.new(1, 0, 0, 130); layerBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); layerBox.BorderSizePixel = 0; layerBox.ScrollBarThickness = 4; layerBox.Parent = pageBuild
	Instance.new("UICorner", layerBox).CornerRadius = UDim.new(0, 6)
	Instance.new("UIListLayout", layerBox).Padding = UDim.new(0, 4)

	refreshPresetCards = function()
		for _, c in ipairs(presetGrid:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local q = (searchBox.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
		local items = {}
		if q ~= "" then
			for _, cat in ipairs(CATEGORIES) do
				for _, pName in ipairs(cat.list) do
					if pName:lower():find(q, 1, true) or cat.id:lower():find(q, 1, true) then
						table.insert(items, {name = pName, cat = cat})
					end
				end
			end
		else
			local cur = CATEGORIES[1]
			for _, cat in ipairs(CATEGORIES) do
				local sel = (cat.id == VFXState.selectedCat)
				if catBtns[cat.id] then catBtns[cat.id].BackgroundColor3 = sel and cat.color or Color3.fromRGB(38, 42, 54) end
				if sel then cur = cat end
			end
			for _, pName in ipairs(cur.list) do table.insert(items, {name = pName, cat = cur}) end
		end
		for _, it in ipairs(items) do
			local b = mkBtn(it.name, presetGrid, it.cat.color)
			-- Hover-to-Preview with 0.25s cooldown (per Designer Review!)
			b.MouseEnter:Connect(function()
				local now = os.clock()
				if now - VFXState.lastHoverTime >= 0.25 then
					VFXState.lastHoverTime = now
					VFXEngine.emitLayers(PRESETS[it.name])
				end
			end)
			b.MouseButton1Click:Connect(function()
				local incoming = VFXEngine.cloneLayers(PRESETS[it.name])
				if VFXState.stackMode and #VFXState.layers > 0 then
					for _, nl in ipairs(incoming) do
						if #VFXState.layers < 12 then table.insert(VFXState.layers, nl) end
					end
					VFXState.selectedLayerIdx = #VFXState.layers
				else
					VFXState.layers = incoming
					VFXState.selectedLayerIdx = 1
				end
				VFXEngine.emitLayers(VFXState.layers)
				refreshLayerStack()
				refreshTuneUI()
				statusLbl.Text = (VFXState.stackMode and "Stacked: " or "Loaded: ") .. it.name .. " (" .. #VFXState.layers .. " layers)"
				statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
			end)
		end
	end

	for _, cat in ipairs(CATEGORIES) do
		local cb = mkBtn(cat.th, catRow, Color3.fromRGB(38, 42, 54), UDim2.new(0.20, -3, 1, 0))
		cb.TextSize = 10
		catBtns[cat.id] = cb
		cb.MouseButton1Click:Connect(function() VFXState.selectedCat = cat.id; refreshPresetCards() end)
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(refreshPresetCards)

	refreshLayerStack = function()
		for _, c in ipairs(layerBox:GetChildren()) do if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end end
		if #VFXState.layers == 0 then
			local h = Instance.new("TextLabel"); h.Size = UDim2.new(1, -8, 0, 44); h.BackgroundTransparency = 1
			h.Text = "👆 ชี้เมาส์เพื่อดูตัวอย่าง แล้วคลิกการ์ด VFX ด้านบน!"; h.TextColor3 = Color3.fromRGB(150, 195, 240); h.Font = Enum.Font.Gotham; h.TextSize = 11; h.Parent = layerBox
			layerBox.CanvasSize = UDim2.new(0, 0, 0, 50)
			return
		end
		for idx, l in ipairs(VFXState.layers) do
			local isSel = (idx == VFXState.selectedLayerIdx)
			local row = Instance.new("Frame"); row.Size = UDim2.new(1, -6, 0, 26); row.BackgroundColor3 = isSel and Color3.fromRGB(50, 68, 98) or Color3.fromRGB(30, 34, 44); row.Parent = layerBox
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

			local selB = Instance.new("TextButton"); selB.Size = UDim2.new(0.58, 0, 1, 0); selB.BackgroundTransparency = 1; selB.TextXAlignment = Enum.TextXAlignment.Left
			selB.Text = string.format(" #%d %s %s (%dms)", idx, l.t, l.tex or "", math.floor(tonumber(l.d) or 0))
			selB.TextColor3 = Color3.new(1, 1, 1); selB.Font = isSel and Enum.Font.GothamBold or Enum.Font.Gotham; selB.TextSize = 10; selB.Parent = row
			selB.MouseButton1Click:Connect(function() VFXState.selectedLayerIdx = idx; refreshLayerStack(); refreshTuneUI() end)

			local onB = mkBtn(l.on ~= false and "ON" or "OFF", row, l.on ~= false and Color3.fromRGB(48, 150, 95) or Color3.fromRGB(70, 74, 86), UDim2.new(0.20, 0, 0, 20))
			onB.Position = UDim2.new(0.60, 0, 0.5, -10)
			onB.MouseButton1Click:Connect(function() l.on = not (l.on ~= false); refreshLayerStack() end)

			local delB = mkBtn("X", row, Color3.fromRGB(165, 55, 55), UDim2.new(0.15, 0, 0, 20))
			delB.Position = UDim2.new(0.83, 0, 0.5, -10)
			delB.MouseButton1Click:Connect(function()
				table.remove(VFXState.layers, idx)
				if VFXState.selectedLayerIdx and VFXState.selectedLayerIdx > #VFXState.layers then VFXState.selectedLayerIdx = #VFXState.layers > 0 and #VFXState.layers or nil end
				refreshLayerStack(); refreshTuneUI()
			end)
		end
		layerBox.CanvasSize = UDim2.new(0, 0, 0, #VFXState.layers * 30 + 8)
	end

	-- ================= TAB 2: TUNE (Add Layers + 6 Built-in Textures + Preset Pills + [-][val][+]) =================
	local addLRow = Instance.new("Frame"); addLRow.Size = UDim2.new(1, 0, 0, 26); addLRow.BackgroundTransparency = 1; addLRow.Parent = pageTune
	local alrl = Instance.new("UIListLayout", addLRow); alrl.FillDirection = Enum.FillDirection.Horizontal; alrl.Padding = UDim.new(0, 4)
	mkBtn("+ Particle", addLRow, Color3.fromRGB(55, 130, 210), UDim2.new(0.34, -3, 1, 0)).MouseButton1Click:Connect(function()
		table.insert(VFXState.layers, {t="Particle", on=true, d=0, emit=25, c1={255,220,90}, c2={255,90,30}, sz={1.2,0}, spd={10,20}, life={0.25,0.5}, spr=180, glow=1, tex="Spark"})
		VFXState.selectedLayerIdx = #VFXState.layers; refreshLayerStack(); refreshTuneUI(); VFXEngine.emitLayers(VFXState.layers)
	end)
	regT(mkBtn("+ Light แสง", addLRow, Color3.fromRGB(205, 150, 35), UDim2.new(0.33, -3, 1, 0)), "+ Light แสง", "+ Light").MouseButton1Click:Connect(function()
		table.insert(VFXState.layers, {t="Light", on=true, d=0, c1={255,210,100}, br=7, rng=18, dur=0.25})
		VFXState.selectedLayerIdx = #VFXState.layers; refreshLayerStack(); refreshTuneUI(); VFXEngine.emitLayers(VFXState.layers)
	end)
	regT(mkBtn("+ Ring คลื่น", addLRow, Color3.fromRGB(150, 75, 195), UDim2.new(0.33, -3, 1, 0)), "+ Ring คลื่น", "+ Ring").MouseButton1Click:Connect(function()
		table.insert(VFXState.layers, {t="Ring", on=true, d=0, c1={130,220,255}, sz={1,12}, dur=0.3})
		VFXState.selectedLayerIdx = #VFXState.layers; refreshLayerStack(); refreshTuneUI(); VFXEngine.emitLayers(VFXState.layers)
	end)

	local tuneLbl = mkLbl("เลือก Layer ที่จะแต่งด้านล่าง:", pageTune, nil, 18, Color3.fromRGB(255, 210, 110))

	-- Direct Clickable Layer Pills inside Tab 2 (pick any Ring/Particle/Light/Orbit/Debris directly!)
	local tuneLayerPills = Instance.new("Frame")
	tuneLayerPills.Size = UDim2.new(1, 0, 0, 26); tuneLayerPills.AutomaticSize = Enum.AutomaticSize.Y; tuneLayerPills.BackgroundTransparency = 1; tuneLayerPills.Parent = pageTune
	local tlpl = Instance.new("UIGridLayout", tuneLayerPills); tlpl.CellSize = UDim2.new(0.32, -2, 0, 22); tlpl.CellPadding = UDim2.new(0, 4, 0, 4)

	-- 6 Built-in Textures Picker
	regT(mkLbl("Texture สำเร็จรูป (Particle):", pageTune, nil, 16), "Texture สำเร็จรูป (Particle):", "Built-in Textures (Particle):")
	local texGrid = Instance.new("Frame"); texGrid.Size = UDim2.new(1, 0, 0, 52); texGrid.BackgroundTransparency = 1; texGrid.Parent = pageTune
	local tgl = Instance.new("UIGridLayout", texGrid); tgl.CellSize = UDim2.new(0.32, -2, 0, 23); tgl.CellPadding = UDim2.new(0, 4, 0, 4)
	local texBtns = {}
	for _, tKey in ipairs(TEX_ORDER) do
		local tb = mkBtn(TEXTURES[tKey].label, texGrid, Color3.fromRGB(45, 52, 66))
		texBtns[tKey] = tb
		tb.MouseButton1Click:Connect(function()
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if l and l.t == "Particle" then
				l.tex = tKey; refreshLayerStack(); refreshTuneUI(); VFXEngine.emitLayers(VFXState.layers)
			end
		end)
	end

	-- Preset Pills: Spread & Lifetime
	regT(mkLbl("ทิศทาง (Spread) & อายุ (Lifetime):", pageTune, nil, 16), "ทิศทาง (Spread) & อายุ (Lifetime):", "Spread Angle & Lifetime:")
	local sprRow = Instance.new("Frame"); sprRow.Size = UDim2.new(1, 0, 0, 24); sprRow.BackgroundTransparency = 1; sprRow.Parent = pageTune
	local sprl = Instance.new("UIListLayout", sprRow); sprl.FillDirection = Enum.FillDirection.Horizontal; sprl.Padding = UDim.new(0, 4)
	for _, sp in ipairs({{n="พุ่งตรง 15°", en="Beam 15°", v=15}, {n="กรวย 60°", en="Cone 60°", v=60}, {n="ระเบิด 180°", en="Burst 180°", v=180}}) do
		regT(mkBtn(sp.n, sprRow, Color3.fromRGB(52, 64, 84), UDim2.new(0.33, -3, 1, 0)), sp.n, sp.en).MouseButton1Click:Connect(function()
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if l and l.t == "Particle" then l.spr = sp.v; VFXEngine.emitLayers(VFXState.layers) end
		end)
	end

	local lifeRow = Instance.new("Frame"); lifeRow.Size = UDim2.new(1, 0, 0, 24); lifeRow.BackgroundTransparency = 1; lifeRow.Parent = pageTune
	local lfrl = Instance.new("UIListLayout", lifeRow); lfrl.FillDirection = Enum.FillDirection.Horizontal; lfrl.Padding = UDim.new(0, 4)
	for _, lf in ipairs({{n="สั้น 0.2s", en="Short 0.2s", v={0.15,0.28}}, {n="กลาง 0.5s", en="Med 0.5s", v={0.3,0.6}}, {n="นาน 1.2s", en="Long 1.2s", v={0.7,1.4}}}) do
		regT(mkBtn(lf.n, lifeRow, Color3.fromRGB(52, 64, 84), UDim2.new(0.33, -3, 1, 0)), lf.n, lf.en).MouseButton1Click:Connect(function()
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if l and l.t == "Particle" then l.life = {lf.v[1], lf.v[2]}; VFXEngine.emitLayers(VFXState.layers) end
		end)
	end

	-- [-] [Value] [+] Stepper Controls (per Designer Review!)
	local steppers = {}
	local function addStepper(thTxt, enTxt, stepAmt, getFn, setFn)
		local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 24); row.BackgroundTransparency = 1; row.Parent = pageTune
		local ll = regT(Instance.new("TextLabel"), thTxt, enTxt); ll.Size = UDim2.new(0.40, 0, 1, 0); ll.BackgroundTransparency = 1; ll.TextColor3 = Color3.fromRGB(210, 220, 235); ll.Font = Enum.Font.GothamSemibold; ll.TextSize = 11; ll.TextXAlignment = Enum.TextXAlignment.Left; ll.Parent = row
		local mB = mkBtn("-", row, Color3.fromRGB(60, 65, 78), UDim2.new(0.16, -2, 1, 0)); mB.Position = UDim2.new(0.42, 0, 0, 0)
		local valBox = Instance.new("TextBox"); valBox.Size = UDim2.new(0.24, -2, 1, 0); valBox.Position = UDim2.new(0.59, 0, 0, 0); valBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); valBox.TextColor3 = Color3.new(1, 1, 1); valBox.Font = Enum.Font.Code; valBox.TextSize = 11; valBox.Text = "0"; valBox.ClearTextOnFocus = false; valBox.Parent = row
		Instance.new("UICorner", valBox).CornerRadius = UDim.new(0, 4)
		local pB = mkBtn("+", row, Color3.fromRGB(60, 65, 78), UDim2.new(0.16, 0, 1, 0)); pB.Position = UDim2.new(0.84, 0, 0, 0)

		local function applyVal(nv)
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if not l then return end
			setFn(l, nv)
			valBox.Text = tostring(getFn(l))
			refreshLayerStack()
			VFXEngine.emitLayers(VFXState.layers)
		end
		mB.MouseButton1Click:Connect(function()
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if l then applyVal((tonumber(getFn(l)) or 0) - stepAmt) end
		end)
		pB.MouseButton1Click:Connect(function()
			local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
			if l then applyVal((tonumber(getFn(l)) or 0) + stepAmt) end
		end)
		valBox.FocusLost:Connect(function()
			local nv = tonumber(valBox.Text)
			if nv then applyVal(nv) end
		end)
		table.insert(steppers, {box = valBox, get = getFn})
	end

	addStepper("Emit (จำนวน):", "Emit Count:", 5, function(l) return l.emit or 25 end, function(l, v) l.emit = math.clamp(math.floor(v), 1, 200) end)
	addStepper("Size (ขนาด):", "Size / Radius:", 0.5, function(l)
		if l.t == "Ring" then return l.sz and l.sz[2] or 10
		elseif l.t == "Light" then return l.rng or 18
		else return l.sz and l.sz[1] or 1.2 end
	end, function(l, v)
		v = math.clamp(math.floor(v * 10 + 0.5) / 10, 0.2, 40)
		if l.t == "Ring" then
			l.sz = {math.max(0.2, v * 0.12), v}
		elseif l.t == "Light" then
			l.rng = v
		else
			l.sz = {v, l.sz and l.sz[2] or 0}
		end
	end)
	addStepper("Speed (ความเร็ว):", "Speed:", 4, function(l) return l.spd and l.spd[2] or 18 end, function(l, v) local s2 = math.clamp(v, 1, 80); l.spd = {math.max(0.5, s2*0.5), s2} end)
	addStepper("Delay (หน่วง ms):", "Delay (ms):", 50, function(l) return l.d or 0 end, function(l, v) l.d = math.clamp(math.floor(v), 0, 5000) end)

	refreshTuneUI = function()
		for _, c in ipairs(tuneLayerPills:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for i, ly in ipairs(VFXState.layers) do
			local isS = (i == VFXState.selectedLayerIdx)
			local pb = mkBtn(string.format("#%d %s", i, ly.t), tuneLayerPills, isS and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(42, 48, 62))
			pb.TextSize = 10
			pb.MouseButton1Click:Connect(function()
				VFXState.selectedLayerIdx = i
				refreshLayerStack(); refreshTuneUI()
			end)
		end
		local l = VFXState.selectedLayerIdx and VFXState.layers[VFXState.selectedLayerIdx]
		if not l then tuneLbl.Text = (VFXState.lang == "EN") and "No layer selected" or "ยังไม่ได้เลือก Layer"; return end
		tuneLbl.Text = string.format((VFXState.lang == "EN") and "Editing: #%d %s" or "กำลังแต่ง: #%d %s", VFXState.selectedLayerIdx, l.t)
		for k, b in pairs(texBtns) do
			b.BackgroundColor3 = (l.tex == k) and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(45, 52, 66)
		end
		for _, st in ipairs(steppers) do st.box.Text = tostring(st.get(l)) end
	end

	-- ================= TAB 3: AI & EXPORT (Attach to Rig Hand + Export + Safe JSON + Library) =================
	regT(mkLbl("ติด VFX ใส่ตัวละคร (เชื่อม Craftsman Director Studio อัตโนมัติ!):", pageExport, nil, 18, Color3.fromRGB(255, 205, 110)), "ติด VFX ใส่ตัวละคร (เชื่อม Craftsman Director Studio อัตโนมัติ!):", "Attach VFX to Character (Auto-links Craftsman Director!):")
	local attachRow = Instance.new("Frame"); attachRow.Size = UDim2.new(1, 0, 0, 28); attachRow.BackgroundTransparency = 1; attachRow.Parent = pageExport
	local atrl = Instance.new("UIListLayout", attachRow); atrl.FillDirection = Enum.FillDirection.Horizontal; atrl.Padding = UDim.new(0, 4)
	for _, sl in ipairs({{t="🖐️ติดมือขวา", en="🖐️R.Hand", s="Right"}, {t="🤚ติดมือซ้าย", en="🤚L.Hand", s="Left"}, {t="🎯ติดลำตัว", en="🎯Torso", s="Torso"}}) do
		regT(mkBtn(sl.t, attachRow, Color3.fromRGB(215, 125, 35), UDim2.new(0.33, -3, 1, 0)), sl.t, sl.en).MouseButton1Click:Connect(function()
			local ok, msg = VFXEngine.attachToSelectedRig(sl.s)
			statusLbl.Text = msg
			statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 130, 110)
		end)
	end

	regT(mkBtn("📤 Export VFX ลง Workspace.ExportedVFX", pageExport, Color3.fromRGB(50, 155, 115), UDim2.new(1, 0, 0, 32)), "📤 Export VFX ลง Workspace.ExportedVFX", "📤 Export VFX to Workspace.ExportedVFX").MouseButton1Click:Connect(function()
		local ok, msg = VFXEngine.exportToWorkspace()
		statusLbl.Text = msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 130, 110)
	end)

	regT(mkLbl("Safe VFX Share Code (JSON ตัวเลขล้วน — สั่ง AI เจนวางได้เลย!):", pageExport, nil, 18, Color3.fromRGB(140, 235, 180)), "Safe VFX Share Code (JSON ตัวเลขล้วน — สั่ง AI เจนวางได้เลย!):", "Safe VFX Share Code (100% Pure JSON — AI-Ready!):")
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 52); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(180, 240, 200)
	jsonBox.PlaceholderText = "วาง Safe VFX JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.Parent = pageExport
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 5); stroke(jsonBox, Color3.fromRGB(55, 115, 95), 1)

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 26); jRow.BackgroundTransparency = 1; jRow.Parent = pageExport
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	regT(mkBtn("🤖สร้าง AI จูน Prompt", jRow, Color3.fromRGB(140, 85, 195), UDim2.new(0.42, -3, 1, 0)), "🤖สร้าง AI จูน Prompt", "🤖AI Tune Prompt").MouseButton1Click:Connect(function()
		local cur = (#VFXState.layers > 0) and VFXEngine.encodeJSON() or '{"v":1,"scale":1,"layers":[]}'
		local prompt = "Tune this Craftsman VFX JSON (types: Particle, Light, Ring, Orbit, Debris). Make it [DESCRIBE CHANGE]:\n" .. cur
		jsonBox.Text = prompt
		print("[Craftsman AI Tune Prompt]\n" .. prompt)
		statusLbl.Text = (VFXState.lang == "EN") and "AI Tune Prompt ready! Copy & send to AI" or "สร้าง AI Tune Prompt แล้ว! ก๊อปส่งให้ AI จูนต่อได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(185, 145, 255)
	end)
	-- Conditional Unified Bundle Slot Selector & Sync Bar (shows automatically when a Skill Bundle JSON is imported!)
	local bundleBar = Instance.new("Frame")
	bundleBar.Size = UDim2.new(1, 0, 0, 52); bundleBar.BackgroundColor3 = Color3.fromRGB(28, 34, 48); bundleBar.Visible = false; bundleBar.Parent = pageExport
	Instance.new("UICorner", bundleBar).CornerRadius = UDim.new(0, 6); stroke(bundleBar, Color3.fromRGB(220, 145, 50), 1)
	local bbp = Instance.new("UIPadding", bundleBar); bbp.PaddingTop = UDim.new(0, 4); bbp.PaddingLeft = UDim.new(0, 5); bbp.PaddingRight = UDim.new(0, 5)
	local bbl = Instance.new("UIListLayout", bundleBar); bbl.Padding = UDim.new(0, 4)

	local bundleTopRow = Instance.new("Frame"); bundleTopRow.Size = UDim2.new(1, 0, 0, 20); bundleTopRow.BackgroundTransparency = 1; bundleTopRow.Parent = bundleBar
	local bundleTitle = Instance.new("TextLabel"); bundleTitle.Size = UDim2.new(0.56, 0, 1, 0); bundleTitle.BackgroundTransparency = 1; bundleTitle.Text = "📦 Bundle"; bundleTitle.TextColor3 = Color3.fromRGB(255, 210, 110); bundleTitle.Font = Enum.Font.GothamBold; bundleTitle.TextSize = 10; bundleTitle.TextXAlignment = Enum.TextXAlignment.Left; bundleTitle.TextTruncate = Enum.TextTruncate.AtEnd; bundleTitle.Parent = bundleTopRow
	local updateBundleBtn = regT(mkBtn("🔄 อัปเดต Bundle", bundleTopRow, Color3.fromRGB(215, 130, 35), UDim2.new(0.44, 0, 1, 0)), "🔄 อัปเดต Bundle", "🔄 Update Bundle")
	updateBundleBtn.Position = UDim2.new(0.56, 0, 0, 0)

	local bundleSlotsRow = Instance.new("Frame"); bundleSlotsRow.Size = UDim2.new(1, 0, 0, 20); bundleSlotsRow.BackgroundTransparency = 1; bundleSlotsRow.Parent = bundleBar
	local bsrl = Instance.new("UIListLayout", bundleSlotsRow); bsrl.FillDirection = Enum.FillDirection.Horizontal; bsrl.Padding = UDim.new(0, 4)

	local function refreshBundleBar()
		for _, c in ipairs(bundleSlotsRow:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		if not VFXState.activeBundle or type(VFXState.activeBundle.vfx) ~= "table" then
			bundleBar.Visible = false
			return
		end
		bundleBar.Visible = true
		bundleTitle.Text = "📦 " .. tostring(VFXState.activeBundle.name or "Skill Bundle")
		local names = {}
		for k in pairs(VFXState.activeBundle.vfx) do table.insert(names, k) end
		table.sort(names)
		for _, sn in ipairs(names) do
			local active = (sn == VFXState.activeBundleSlot)
			local sb = mkBtn(sn, bundleSlotsRow, active and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(48, 56, 74), UDim2.new(0, math.max(66, #sn * 7 + 12), 1, 0))
			sb.TextSize = 9
			sb.MouseButton1Click:Connect(function()
				-- Save current edits to old slot before switching
				VFXEngine.updateActiveBundleJSON()
				if VFXEngine.selectBundleSlot(sn) then
					refreshLayerStack(); refreshTuneUI(); refreshBundleBar()
					VFXEngine.emitLayers(VFXState.layers)
				end
			end)
		end
	end

	updateBundleBtn.MouseButton1Click:Connect(function()
		local updated = VFXEngine.updateActiveBundleJSON()
		jsonBox.Text = updated
		print("[Craftsman Updated Bundle]\n" .. updated)
		statusLbl.Text = (VFXState.lang == "EN") and "✅ Bundle JSON updated! Ready to paste in Director Studio" or "✅ อัปเดต Bundle JSON แล้ว! ก๊อปไปวางใน Director Studio ได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
	end)

	regT(mkBtn("นำเข้าจาก JSON", jRow, Color3.fromRGB(60, 120, 205), UDim2.new(0.42, -3, 1, 0)), "นำเข้าจาก JSON", "Import JSON").MouseButton1Click:Connect(function()
		local ok, res, isBundle = VFXEngine.decodeJSON(jsonBox.Text)
		if ok then
			VFXEngine.getOrSpawnTarget(true)
			refreshLayerStack(); refreshTuneUI(); refreshBundleBar(); VFXEngine.emitLayers(VFXState.layers)
			if isBundle then
				statusLbl.Text = (VFXState.lang == "EN") and ("✅ Loaded " .. tostring(res)) or ("✅ โหลด " .. tostring(res) .. " สำเร็จ!")
			else
				statusLbl.Text = (VFXState.lang == "EN") and ("Imported " .. tostring(res) .. " Layers!") or ("นำเข้า VFX สำเร็จ " .. tostring(res) .. " Layers!")
			end
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
		else
			statusLbl.Text = tostring(res); statusLbl.TextColor3 = Color3.fromRGB(255, 125, 115)
		end
	end)
	regT(mkBtn("ล้าง", jRow, Color3.fromRGB(90, 55, 60), UDim2.new(0.16, -2, 1, 0)), "ล้าง", "Clear").MouseButton1Click:Connect(function() jsonBox.Text = "" end)

	-- Personal Saved VFX Library
	regT(mkLbl("📚 คลัง VFX ส่วนตัว (เซฟเก็บถาวร):", pageExport, nil, 16, Color3.fromRGB(170, 215, 255)), "📚 คลัง VFX ส่วนตัว (เซฟเก็บถาวร):", "📚 Personal VFX Library (Saved):")
	local libInputRow = Instance.new("Frame"); libInputRow.Size = UDim2.new(1, 0, 0, 24); libInputRow.BackgroundTransparency = 1; libInputRow.Parent = pageExport
	local libNameBox = Instance.new("TextBox"); libNameBox.Size = UDim2.new(0.58, -4, 1, 0); libNameBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); libNameBox.PlaceholderText = "ตั้งชื่อ VFX..."; libNameBox.Text = ""; libNameBox.TextColor3 = Color3.new(1, 1, 1); libNameBox.Font = Enum.Font.Gotham; libNameBox.TextSize = 10; libNameBox.Parent = libInputRow
	Instance.new("UICorner", libNameBox).CornerRadius = UDim.new(0, 4)
	local saveLibBtn = mkBtn("💾 Save VFX", libInputRow, Color3.fromRGB(70, 125, 205), UDim2.new(0.42, 0, 1, 0)); saveLibBtn.Position = UDim2.new(0.58, 0, 0, 0)

	local libGrid = Instance.new("Frame"); libGrid.Size = UDim2.new(1, 0, 0, 26); libGrid.AutomaticSize = Enum.AutomaticSize.Y; libGrid.BackgroundTransparency = 1; libGrid.Parent = pageExport
	local lgl = Instance.new("UIGridLayout", libGrid); lgl.CellSize = UDim2.new(0.49, -2, 0, 24); lgl.CellPadding = UDim2.new(0, 4, 0, 4)

	refreshSavedLibUI = function()
		for _, c in ipairs(libGrid:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
		local cnt = 0
		for name, layers in pairs(VFXState.savedLibrary) do
			cnt += 1
			local cell = Instance.new("Frame"); cell.BackgroundTransparency = 1; cell.Parent = libGrid
			local lb = mkBtn("✨ " .. name, cell, Color3.fromRGB(55, 90, 145), UDim2.new(0.78, -2, 1, 0))
			lb.MouseButton1Click:Connect(function()
				VFXState.layers = VFXEngine.cloneLayers(layers); VFXState.selectedLayerIdx = 1
				refreshLayerStack(); refreshTuneUI(); VFXEngine.emitLayers(VFXState.layers)
			end)
			local db = mkBtn("X", cell, Color3.fromRGB(165, 55, 55), UDim2.new(0.22, 0, 1, 0)); db.Position = UDim2.new(0.78, 0, 0, 0)
			db.MouseButton1Click:Connect(function() VFXState.savedLibrary[name] = nil; VFXEngine.saveLibrary(); refreshSavedLibUI() end)
		end
		if cnt == 0 then mkBtn("(ยังไม่มี VFX ที่เซฟ)", libGrid, Color3.fromRGB(38, 42, 52)).AutoButtonColor = false end
	end

	saveLibBtn.MouseButton1Click:Connect(function()
		if #VFXState.layers == 0 then return end
		local n = libNameBox.Text; if n == "" then n = "VFX_" .. tostring(math.random(10, 99)) end
		VFXState.savedLibrary[n] = VFXEngine.cloneLayers(VFXState.layers)
		VFXEngine.saveLibrary(); libNameBox.Text = ""; refreshSavedLibUI()
	end)

	-- Wire Pinned Top Actions & Tab Switcher
	local function switchTab(id)
		VFXState.activeTab = id
		pageBuild.Visible = (id == "Build")
		pageTune.Visible = (id == "Tune")
		pageExport.Visible = (id == "Export")
		for _, td in ipairs(TAB_DEFS) do
			tabBtns[td.id].BackgroundColor3 = (td.id == id) and td.col or Color3.fromRGB(34, 38, 48)
		end
	end
	for _, td in ipairs(TAB_DEFS) do
		local tb = mkBtn(td.th, tabBar, Color3.fromRGB(34, 38, 48), UDim2.new(1/3, -2, 1, 0))
		tabBtns[td.id] = tb
		tb.MouseButton1Click:Connect(function() switchTab(td.id) end)
	end

	emitBtn.MouseButton1Click:Connect(function()
		if #VFXState.layers == 0 then
			VFXState.layers = VFXEngine.cloneLayers(PRESETS.FireBurst)
			VFXState.selectedLayerIdx = 1; refreshLayerStack(); refreshTuneUI()
		end
		VFXEngine.emitLayers(VFXState.layers)
	end)

	loopBtn.MouseButton1Click:Connect(function()
		VFXState.loopMode = not VFXState.loopMode
		loopBtn.Text = VFXState.loopMode and "Loop:ON" or "Loop:OFF"
		loopBtn.BackgroundColor3 = VFXState.loopMode and Color3.fromRGB(55, 130, 215) or Color3.fromRGB(60, 66, 80)
		if VFXState.loopMode and not VFXState.isLooping then
			VFXState.isLooping = true
			task.spawn(function()
				while VFXState.loopMode do
					if #VFXState.layers > 0 and not VFXState.isFrozen then VFXEngine.emitLayers(VFXState.layers) end
					task.wait(0.85)
				end
				VFXState.isLooping = false
			end)
		end
	end)

	usePartBtn.MouseButton1Click:Connect(function()
		local sel = Selection:Get()[1]
		local p = sel and (sel:IsA("BasePart") and sel or (sel:IsA("Model") and (sel.PrimaryPart or sel:FindFirstChildWhichIsA("BasePart"))))
		if p then
			VFXState.targetPart = p
			statusLbl.Text = "Target: " .. p:GetFullName()
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
		else
			VFXEngine.getOrSpawnTarget()
			statusLbl.Text = "Spawned VFX_PreviewPad!"
		end
	end)

	clearBtn.MouseButton1Click:Connect(function()
		VFXState.loopMode = false; loopBtn.Text = "Loop:OFF"
		VFXState.layers = {}; VFXState.selectedLayerIdx = nil
		VFXEngine.clearPreview(); refreshLayerStack(); refreshTuneUI()
	end)

	safeResetBtn.MouseButton1Click:Connect(function()
		VFXState.loopMode = false; VFXState.isLooping = false; loopBtn.Text = "Loop:OFF"
		pcall(VFXEngine.clearPreview)
		statusLbl.Text = "🛡️ Safe Reset OK!"
		statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
	end)

	langBtn.MouseButton1Click:Connect(function()
		VFXState.lang = (VFXState.lang == "TH") and "EN" or "TH"
		local en = (VFXState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		guideBtn.Text = en and "? Guide" or "? คู่มือ"
		guideTxt.Text = en
			and "📖 Craftsman VFX Guide:\n1. Hover any card to preview -> Click to load (enable '+ Stack ON' to combine multiple VFX!).\n2. Go to '2.Tune' to select individual layers (#1, #2...), change Textures, Size, Emit & Delay.\n3. Go to '3.AI/Export' to attach to Character Hand (VFX_Impact) or paste AI JSON!"
			or "📖 วิธีใช้ Craftsman VFX:\n1. ชี้เมาส์บนการ์ดเพื่อพรีวิว -> คลิกเพื่อเลือก VFX (เปิด '➕ ซ้อน Layer' เพื่อผสมหลายเอฟเฟกต์!)\n2. ไปแท็บ '2.แต่งละเอียด' เพื่อเลือกแต่งทีละ Layer เปลี่ยน Texture และปรับ Emit/Size/Delay\n3. ไปแท็บ '3.AI & Export' กดติดมือหุ่น (VFX_Impact) หรือวาง JSON จาก AI!"
		usePartBtn.Text = en and "🎯Target" or "🎯ใช้Part"
		clearBtn.Text = en and "Clear" or "ล้าง"
		scaleLbl.Text = string.format(en and "Scale: %.1fx" or "ขนาด: %.1fx", VFXState.masterScale)
		speedBtn.Text = (VFXState.timeScale == 1.0) and (en and "⏱ 1.0x Normal" or "⏱ 1.0x ปกติ")
			or ((VFXState.timeScale == 0.5) and (en and "🐢 0.5x Slow" or "🐢 0.5x ช้า") or (en and "🐌 0.2x Ultra" or "🐌 0.2x สโลว์"))
		freezeBtn.Text = VFXState.isFrozen and (en and "▶ Resume" or "▶ เล่นต่อ") or (en and "⏸ Freeze" or "⏸ หยุดภาพ")
		zoomBtn.Text = en and "🔍 Inspect" or "🔍 ซูมดูใกล้"
		searchBox.PlaceholderText = en and "🔍 Search 20 VFX..." or "🔍 ค้นหา VFX..."
		stackToggleBtn.Text = VFXState.stackMode and (en and "+ Stack ON" or "➕ ซ้อน Layer") or (en and "Mode: Replace" or "โหมด: แทนที่")
		jsonBox.PlaceholderText = en and "Paste Safe VFX JSON here..." or "วาง Safe VFX JSON ที่นี่..."
		libNameBox.PlaceholderText = en and "VFX Name..." or "ตั้งชื่อ VFX..."
		for _, td in ipairs(TAB_DEFS) do tabBtns[td.id].Text = en and td.en or td.th end
		for _, cat in ipairs(CATEGORIES) do catBtns[cat.id].Text = en and cat.en or cat.th end
		for _, item in ipairs(i18n) do item.o.Text = en and item.en or item.th end
		refreshTuneUI()
		refreshLayerStack()
		refreshSavedLibUI()
	end)

	switchTab("Build")
	refreshPresetCards()
	refreshLayerStack()
	refreshTuneUI()
	refreshSavedLibUI()
end
