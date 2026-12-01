-- Craftsman Entity Studio v1.0 (8th Standalone Plugin in Craftsman Suite)
-- Weird / Shapeless / Translucent / Multi-Limb Bosses + 3 Separate OP 3D Skills (Sky Dive, Burrow Drag, Devour Cataclysm!)
-- Modular Assembly (Body + Skill 1 + Skill 2 + Skill 3 — add, combine, or delete individually!)
-- Anti-Loop-Bug Token Lock + Safe/Overdrive Limit Toggle + Leak-Proof Preview (Archivable = false)

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("Craftsman Entity")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_Entity",
	"เปิด/ปิด Craftsman Entity Studio v1.0 (ตัวแปลก/โปร่งแสง/หลายแขนขา + 3 สกิล OP แยกประกอบได้!)",
	"rbxassetid://6034509993"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 400, 680, 330, 440
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_Entity_Studio_v1", widgetInfo)
widget.Title = "Craftsman Entity Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. EntityState =================
local EntityState = {
	lang = "TH",
	activeTab = "Build",
	overdrive = false, -- false = Safe (16 limbs), true = Overdrive (28 limbs)
	masterScale = 1.0,
	currentEntity = nil,
	origRootCF = nil,
	bodyData = nil,
	skills = {nil, nil, nil}, -- 3 independent modular skill slots!
	activeSkillSlot = 1,
	idleToken = 0,
	skillToken = 0,
	isIdleRunning = false,
	isSkillRunning = false,
	lastSpawnTime = 0,
	undoStack = {}, -- Stores snapshots of skills & last spawned entity for 1-click Undo!
}

-- ================= 2. Materials, 3 Built-in OP Skills & 6 Weird Entity Presets =================
local MAT_MAP = {
	SmoothPlastic = Enum.Material.SmoothPlastic, Plastic = Enum.Material.Plastic,
	Neon = Enum.Material.Neon, Metal = Enum.Material.Metal, Glass = Enum.Material.Glass,
	ForceField = Enum.Material.ForceField, Ice = Enum.Material.Ice, Slate = Enum.Material.Slate,
	CrackedLava = Enum.Material.CrackedLava, Fabric = Enum.Material.Fabric, Marble = Enum.Material.Marble,
}

local DEFAULT_SKILLS = {
	-- Skill 1: Sky Dive Slash (บินขึ้นฟ้า 22 สตั๊ด -> พุ่งลงมาฟันระเบิดพื้น!)
	[1] = {
		name = "SkyDiveSlash",
		type = "SkyDive",
		height = 22,
		c1 = {130, 235, 255},
		c2 = {255, 195, 70},
		radius = 18,
		debris = 10,
		shake = 0.75,
	},
	-- Skill 2: Burrow & Drag Down (มุดดินหายไป -> พุ่งใต้ดิน -> โผล่ดึงลงพื้นด้วยหนวด/วงแหวนมืด!)
	[2] = {
		name = "BurrowDrag",
		type = "Burrow",
		depth = 9,
		dash = 14,
		c1 = {175, 65, 255},
		c2 = {45, 20, 65},
		radius = 16,
		debris = 12,
		shake = 0.7,
	},
	-- Skill 3: Devour & Cataclysm (ดูดพลังรอบตัว 360 องศา -> ชาร์จพองตัว -> พ่นลำแสงไฟ + ระเบิดพื้นอลังการ!)
	[3] = {
		name = "DevourCataclysm",
		type = "Devour",
		orbs = 12,
		c1 = {255, 85, 25},
		c2 = {255, 225, 85},
		radius = 24,
		beamLen = 34,
		debris = 14,
		shake = 0.95,
	},
}

