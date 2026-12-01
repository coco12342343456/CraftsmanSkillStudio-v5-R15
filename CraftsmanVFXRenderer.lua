--!strict
-- CraftsmanVFXRenderer v5 (Production 50-Player Edition)
-- Clean production architecture: Part Pooling + Global Budget + Distance LOD + Single Heartbeat Scheduler
-- + Client SFX_JSON + All Craftsman v4 Brushes + GroundDrag (Raycast Rolling Trench)

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local DebrisService = game:GetService("Debris")

local Renderer = {}

-- ================= 1. 50-Player Budget & LOD Config =================
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MAX_ACTIVE_PARTS = IS_MOBILE and 80 or 160
local LOD_NEAR = 65
local LOD_MID = 150
local HIDE_CF = CFrame.new(0, -5000, 0)

local SOUND_FALLBACKS: {[string]: string} = {
	["rbxassetid://9114221580"] = "rbxassetid://138533090376585",
	["rbxassetid://9114221735"] = "rbxassetid://7118966167",
}

local SLOT_TO_PART: {[string]: {string}} = {
	VFX_LeftHand = {"LeftHand", "Left Arm"},
	VFX_RightHand = {"RightHand", "Right Arm"},
	VFX_LeftLowerArm = {"LeftLowerArm", "Left Arm"},
	VFX_RightLowerArm = {"RightLowerArm", "Right Arm"},
	VFX_UpperTorso = {"UpperTorso", "Torso"},
	VFX_LowerTorso = {"LowerTorso", "Torso"},
	VFX_Head = {"Head"},
	VFX_LeftFoot = {"LeftFoot", "Left Leg"},
	VFX_RightFoot = {"RightFoot", "Right Leg"},
}

-- ================= 2. Part Pool & Runtime Folder =================
local tempFolder: Folder? = nil
local function getTempFolder(): Folder
	if tempFolder and tempFolder.Parent then return tempFolder end
	local existing = workspace:FindFirstChild("_CraftsmanVFX_Runtime")
	if existing and existing:IsA("Folder") then
		tempFolder = existing
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "_CraftsmanVFX_Runtime"
	f.Archivable = false
	f.Parent = workspace
	tempFolder = f
	return f
end

local poolBlock: {Part} = {}
local poolWedge: {WedgePart} = {}
local inPool: {[BasePart]: boolean} = {}
local partGen: {[BasePart]: number} = {}
local activePartCount = 0

local function acquirePart(kind: "Part" | "WedgePart", shape: Enum.PartType?, mat: Enum.Material, col: Color3, size: Vector3, cf: CFrame, transparency: number?): BasePart?
	if activePartCount >= MAX_ACTIVE_PARTS then
		return nil
	end
	local p: BasePart
	if kind == "WedgePart" then
		local reused = table.remove(poolWedge)
		if reused and reused.Parent then
			p = reused
		else
			local w = Instance.new("WedgePart")
			w.Name = "_VFXW"
			w.Archivable = false
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CanTouch = false
			w.CastShadow = false
			w.Parent = getTempFolder()
			p = w
		end
	else
		local reused = table.remove(poolBlock)
		local bp: Part
		if reused and reused.Parent then
			bp = reused
		else
			bp = Instance.new("Part")
			bp.Name = "_VFXP"
			bp.Archivable = false
			bp.Anchored = true
			bp.CanCollide = false
			bp.CanQuery = false
			bp.CanTouch = false
			bp.CastShadow = false
			bp.Parent = getTempFolder()
		end
		bp.Shape = shape or Enum.PartType.Block
		p = bp
	end

	p.Material = mat
	p.Color = col
	p.Size = size
	p.CFrame = cf
	p.Transparency = transparency or 0
	inPool[p] = nil
	partGen[p] = (partGen[p] or 0) + 1
	activePartCount += 1
	return p
end

local function releasePart(p: BasePart?, expectedGen: number?)
	if not p or not p.Parent or inPool[p] then return end
	if expectedGen and partGen[p] ~= expectedGen then return end
	inPool[p] = true
	activePartCount = math.max(0, activePartCount - 1)
	p.CFrame = HIDE_CF
	p.Transparency = 1
	-- Clear any temporary children (lights, billboards, selectionboxes)
	for _, ch in ipairs(p:GetChildren()) do
		ch:Destroy()
	end
	if p:IsA("WedgePart") then
		if #poolWedge < 160 then table.insert(poolWedge, p) else inPool[p] = nil; partGen[p] = nil; p:Destroy() end
	elseif p:IsA("Part") then
		if #poolBlock < 200 then table.insert(poolBlock, p) else inPool[p] = nil; partGen[p] = nil; p:Destroy() end
	else
		p:Destroy()
	end
end

local function applyCustomMesh(p: BasePart?, layer: {[string]: any})
	if not p then return end
	local meshId = layer.meshId
	if type(meshId) == "string" and meshId ~= "" then
		if tonumber(meshId) then meshId = "rbxassetid://" .. meshId end
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.FileMesh
		sm.MeshId = meshId
		if type(layer.texId) == "string" and layer.texId ~= "" then
			local tid = tonumber(layer.texId) and ("rbxassetid://" .. layer.texId) or layer.texId
			sm.TextureId = tid
		end
		sm.Scale = p.Size
		sm.Parent = p
	end
end

local function tweenAndRelease(p: BasePart?, info: TweenInfo, props: {[string]: any}, delayBeforeRelease: number?)
	if not p or inPool[p] then return end
	local gen = partGen[p]
	TweenService:Create(p, info, props):Play()
	task.delay((delayBeforeRelease or info.Time) + 0.04, function()
		releasePart(p, gen)
	end)
end

-- ================= 3. Single Central Heartbeat Scheduler =================
type Job = {
	startTime: number,
	duration: number,
	step: (alpha: number, dt: number) -> (),
	cleanup: () -> (),
}
local activeJobs: {Job} = {}
local hbConn: RBXScriptConnection? = nil

local function scheduleJob(duration: number, stepFn: (number, number) -> (), cleanupFn: () -> ())
	table.insert(activeJobs, {
		startTime = os.clock(),
		duration = math.max(0.05, duration),
		step = stepFn,
		cleanup = cleanupFn,
	})
	if not hbConn then
		hbConn = RunService.Heartbeat:Connect(function(dt: number)
			local now = os.clock()
			for i = #activeJobs, 1, -1 do
				local job = activeJobs[i]
				local alpha = (now - job.startTime) / job.duration
				if alpha >= 1 then
					table.remove(activeJobs, i)
					pcall(job.cleanup)
				else
					pcall(job.step, alpha, dt)
				end
			end
			if #activeJobs == 0 and hbConn then
				hbConn:Disconnect()
				hbConn = nil
			end
		end)
	end
end

-- ================= 3.5 Live-Server R15 KeyframeSequence Player =================
-- Plays SkillAnimation_R15 directly via joint.Transform (supports BOTH new AnimationConstraint
-- and classic Motor6D rigs) — works 100% on Live Roblox Servers without publishing Animation IDs!
type ParsedFrame = {
	time: number,
	poses: {[string]: CFrame},
}
type ParsedAnim = {
	duration: number,
	upperOnly: boolean,
	frames: {ParsedFrame},
}