local ENTITY_PRESETS = {
	{
		id = "CrystalSpider", th = "🕷️ แมงมุมคริสตัล 8 ขา", en = "🕷️ 8-Leg Crystal Spider", col = Color3.fromRGB(55, 145, 205),
		data = {
			format = "craftsman_entity", v = 1, name = "CrystalSpider", scale = 1.1,
			core = {s="Sphere", sz={3.2,2.2,4.0}, c={38,44,62}, m="Slate", tr=0, glow=14},
			vfx = {tex="Spark", c1={110,235,255}, c2={65,120,255}, rate=18, sz=0.7},
			limbs = {
				{s="Block", p={-1.8,-0.4,-1.2}, sz={2.8,0.42,0.42}, r={0,25,-35}, c={95,220,255}, m="Neon", anim="crawl", ph=0},
				{s="Block", p={1.8,-0.4,-1.2},  sz={2.8,0.42,0.42}, r={0,-25,35}, c={95,220,255}, m="Neon", anim="crawl", ph=3.14},
				{s="Block", p={-2.0,-0.4,-0.3}, sz={3.0,0.42,0.42}, r={0,8,-35},  c={55,145,225}, m="Glass", tr=0.25, anim="crawl", ph=1.57},
				{s="Block", p={2.0,-0.4,-0.3},  sz={3.0,0.42,0.42}, r={0,-8,35},  c={55,145,225}, m="Glass", tr=0.25, anim="crawl", ph=4.71},
				{s="Block", p={-2.0,-0.4,0.6},  sz={3.0,0.42,0.42}, r={0,-8,-35}, c={95,220,255}, m="Neon", anim="crawl", ph=3.14},
				{s="Block", p={2.0,-0.4,0.6},   sz={3.0,0.42,0.42}, r={0,8,35},   c={95,220,255}, m="Neon", anim="crawl", ph=0},
				{s="Block", p={-1.7,-0.4,1.5},  sz={2.7,0.42,0.42}, r={0,-25,-35},c={55,145,225}, m="Glass", tr=0.25, anim="crawl", ph=4.71},
				{s="Block", p={1.7,-0.4,1.5},   sz={2.7,0.42,0.42}, r={0,25,35},  c={55,145,225}, m="Glass", tr=0.25, anim="crawl", ph=1.57},
				{s="Sphere",p={-0.6,0.4,-1.9},  sz={0.55,0.55,0.55},r={0,0,0},    c={255,75,95},  m="Neon", anim="pulse", ph=0},
				{s="Sphere",p={0.6,0.4,-1.9},   sz={0.55,0.55,0.55},r={0,0,0},    c={255,75,95},  m="Neon", anim="pulse", ph=0},
			},
		},
	},
	{
		id = "VoidKraken", th = "🐙 คราเคนหนวดโซ่ 6 เส้น", en = "🐙 6-Chain Void Kraken", col = Color3.fromRGB(135, 55, 205),
		data = {
			format = "craftsman_entity", v = 1, name = "VoidKraken", scale = 1.2,
			core = {s="Sphere", sz={3.0,3.6,3.0}, c={65,25,115}, m="ForceField", tr=0.15, glow=22},
			vfx = {tex="Smoke", c1={195,85,255}, c2={45,15,85}, rate=22, sz=1.6},
			limbs = {
				{s="Sphere", p={-1.4,-1.0,-1.0}, sz={0.85,1.35,0.85}, r={-20,0,-35}, c={175,65,255}, m="Neon", anim="chain", seg=5, ph=0},
				{s="Sphere", p={1.4,-1.0,-1.0},  sz={0.85,1.35,0.85}, r={-20,0,35},  c={175,65,255}, m="Neon", anim="chain", seg=5, ph=1.05},
				{s="Sphere", p={-1.6,-0.9,0.3},  sz={0.9,1.4,0.9},   r={0,0,-42},    c={125,45,215}, m="Glass", tr=0.18, anim="chain", seg=5, ph=2.1},
				{s="Sphere", p={1.6,-0.9,0.3},   sz={0.9,1.4,0.9},   r={0,0,42},     c={125,45,215}, m="Glass", tr=0.18, anim="chain", seg=5, ph=3.15},
				{s="Sphere", p={-1.1,-1.0,1.4},  sz={0.8,1.3,0.8},   r={25,0,-30},   c={195,95,255}, m="Neon", anim="chain", seg=5, ph=4.2},
				{s="Sphere", p={1.1,-1.0,1.4},   sz={0.8,1.3,0.8},   r={25,0,30},    c={195,95,255}, m="Neon", anim="chain", seg=5, ph=5.25},
				{s="Sphere", p={0,0.4,-1.45},    sz={1.2,0.8,0.6},   r={0,0,0},      c={255,220,75}, m="Neon", anim="pulse", ph=0},
			},
		},
	},
	{
		id = "PhantomWisp", th = "👻 ภูตไร้รูปร่างโปร่งแสง", en = "👻 Shapeless Phantom Wisp", col = Color3.fromRGB(65, 175, 165),
		data = {
			format = "craftsman_entity", v = 1, name = "PhantomWisp", scale = 1.15,
			core = {s="Sphere", sz={2.4,2.4,2.4}, c={110,255,235}, m="ForceField", tr=0.45, glow=26},
			vfx = {tex="Glow", c1={130,255,235}, c2={55,140,255}, rate=30, sz=2.2},
			limbs = {
				{s="Sphere", p={2.6,0,0},   sz={0.7,0.7,0.7}, r={0,0,0}, c={140,255,240}, m="Neon", anim="orbit", ph=0},
				{s="Sphere", p={-2.6,0,0},  sz={0.7,0.7,0.7}, r={0,0,0}, c={90,195,255},  m="Neon", anim="orbit", ph=2.09},
				{s="Sphere", p={0,0,2.6},   sz={0.7,0.7,0.7}, r={0,0,0}, c={140,255,240}, m="Neon", anim="orbit", ph=4.18},
				{s="Block",  p={0,1.6,0},   sz={1.4,0.3,1.4}, r={0,45,0},c={190,255,250}, m="Glass", tr=0.35, anim="pulse", ph=0},
				{s="Block",  p={0,-1.8,0},  sz={0.9,2.2,0.9}, r={0,0,0}, c={85,225,215},  m="ForceField", tr=0.4, anim="wave", ph=0.5},
			},
		},
	},
	{
		id = "BiblicalSeraph", th = "👁️ เทวทูตวงแหวน 6 ปีก", en = "👁️ 6-Wing Cosmic Seraph", col = Color3.fromRGB(225, 175, 45),
		data = {
			format = "craftsman_entity", v = 1, name = "CosmicSeraph", scale = 1.25,
			core = {s="Sphere", sz={2.2,2.2,2.2}, c={255,235,140}, m="Neon", tr=0.05, glow=32},
			vfx = {tex="Star", c1={255,240,145}, c2={255,165,45}, rate=28, sz=1.1},
			limbs = {
				{s="Block", p={-2.6,1.2,0.4}, sz={3.6,0.35,1.0}, r={0,0,28},  c={255,245,205}, m="Neon", anim="flap", ph=0},
				{s="Block", p={2.6,1.2,0.4},  sz={3.6,0.35,1.0}, r={0,0,-28}, c={255,245,205}, m="Neon", anim="flap", ph=0},
				{s="Block", p={-2.8,0,0.6},   sz={4.0,0.35,1.1}, r={0,0,6},   c={255,220,110}, m="Neon", anim="flap", ph=0.8},
				{s="Block", p={2.8,0,0.6},    sz={4.0,0.35,1.1}, r={0,0,-6},  c={255,220,110}, m="Neon", anim="flap", ph=0.8},
				{s="Block", p={-2.2,-1.1,0.4},sz={3.0,0.3,0.9},  r={0,0,-22}, c={255,195,80},  m="Neon", anim="flap", ph=1.6},
				{s="Block", p={2.2,-1.1,0.4}, sz={3.0,0.3,0.9},  r={0,0,22},  c={255,195,80},  m="Neon", anim="flap", ph=1.6},
				{s="Sphere",p={3.5,0,0},      sz={0.85,0.85,0.85},r={0,0,0},  c={255,225,95},  m="Neon", anim="orbit", ph=0},
				{s="Sphere",p={-3.5,0,0},     sz={0.85,0.85,0.85},r={0,0,0},  c={255,225,95},  m="Neon", anim="orbit", ph=3.14},
			},
		},
	},
	{
		id = "KingSlime", th = "🟢 ราชันย์สไลม์โปร่งแสง", en = "🟢 Translucent King Slime", col = Color3.fromRGB(55, 185, 105),
		data = {
			format = "craftsman_entity", v = 1, name = "KingSlime", scale = 1.3,
			core = {s="Sphere", sz={4.6,3.8,4.6}, c={75,245,140}, m="Glass", tr=0.42, glow=18},
			vfx = {tex="Spark", c1={140,255,175}, c2={45,195,110}, rate=20, sz=0.9},
			limbs = {
				{s="Sphere", p={0,0,0},     sz={2.2,1.8,2.2}, r={0,0,0}, c={120,255,165}, m="Neon", tr=0.25, anim="pulse", ph=0},
				{s="Block",  p={0,2.15,0},  sz={1.8,0.8,1.8}, r={0,0,0}, c={245,195,55},  m="Metal", anim="pulse", ph=0.3},
				{s="Sphere", p={-0.9,0.5,-1.8}, sz={0.55,0.75,0.3}, r={0,0,0}, c={20,25,30}, m="SmoothPlastic", anim="pulse", ph=0},
				{s="Sphere", p={0.9,0.5,-1.8},  sz={0.55,0.75,0.3}, r={0,0,0}, c={20,25,30}, m="SmoothPlastic", anim="pulse", ph=0},
				{s="Sphere", p={3.2,0.5,0}, sz={0.9,0.8,0.9}, r={0,0,0}, c={95,250,155}, m="Glass", tr=0.35, anim="orbit", ph=0},
				{s="Sphere", p={-3.2,0.5,0},sz={0.9,0.8,0.9}, r={0,0,0}, c={95,250,155}, m="Glass", tr=0.35, anim="orbit", ph=3.14},
			},
		},
	},
	{
		id = "SixArmAsura", th = "👹 เทพมาร 6 แขน (Asura)", en = "👹 6-Arm Asura God", col = Color3.fromRGB(215, 60, 45),
		data = {
			format = "craftsman_entity", v = 1, name = "SixArmAsura", scale = 1.25,
			core = {s="Block", sz={2.4,3.2,1.6}, c={155,32,38}, m="Metal", tr=0, glow=20},
			vfx = {tex="Glow", c1={255,190,60}, c2={220,40,20}, rate=24, sz=1.5},
			limbs = {
				{s="Sphere", p={0,2.3,0},     sz={1.5,1.5,1.5}, r={0,0,0},   c={45,30,36},   m="Slate", anim="pulse", ph=0},
				{s="Block",  p={-2.2,1.2,0},  sz={2.8,0.55,0.55}, r={0,0,32}, c={255,115,35}, m="Neon", anim="wave", ph=0},
				{s="Block",  p={2.2,1.2,0},   sz={2.8,0.55,0.55}, r={0,0,-32},c={255,115,35}, m="Neon", anim="wave", ph=0.5},
				{s="Block",  p={-2.4,0.2,0},  sz={3.0,0.55,0.55}, r={0,0,6},  c={255,185,55}, m="Neon", anim="wave", ph=1.2},
				{s="Block",  p={2.4,0.2,0},   sz={3.0,0.55,0.55}, r={0,0,-6}, c={255,185,55}, m="Neon", anim="wave", ph=1.7},
				{s="Block",  p={-2.1,-0.8,0}, sz={2.6,0.55,0.55}, r={0,0,-25},c={255,85,25},  m="Neon", anim="wave", ph=2.4},
				{s="Block",  p={2.1,-0.8,0},  sz={2.6,0.55,0.55}, r={0,0,25}, c={255,85,25},  m="Neon", anim="wave", ph=2.9},
			},
		},
	},
}