local UPPER_BODY_PARTS: {[string]: boolean} = {
	UpperTorso = true, Head = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
}

local animCache: {[string]: ParsedAnim} = {}

local function getParsedAnim(folder: Instance): ParsedAnim?
	local cached = animCache[folder.Name]
	if cached then return cached end
	local ks = folder:FindFirstChild("SkillAnimation_R15")
	if not ks or not ks:IsA("KeyframeSequence") then return nil end
	local frames: {ParsedFrame} = {}
	local maxT = 0
	for _, kf in ipairs(ks:GetKeyframes()) do
		if kf.Time > maxT then maxT = kf.Time end
		local poses: {[string]: CFrame} = {}
		for _, d in ipairs(kf:GetDescendants()) do
			if d:IsA("Pose") and d.Weight > 0 then
				poses[d.Name] = d.CFrame
			end
		end
		table.insert(frames, {time = kf.Time, poses = poses})
	end
	if #frames < 2 or maxT <= 0 then return nil end
	table.sort(frames, function(a, b) return a.time < b.time end)
	local parsed: ParsedAnim = {
		duration = maxT,
		upperOnly = (folder:GetAttribute("BoneMask") == "UpperBody"),
		frames = frames,
	}
	animCache[folder.Name] = parsed
	return parsed
end

type ActiveAnim = {
	character: Model,
	joints: {[string]: any},
	anim: ParsedAnim,
	startTime: number,
}
local activeAnims: {[Model]: ActiveAnim} = {}
local steppedConn: RBXScriptConnection? = nil

local function playLiveKeyframeAnim(character: Model, folder: Instance)
	local anim = getParsedAnim(folder)
	if not anim then return end
	local joints: {[string]: any} = {}
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			local pName = d.Part1.Name
			if not anim.upperOnly or UPPER_BODY_PARTS[pName] then
				joints[pName] = d
			end
		elseif d:IsA("AnimationConstraint") and d.Attachment1 and d.Attachment1.Parent then
			local pName = d.Attachment1.Parent.Name
			if not anim.upperOnly or UPPER_BODY_PARTS[pName] then
				joints[pName] = d
			end
		end
	end
	if next(joints) == nil then return end

	activeAnims[character] = {
		character = character,
		joints = joints,
		anim = anim,
		startTime = os.clock(),
	}

	if not steppedConn then
		steppedConn = RunService.Stepped:Connect(function()
			local now = os.clock()
			local anyActive = false
			for char, entry in pairs(activeAnims) do
				local elapsed = now - entry.startTime
				if not char.Parent or elapsed >= entry.anim.duration then
					activeAnims[char] = nil
				else
					anyActive = true
					local frames = entry.anim.frames
					local fA = frames[1]
					local fB = frames[#frames]
					for i = 1, #frames - 1 do
						if elapsed >= frames[i].time and elapsed <= frames[i + 1].time then
							fA = frames[i]
							fB = frames[i + 1]
							break
						end
					end
					local span = math.max(0.001, fB.time - fA.time)
					local alpha = math.clamp((elapsed - fA.time) / span, 0, 1)
					for pName, joint in pairs(entry.joints) do
						if joint.Parent then
							local cfA = fA.poses[pName] or CFrame.identity
							local cfB = fB.poses[pName] or CFrame.identity
							joint.Transform = cfA:Lerp(cfB, alpha)
						end
					end
				end
			end
			if not anyActive and steppedConn then
				steppedConn:Disconnect()
				steppedConn = nil
			end
		end)
	end
end

-- ================= 4. Helpers & Distance LOD =================
local function toCol(c: any): Color3
	if typeof(c) == "Color3" then return c end
	if type(c) == "table" then
		return Color3.fromRGB(tonumber(c[1]) or 255, tonumber(c[2]) or 255, tonumber(c[3]) or 255)
	end
	return Color3.fromRGB(255, 180, 60)
end

local function sanitizeSoundId(soundId: string): string
	if tonumber(soundId) then soundId = "rbxassetid://" .. soundId end
	return SOUND_FALLBACKS[soundId] or soundId
end

local function getLOD(pos: Vector3): number -- 2 = Near (full), 1 = Mid (reduced), 0 = Culled
	local cam = workspace.CurrentCamera
	if not cam then return 2 end
	local dist = (cam.CFrame.Position - pos).Magnitude
	if dist <= LOD_NEAR then return 2 end
	if dist <= LOD_MID then return 1 end
	return 0
end

local function getRigForwardCF(targetPart: BasePart): CFrame
	local rig = targetPart:FindFirstAncestorOfClass("Model")
	local hrp = rig and rig:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then return hrp.CFrame end
	return targetPart.CFrame
end

local function playClientSound(parent: Instance, soundId: string, vol: number, pitch: number)
	local sid = sanitizeSoundId(soundId)
	if sid == "" or sid == "rbxassetid://0" then return end
	local snd = Instance.new("Sound")
	snd.SoundId = sid
	snd.Volume = math.clamp(vol, 0.05, 1.5)
	snd.PlaybackSpeed = math.clamp(pitch, 0.4, 2.5)
	snd.RollOffMaxDistance = 180
	snd.Parent = parent
	snd:Play()
	DebrisService:AddItem(snd, 3.5)
end

local lastImpactFrameAt = 0
local lastMangaTextAt = 0

-- ================= 5. Modular Brush Registry (Clean Modular Dispatch) =================
type BrushCtx = {
	part: BasePart,
	layer: {[string]: any},
	scale: number,
	dur: number,
	lod: number,
	isLocal: boolean,
}
type BrushFn = (ctx: BrushCtx) -> ()

local BRUSHES: {[string]: BrushFn} = {}

BRUSHES.Light = function(ctx)
	if ctx.lod < 2 then return end
	local l = ctx.layer
	local pl = Instance.new("PointLight")
	pl.Shadows = false
	pl.Color = toCol(l.c1)
	pl.Brightness = math.clamp(tonumber(l.br) or 5, 0.5, 12)
	pl.Range = math.clamp((tonumber(l.rng) or 16) * ctx.scale, 2, 42)
	pl.Parent = ctx.part
	TweenService:Create(pl, TweenInfo.new(ctx.dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0}):Play()
	DebrisService:AddItem(pl, ctx.dur + 0.05)
end

BRUSHES.Ring = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local s0 = math.max(0.2, ((l.sz and l.sz[1]) or 0.8) * sc)
	local s1 = math.max(0.5, ((l.sz and l.sz[2]) or 8.0) * sc)
	local p = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, toCol(l.c1),
		Vector3.new(0.16 * sc, s0, s0), ctx.part.CFrame * CFrame.Angles(0, 0, math.rad(90)), 0.1)
	applyCustomMesh(p, l)
	tweenAndRelease(p, TweenInfo.new(ctx.dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, s1, s1), Transparency = 1,
	})
end

BRUSHES.Orbit = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local cnt = math.clamp(math.floor((l.emit or l.em or 4) * (ctx.lod == 2 and 1 or 0.5)), 2, 8)
	local rad = math.max(0.8, ((l.sz and l.sz[2]) or 3.5) * sc)
	local orbSz = math.max(0.2, ((l.sz and l.sz[1]) or 0.5) * sc)
	local orbs: {BasePart} = {}
	for i = 1, cnt do
		local o = acquirePart("Part", Enum.PartType.Ball, Enum.Material.Neon,
			(i % 2 == 1) and toCol(l.c1) or toCol(l.c2 or l.c1), Vector3.new(orbSz, orbSz, orbSz), ctx.part.CFrame, 0)
		if o then table.insert(orbs, o) end
	end
	if #orbs == 0 then return end
	scheduleJob(ctx.dur, function(a)
		if not ctx.part.Parent then return end
		local baseCF = ctx.part.CFrame
		for i, o in ipairs(orbs) do
			local ang = a * math.pi * 4 + (i - 1) * (math.pi * 2 / #orbs)
			o.CFrame = baseCF * CFrame.new(math.cos(ang) * rad, math.sin(ang * 2) * 0.5 * sc, math.sin(ang) * rad)
			o.Transparency = a * a
		end
	end, function()
		for _, o in ipairs(orbs) do releasePart(o) end
	end)
end

BRUSHES.Beam = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local look = getRigForwardCF(ctx.part).LookVector
	local thick = math.max(2.6, ((l.sz and l.sz[1]) or 4.5) * sc)
	local len = math.max(45.0, ((l.sz and l.sz[2]) or 68.0) * sc)
	local startPos = ctx.part.Position + look * 1.5
	local beamCF = CFrame.new(startPos + look * (len * 0.5)) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0)
	local expandT = math.max(0.08, dur * 0.25)

	local beam = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, toCol(l.c1), Vector3.new(len, thick * 0.35, thick * 0.35), beamCF, 0.25)
	local core = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, Color3.new(1, 1, 1), Vector3.new(len, thick * 0.18, thick * 0.18), beamCF, 0)
	local jacket = (ctx.lod == 2) and acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.ForceField, toCol(l.c2 or l.c1), Vector3.new(len, thick * 0.5, thick * 0.5), beamCF, 0.1) or nil

	if beam then TweenService:Create(beam, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 1.5, thick * 1.5)}):Play() end
	if core then TweenService:Create(core, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 0.7, thick * 0.7)}):Play() end
	if jacket then TweenService:Create(jacket, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 2.0, thick * 2.0)}):Play() end

	local ringCount = (ctx.lod == 2) and 5 or 2
	for rIdx = 1, ringCount do
		local rPos = startPos + look * (len * (rIdx / (ringCount + 0.5)))
		local rCF = CFrame.new(rPos) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0)
		local bRing = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, (rIdx % 2 == 0) and Color3.new(1, 1, 1) or toCol(l.c2 or l.c1), Vector3.new(0.4 * sc, thick * 1.2, thick * 1.2), rCF, 0.2)
		tweenAndRelease(bRing, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.15, thick * 3.4, thick * 3.4),
			CFrame = CFrame.new(rPos + look * (8 * sc)) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0),
			Transparency = 1,
		})
	end

	local endBlast = acquirePart("Part", Enum.PartType.Ball, Enum.Material.Neon, toCol(l.c1), Vector3.new(thick, thick, thick), CFrame.new(startPos + look * len), 0.1)
	tweenAndRelease(endBlast, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
		Size = Vector3.new(thick * 4.0, thick * 4.0, thick * 4.0), Transparency = 1,
	})

	task.delay(expandT + dur * 0.25, function()
		local fadeInfo = TweenInfo.new(dur * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tweenAndRelease(beam, fadeInfo, {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1})
		tweenAndRelease(core, fadeInfo, {Size = Vector3.new(len, 0.05, 0.05), Transparency = 1})
		tweenAndRelease(jacket, fadeInfo, {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1})
	end)
end

BRUSHES.SlashArc = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local forwardCF = getRigForwardCF(ctx.part)
	local w0 = math.max(1.5, ((l.sz and l.sz[1]) or 5.0) * sc)
	local dist = math.max(4.0, ((l.sz and l.sz[2]) or 16.0) * sc)
	local startCF = CFrame.new(ctx.part.Position + forwardCF.LookVector * 2) * CFrame.lookAt(Vector3.zero, forwardCF.LookVector) * CFrame.Angles(math.rad(15), 0, math.rad(75))
	local slash = acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, toCol(l.c1), Vector3.new(0.28 * sc, w0, w0 * 0.45), startCF, 0)
	applyCustomMesh(slash, l)
	tweenAndRelease(slash, TweenInfo.new(ctx.dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = startCF + forwardCF.LookVector * dist, Size = Vector3.new(0.08, w0 * 2.2, w0 * 0.8), Transparency = 1,
	})
end

BRUSHES.InkSlash = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local baseCF = getRigForwardCF(ctx.part) * CFrame.Angles(math.rad(tonumber(l.tilt) or 18), 0, math.rad(tonumber(l.spin) or -25))
	local rad = math.max(3.0, ((l.sz and l.sz[2]) or 9.0) * sc)
	local maxW = math.max(0.5, ((l.sz and l.sz[1]) or 1.6) * sc)
	local segs = (ctx.lod == 2) and 10 or 6
	local passes = (ctx.lod == 2) and 3 or 2
	local arcSpan = math.rad(210)
	for pass = 1, passes do
		local col = (pass == 1) and Color3.fromRGB(12, 10, 18) or ((pass == 2) and toCol(l.c1) or Color3.new(1, 1, 1))
		local wMult = (pass == 1) and 1.35 or ((pass == 2) and 1.0 or 0.42)
		local yOff = (pass == 1) and -0.14 or ((pass == 2) and 0 or 0.12)
		for s = 1, segs do
			local taper = math.sin(((s - 0.5) / segs) * math.pi)
			local a1 = -arcSpan * 0.5 + ((s - 1) / segs) * arcSpan
			local a2 = -arcSpan * 0.5 + (s / segs) * arcSpan
			local p1 = baseCF * CFrame.new(math.sin(a1) * rad, yOff, -math.cos(a1) * rad)
			local p2 = baseCF * CFrame.new(math.sin(a2) * rad, yOff, -math.cos(a2) * rad)
			local segLen = (p2.Position - p1.Position).Magnitude * 1.15
			local mid = (p1.Position + p2.Position) * 0.5
			local p = acquirePart("Part", Enum.PartType.Block, (pass == 1) and Enum.Material.SmoothPlastic or Enum.Material.Neon,
				col, Vector3.new(maxW * taper * wMult, 0.12 * sc, segLen), CFrame.lookAt(mid, p2.Position), 0)
			local expCF = CFrame.lookAt(mid + (mid - baseCF.Position).Unit * (rad * 0.35), p2.Position)
			tweenAndRelease(p, TweenInfo.new(ctx.dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				CFrame = expCF, Size = Vector3.new(0.05, 0.05, segLen * 1.3), Transparency = 1,
			})
		end
	end