-- ================= 3. EntityEngine (Spawn + Procedural Idle + 3 OP 3D Skills + Anti-Loop-Bug!) =================
local EntityEngine = {}
do
	local TEX = {
		Spark = "rbxasset://textures/particles/sparkles_main.dds",
		Smoke = "rbxasset://textures/particles/smoke_main.dds",
		Glow  = "rbxasset://textures/particles/fire_main.dds",
		Star  = "rbxasset://textures/particles/fire_sparks_main.dds",
	}

	local function toCol(c, def)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 255, c[2] or 180, c[3] or 80) end
		return def or Color3.fromRGB(255, 180, 80)
	end

	local function getTempFolder()
		local f = Workspace:FindFirstChild("_CraftsmanEntity_Temp")
		if not f then
			f = Instance.new("Folder"); f.Name = "_CraftsmanEntity_Temp"; f.Archivable = false; f.Parent = Workspace
		end
		return f
	end

	EntityEngine.clearTemp = function()
		local f = Workspace:FindFirstChild("_CraftsmanEntity_Temp")
		if f then f:Destroy() end
	end

	local function camShake(power, dur)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local baseCF, baseFOV = cam.CFrame, cam.FieldOfView
		power = math.clamp(tonumber(power) or 0.6, 0.1, 1.5)
		dur = math.clamp(tonumber(dur) or 0.4, 0.1, 1.5)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < dur and Workspace.CurrentCamera == cam do
				local d = 1 - ((os.clock() - t0) / dur)
				cam.CFrame = baseCF * CFrame.new((math.random()-0.5)*power*1.5*d, (math.random()-0.5)*power*1.5*d, 0)
				cam.FieldOfView = baseFOV + power * 9 * d
				RunService.Heartbeat:Wait()
			end
			if Workspace.CurrentCamera == cam then cam.CFrame = baseCF; cam.FieldOfView = baseFOV end
		end)
	end

	local function spawnRing(pos, col, s0, s1, dur)
		local tf = getTempFolder()
		local r = Instance.new("Part")
		r.Name = "_EntRing"; r.Archivable = false; r.Shape = Enum.PartType.Cylinder; r.Material = Enum.Material.Neon
		r.Color = col; r.Anchored = true; r.CanCollide = false; r.CastShadow = false
		r.Size = Vector3.new(0.28, s0, s0); r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)); r.Parent = tf
		TweenService:Create(r, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.06, s1, s1), Transparency = 1}):Play()
		task.delay(dur + 0.05, function() if r and r.Parent then r:Destroy() end end)
	end

	local function spawnDebrisBurst(pos, col1, col2, cnt, dist, dur)
		local tf = getTempFolder()
		cnt = math.clamp(cnt or 10, 1, 16)
		for i = 1, cnt do
			local rk = Instance.new("Part")
			rk.Name = "_EntDebris"; rk.Archivable = false; rk.Material = Enum.Material.Slate
			rk.Color = (i % 2 == 1) and col1 or col2
			rk.Size = Vector3.new(0.8 + math.random()*0.7, 0.6 + math.random()*0.6, 0.8 + math.random()*0.7)
			rk.Anchored = true; rk.CanCollide = false; rk.CastShadow = false; rk.Position = pos; rk.Parent = tf
			local ang = (i / cnt) * math.pi * 2 + (math.random()-0.5)*0.4
			local dest = pos + Vector3.new(math.cos(ang)*dist, 2.5 + math.random()*4.5, math.sin(ang)*dist)
			TweenService:Create(rk, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = CFrame.new(dest)*CFrame.Angles(5,5,5), Transparency = 1}):Play()
			task.delay(dur + 0.05, function() if rk and rk.Parent then rk:Destroy() end end)
		end
	end

	EntityEngine.stopAll = function()
		EntityState.idleToken += 1
		EntityState.skillToken += 1
		EntityState.isIdleRunning = false
		EntityState.isSkillRunning = false
		if EntityState.currentEntity and EntityState.currentEntity.PrimaryPart and EntityState.origRootCF then
			EntityState.currentEntity.PrimaryPart.CFrame = EntityState.origRootCF
		end
		EntityEngine.clearTemp()
	end

	EntityEngine.startProceduralIdle = function(entity)
		if not entity or not entity.PrimaryPart then return end
		EntityState.idleToken += 1
		local myToken = EntityState.idleToken
		EntityState.isIdleRunning = true
		local joints = {}
		for _, d in ipairs(entity:GetDescendants()) do
			if d:IsA("Motor6D") then
				if not d:GetAttribute("OrigC0") then d:SetAttribute("OrigC0", d.C0) end
				table.insert(joints, {
					m = d,
					orig = d:GetAttribute("OrigC0"),
					anim = tostring(d:GetAttribute("AnimMode") or "wave"),
					ph = tonumber(d:GetAttribute("Phase")) or 0,
				})
			end
		end
		task.spawn(function()
			local t0 = os.clock()
			while EntityState.idleToken == myToken and entity and entity.Parent do
				local t = os.clock() - t0
				for _, j in ipairs(joints) do
					if j.m and j.m.Parent then
						local a = t * 4.5 + j.ph
						if j.anim == "crawl" then
							j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.35, math.cos(a) * 0.25, 0)
						elseif j.anim == "wave" then
							j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.3, 0, math.cos(a * 0.8) * 0.25)
						elseif j.anim == "chain" then
							-- Traveling sine wave along each linked segment (organic tentacle / centipede motion!)
							j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.34, 0, math.cos(a * 0.85) * 0.30)
						elseif j.anim == "flap" then
							j.m.C0 = j.orig * CFrame.Angles(0, math.sin(a * 1.2) * 0.45, math.sin(a * 1.2) * 0.25)
						elseif j.anim == "orbit" then
							local rad = j.orig.Position.Magnitude
							if rad < 0.5 then rad = 3.0 end
							j.m.C0 = CFrame.new(math.cos(a * 0.65) * rad, math.sin(a * 1.1) * 0.6, math.sin(a * 0.65) * rad)
						elseif j.anim == "pulse" then
							j.m.C0 = j.orig * CFrame.new(0, math.sin(a * 0.9) * 0.22, 0)
						end
					end
				end
				RunService.Heartbeat:Wait()
			end
			if EntityState.idleToken == myToken then EntityState.isIdleRunning = false end
		end)
	end

	EntityEngine.spawnEntity = function(data)
		if type(data) ~= "table" or type(data.core) ~= "table" then return false, "JSON ไม่มีข้อมูล core!" end
		-- Anti-spam debounce (prevents excited rapid double-clicks!)
		if os.clock() - (EntityState.lastSpawnTime or 0) < 0.35 then
			return false, (EntityState.lang == "EN") and "⏳ Please wait a moment..." or "⏳ กดช้าลงนิดนึงนะครับ กันเครื่องค้าง!"
		end
		EntityState.lastSpawnTime = os.clock()
		EntityEngine.stopAll()
		local sc = math.clamp((tonumber(data.scale) or 1.0) * (EntityState.masterScale or 1.0), 0.5, 3.0)
		local maxLimbs = EntityState.overdrive and 28 or 16
		local maxEntities = EntityState.overdrive and 10 or 5

		-- Anti-Lag Entity Folder Cap: auto-removes oldest entity if excited user spams Spawn!
		local entFolder = Workspace:FindFirstChild("CraftsmanEntities") or Instance.new("Folder")
		entFolder.Name = "CraftsmanEntities"
		entFolder.Parent = Workspace
		local existing = entFolder:GetChildren()
		while #existing >= maxEntities do
			if existing[1] and existing[1].Parent then existing[1]:Destroy() end
			table.remove(existing, 1)
		end

		local m = Instance.new("Model")
		m.Name = tostring(data.name or "CraftsmanEntity"):gsub("[^%w_]", "") .. "_" .. tostring(math.random(10, 99))

		local cam = Workspace.CurrentCamera
		local pos = Vector3.new(0, 4 * sc, 0)
		if cam then
			local lf = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lf.Magnitude < 0.05 then lf = Vector3.new(0, 0, -1) end
			local p = cam.CFrame.Position + lf.Unit * 13
			pos = Vector3.new(p.X, 4 * sc, p.Z)
		end

		local cSpec = data.core
		local core = Instance.new("Part")
		core.Name = "EntityCore"
		core.Shape = (cSpec.s == "Sphere") and Enum.PartType.Ball or ((cSpec.s == "Cylinder") and Enum.PartType.Cylinder or Enum.PartType.Block)
		local csz = cSpec.sz or {2.5, 2.5, 2.5}
		core.Size = Vector3.new(csz[1]*sc, csz[2]*sc, csz[3]*sc)
		core.CFrame = CFrame.new(pos)
		core.Color = toCol(cSpec.c)
		core.Material = MAT_MAP[cSpec.m or "Neon"] or Enum.Material.Neon
		core.Transparency = math.clamp(tonumber(cSpec.tr) or 0, 0, 1)
		core.Anchored = true; core.CanCollide = false; core.TopSurface = Enum.SurfaceType.Smooth; core.BottomSurface = Enum.SurfaceType.Smooth
		core.Parent = m

		if tonumber(cSpec.glow) and tonumber(cSpec.glow) > 0 then
			local pl = Instance.new("PointLight", core)
			pl.Color = core.Color; pl.Range = math.clamp(tonumber(cSpec.glow)*sc, 6, 50); pl.Brightness = 3
		end

		-- Continuous Built-in Aura VFX
		if type(data.vfx) == "table" then
			local pe = Instance.new("ParticleEmitter", core)
			pe.Name = "EntityAura"
			pe.Texture = TEX[data.vfx.tex or "Spark"] or TEX.Spark
			pe.Color = ColorSequence.new(toCol(data.vfx.c1), toCol(data.vfx.c2 or data.vfx.c1))
			pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, (tonumber(data.vfx.sz) or 1.0)*sc), NumberSequenceKeypoint.new(1, 0)})
			pe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
			pe.Speed = NumberRange.new(2*sc, 6*sc); pe.Lifetime = NumberRange.new(0.6, 1.2)
			pe.SpreadAngle = Vector2.new(180, 180); pe.LightEmission = 0.9
			pe.Rate = math.clamp(tonumber(data.vfx.rate) or 20, 2, 50)
		end

		-- Multi-Limb Articulated Motor6D Parts (supports multi-segment tapering chains via seg=2..6!)
		local limbCount = 0
		if type(data.limbs) == "table" then
			for i = 1, math.min(#data.limbs, maxLimbs) do
				local l = data.limbs[i]
				if type(l) == "table" then
					local segs = math.clamp(math.floor(tonumber(l.seg) or 1), 1, 6)
					local lsz = l.sz or {1, 1, 1}
					local pOff = l.p or {0, 0, 0}
					local rOff = l.r or {0, 0, 0}
					local basePh = tonumber(l.ph) or (i * 0.7)
					local prevPart = core
					local prevLenY = 0
					for sg = 1, segs do
						local taper = (segs > 1) and (1 - (sg - 1) * (0.55 / segs)) or 1.0
						local sx = math.max(0.08, lsz[1] * sc * taper)
						local sy = math.max(0.08, lsz[2] * sc * (segs > 1 and (1 - (sg - 1) * 0.08) or 1))
						local sz = math.max(0.08, lsz[3] * sc * taper)

						local lp = Instance.new("Part")
						lp.Name = (segs > 1) and ("Chain_" .. i .. "_Seg_" .. sg) or ("Limb_" .. i)
						lp.Shape = (l.s == "Sphere") and Enum.PartType.Ball or ((l.s == "Cylinder") and Enum.PartType.Cylinder or Enum.PartType.Block)
						lp.Size = Vector3.new(sx, sy, sz)
						lp.Color = toCol(l.c); lp.Material = MAT_MAP[l.m or "Neon"] or Enum.Material.Neon
						lp.Transparency = math.clamp(tonumber(l.tr) or 0, 0, 1)
						lp.Anchored = false; lp.CanCollide = false; lp.Massless = true
						lp.TopSurface = Enum.SurfaceType.Smooth; lp.BottomSurface = Enum.SurfaceType.Smooth
						lp.Parent = m

						local c0, c1
						if sg == 1 then
							c0 = CFrame.new(pOff[1]*sc, pOff[2]*sc, pOff[3]*sc) * CFrame.Angles(math.rad(rOff[1] or 0), math.rad(rOff[2] or 0), math.rad(rOff[3] or 0))
							c1 = (segs > 1) and CFrame.new(0, sy * 0.45, 0) or CFrame.identity
						else
							-- Link each segment cleanly to the bottom tip of the previous segment!
							c0 = CFrame.new(0, -prevLenY * 0.45, 0)
							c1 = CFrame.new(0, sy * 0.45, 0)
						end
						local m6 = Instance.new("Motor6D")
						m6.Name = "LimbJoint_" .. i .. "_" .. sg; m6.Part0 = prevPart; m6.Part1 = lp; m6.C0 = c0; m6.C1 = c1
						m6:SetAttribute("OrigC0", c0)
						m6:SetAttribute("AnimMode", tostring(l.anim or (segs > 1 and "chain" or "wave")))
						m6:SetAttribute("Phase", basePh + (sg - 1) * 0.65)
						m6.Parent = prevPart

						prevPart = lp
						prevLenY = sy
					end
					limbCount += 1
				end
			end
		end

		m.PrimaryPart = core
		m.Parent = entFolder
		EntityState.currentEntity = m
		EntityState.origRootCF = core.CFrame
		EntityState.bodyData = data
		-- Load bundled skills if present, else keep/init default 3 OP skills
		if type(data.skills) == "table" then
			for i = 1, 3 do EntityState.skills[i] = data.skills[i] end
		elseif not EntityState.skills[1] and not EntityState.skills[2] and not EntityState.skills[3] then
			EntityState.skills = {DEFAULT_SKILLS[1], DEFAULT_SKILLS[2], DEFAULT_SKILLS[3]}
		end
		Selection:Set({m})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Spawn Entity") end)
		EntityEngine.startProceduralIdle(m)
		return true, string.format("%s (%d Limbs + Aura)", m.Name, limbCount)
	end

	-- ================= PLAY OP 3D SKILL (SkyDive / Burrow / Devour) — ZERO LOOP BUG! =================
	EntityEngine.playSkillSlot = function(slotIdx)
		local sk = EntityState.skills[slotIdx]
		if not sk then return false, "สล็อตสกิล " .. slotIdx .. " ว่างอยู่! (กดโหลดค่าเริ่มต้นหรือวาง JSON)" end
		local ent = EntityState.currentEntity
		if not ent or not ent.Parent or not ent.PrimaryPart then
			local ok, msg = EntityEngine.spawnEntity(ENTITY_PRESETS[1].data)
			if not ok then return false, msg end
			ent = EntityState.currentEntity
		end
		local core = ent.PrimaryPart
		local origCF = EntityState.origRootCF or core.CFrame
		EntityState.skillToken += 1
		local myToken = EntityState.skillToken
		EntityState.isSkillRunning = true

		local c1 = toCol(sk.c1, Color3.fromRGB(255, 100, 30))
		local c2 = toCol(sk.c2, Color3.fromRGB(255, 225, 85))
		local rad = math.clamp(tonumber(sk.radius) or 18, 6, 40)
		local sType = tostring(sk.type or "SkyDive")

		task.spawn(function()
			if sType == "SkyDive" then
				-- SKILL 1: Rocket into sky -> Hover charge -> Dive down & Giant Slash + Ground Explosion!
				local h = math.clamp(tonumber(sk.height) or 22, 8, 45)
				local skyCF = origCF + Vector3.new(0, h, 0)
				spawnRing(origCF.Position - Vector3.new(0, 2, 0), c1, 2, rad * 0.8, 0.4)
				for i = 1, 22 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					local a = 1 - (1 - i/22)^3
					core.CFrame = origCF:Lerp(skyCF, a) * CFrame.Angles(0, a * math.pi * 4, 0)
					RunService.Heartbeat:Wait()
				end
				task.wait(0.25)
				-- Dive straight down + SlashArc!
				local targetPos = origCF.Position + origCF.LookVector * 10
				local impactCF = CFrame.new(targetPos)
				for i = 1, 14 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					local a = (i/14)^2
					core.CFrame = skyCF:Lerp(impactCF, a) * CFrame.Angles(math.rad(-45), 0, 0)
					RunService.Heartbeat:Wait()
				end
				-- Giant SlashArc + Double Shockwave + Debris + Shake!
				local tf = getTempFolder()
				local slash = Instance.new("Part")
				slash.Name = "_SkySlash"; slash.Archivable = false; slash.Shape = Enum.PartType.Cylinder; slash.Material = Enum.Material.Neon
				slash.Color = c1; slash.Anchored = true; slash.CanCollide = false; slash.Size = Vector3.new(0.4, rad*0.7, rad*0.3)
				slash.CFrame = impactCF * CFrame.Angles(math.rad(15), 0, math.rad(75)); slash.Parent = tf
				TweenService:Create(slash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = impactCF * CFrame.new(0,0,-16) * CFrame.Angles(math.rad(15),0,math.rad(75)), Size = Vector3.new(0.1, rad*1.4, rad*0.5), Transparency = 1}):Play()
				task.delay(0.5, function() if slash and slash.Parent then slash:Destroy() end end)
				spawnRing(targetPos - Vector3.new(0, 2, 0), c1, 2, rad, 0.5)
				task.delay(0.1, function() spawnRing(targetPos - Vector3.new(0, 2, 0), c2, 3, rad * 1.35, 0.55) end)
				spawnDebrisBurst(targetPos - Vector3.new(0, 1.5, 0), c1, c2, sk.debris or 10, rad * 0.65, 0.6)
				camShake(sk.shake or 0.75, 0.45)
				task.wait(0.5)
			elseif sType == "Burrow" then
				-- SKILL 2: Sink underground -> Dash under earth -> Erupt & Drag-Down Vortex!
				local depth = math.clamp(tonumber(sk.depth) or 9, 4, 20)
				local dash = math.clamp(tonumber(sk.dash) or 14, 4, 30)
				local underStart = origCF - Vector3.new(0, depth, 0)
				local underEnd = underStart + origCF.LookVector * dash
				local eruptCF = origCF + origCF.LookVector * dash
				spawnRing(origCF.Position - Vector3.new(0, 2.5, 0), c2, 2, 10, 0.4)
				spawnDebrisBurst(origCF.Position - Vector3.new(0, 2, 0), c2, c1, 8, 6, 0.45)
				for i = 1, 16 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = origCF:Lerp(underStart, i/16)
					RunService.Heartbeat:Wait()
				end
				for i = 1, 18 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = underStart:Lerp(underEnd, i/18)
					if i % 6 == 0 then spawnRing(core.Position + Vector3.new(0, depth - 2.5, 0), c1, 1.5, 7, 0.3) end
					RunService.Heartbeat:Wait()
				end
				-- Erupt upward + Dark Vortex Drag Down!
				for i = 1, 12 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = underEnd:Lerp(eruptCF + Vector3.new(0, 4, 0), 1 - (1 - i/12)^2)
					RunService.Heartbeat:Wait()
				end
				spawnRing(eruptCF.Position - Vector3.new(0, 2.5, 0), c1, rad, 1.5, 0.55) -- Imploding drag-down ring!
				spawnRing(eruptCF.Position - Vector3.new(0, 2.5, 0), c2, 2, rad * 1.1, 0.5)
				spawnDebrisBurst(eruptCF.Position - Vector3.new(0, 2, 0), c1, c2, sk.debris or 12, rad * 0.6, 0.6)
				camShake(sk.shake or 0.7, 0.45)
				task.wait(0.55)
			elseif sType == "Devour" then
				-- SKILL 3: DEVOUR & CATACLYSM (Pull 360° orbs inward -> Charge -> Giant 3D Beam + Ground Detonation!)
				local tf = getTempFolder()
				local orbCnt = math.clamp(tonumber(sk.orbs) or 12, 4, 18)
				for i = 1, orbCnt do
					local ang = (i / orbCnt) * math.pi * 2
					local o = Instance.new("Part")
					o.Name = "_DevourOrb"; o.Archivable = false; o.Shape = Enum.PartType.Ball; o.Material = Enum.Material.Neon
					o.Color = (i % 2 == 1) and c1 or c2; o.Size = Vector3.new(1.4, 1.4, 1.4)
					o.Anchored = true; o.CanCollide = false; o.Position = origCF.Position + Vector3.new(math.cos(ang)*16, math.random(-1, 6), math.sin(ang)*16)
					o.Parent = tf
					TweenService:Create(o, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = origCF.Position, Size = Vector3.new(0.2,0.2,0.2)}):Play()
					task.delay(0.58, function() if o and o.Parent then o:Destroy() end end)
				end
				spawnRing(origCF.Position, c2, 20, 1.5, 0.55)
				task.wait(0.6)
				-- Giant 3D Fire/Void Beam + Cataclysm Ground Blast!
				local len = math.clamp(tonumber(sk.beamLen) or 34, 10, 60)
				local beam = Instance.new("Part")
				beam.Name = "_CataclysmBeam"; beam.Archivable = false; beam.Shape = Enum.PartType.Cylinder; beam.Material = Enum.Material.Neon
				beam.Color = c1; beam.Anchored = true; beam.CanCollide = false; beam.Transparency = 0.15
				beam.Size = Vector3.new(len, 4.5, 4.5)
				beam.CFrame = CFrame.new(origCF.Position + origCF.LookVector * (len * 0.5)) * CFrame.lookAt(Vector3.zero, origCF.LookVector) * CFrame.Angles(0, math.rad(90), 0)
				beam.Parent = tf
				TweenService:Create(beam, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1}):Play()
				task.delay(0.7, function() if beam and beam.Parent then beam:Destroy() end end)
				spawnRing(origCF.Position - Vector3.new(0, 2, 0), c1, 2, rad, 0.55)
				task.delay(0.12, function() spawnRing(origCF.Position - Vector3.new(0, 2, 0), c2, 3, rad * 1.4, 0.6) end)
				spawnDebrisBurst(origCF.Position - Vector3.new(0, 1.5, 0), c1, c2, sk.debris or 14, rad * 0.75, 0.7)
				camShake(sk.shake or 0.95, 0.55)
				task.wait(0.65)
			elseif sType == "SkyBeam" then
				-- NEW OP SKILL: Fly into sky -> Fire giant downward diagonal Energy Beam + Ground Crater Ring!
				local tf = getTempFolder()
				local h = math.clamp(tonumber(sk.height) or 22, 8, 45)
				local skyCF = origCF + Vector3.new(0, h, 0)
				spawnRing(origCF.Position - Vector3.new(0, 2, 0), c1, 2, 12, 0.35)
				for i = 1, 20 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = origCF:Lerp(skyCF, 1 - (1 - i/20)^3)
					RunService.Heartbeat:Wait()
				end
				local targetPos = origCF.Position + origCF.LookVector * 14 - Vector3.new(0, 2, 0)
				local dir = (targetPos - skyCF.Position)
				local len = dir.Magnitude
				local beam = Instance.new("Part")
				beam.Name = "_SkyBeam"; beam.Archivable = false; beam.Shape = Enum.PartType.Cylinder; beam.Material = Enum.Material.Neon
				beam.Color = c1; beam.Anchored = true; beam.CanCollide = false; beam.Transparency = 0.12
				beam.Size = Vector3.new(len, 4.8, 4.8)
				beam.CFrame = CFrame.new(skyCF.Position + dir * 0.5) * CFrame.lookAt(Vector3.zero, dir.Unit) * CFrame.Angles(0, math.rad(90), 0)
				beam.Parent = tf
				local bCore = Instance.new("Part")
				bCore.Name = "_SkyBeamCore"; bCore.Archivable = false; bCore.Shape = Enum.PartType.Cylinder; bCore.Material = Enum.Material.Neon
				bCore.Color = c2; bCore.Anchored = true; bCore.CanCollide = false
				bCore.Size = Vector3.new(len, 2.2, 2.2); bCore.CFrame = beam.CFrame; bCore.Parent = tf
				TweenService:Create(beam, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1}):Play()
				TweenService:Create(bCore, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(len, 0.05, 0.05), Transparency = 1}):Play()
				task.delay(0.8, function() if beam and beam.Parent then beam:Destroy() end if bCore and bCore.Parent then bCore:Destroy() end end)
				spawnRing(targetPos, c1, 2, rad, 0.55)
				task.delay(0.1, function() spawnRing(targetPos, c2, 3, rad * 1.35, 0.6) end)
				spawnDebrisBurst(targetPos, c1, c2, sk.debris or 12, rad * 0.65, 0.65)
				camShake(sk.shake or 0.85, 0.55)
				task.wait(0.75)
			elseif sType == "SpearRain" then
				-- NEW OP SKILL: Flap wings into sky -> Fire 10 radiant Light Spears continuously slamming the ground!
				local tf = getTempFolder()
				local h = math.clamp(tonumber(sk.height) or 20, 8, 40)
				local cnt = math.clamp(math.floor(tonumber(sk.count) or 10), 4, 14)
				local skyCF = origCF + Vector3.new(0, h, 0)
				spawnRing(origCF.Position - Vector3.new(0, 2, 0), c2, 2, 14, 0.4)
				for i = 1, 18 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = origCF:Lerp(skyCF, 1 - (1 - i/18)^3)
					RunService.Heartbeat:Wait()
				end
				for sIdx = 1, cnt do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					local ang = (sIdx / cnt) * math.pi * 2
					local rDist = 8 + (sIdx % 3) * 4.5
					local startP = skyCF.Position + Vector3.new(math.cos(ang) * 5, 2, math.sin(ang) * 5)
					local endP = origCF.Position + Vector3.new(math.cos(ang) * rDist, -2, math.sin(ang) * rDist)
					local spear = Instance.new("Part")
					spear.Name = "_LightSpear"; spear.Archivable = false; spear.Shape = Enum.PartType.Cylinder; spear.Material = Enum.Material.Neon
					spear.Color = (sIdx % 2 == 1) and c1 or c2; spear.Anchored = true; spear.CanCollide = false
					spear.Size = Vector3.new(7.5, 0.55, 0.55)
					local lookCF = CFrame.lookAt(startP, endP) * CFrame.Angles(0, math.rad(90), 0)
					spear.CFrame = lookCF; spear.Parent = tf
					local destCF = CFrame.lookAt(endP + Vector3.new(0, 2.5, 0), endP + (endP - startP)) * CFrame.Angles(0, math.rad(90), 0)
					local tw = TweenService:Create(spear, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {CFrame = destCF})
					tw:Play()
					tw.Completed:Connect(function()
						spawnRing(endP, spear.Color, 1.2, 8.5, 0.4)
						spawnDebrisBurst(endP + Vector3.new(0, 0.5, 0), c1, c2, 3, 5, 0.45)
						TweenService:Create(spear, TweenInfo.new(0.35), {Transparency = 1}):Play()
						task.delay(0.4, function() if spear and spear.Parent then spear:Destroy() end end)
					end)
					if sIdx % 3 == 1 then camShake(0.35, 0.2) end
					task.wait(0.11)
				end
				task.wait(0.45)
			elseif sType == "OmniBeamBlast" then
				-- NEW OP SKILL: Fire 360-degree Beams all around -> Detonate Massive Ground Explosion!
				local tf = getTempFolder()
				local bCnt = math.clamp(math.floor(tonumber(sk.count) or 8), 4, 12)
				local len = math.clamp(tonumber(sk.beamLen) or 28, 10, 50)
				spawnRing(origCF.Position, c2, 18, 1.5, 0.35)
				task.wait(0.35)
				for i = 1, bCnt do
					local ang = (i / bCnt) * math.pi * 2
					local dir = Vector3.new(math.cos(ang), -0.05, math.sin(ang)).Unit
					local bm = Instance.new("Part")
					bm.Name = "_OmniBeam"; bm.Archivable = false; bm.Shape = Enum.PartType.Cylinder; bm.Material = Enum.Material.Neon
					bm.Color = (i % 2 == 1) and c1 or c2; bm.Anchored = true; bm.CanCollide = false; bm.Transparency = 0.15
					bm.Size = Vector3.new(len, 2.6, 2.6)
					bm.CFrame = CFrame.new(origCF.Position + dir * (len * 0.5)) * CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(0, math.rad(90), 0)
					bm.Parent = tf
					TweenService:Create(bm, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1}):Play()
					task.delay(0.65, function() if bm and bm.Parent then bm:Destroy() end end)
				end
				camShake(0.6, 0.35)
				task.wait(0.3)
				-- Massive Ground Detonation!
				local dome = Instance.new("Part")
				dome.Name = "_BlastDome"; dome.Archivable = false; dome.Shape = Enum.PartType.Ball; dome.Material = Enum.Material.Neon
				dome.Color = c1; dome.Anchored = true; dome.CanCollide = false; dome.Transparency = 0.2
				dome.Size = Vector3.new(4, 4, 4); dome.Position = origCF.Position - Vector3.new(0, 1.5, 0); dome.Parent = tf
				TweenService:Create(dome, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(rad*1.6, rad*1.2, rad*1.6), Transparency = 1}):Play()
				task.delay(0.7, function() if dome and dome.Parent then dome:Destroy() end end)
				spawnRing(origCF.Position - Vector3.new(0, 2, 0), c1, 3, rad * 1.4, 0.6)
				task.delay(0.1, function() spawnRing(origCF.Position - Vector3.new(0, 2, 0), c2, 4, rad * 1.8, 0.65) end)
				spawnDebrisBurst(origCF.Position - Vector3.new(0, 1.5, 0), c1, c2, sk.debris or 16, rad * 0.85, 0.75)
				camShake(sk.shake or 1.0, 0.6)
				task.wait(0.65)
			end

			-- Smoothly return entity to home CFrame!
			if EntityState.skillToken == myToken and core and core.Parent then
				local endCF = core.CFrame
				for i = 1, 14 do
					if EntityState.skillToken ~= myToken or not core.Parent then return end
					core.CFrame = endCF:Lerp(origCF, i/14)
					RunService.Heartbeat:Wait()
				end
				core.CFrame = origCF
				EntityState.isSkillRunning = false
			end
		end)
		return true, "🔥 กำลังปล่อยสกิล: " .. tostring(sk.name)
	end

	EntityEngine.importJSON = function(raw, targetSlot)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then return false, "JSON ไม่ถูกต้อง! เช็กวงเล็บ { ... }" end
		-- Auto-detect Entity JSON vs Single Skill JSON!
		if type(dec.core) == "table" then
			return EntityEngine.spawnEntity(dec)
		elseif type(dec.type) == "string" and (dec.type == "SkyDive" or dec.type == "Burrow" or dec.type == "Devour" or dec.type == "SkyBeam" or dec.type == "SpearRain" or dec.type == "OmniBeamBlast") then
			local idx = math.clamp(tonumber(targetSlot) or EntityState.activeSkillSlot or 1, 1, 3)
			EntityState.skills[idx] = dec
			return true, string.format("ติดตั้งสกิล '%s' ลงช่อง สกิล %d แล้ว!", tostring(dec.name or dec.type), idx)
		else
			return false, "JSON ต้องมี core (ตัวมอน) หรือ type (SkyDive/Burrow/Devour)!"
		end
	end

	EntityEngine.exportCombinedJSON = function()
		if not EntityState.bodyData then return false, "เสกตัวมอนสเตอร์ก่อนรวม JSON!" end
		local combined = {}
		for k, v in pairs(EntityState.bodyData) do combined[k] = v end
		combined.skills = {EntityState.skills[1], EntityState.skills[2], EntityState.skills[3]}
		return true, HttpService:JSONEncode(combined)
	end

	-- Embeds a safe, 30Hz Distance-Auto-Sleep Runtime Script (Disabled=true) + Skills JSON Attribute into current entity!
	EntityEngine.embedRuntimeScript = function()
		local ent = EntityState.currentEntity
		if not ent or not ent.Parent then
			local sel = Selection:Get()[1]
			if sel and sel:IsA("Model") and sel:FindFirstChild("EntityCore") then ent = sel end
		end
		if not ent or not ent.Parent then
			return false, (EntityState.lang == "EN") and "Spawn or select a Craftsman Entity first!" or "เสกหรือคลิกเลือกตัวมอนสเตอร์ก่อนฝังสคริปต์!"
		end
		local old = ent:FindFirstChild("CraftsmanEntity_Runtime")
		if old then old:Destroy() end
		ent:SetAttribute("CraftsmanSkills_JSON", HttpService:JSONEncode({EntityState.skills[1], EntityState.skills[2], EntityState.skills[3]}))

		local sc = Instance.new("Script")
		sc.Name = "CraftsmanEntity_Runtime"
		sc.Disabled = true
		sc.Source = [[-- Craftsman Entity Studio: Safe 30Hz Auto-Sleep Runtime Animator (Disabled by default)
-- วิธีใช้ในเกมจริง: เปลี่ยน Enabled = true (ปลด Disabled) เพื่อเปิดให้หนวด/ขา/ปีกขยับเองในเกม!
-- ระบบกันแลค: รันที่ 30Hz + หยุดพักอัตโนมัติ (0% CPU) เมื่อไม่มีผู้เล่นอยู่ในระยะ 120 สตั๊ด!

local Players = game:GetService("Players")
local entity = script.Parent
local core = entity:WaitForChild("EntityCore", 5)
if not core then return end

local joints = {}
for _, d in ipairs(entity:GetDescendants()) do
	if d:IsA("Motor6D") then
		table.insert(joints, {
			m = d,
			orig = d:GetAttribute("OrigC0") or d.C0,
			anim = tostring(d:GetAttribute("AnimMode") or "wave"),
			ph = tonumber(d:GetAttribute("Phase")) or 0,
		})
	end
end

local function hasNearbyPlayer()
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - core.Position).Magnitude <= 120 then return true end
	end
	return false
end

local t0 = os.clock()
while entity.Parent and core.Parent do
	if hasNearbyPlayer() then
		local t = os.clock() - t0
		for _, j in ipairs(joints) do
			if j.m and j.m.Parent then
				local a = t * 4.5 + j.ph
				if j.anim == "crawl" then
					j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.35, math.cos(a) * 0.25, 0)
				elseif j.anim == "chain" then
					j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.34, 0, math.cos(a * 0.85) * 0.30)
				elseif j.anim == "wave" then
					j.m.C0 = j.orig * CFrame.Angles(math.sin(a) * 0.3, 0, math.cos(a * 0.8) * 0.25)
				elseif j.anim == "flap" then
					j.m.C0 = j.orig * CFrame.Angles(0, math.sin(a * 1.2) * 0.45, math.sin(a * 1.2) * 0.25)
				elseif j.anim == "orbit" then
					local rad = math.max(0.5, j.orig.Position.Magnitude)
					j.m.C0 = CFrame.new(math.cos(a * 0.65) * rad, math.sin(a * 1.1) * 0.6, math.sin(a * 0.65) * rad)
				elseif j.anim == "pulse" then
					j.m.C0 = j.orig * CFrame.new(0, math.sin(a * 0.9) * 0.22, 0)
				end
			end
		end
		task.wait(1 / 30) -- Smooth 30Hz (half CPU of 60Hz!)
	else
		task.wait(0.5) -- Auto-Sleep when no player is within 120 studs!
	end