end

BRUSHES.NeedleBurst = function(ctx)
	if ctx.lod < 2 then return end
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local cnt = math.clamp(math.floor((l.emit or l.em or 20) * (IS_MOBILE and 0.45 or 0.75)), 6, 24)
	local len = math.max(3.0, ((l.sz and l.sz[2]) or 11.0) * sc)
	local thick = math.clamp(((l.sz and l.sz[1]) or 0.16) * sc, 0.06, 0.48)
	local origin = ctx.part.Position
	for i = 1, cnt do
		local dir = Vector3.new(math.random() - 0.5, (math.random() - 0.35) * 0.9, math.random() - 0.5)
		dir = (dir.Magnitude > 0.01) and dir.Unit or Vector3.yAxis
		local isInk = (i % 3 == 0)
		local col = (i % 4 == 0) and Color3.new(1, 1, 1) or (isInk and Color3.fromRGB(10, 8, 16) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)))
		local nLen = len * (0.55 + math.random() * 0.85)
		local roll = math.random() * math.pi * 2
		local ndl = acquirePart("WedgePart", nil, isInk and Enum.Material.SmoothPlastic or Enum.Material.Neon, col,
			Vector3.new(thick * 0.45, thick * 1.6, 0.5), CFrame.lookAt(origin + dir * 0.6, origin + dir * 10) * CFrame.Angles(0, 0, roll), 0)
		if ndl then
			local endCF = CFrame.lookAt(origin + dir * (nLen * 0.72), origin + dir * (nLen * 2)) * CFrame.Angles(0, 0, roll)
			TweenService:Create(ndl, TweenInfo.new(dur * 0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Size = Vector3.new(thick * 0.35, thick * 1.4, nLen), CFrame = endCF,
			}):Play()
			task.delay(dur * 0.36, function()
				tweenAndRelease(ndl, TweenInfo.new(dur * 0.64, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Size = Vector3.new(0.02, 0.04, nLen * 1.25), Transparency = 1,
				})
			end)
		end
	end
end

BRUSHES.HollowRing = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local segs = (ctx.lod == 2) and 14 or 8
	local r0 = math.max(1.2, ((l.sz and l.sz[1]) or 2.0) * sc)
	local r1 = math.max(5.0, ((l.sz and l.sz[2]) or 13.0) * sc)
	local center = ctx.part.Position
	local items: {{p: BasePart, kind: string, i: number, mult: number, dir: number, tilt: CFrame}} = {}

	local layers = (ctx.lod == 2) and 2 or 1
	for layerIdx = 1, layers do
		local tiltCF = (layerIdx == 1) and CFrame.identity or CFrame.Angles(math.rad(28), 0, math.rad(-22))
		for i = 1, segs do
			local isInk = (layerIdx == 1 and i % 4 == 0)
			local col = isInk and Color3.fromRGB(10, 8, 16) or ((layerIdx == 2) and Color3.new(1, 1, 1) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)))
			local b = acquirePart("WedgePart", nil, isInk and Enum.Material.SmoothPlastic or Enum.Material.Neon, col, Vector3.one, CFrame.new(center), 0)
			if b then table.insert(items, {p = b, kind = "seg", i = i, mult = (layerIdx == 1) and 1.0 or 0.72, dir = (layerIdx == 1) and 1.5 or -2.6, tilt = tiltCF}) end
		end
	end
	if ctx.lod == 2 then
		for i = 1, 8 do
			local sp = acquirePart("WedgePart", nil, Enum.Material.Neon, (i % 2 == 0) and Color3.new(1, 1, 1) or toCol(l.c1), Vector3.one, CFrame.new(center), 0)
			if sp then table.insert(items, {p = sp, kind = "spike", i = i, mult = 1.08, dir = 1.5, tilt = CFrame.identity}) end
		end
	end
	if #items == 0 then return end

	scheduleJob(ctx.dur, function(rawA)
		local a = 1 - (1 - rawA) ^ 3
		local rBase = r0 + (r1 - r0) * a
		for _, it in ipairs(items) do
			local r = rBase * it.mult
			if it.kind == "seg" then
				local a1 = (it.i / segs) * math.pi * 2 + rawA * it.dir * 2
				local a2 = ((it.i + 1) / segs) * math.pi * 2 + rawA * it.dir * 2
				local p1 = center + (it.tilt * Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r))
				local p2 = center + (it.tilt * Vector3.new(math.cos(a2) * r, 0, math.sin(a2) * r))
				it.p.Size = Vector3.new(0.16 * sc * (1 - rawA * 0.65), 0.35 * sc * (1 - rawA * 0.65), (p2 - p1).Magnitude * 1.18)
				it.p.CFrame = CFrame.lookAt((p1 + p2) * 0.5, p2)
			else
				local ang = (it.i / 8) * math.pi * 2 + rawA * 3
				local dirV = Vector3.new(math.cos(ang), 0, math.sin(ang))
				it.p.Size = Vector3.new(0.12 * sc, 0.3 * sc, 2.2 * sc * (1 - rawA * 0.5))
				it.p.CFrame = CFrame.lookAt(center + dirV * r, center + dirV * (r + 5))
			end
			it.p.Transparency = rawA * rawA
		end
	end, function()
		for _, it in ipairs(items) do releasePart(it.p) end
	end)
end

BRUSHES.Crater3D = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local rad = math.max(4.0, ((l.sz and l.sz[2]) or 8.5) * sc)
	local hrpY = getRigForwardCF(ctx.part).Position.Y
	local basePos = Vector3.new(ctx.part.Position.X, hrpY - 2.6, ctx.part.Position.Z)

	local flash = acquirePart("Part", Enum.PartType.Ball, Enum.Material.Neon, Color3.new(1, 1, 1), Vector3.new(1.5, 1.5, 1.5), CFrame.new(basePos + Vector3.new(0, 1.2, 0)), 0)
	if flash and ctx.lod == 2 then
		local pl = Instance.new("PointLight", flash); pl.Shadows = false; pl.Color = toCol(l.c1); pl.Brightness = 8; pl.Range = rad * 2.5
	end
	tweenAndRelease(flash, TweenInfo.new(0.16, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(rad * 1.4, rad * 1.4, rad * 1.4), Transparency = 1})

	local fireBall = acquirePart("Part", Enum.PartType.Ball, Enum.Material.Neon, toCol(l.c1), Vector3.new(2, 2, 2), CFrame.new(basePos + Vector3.new(0, 1.2, 0)), 0.15)
	tweenAndRelease(fireBall, TweenInfo.new(math.max(0.28, dur * 0.55), Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(rad * 2.0, rad * 1.7, rad * 2.0), Transparency = 1})

	-- Ballistic rocks via single Heartbeat scheduler
	local rockCnt = (ctx.lod == 2) and 10 or 4
	local chunks: {{p: BasePart, pos: Vector3, vel: Vector3, rot: Vector3}} = {}
	for i = 1, rockCnt do
		local sz = (0.55 + math.random() * 0.9) * sc
		local rk = acquirePart("Part", Enum.PartType.Block, Enum.Material.Slate, (i % 3 == 0) and toCol(l.c1) or Color3.fromRGB(64, 56, 62),
			Vector3.new(sz, sz * 0.75, sz * 1.1), CFrame.new(basePos + Vector3.new(0, 0.8, 0)), 0)
		if rk then
			local ang = (i / rockCnt) * math.pi * 2 + (math.random() - 0.5) * 0.4
			local spd = (14 + math.random() * 20) * sc
			table.insert(chunks, {p = rk, pos = rk.Position, vel = Vector3.new(math.cos(ang) * spd, (18 + math.random() * 20) * sc, math.sin(ang) * spd), rot = Vector3.new(math.random() * 8, math.random() * 8, math.random() * 8)})
		end
	end
	local flyDur = math.max(0.65, dur * 1.1)
	if #chunks > 0 then
		scheduleJob(flyDur, function(a, dt)
			for _, c in ipairs(chunks) do
				c.vel += Vector3.new(0, -60 * dt, 0)
				c.pos += c.vel * dt
				if c.pos.Y < basePos.Y then
					c.pos = Vector3.new(c.pos.X, basePos.Y, c.pos.Z)
					c.vel = Vector3.new(c.vel.X * 0.55, math.abs(c.vel.Y) * 0.35, c.vel.Z * 0.55)
				end
				c.p.CFrame = CFrame.new(c.pos) * CFrame.Angles(c.rot.X * a * 3, c.rot.Y * a * 3, c.rot.Z * a * 3)
				c.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
			end
		end, function()
			for _, c in ipairs(chunks) do releasePart(c.p) end
		end)
	end

	-- Crater rim slabs
	local slabCnt = (ctx.lod == 2) and 8 or 4
	for i = 1, slabCnt do
		local ang = (i / slabCnt) * math.pi * 2
		local pos = basePos + Vector3.new(math.cos(ang) * rad, -1.2, math.sin(ang) * rad)
		local slab = acquirePart("Part", Enum.PartType.Block, Enum.Material.Slate, Color3.fromRGB(58, 52, 62), Vector3.new(2.0 * sc, 1.2 * sc, 1.6 * sc), CFrame.new(pos), 0)
		if slab then
			local upCF = CFrame.lookAt(pos + Vector3.new(0, 1.3 * sc, 0), basePos + Vector3.new(0, 4, 0))
			TweenService:Create(slab, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {CFrame = upCF}):Play()
			task.delay(flyDur * 0.7, function()
				tweenAndRelease(slab, TweenInfo.new(flyDur * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = CFrame.new(pos - Vector3.new(0, 1.6, 0)), Transparency = 1,
				})
			end)
		end
	end
end

-- NEW AAA BRUSH: GroundDrag (Raycast-grounded rolling trench & shockwave to the horizon!)
BRUSHES.GroundDrag = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local baseCF = getRigForwardCF(ctx.part)
	local look = Vector3.new(baseCF.LookVector.X, 0, baseCF.LookVector.Z)
	look = (look.Magnitude > 0.01) and look.Unit or baseCF.LookVector
	local right = look:Cross(Vector3.yAxis).Unit
	local totalDist = math.clamp(((l.sz and l.sz[2]) or 85) * sc, 25, 130)
	local width = math.clamp(((l.sz and l.sz[1]) or 4.5) * sc, 2.5, 12)
	local steps = (ctx.lod == 2) and 14 or 8
	local stepDist = totalDist / steps
	local col1, col2 = toCol(l.c1), toCol(l.c2 or Color3.new(1, 1, 1))

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local rigModel = ctx.part:FindFirstAncestorOfClass("Model")
	rayParams.FilterDescendantsInstances = rigModel and {rigModel, getTempFolder()} or {getTempFolder()}

	local origin = baseCF.Position
	for i = 1, steps do
		task.delay((i - 1) * (dur * 0.45 / steps), function()
			local probePos = origin + look * (i * stepDist)
			local hit = workspace:Raycast(probePos + Vector3.new(0, 12, 0), Vector3.new(0, -32, 0), rayParams)
			local gPos = hit and hit.Position or Vector3.new(probePos.X, origin.Y - 2.8, probePos.Z)

			-- Glowing magma/energy fissure seam along ground
			local seam = acquirePart("Part", Enum.PartType.Block, Enum.Material.Neon, (i % 2 == 0) and col2 or col1,
				Vector3.new(width * 0.55, 0.35 * sc, stepDist * 1.15), CFrame.lookAt(gPos + Vector3.new(0, 0.15, 0), gPos + look * 5), 0.1)
			tweenAndRelease(seam, TweenInfo.new(dur * 0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(width * 0.15, 0.08, stepDist * 1.2), Transparency = 1,
			})

			-- Left & Right erupting trench rock walls
			for side = -1, 1, 2 do
				local rPos = gPos + right * (side * width * 0.65)
				local slab = acquirePart("WedgePart", nil, Enum.Material.Slate, Color3.fromRGB(56, 50, 60),
					Vector3.new(1.4 * sc, (1.8 + (i / steps) * 1.6) * sc, stepDist * 0.85),
					CFrame.lookAt(rPos - Vector3.new(0, 1.5, 0), rPos + look * 4) * CFrame.Angles(0, 0, math.rad(side * -22)), 0)
				if slab then
					local popCF = CFrame.lookAt(rPos + Vector3.new(0, 0.9 * sc, 0), rPos + look * 4) * CFrame.Angles(0, 0, math.rad(side * -22))
					TweenService:Create(slab, TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {CFrame = popCF}):Play()
					task.delay(dur * 0.55, function()
						tweenAndRelease(slab, TweenInfo.new(dur * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							CFrame = popCF - Vector3.new(0, 2.0 * sc, 0), Transparency = 1,
						})
					end)
				end
			end
		end)
	end
end