end
]]
		sc.Parent = ent
		Selection:Set({sc})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Embed Entity Runtime") end)
		return true, (EntityState.lang == "EN")
			and ("Embedded 30Hz Auto-Sleep Runtime Script into " .. ent.Name .. " (Disabled=true)!")
			or ("ฝังสคริปต์ 30Hz กันแลคลงใน " .. ent.Name .. " แล้ว! (ติ๊ก Enabled ตอนใช้ในเกมจริง)")
	end
end

-- ================= 4. EntityUI =================
do
	local i18n = {}
	local function regT(obj, th, en) table.insert(i18n, {o = obj, th = th, en = en}); return obj end
	local function stroke(p, col) local s = Instance.new("UIStroke", p); s.Color = col or Color3.fromRGB(58, 66, 84); return s end
	local function mkBtn(txt, par, col, sz)
		local b = Instance.new("TextButton"); b.Size = sz or UDim2.new(1, 0, 0, 28); b.BackgroundColor3 = col or Color3.fromRGB(55, 65, 85)
		b.Text = txt; b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.TextTruncate = Enum.TextTruncate.AtEnd; b.Parent = par
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6); return b
	end
	local function mkLbl(txt, par, h, col)
		local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, 0, 0, h or 18); l.BackgroundTransparency = 1
		l.Text = txt; l.TextColor3 = col or Color3.fromRGB(220, 230, 245); l.Font = Enum.Font.GothamBold; l.TextSize = 11; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = par; return l
	end

	local root = Instance.new("ScrollingFrame")
	root.Size = UDim2.new(1, 0, 1, 0); root.CanvasSize = UDim2.new(0, 0, 0, 0); root.AutomaticCanvasSize = Enum.AutomaticSize.Y
	root.ScrollBarThickness = 5; root.BackgroundColor3 = Color3.fromRGB(18, 20, 26); root.BorderSizePixel = 0; root.Parent = widget
	local rp = Instance.new("UIPadding", root); rp.PaddingTop = UDim.new(0, 8); rp.PaddingBottom = UDim.new(0, 12); rp.PaddingLeft = UDim.new(0, 8); rp.PaddingRight = UDim.new(0, 8)
	local rl = Instance.new("UIListLayout", root); rl.Padding = UDim.new(0, 7); rl.SortOrder = Enum.SortOrder.LayoutOrder

	local topBar = Instance.new("Frame"); topBar.Size = UDim2.new(1, 0, 0, 30); topBar.BackgroundColor3 = Color3.fromRGB(26, 30, 42); topBar.LayoutOrder = 0; topBar.Parent = root
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(175, 85, 245))
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.46, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "👾 CRAFTSMAN ENTITY"; brand.TextColor3 = Color3.fromRGB(220, 165, 255); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 11; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local undoBtn = regT(mkBtn("↩️Undo", topBar, Color3.fromRGB(70, 95, 145), UDim2.new(0.17, -2, 0, 22)), "↩️Undo", "↩️Undo"); undoBtn.Position = UDim2.new(0.48, 0, 0.5, -11); undoBtn.TextSize = 9
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.15, -2, 0, 22)); langBtn.Position = UDim2.new(0.66, 0, 0.5, -11); langBtn.TextSize = 9
	local stopBtn = regT(mkBtn("⏹หยุด", topBar, Color3.fromRGB(155, 58, 58), UDim2.new(0.17, -4, 0, 22)), "⏹หยุด", "⏹Stop"); stopBtn.Position = UDim2.new(0.82, 2, 0.5, -11); stopBtn.TextSize = 9

	local function pushUndo(actionType)
		table.insert(EntityState.undoStack, {
			action = actionType,
			skills = {EntityState.skills[1], EntityState.skills[2], EntityState.skills[3]},
			entity = EntityState.currentEntity,
		})
		if #EntityState.undoStack > 20 then table.remove(EntityState.undoStack, 1) end
	end

	local statusLbl = regT(mkLbl("เสกตัวแปลก/โปร่งแสง แล้วกดยิง 3 สกิล OP ด้านล่างเลย! 👾", root, 18, Color3.fromRGB(255, 210, 110)), "เสกตัวแปลก/โปร่งแสง แล้วกดยิง 3 สกิล OP ด้านล่างเลย! 👾", "Spawn a weird entity & fire 3 OP skills below! 👾"); statusLbl.LayoutOrder = 1

	-- Pinned 3 OP Skill Trigger Bar (Skill 1 / Skill 2 / Skill 3 + Individual Delete!)
	local skillBox = Instance.new("Frame"); skillBox.Size = UDim2.new(1, 0, 0, 58); skillBox.BackgroundColor3 = Color3.fromRGB(26, 30, 42); skillBox.LayoutOrder = 2; skillBox.Parent = root
	Instance.new("UICorner", skillBox).CornerRadius = UDim.new(0, 6); stroke(skillBox, Color3.fromRGB(215, 130, 45))
	local sbp = Instance.new("UIPadding", skillBox); sbp.PaddingTop = UDim.new(0, 5); sbp.PaddingLeft = UDim.new(0, 5); sbp.PaddingRight = UDim.new(0, 5)
	local sbl = Instance.new("UIListLayout", skillBox); sbl.Padding = UDim.new(0, 4)

	local skPlayRow = Instance.new("Frame"); skPlayRow.Size = UDim2.new(1, 0, 0, 24); skPlayRow.BackgroundTransparency = 1; skPlayRow.Parent = skillBox
	local sprl = Instance.new("UIListLayout", skPlayRow); sprl.FillDirection = Enum.FillDirection.Horizontal; sprl.Padding = UDim.new(0, 4)
	local skBtns = {}
	local SK_META = {
		{th="✈️สกิล1:บินฟัน", en="✈️S1:SkyDive", col=Color3.fromRGB(50,135,215)},
		{th="🕳️สกิล2:มุดดึง", en="🕳️S2:Burrow",  col=Color3.fromRGB(135,65,205)},
		{th="🌋สกิล3:กลืนบึ้ม",en="🌋S3:Devour",  col=Color3.fromRGB(215,85,35)},
	}
	for i = 1, 3 do
		local b = mkBtn(SK_META[i].th, skPlayRow, SK_META[i].col, UDim2.new(0.333, -3, 1, 0))
		b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = EntityEngine.playSkillSlot(i)
			statusLbl.Text = msg; statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 130, 115)
		end)
		skBtns[i] = b
	end

	local function refreshSkillButtons()
		local en = (EntityState.lang == "EN")
		for i = 1, 3 do
			local sk = EntityState.skills[i]
			if sk then
				local sName = tostring(sk.name or sk.type or ("Skill" .. i))
				skBtns[i].Text = string.format("⚡S%d:%s", i, sName)
				skBtns[i].BackgroundColor3 = SK_META[i].col
			else
				skBtns[i].Text = en and ("S" .. i .. ": (Empty)") or ("S" .. i .. ": (ว่าง)")
				skBtns[i].BackgroundColor3 = Color3.fromRGB(48, 52, 64)
			end
		end
	end

	local skCtrlRow = Instance.new("Frame"); skCtrlRow.Size = UDim2.new(1, 0, 0, 20); skCtrlRow.BackgroundTransparency = 1; skCtrlRow.Parent = skillBox
	local scrl = Instance.new("UIListLayout", skCtrlRow); scrl.FillDirection = Enum.FillDirection.Horizontal; scrl.Padding = UDim.new(0, 4)
	local limitBtn = mkBtn("🛡️ลิมิต: 16 ชิ้น (Safe)", skCtrlRow, Color3.fromRGB(52, 85, 125), UDim2.new(0.46, -2, 1, 0)); limitBtn.TextSize = 9
	for i = 1, 3 do
		local db = regT(mkBtn("🗑️ลบS" .. i, skCtrlRow, Color3.fromRGB(125, 50, 55), UDim2.new(0.18, -2, 1, 0)), "🗑️ลบS" .. i, "🗑️Del S" .. i); db.TextSize = 9
		db.MouseButton1Click:Connect(function()
			pushUndo("skill")
			EntityState.skills[i] = nil
			refreshSkillButtons()
			statusLbl.Text = (EntityState.lang == "EN")
				and ("🗑️ Deleted Skill " .. i .. "! (Click ↩️Undo to restore)")
				or ("🗑️ ลบสกิลช่อง " .. i .. " แล้ว! (กด ↩️Undo กู้คืนได้)")
			statusLbl.TextColor3 = Color3.fromRGB(255, 185, 110)
		end)
	end

	-- 6 Weird Entity Presets
	regT(mkLbl("👾 คลังตัวแปลก / โปร่งแสง / หลายแขนขา (คลิกเสก + ขยับทันที!):", root, 18, Color3.fromRGB(215, 175, 255)), "👾 คลังตัวแปลก / โปร่งแสง / หลายแขนขา (คลิกเสก + ขยับทันที!):", "👾 Weird / Translucent / Multi-Limb Entities:").LayoutOrder = 3
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 96); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.LayoutOrder = 4; grid.Parent = root
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 32); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, ep in ipairs(ENTITY_PRESETS) do
		local b = regT(mkBtn(ep.th, grid, ep.col), ep.th, ep.en); b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = EntityEngine.spawnEntity(ep.data)
			refreshSkillButtons()
			statusLbl.Text = ok and ("✅ เสกสำเร็จ: " .. msg) or msg
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
		end)
	end

	-- Modular JSON Assembler (Body + Skill 1/2/3 -> Combine into 1 JSON!)
	regT(mkLbl("🧩 ประกอบทีละ Prompt (วาง Body หรือ Skill 1/2/3 แยกกัน แล้วกดรวม!):", root, 18, Color3.fromRGB(145, 235, 185)), "🧩 ประกอบทีละ Prompt (วาง Body หรือ Skill 1/2/3 แยกกัน แล้วกดรวม!):", "🧩 Modular JSON Assembler (Paste Body or Skill 1/2/3 -> Combine!):").LayoutOrder = 5
	local slotRow = Instance.new("Frame"); slotRow.Size = UDim2.new(1, 0, 0, 22); slotRow.BackgroundTransparency = 1; slotRow.LayoutOrder = 6; slotRow.Parent = root
	local slrl = Instance.new("UIListLayout", slotRow); slrl.FillDirection = Enum.FillDirection.Horizontal; slrl.Padding = UDim.new(0, 4)
	local slotPills = {}
	local function refreshSlotPills()
		for i = 1, 3 do slotPills[i].BackgroundColor3 = (EntityState.activeSkillSlot == i) and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(45, 52, 68) end
	end
	for i = 1, 3 do
		local pb = regT(mkBtn("เป้าหมาย: สกิล " .. i, slotRow, Color3.fromRGB(45, 52, 68), UDim2.new(0.333, -3, 1, 0)), "เป้าหมาย: สกิล " .. i, "Target: Skill " .. i); pb.TextSize = 9
		pb.MouseButton1Click:Connect(function() EntityState.activeSkillSlot = i; refreshSlotPills() end)
		slotPills[i] = pb
	end
	refreshSlotPills()

	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 82); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง Entity JSON หรือ Skill JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.LayoutOrder = 7; jsonBox.Parent = root
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 115, 95))

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 28); jRow.BackgroundTransparency = 1; jRow.LayoutOrder = 8; jRow.Parent = root
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	local impBtn = regT(mkBtn("📥 นำเข้า JSON", jRow, Color3.fromRGB(50, 165, 105), UDim2.new(0.42, -2, 1, 0)), "📥 นำเข้า JSON", "📥 Import")
	local combBtn = regT(mkBtn("📦 รวมเป็น 1 JSON", jRow, Color3.fromRGB(55, 125, 210), UDim2.new(0.42, -2, 1, 0)), "📦 รวมเป็น 1 JSON", "📦 Combine")
	local clrBtn = regT(mkBtn("ล้าง", jRow, Color3.fromRGB(95, 55, 60), UDim2.new(0.16, -2, 1, 0)), "ล้าง", "Clr")

	local aiRow = Instance.new("Frame"); aiRow.Size = UDim2.new(1, 0, 0, 30); aiRow.BackgroundTransparency = 1; aiRow.LayoutOrder = 9; aiRow.Parent = root
	local airl = Instance.new("UIListLayout", aiRow); airl.FillDirection = Enum.FillDirection.Horizontal; airl.Padding = UDim.new(0, 4)
	local aiBodyBtn = regT(mkBtn("🤖 AI Prompt ตัวมอน (Body)", aiRow, Color3.fromRGB(140, 80, 205), UDim2.new(0.50, -2, 1, 0)), "🤖 AI Prompt ตัวมอน (Body)", "🤖 AI Body Prompt"); aiBodyBtn.TextSize = 10
	local aiSkillBtn = regT(mkBtn("⚡ AI Prompt สกิลเดี่ยว (Skill)", aiRow, Color3.fromRGB(205, 105, 35), UDim2.new(0.50, -2, 1, 0)), "⚡ AI Prompt สกิลเดี่ยว (Skill)", "⚡ AI Skill Prompt"); aiSkillBtn.TextSize = 10

	local embedBtn = regT(mkBtn("📤 ฝังสคริปต์ขยับในเกมจริง (30Hz กันแลค • Disabled)", root, Color3.fromRGB(45, 155, 115), UDim2.new(1, 0, 0, 32)), "📤 ฝังสคริปต์ขยับในเกมจริง (30Hz กันแลค • Disabled)", "📤 Embed 30Hz Auto-Sleep Runtime Script (Disabled)"); embedBtn.LayoutOrder = 10
	embedBtn.MouseButton1Click:Connect(function()
		local ok, msg = EntityEngine.embedRuntimeScript()
		statusLbl.Text = ok and ("✅ " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 130, 115)
	end)

	impBtn.MouseButton1Click:Connect(function()
		pushUndo("import")
		local ok, msg = EntityEngine.importJSON(jsonBox.Text, EntityState.activeSkillSlot)
		refreshSkillButtons()
		statusLbl.Text = ok and ("✅ " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
	end)
	undoBtn.MouseButton1Click:Connect(function()
		local snap = table.remove(EntityState.undoStack)
		if snap then
			EntityState.skills = snap.skills
			refreshSkillButtons()
			if snap.action == "import" and EntityState.currentEntity and EntityState.currentEntity ~= snap.entity and EntityState.currentEntity.Parent then
				EntityEngine.stopAll()
				EntityState.currentEntity:Destroy()
				EntityState.currentEntity = snap.entity
			end
			statusLbl.Text = (EntityState.lang == "EN") and "↩️ Undo OK!" or "↩️ ย้อนกลับ (Undo) สำเร็จ!"
			statusLbl.TextColor3 = Color3.fromRGB(145, 225, 255)
		else
			pcall(function() ChangeHistoryService:Undo() end)
			statusLbl.Text = (EntityState.lang == "EN") and "↩️ Studio Undo!" or "↩️ ย้อนกลับใน Studio แล้ว!"
			statusLbl.TextColor3 = Color3.fromRGB(145, 225, 255)
		end
	end)
	combBtn.MouseButton1Click:Connect(function()
		local ok, res = EntityEngine.exportCombinedJSON()
		if ok then
			jsonBox.Text = res; print("[Craftsman Combined Entity+Skills JSON]\n" .. res)
			statusLbl.Text = (EntityState.lang == "EN") and "📦 Combined Entity + 3 Skills JSON ready!" or "📦 รวม Entity + 3 สกิลเป็น 1 JSON แล้ว! (ก๊อปได้เลย)"
			statusLbl.TextColor3 = Color3.fromRGB(140, 235, 180)
		else
			statusLbl.Text = res; statusLbl.TextColor3 = Color3.fromRGB(255, 130, 115)
		end
	end)
	clrBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)

	aiBodyBtn.MouseButton1Click:Connect(function()
		local p = [=[Generate ONLY single-line JSON for Craftsman Entity Studio BODY (no skills, no markdown):
{"format":"craftsman_entity","v":1,"name":"BossEntity","scale":1.2,"core":{"s":"Sphere","sz":[3,3,3],"c":[110,45,195],"m":"ForceField","tr":0.2,"glow":22},"vfx":{"tex":"Smoke","c1":[195,85,255],"c2":[45,15,85],"rate":22,"sz":1.5},"limbs":[{"s":"Sphere","p":[-1.5,-1,0],"sz":[0.85,1.35,0.85],"r":[0,0,-35],"c":[175,65,255],"m":"Neon","anim":"chain","seg":5,"ph":0}]}
Rules: anim = crawl,wave,chain,flap,orbit,pulse. Add "seg":4 or 5 for tapering multi-segment tentacles/tails! Materials: Neon,Glass,ForceField,Slate,Metal,CrackedLava.
Entity Body Idea: [DESCRIBE YOUR WEIRD CREATURE HERE]]=]
		jsonBox.Text = p; print("[Craftsman AI Entity Body Prompt]\n" .. p)
		statusLbl.Text = (EntityState.lang == "EN") and "🤖 AI Body Prompt ready! Copy & send to AI" or "🤖 สร้าง AI Prompt ตัวมอนแล้ว! ก๊อปส่งให้ AI ได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(205, 165, 255)
	end)

	aiSkillBtn.MouseButton1Click:Connect(function()
		local p = [=[Generate ONLY a single-line JSON for 1 Craftsman Entity SKILL (no body, no markdown):
{"name":"HeavenSpears","type":"SpearRain","height":20,"count":10,"c1":[255,220,85],"c2":[125,235,255],"radius":20,"beamLen":32,"debris":12,"shake":0.8}
Rules: type MUST be one of: "SkyDive" (fly up & dive slash), "Burrow" (sink underground & erupt drag), "Devour" (pull orbs & fire beam), "SkyBeam" (fly up & downward beam), "SpearRain" (fly up & 10 light spears), "OmniBeamBlast" (360-degree beams & ground blast).
Skill Idea: [DESCRIBE YOUR 1 SKILL IDEA HERE]]=]
		jsonBox.Text = p; print("[Craftsman AI Single Skill Prompt]\n" .. p)
		statusLbl.Text = (EntityState.lang == "EN") and ("⚡ AI Skill Prompt ready! Will import into Skill " .. EntityState.activeSkillSlot) or ("⚡ สร้าง AI Prompt สกิลเดี่ยวแล้ว! (จะเข้าช่อง สกิล " .. EntityState.activeSkillSlot .. ")")
		statusLbl.TextColor3 = Color3.fromRGB(255, 195, 105)
	end)

	limitBtn.MouseButton1Click:Connect(function()
		EntityState.overdrive = not EntityState.overdrive
		local en = (EntityState.lang == "EN")
		limitBtn.Text = EntityState.overdrive
			and (en and "⚡ Overdrive: 28 Limbs" or "⚡ ปลดลิมิต: 28 ชิ้น")
			or (en and "🛡️ Safe: 16 Limbs" or "🛡️ลิมิต: 16 ชิ้น (Safe)")
		limitBtn.BackgroundColor3 = EntityState.overdrive and Color3.fromRGB(195, 105, 35) or Color3.fromRGB(52, 85, 125)
	end)
	stopBtn.MouseButton1Click:Connect(function()
		EntityEngine.stopAll()
		statusLbl.Text = (EntityState.lang == "EN") and "⏹ Stopped all & cleared Temp!" or "⏹ หยุดทั้งหมดและเคลียร์ Temp เรียบร้อย!"
		statusLbl.TextColor3 = Color3.fromRGB(255, 195, 110)
	end)
	langBtn.MouseButton1Click:Connect(function()
		EntityState.lang = (EntityState.lang == "TH") and "EN" or "TH"
		local en = (EntityState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		limitBtn.Text = EntityState.overdrive and (en and "⚡ Overdrive: 28 Limbs" or "⚡ ปลดลิมิต: 28 ชิ้น") or (en and "🛡️ Safe: 16 Limbs" or "🛡️ลิมิต: 16 ชิ้น (Safe)")
		jsonBox.PlaceholderText = en and "Paste Entity or Skill JSON here..." or "วาง Entity JSON หรือ Skill JSON ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
		refreshSkillButtons()
	end)

	plugin.Unloading:Connect(EntityEngine.stopAll)
end