BRUSHES.Debris = function(ctx)
	if ctx.lod < 2 then return end
	local l, sc = ctx.layer, ctx.scale
	local cnt = math.clamp(math.floor((l.emit or l.em or 10) * (IS_MOBILE and 0.5 or 0.8)), 4, 14)
	local origin = ctx.part.Position
	local isRock = (l.t == "Debris")
	local drops: {{p: BasePart, pos: Vector3, vel: Vector3}} = {}
	for i = 1, cnt do
		local s = (isRock and (0.45 + math.random() * 0.6) or (0.25 + math.random() * 0.4)) * sc
		local d = acquirePart("Part", isRock and Enum.PartType.Block or Enum.PartType.Ball,
			isRock and Enum.Material.Slate or ((i % 3 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic),
			isRock and ((i % 3 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)) or ((i % 3 == 0) and toCol(l.c1) or Color3.fromRGB(10, 8, 16)),
			isRock and Vector3.new(s, s * 0.8, s * 1.2) or Vector3.new(s, s, s * 1.8), CFrame.new(origin), 0)
		if d then
			table.insert(drops, {p = d, pos = origin, vel = Vector3.new((math.random() - 0.5) * 30, 10 + math.random() * 18, (math.random() - 0.5) * 30) * sc})
		end
	end
	if #drops == 0 then return end
	scheduleJob(ctx.dur, function(a, dt)
		for _, item in ipairs(drops) do
			item.vel = item.vel * math.max(0.85, 1 - dt * 2.5) + Vector3.new(0, -48 * dt, 0)
			item.pos += item.vel * dt
			item.p.CFrame = CFrame.lookAt(item.pos, item.pos + item.vel)
			item.p.Transparency = (a > 0.6) and ((a - 0.6) / 0.4) or 0
		end
	end, function()
		for _, item in ipairs(drops) do releasePart(item.p) end
	end)
end
BRUSHES.InkSplatter = BRUSHES.Debris

BRUSHES.MangaText = function(ctx)
	if ctx.lod < 2 or os.clock() - lastMangaTextAt < 0.25 then return end
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	-- Anti-sameness: allow disabling MangaText via txt="" or txt=false
	if l.txt == false or l.txt == "" then return end
	lastMangaTextAt = os.clock()
	local anchor = acquirePart("Part", Enum.PartType.Block, Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), Vector3.one,
		ctx.part.CFrame * CFrame.new((math.random() - 0.5) * 3, 2.8 * sc, (math.random() - 0.5) * 2), 1)
	if not anchor then return end
	local bb = Instance.new("BillboardGui"); bb.AlwaysOnTop = true; bb.Size = UDim2.new(0.5, 0, 0.25, 0); bb.Parent = anchor
	local szW = math.clamp(((l.sz and l.sz[1]) or 7.5) * sc, 3, 15)
	local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1
	lbl.Text = tostring(l.txt or "IMPACT!"); lbl.Font = Enum.Font.GothamBlack; lbl.TextScaled = true; lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.Rotation = (math.random() - 0.5) * 20; lbl.Parent = bb
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(10, 8, 16); st.Thickness = 4; st.Parent = lbl
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, toCol(l.c1)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, toCol(l.c2 or l.c1))})
	grad.Rotation = 90; grad.Parent = lbl
	TweenService:Create(bb, TweenInfo.new(math.max(0.12, dur * 0.28), Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(szW, 0, szW * 0.45, 0)}):Play()
	tweenAndRelease(anchor, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = anchor.CFrame + Vector3.new(0, 2.2 * sc, 0)})
	task.delay(dur * 0.55, function()
		if lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(dur * 0.45), {TextTransparency = 1}):Play()
			TweenService:Create(st, TweenInfo.new(dur * 0.45), {Transparency = 1}):Play()
		end
	end)
end

BRUSHES.ImpactFrame = function(ctx)
	if ctx.lod < 2 or os.clock() - lastImpactFrameAt < 0.18 then return end
	lastImpactFrameAt = os.clock()
	local rigModel = ctx.part:FindFirstAncestorOfClass("Model")
	if not rigModel then return end
	local l = ctx.layer
	local hl = Instance.new("Highlight"); hl.Name = "_SakugaImpactFrame"
	hl.FillColor = Color3.new(1, 1, 1); hl.FillTransparency = 0.05
	hl.OutlineColor = toCol(l.c1); hl.OutlineTransparency = 0; hl.Parent = rigModel
	task.delay(0.05, function()
		if hl.Parent then hl.FillColor = Color3.fromRGB(10, 8, 16); hl.OutlineColor = toCol(l.c2 or {255, 255, 255}) end
	end)
	DebrisService:AddItem(hl, 0.11)
end

BRUSHES.Afterimage = function(ctx)
	if ctx.lod < 2 then return end
	local rigModel = ctx.part:FindFirstAncestorOfClass("Model")
	if not rigModel then return end
	local c1, c2 = toCol(ctx.layer.c1), toCol(ctx.layer.c2 or ctx.layer.c1)
	for g = 1, 2 do
		task.delay((g - 1) * 0.07, function()
			if not rigModel.Parent then return end
			local col = c1:Lerp(c2, g - 1)
			for _, bp in ipairs(rigModel:GetChildren()) do
				if bp:IsA("BasePart") and bp.Name ~= "HumanoidRootPart" then
					local ghost = acquirePart("Part", Enum.PartType.Block, Enum.Material.Neon, col, bp.Size, bp.CFrame, 0.5)
					tweenAndRelease(ghost, TweenInfo.new(ctx.dur * 0.7), {Transparency = 1})
				end
			end
		end)
	end
end

BRUSHES.Meteor = function(ctx)
	local l, sc = ctx.layer, ctx.scale
	local cnt = math.clamp(math.floor((l.emit or l.em or 6) * (ctx.lod == 2 and 1 or 0.5)), 2, 8)
	local mSz = math.max(1.2, ((l.sz and l.sz[1]) or 3.8) * sc)
	local rad = math.max(6.0, ((l.sz and l.sz[2]) or 14.0) * sc)
	local center = ctx.part.Position
	for i = 1, cnt do
		task.delay((i - 1) * 0.11, function()
			local ang = (i / cnt) * math.pi * 2
			local impactPos = Vector3.new(center.X + math.cos(ang) * rad, center.Y - 2.2, center.Z + math.sin(ang) * rad)
			local m = acquirePart("Part", Enum.PartType.Ball, Enum.Material.CrackedLava, toCol(l.c1), Vector3.new(mSz, mSz, mSz),
				CFrame.new(impactPos + Vector3.new(math.cos(ang) * 6, 30 * sc, math.sin(ang) * 6)), 0)
			if m then
				local tw = TweenService:Create(m, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = impactPos})
				tw:Play()
				tw.Completed:Connect(function()
					tweenAndRelease(m, TweenInfo.new(0.28), {Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1})
				end)
			end
		end)
	end
end

BRUSHES.LaserGrid = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local center = ctx.part.Position
	local span = math.max(10, ((l.sz and l.sz[2]) or 18) * sc)
	local cnt = (ctx.lod == 2) and 12 or 6
	for i = 1, cnt do
		task.delay((i - 1) * 0.02, function()
			local off = Vector3.new((math.random() - 0.5) * span * 0.6, (math.random() - 0.2) * span * 0.45, (math.random() - 0.5) * span * 0.6)
			local col = (i % 3 == 0) and Color3.new(1, 1, 1) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1))
			local cut = acquirePart("Part", Enum.PartType.Block, Enum.Material.Neon, col, Vector3.new(0.12 * sc, 0.12 * sc, span * 1.2),
				CFrame.new(center + off) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), 0)
			tweenAndRelease(cut, TweenInfo.new(dur * 0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.45 * sc, 0.04, span * 1.5), Transparency = 1,
			})
		end)
	end
end
BRUSHES.ShatterWeb = BRUSHES.LaserGrid

BRUSHES.SpiritPillar = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local w = math.max(2.5, ((l.sz and l.sz[1]) or 5.0) * sc)
	local h = math.max(24, ((l.sz and l.sz[2]) or 42) * sc)
	local cf = CFrame.new(ctx.part.Position + Vector3.new(0, h * 0.45, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tweenAndRelease(acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, toCol(l.c1), Vector3.new(h, w, w), cf, 0.25),
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(h, 0.2, 0.2), Transparency = 1})
	tweenAndRelease(acquirePart("Part", Enum.PartType.Cylinder, Enum.Material.Neon, Color3.new(1, 1, 1), Vector3.new(h, w * 0.42, w * 0.42), cf, 0),
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(h, 0.1, 0.1), Transparency = 1})
end

BRUSHES.DomainDome = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local isBH = (l.t == "BlackholeLens")
	local rad = math.max(8, ((l.sz and l.sz[2]) or 20) * sc)
	local dome = acquirePart("Part", Enum.PartType.Ball, isBH and Enum.Material.SmoothPlastic or Enum.Material.ForceField,
		isBH and Color3.fromRGB(6, 4, 12) or toCol(l.c1), Vector3.new(2, 2, 2), CFrame.new(ctx.part.Position), 0.2)
	if dome then
		TweenService:Create(dome, TweenInfo.new(dur * 0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(rad, rad, rad)}):Play()
		task.delay(dur * 0.65, function() tweenAndRelease(dome, TweenInfo.new(dur * 0.35), {Transparency = 1}) end)
	end
end
BRUSHES.BlackholeLens = BRUSHES.DomainDome

BRUSHES.Lightning = function(ctx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local branches = math.clamp(math.floor((l.emit or l.em or 4) * (ctx.lod == 2 and 1 or 0.5)), 1, 6)
	local reach = math.max(4.0, ((l.sz and l.sz[2]) or 12.0) * sc)
	local origin = ctx.part.Position
	for _ = 1, branches do
		local dir = Vector3.new(math.random() - 0.5, (math.random() - 0.3) * 0.8, math.random() - 0.5)
		dir = (dir.Magnitude > 0.05) and dir.Unit or Vector3.xAxis
		local prevPt = origin
		for s = 1, 5 do
			local jitter = Vector3.new((math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2) * sc
			local nextPt = origin + dir * (reach * (s / 5)) + ((s < 5) and jitter or Vector3.zero)
			local dLen = (nextPt - prevPt).Magnitude
			local seg = acquirePart("Part", Enum.PartType.Block, Enum.Material.Neon, (s % 2 == 0) and Color3.new(1, 1, 1) or toCol(l.c1),
				Vector3.new(0.18 * sc, 0.18 * sc, dLen), CFrame.lookAt((prevPt + nextPt) * 0.5, nextPt), 0)
			tweenAndRelease(seg, TweenInfo.new(dur * 0.65, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(0.03, 0.03, dLen), Transparency = 1})
			prevPt = nextPt
		end
	end
end

BRUSHES.Shake = function(ctx)
	if not ctx.isLocal then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local baseFOV = cam.FieldOfView
	local power = math.clamp(tonumber(ctx.layer.br) or 0.35, 0.08, 0.5)
	local shakeDur = math.clamp(ctx.dur, 0.08, 0.35)
	scheduleJob(shakeDur, function(a)
		if workspace.CurrentCamera ~= cam then return end
		local decay = (1 - a) ^ 1.5
		cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * power * 0.32 * decay, (math.random() - 0.5) * power * 0.32 * decay, 0)
		cam.FieldOfView = math.clamp(baseFOV + (power * 3.2 * decay), 55, 82)
	end, function()
		if workspace.CurrentCamera == cam then cam.FieldOfView = baseFOV end
	end)
end

BRUSHES.SFX = function(ctx)
	local l = ctx.layer
	playClientSound(ctx.part, tostring(l.id or ""), tonumber(l.vol) or 0.65, tonumber(l.pitch) or 1.0)
end

-- Unified radial sakuga burst fallback for accent brushes (MagicSeal, RuneOrbit, CrownHalo, VortexBlades, PhantomBlades, VoidTear, etc.)
local function radialAccentBrush(ctx: BrushCtx)
	local l, sc, dur = ctx.layer, ctx.scale, ctx.dur
	local center = ctx.part.Position
	local rad = math.max(4.0, ((l.sz and l.sz[2]) or 9.0) * sc)
	local cnt = (ctx.lod == 2) and 10 or 5
	for i = 1, cnt do
		local ang = (i / cnt) * math.pi * 2
		local col = (i % 2 == 0) and Color3.new(1, 1, 1) or toCol(l.c1)
		local p1 = center + Vector3.new(math.cos(ang) * rad * 0.5, 1.2 * sc, math.sin(ang) * rad * 0.5)
		local p2 = center + Vector3.new(math.cos(ang) * rad * 1.35, 2.2 * sc, math.sin(ang) * rad * 1.35)
		local sp = acquirePart("WedgePart", nil, Enum.Material.Neon, col, Vector3.new(0.18 * sc, 0.45 * sc, 2.6 * sc), CFrame.lookAt(p1, p2), 0)
		applyCustomMesh(sp, l)
		tweenAndRelease(sp, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {CFrame = CFrame.lookAt(p2, center), Transparency = 1})
	end
end

-- ================= 6. Layer & Skill Entrypoints =================
local function play3DLayers(layers: {any}, targetPart: BasePart, scale: number, isLocal: boolean)
	if not targetPart or not targetPart.Parent or type(layers) ~= "table" then return end
	local lod = getLOD(targetPart.Position)
	if lod == 0 then return end
	scale = math.clamp(tonumber(scale) or 1.0, 0.3, 3.0)

	for _, l in ipairs(layers) do
		if type(l) == "table" and l.on ~= false and type(l.t) == "string" and l.t ~= "Particle" then
			local delaySec = math.clamp(tonumber(l.d) or 0, 0, 5000) / 1000
			local dur = math.clamp(tonumber(l.dur) or 0.45, 0.08, 3.5)
			local fn = BRUSHES[l.t] or radialAccentBrush
			local run = function()
				if not targetPart or not targetPart.Parent then return end
				local curLod = getLOD(targetPart.Position)
				if curLod == 0 then return end
				fn({part = targetPart, layer = l, scale = scale, dur = dur, lod = curLod, isLocal = isLocal})
			end
			if delaySec > 0 then task.delay(delaySec, run) else run() end
		end
	end
end

local function extractTriggersAndDuration(folder: Instance): ({{time: number, target: string}}, number)
	local triggers = {}
	local duration = 1.6
	local ks = folder:FindFirstChild("SkillAnimation_R15")
	if ks and ks:IsA("KeyframeSequence") then
		local maxT = 0
		for _, kf in ipairs(ks:GetKeyframes()) do
			if kf.Time > maxT then maxT = kf.Time end
			for _, m in ipairs(kf:GetMarkers()) do
				if m.Name == "TriggerVFX" and m.Value ~= "" and m.Value ~= "false" then
					table.insert(triggers, {time = kf.Time, target = m.Value})
				end
			end
		end
		if maxT > 0 then duration = maxT end
		table.sort(triggers, function(a, b) return a.time < b.time end)
	end
	return triggers, duration
end

local function slotMatchesTarget(slotName: string, target: string): boolean
	if target == "ALL" or target == "" then return true
	elseif target == "L" or target == "Left" or target == "LeftHand" then return slotName == "VFX_LeftHand" or slotName == "VFX_LeftLowerArm"
	elseif target == "R" or target == "Right" or target == "RightHand" then return slotName == "VFX_RightHand" or slotName == "VFX_RightLowerArm"
	elseif target == "T" or target == "Torso" or target == "UpperTorso" then return slotName == "VFX_UpperTorso" or slotName == "VFX_LowerTorso"
	elseif target == "H" or target == "Head" then return slotName == "VFX_Head"
	elseif target == "LL" or target == "LeftFoot" or target == "LeftLeg" then return slotName == "VFX_LeftFoot"
	elseif target == "RL" or target == "RightFoot" or target == "RightLeg" then return slotName == "VFX_RightFoot"
	end
	return true
end

local function playFolderSFXClient(folder: Instance, character: Model)
	local sfxJson = folder:GetAttribute("SFX_JSON")
	if typeof(sfxJson) ~= "string" then return end
	local ok, sfx = pcall(function() return HttpService:JSONDecode(sfxJson) end)
	if not ok or typeof(sfx) ~= "table" then return end
	for _, key in ipairs({"pre", "impact", "end"}) do
		local entry = sfx[key]
		if typeof(entry) == "table" and typeof(entry.id) == "string" then
			local delaySec = math.max(0, (tonumber(entry.d) or 0) / 1000)
			task.delay(delaySec, function()
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") and getLOD(hrp.Position) > 0 then
					playClientSound(hrp, entry.id, tonumber(entry.vol) or 0.75, tonumber(entry.pitch) or 1)
				end
			end)
		end
	end
end

-- Public helper: directly fire a custom brush (e.g. GroundDrag) for prototyping/testing
function Renderer.PlayBrush(targetPart: BasePart, brushName: string, layerData: {[string]: any}?, scale: number?, isLocal: boolean?)
	local fn = BRUSHES[brushName]
	if not fn or not targetPart or not targetPart.Parent then return end
	local lod = getLOD(targetPart.Position)
	if lod == 0 then return end
	local l = layerData or {t = brushName, dur = 1.0, c1 = {255, 110, 30}, c2 = {255, 240, 180}}
	fn({part = targetPart, layer = l, scale = scale or 1.0, dur = tonumber(l.dur) or 1.0, lod = lod, isLocal = isLocal == true})
end

function Renderer.GetStats(): {activeParts: number, maxParts: number, activeJobs: number, pooledBlocks: number, pooledWedges: number}
	return {
		activeParts = activePartCount,
		maxParts = MAX_ACTIVE_PARTS,
		activeJobs = #activeJobs,
		pooledBlocks = #poolBlock,
		pooledWedges = #poolWedge,
	}
end

function Renderer.PlaySkill(character: Model, skillId: string, isLocalCaster: boolean?)
	if not character or not character.Parent then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") and getLOD(hrp.Position) == 0 then return end

	local root = workspace:FindFirstChild("ExportedSkills_R15")
	if not root then return end
	local folder = root:FindFirstChild(skillId)
	if not folder then return end

	-- Play SFX_JSON 100% locally on Client (0 network replication!)
	playFolderSFXClient(folder, character)
	playLiveKeyframeAnim(character, folder)

	-- X-Sheet folder
	if folder:GetAttribute("Format") == "craftsman_xsheet" or (not folder:FindFirstChild("SkillAnimation_R15") and folder:FindFirstChild("XSheetJSON")) then
		local jsonVal = folder:FindFirstChild("XSheetJSON")
		if hrp and hrp:IsA("BasePart") and jsonVal and jsonVal:IsA("StringValue") then
			local ok, data = pcall(function() return HttpService:JSONDecode(jsonVal.Value) end)
			if ok and type(data) == "table" and type(data.timeline) == "table" then
				for _, ev in ipairs(data.timeline) do
					if type(ev) == "table" and type(ev.t) == "number" and type(ev.vfx) == "table" and (tonumber(ev.vfx[1]) or 0) > 0 then
						local code = tonumber(ev.vfx[1]) or 50
						local sc = tonumber(ev.vfx[2]) or 1.2
						local brush = (code >= 90) and "Crater3D" or ((code >= 80) and "InkSlash" or ((code >= 50) and "HollowRing" or "NeedleBurst"))
						task.delay(ev.t, function()
							if hrp and hrp.Parent then
								play3DLayers({
									{t = brush, d = 0, dur = 0.75, c1 = {255, 80, 220}, c2 = {90, 220, 255}},
									{t = "ImpactFrame", d = 0, c1 = {255, 255, 255}, c2 = {255, 80, 220}},
								}, hrp, sc, isLocalCaster == true)
							end
						end)
					end
				end
			end
		end
		return
	end

	local triggers, duration = extractTriggersAndDuration(folder)
	local slots = folder:FindFirstChild("VFX_Slots")
	if not slots then return end

	local mounted = {}
	for _, slotPart in ipairs(slots:GetChildren()) do
		local partNames = SLOT_TO_PART[slotPart.Name]
		if partNames then
			local bodyPart: Instance? = nil
			for _, pName in ipairs(partNames) do
				bodyPart = character:FindFirstChild(pName)
				if bodyPart then break end
			end
			if bodyPart and bodyPart:IsA("BasePart") then
				local srcAtt = slotPart:FindFirstChild("VFX_Impact")
				if srcAtt and srcAtt:IsA("Attachment") then
					local attClone = srcAtt:Clone()
					attClone.Parent = bodyPart
					DebrisService:AddItem(attClone, duration + 2.5)
					table.insert(mounted, {slotName = slotPart.Name, bodyPart = bodyPart, attachment = attClone})
				end
			end
		end
	end

	local function fireMounted(target: string)
		for _, m in ipairs(mounted) do
			if m.attachment.Parent and m.bodyPart.Parent and slotMatchesTarget(m.slotName, target) then
				for _, d in ipairs(m.attachment:GetDescendants()) do
					if d:IsA("ParticleEmitter") then
						local delayMs = tonumber(d:GetAttribute("DelayMs")) or 0
						local cnt = math.floor((tonumber(d:GetAttribute("EmitCount")) or 24) * (IS_MOBILE and 0.5 or 1))
						if delayMs > 0 then
							task.delay(delayMs / 1000, function() if d.Parent then d:Emit(cnt) end end)
						else
							d:Emit(cnt)
						end
					end
				end
				local raw = m.attachment:GetAttribute("CraftsmanVFX_JSON")
				if type(raw) == "string" and raw ~= "" then
					local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
					if ok and type(dec) == "table" and type(dec.layers) == "table" then
						play3DLayers(dec.layers, m.bodyPart, tonumber(dec.scale) or 1.0, isLocalCaster == true)
					end
				end
			end
		end
	end

	if #triggers > 0 then
		for _, trig in ipairs(triggers) do
			task.delay(trig.time, function() fireMounted(trig.target) end)
		end
	else
		fireMounted("ALL")
	end
end

return Renderer
