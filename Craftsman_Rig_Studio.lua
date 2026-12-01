-- Craftsman Rig Studio v1.0 (7th Standalone Plugin in Craftsman Suite)
-- Pure JSON Rigged Character & Boss Builder (Humanoid + Motor6D + Welded 3D Armor/Weapons!)
-- 100% Compatible with Craftsman Director Studio, Craftsman Skill Studio v2, and Roblox Animator!

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("Craftsman Rig")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_Rig",
	"เปิด/ปิด Craftsman Rig Studio v1.0 (เสกตัวละคร/บอส 3D ที่มี Rig + เล่นอนิเมชั่นได้ทันที!)",
	"rbxassetid://6034287594"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 395, 660, 320, 420
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_Rig_Studio_v1", widgetInfo)
widget.Title = "Craftsman Rig Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. RigState =================
local RigState = {
	lang = "TH",
	activeTab = "Presets",
	masterScale = 1.0,
	currentRig = nil,
	currentData = nil,
	animToken = 0,
	isAnimating = false,
	savedRigs = {},
}

-- ================= 2. Materials, Built-in Animations & 6 Rigged Character/Boss Presets =================
local MAT_MAP = {
	SmoothPlastic = Enum.Material.SmoothPlastic, Plastic = Enum.Material.Plastic,
	Neon = Enum.Material.Neon, Metal = Enum.Material.Metal, Wood = Enum.Material.Wood,
	Marble = Enum.Material.Marble, Slate = Enum.Material.Slate, Glass = Enum.Material.Glass,
	Ice = Enum.Material.Ice, Fabric = Enum.Material.Fabric, Granite = Enum.Material.Granite,
	CrackedLava = Enum.Material.CrackedLava, Foil = Enum.Material.Foil, Cobblestone = Enum.Material.Cobblestone,
}

local TEST_ANIMS = {
	Idle = {
		loop = true,
		frames = {
			{d = 0.65, p = {RT={0,0.08,0,0,0,0}, RS={0,0,0,6,0,8}, LS={0,0,0,6,0,-8}, NK={0,0,0,3,0,0}}},
			{d = 0.65, p = {RT={0,-0.06,0,0,0,0}, RS={0,0,0,-4,0,5}, LS={0,0,0,-4,0,-5}, NK={0,0,0,-3,0,0}}},
		},
	},
	Walk = {
		loop = true,
		frames = {
			{d = 0.28, p = {RT={0,0.12,0,-6,5,0}, RS={0,0,0,35,0,6}, LS={0,0,0,-35,0,-6}, RH={0,0,0,-35,0,0}, LH={0,0,0,35,0,0}}},
			{d = 0.28, p = {RT={0,0.12,0,-6,-5,0}, RS={0,0,0,-35,0,6}, LS={0,0,0,35,0,-6}, RH={0,0,0,35,0,0}, LH={0,0,0,-35,0,0}}},
		},
	},
	Attack = {
		loop = false,
		frames = {
			{d = 0.16, p = {RT={0,-0.25,0,-10,40,0}, RS={0,0,0,140,20,25}, LS={0,0,0,35,0,-20}}},
			{d = 0.14, p = {RT={0,0,-0.45,-15,-45,0}, RS={0,0,0,-35,-45,-15}, LS={0,0,0,-40,0,-25}}},
			{d = 0.28, p = {RT={0,0,0,0,0,0}}},
		},
	},
	BossRoar = {
		loop = false,
		frames = {
			{d = 0.22, p = {RT={0,-0.4,0,-20,0,0}, RS={0,0,0,50,-30,-10}, LS={0,0,0,50,30,10}, NK={0,0,0,-20,0,0}}},
			{d = 0.55, p = {RT={0,0.3,0,20,0,0}, RS={0,0,0,135,0,65}, LS={0,0,0,135,0,-65}, NK={0,0,0,30,0,0}}},
			{d = 0.35, p = {RT={0,0,0,0,0,0}}},
		},
	},
}

local RIG_PRESETS = {
	{
		id = "CyberMecha", th = "🤖 หุ่นรบไซเบอร์ (Cyber Mecha)", en = "🤖 Cyber Mecha", col = Color3.fromRGB(50, 140, 215),
		data = {
			format = "craftsman_rig", v = 1, name = "CyberMecha", scale = 1.15,
			body = {
				head = {c={55,62,78}, m="Metal"}, torso = {c={42,48,62}, m="Metal"},
				rArm = {c={60,68,85}, m="Metal"}, lArm = {c={60,68,85}, m="Metal"},
				rLeg = {c={45,50,65}, m="Metal"}, lLeg = {c={45,50,65}, m="Metal"},
			},
			parts = {
				{limb="Head", s="Block", p={0,0.1,-0.52}, sz={1.1,0.35,0.2}, r={0,0,0}, c={80,235,255}, m="Neon", glow=10},
				{limb="Head", s="Block", p={0.62,0.4,0}, sz={0.14,0.8,0.14}, r={0,0,-15}, c={180,195,215}, m="Metal"},
				{limb="Torso", s="Block", p={0,0.1,-0.55}, sz={1.6,1.5,0.3}, r={0,0,0}, c={65,75,95}, m="Metal"},
				{limb="Torso", s="Cylinder", p={0,0.2,-0.72}, sz={0.16,0.65,0.65}, r={0,90,0}, c={80,235,255}, m="Neon", glow=14},
				{limb="Torso", s="Block", p={-0.6,0.3,0.75}, sz={0.6,1.4,0.55}, r={0,0,0}, c={48,54,68}, m="Metal"},
				{limb="Torso", s="Block", p={0.6,0.3,0.75}, sz={0.6,1.4,0.55}, r={0,0,0}, c={48,54,68}, m="Metal"},
				{limb="Right Arm", s="Block", p={0.15,0.65,0}, sz={1.3,0.75,1.25}, r={0,0,-10}, c={70,130,210}, m="Metal"},
				{limb="Left Arm", s="Block", p={-0.15,0.65,0}, sz={1.3,0.75,1.25}, r={0,0,10}, c={70,130,210}, m="Metal"},
				{limb="Right Arm", s="Cylinder", p={0,-1.2,-0.4}, sz={1.8,0.35,0.35}, r={0,90,0}, c={80,235,255}, m="Neon"},
			},
		},
	},
	{
		id = "FlameDemon", th = "👹 จอมมารเพลิง (Flame Demon)", en = "👹 Flame Demon Boss", col = Color3.fromRGB(215, 65, 35),
		data = {
			format = "craftsman_rig", v = 1, name = "FlameDemonBoss", scale = 1.4,
			body = {
				head = {c={55,30,35}, m="Slate"}, torso = {c={42,25,30}, m="Slate"},
				rArm = {c={60,30,32}, m="Slate"}, lArm = {c={60,30,32}, m="Slate"},
				rLeg = {c={38,24,28}, m="Slate"}, lLeg = {c={38,24,28}, m="Slate"},
			},
			parts = {
				{limb="Head", s="Block", p={-0.25,0.12,-0.52}, sz={0.28,0.18,0.12}, r={0,0,15}, c={255,190,45}, m="Neon", glow=8},
				{limb="Head", s="Block", p={0.25,0.12,-0.52}, sz={0.28,0.18,0.12}, r={0,0,-15}, c={255,190,45}, m="Neon"},
				{limb="Head", s="Wedge", p={-0.65,0.85,0}, sz={0.3,1.2,0.35}, r={15,0,28}, c={30,22,25}, m="Slate"},
				{limb="Head", s="Wedge", p={0.65,0.85,0}, sz={0.3,1.2,0.35}, r={15,0,-28}, c={30,22,25}, m="Slate"},
				{limb="Torso", s="Sphere", p={0,0.15,-0.52}, sz={0.9,0.9,0.45}, r={0,0,0}, c={255,95,25}, m="Neon", glow=18},
				{limb="Torso", s="Block", p={-1.8,0.8,0.7}, sz={2.6,0.45,0.2}, r={0,-25,25}, c={255,90,20}, m="Neon"},
				{limb="Torso", s="Block", p={1.8,0.8,0.7}, sz={2.6,0.45,0.2}, r={0,25,-25}, c={255,90,20}, m="Neon"},
				{limb="Torso", s="Block", p={-1.5,0.1,0.75}, sz={2.2,0.35,0.18}, r={0,-25,10}, c={255,165,40}, m="Neon"},
				{limb="Torso", s="Block", p={1.5,0.1,0.75}, sz={2.2,0.35,0.18}, r={0,25,-10}, c={255,165,40}, m="Neon"},
				{limb="Right Arm", s="Block", p={0,-0.6,0}, sz={1.25,0.9,1.25}, r={0,0,0}, c={255,95,25}, m="CrackedLava"},
				{limb="Left Arm", s="Block", p={0,-0.6,0}, sz={1.25,0.9,1.25}, r={0,0,0}, c={255,95,25}, m="CrackedLava"},
			},
		},
	},
	{
		id = "ShadowSamurai", th = "⚔️ ซามูไรเงา (Shadow Samurai)", en = "⚔️ Shadow Samurai", col = Color3.fromRGB(165, 50, 70),
		data = {
			format = "craftsman_rig", v = 1, name = "ShadowSamurai", scale = 1.05,
			body = {
				head = {c={35,35,45}, m="SmoothPlastic"}, torso = {c={140,32,38}, m="Metal"},
				rArm = {c={42,40,48}, m="Metal"}, lArm = {c={42,40,48}, m="Metal"},
				rLeg = {c={32,32,40}, m="Fabric"}, lLeg = {c={32,32,40}, m="Fabric"},
			},
			parts = {
				{limb="Head", s="Block", p={0,0.45,0}, sz={1.45,0.65,1.45}, r={0,0,0}, c={32,32,42}, m="Metal"},
				{limb="Head", s="Block", p={0,0.85,-0.65}, sz={1.1,0.22,0.15}, r={0,0,0}, c={240,190,65}, m="Metal"},
				{limb="Head", s="Block", p={0,0.1,-0.55}, sz={0.85,0.2,0.1}, r={0,0,0}, c={255,75,75}, m="Neon", glow=8},
				{limb="Right Arm", s="Block", p={0.25,0.6,0}, sz={1.25,0.45,1.2}, r={0,0,-20}, c={155,35,42}, m="Metal"},
				{limb="Left Arm", s="Block", p={-0.25,0.6,0}, sz={1.25,0.45,1.2}, r={0,0,20}, c={155,35,42}, m="Metal"},
				-- Katana welded directly to Right Arm!
				{limb="Right Arm", s="Block", p={0,-1.05,-0.4}, sz={0.18,0.22,1.1}, r={0,0,0}, c={35,35,42}, m="Fabric"},
				{limb="Right Arm", s="Block", p={0,-1.05,-1.0}, sz={0.55,0.55,0.12}, r={0,0,0}, c={235,185,60}, m="Metal"},
				{limb="Right Arm", s="Block", p={0,-1.05,-2.75}, sz={0.08,0.22,3.4}, r={0,0,0}, c={225,235,245}, m="Metal"},
				{limb="Right Arm", s="Block", p={0,-0.96,-2.75}, sz={0.1,0.06,3.35}, r={0,0,0}, c={255,85,85}, m="Neon", glow=8},
			},
		},
	},
	{
		id = "HolyPaladin", th = "🛡️ อัศวินศักดิ์สิทธิ์ (Holy Paladin)", en = "🛡️ Holy Paladin", col = Color3.fromRGB(220, 175, 45),
		data = {
			format = "craftsman_rig", v = 1, name = "HolyPaladin", scale = 1.15,
			body = {
				head = {c={230,235,245}, m="Metal"}, torso = {c={235,238,245}, m="Metal"},
				rArm = {c={225,230,240}, m="Metal"}, lArm = {c={225,230,240}, m="Metal"},
				rLeg = {c={210,215,228}, m="Metal"}, lLeg = {c={210,215,228}, m="Metal"},
			},
			parts = {
				{limb="Head", s="Block", p={0,0.1,-0.55}, sz={0.95,0.22,0.12}, r={0,0,0}, c={255,225,110}, m="Neon", glow=10},
				{limb="Head", s="Block", p={0,0.85,0.15}, sz={0.28,0.75,1.2}, r={-15,0,0}, c={235,185,55}, m="Metal"},
				{limb="Torso", s="Block", p={0,0,-0.55}, sz={0.4,1.4,0.15}, r={0,0,0}, c={245,195,55}, m="Metal"},
				{limb="Torso", s="Block", p={0,0.2,-0.55}, sz={1.2,0.35,0.15}, r={0,0,0}, c={245,195,55}, m="Metal"},
				{limb="Torso", s="Block", p={0,-0.2,0.62}, sz={1.9,2.4,0.12}, r={10,0,0}, c={245,245,250}, m="Fabric"},
				-- Golden Greatsword on Right Arm
				{limb="Right Arm", s="Block", p={0,-1.05,-0.5}, sz={0.22,0.22,1.2}, r={0,0,0}, c={120,75,45}, m="Wood"},
				{limb="Right Arm", s="Block", p={0,-1.05,-1.15}, sz={1.2,0.25,0.22}, r={0,0,0}, c={245,195,55}, m="Metal"},
				{limb="Right Arm", s="Block", p={0,-1.05,-3.1}, sz={0.14,0.52,3.7}, r={0,0,0}, c={255,235,130}, m="Neon", glow=12},
				-- Holy Shield on Left Arm
				{limb="Left Arm", s="Block", p={-0.65,-0.35,-0.2}, sz={0.22,2.2,1.5}, r={0,0,0}, c={240,242,248}, m="Metal"},
				{limb="Left Arm", s="Block", p={-0.78,-0.35,-0.2}, sz={0.1,1.6,0.95}, r={0,0,0}, c={245,195,55}, m="Neon"},
			},
		},
	},
	{
		id = "VoidReaper", th = "👻 ยมทูตมิติ (Void Reaper)", en = "👻 Void Reaper", col = Color3.fromRGB(130, 60, 205),
		data = {
			format = "craftsman_rig", v = 1, name = "VoidReaper", scale = 1.15,
			body = {
				head = {c={22,18,32}, m="Fabric"}, torso = {c={28,22,42}, m="Fabric"},
				rArm = {c={30,24,45}, m="Fabric"}, lArm = {c={30,24,45}, m="Fabric"},
				rLeg = {c={22,18,32}, m="Fabric"}, lLeg = {c={22,18,32}, m="Fabric"},
			},
			parts = {
				{limb="Head", s="Block", p={0,0.45,0.05}, sz={1.45,0.85,1.45}, r={0,0,0}, c={25,18,38}, m="Fabric"},
				{limb="Head", s="Sphere", p={-0.25,0.1,-0.52}, sz={0.22,0.22,0.22}, r={0,0,0}, c={195,95,255}, m="Neon", glow=10},
				{limb="Head", s="Sphere", p={0.25,0.1,-0.52}, sz={0.22,0.22,0.22}, r={0,0,0}, c={195,95,255}, m="Neon"},
				{limb="Torso", s="Block", p={0,-0.35,0.62}, sz={2.1,2.6,0.15}, r={12,0,0}, c={26,18,40}, m="Fabric"},
				-- Giant Neon Scythe on Right Arm
				{limb="Right Arm", s="Cylinder", p={0,-1.0,-1.4}, sz={5.2,0.18,0.18}, r={0,90,0}, c={45,38,62}, m="Metal"},
				{limb="Right Arm", s="Wedge", p={0,-1.0,-4.0}, sz={0.12,1.1,2.4}, r={0,90,90}, c={195,85,255}, m="Neon", glow=16},
			},
		},
	},
	{
		id = "AncientGolem", th = "🪨 โกเลมหินยักษ์ (Ancient Golem)", en = "🪨 Ancient Golem", col = Color3.fromRGB(65, 145, 95),
		data = {
			format = "craftsman_rig", v = 1, name = "AncientGolem", scale = 1.55,
			body = {
				head = {c={95,100,108}, m="Cobblestone"}, torso = {c={88,92,100}, m="Cobblestone"},
				rArm = {c={92,96,105}, m="Slate"}, lArm = {c={92,96,105}, m="Slate"},
				rLeg = {c={82,86,94}, m="Slate"}, lLeg = {c={82,86,94}, m="Slate"},
			},
			parts = {
				{limb="Head", s="Block", p={0,0.1,-0.55}, sz={0.75,0.22,0.12}, r={0,0,0}, c={95,255,165}, m="Neon", glow=12},
				{limb="Torso", s="Block", p={0,0.25,0}, sz={2.6,1.8,1.5}, r={0,0,0}, c={90,95,102}, m="Cobblestone"},
				{limb="Torso", s="Sphere", p={0,0.2,-0.72}, sz={0.85,0.85,0.45}, r={0,0,0}, c={85,255,155}, m="Neon", glow=18},
				{limb="Right Arm", s="Block", p={0,-0.65,0}, sz={1.55,1.2,1.55}, r={0,0,0}, c={85,90,98}, m="Cobblestone"},
				{limb="Left Arm", s="Block", p={0,-0.65,0}, sz={1.55,1.2,1.55}, r={0,0,0}, c={85,90,98}, m="Cobblestone"},
			},
		},
	},
	{
		id = "ThunderWolf", th = "🐺 หมาป่าสายฟ้า 4 ขา (Wolf)", en = "🐺 Thunder Wolf (4-Leg)", col = Color3.fromRGB(55, 130, 215),
		data = {
			format = "craftsman_rig", v = 1, name = "ThunderWolf", rigType = "Quadruped", scale = 1.15,
			body = {
				head = {c={52,62,82}, m="Fabric"}, torso = {c={44,52,72}, m="Fabric"},
				rArm = {c={58,68,90}, m="Fabric"}, lArm = {c={58,68,90}, m="Fabric"},
				rLeg = {c={48,58,78}, m="Fabric"}, lLeg = {c={48,58,78}, m="Fabric"},
			},
			parts = {
				{limb="Head", s="Block", p={0,-0.15,-0.85}, sz={0.8,0.65,0.95}, r={0,0,0}, c={65,78,102}, m="Fabric"},
				{limb="Head", s="Block", p={-0.32,0.18,-0.65}, sz={0.22,0.16,0.16}, r={0,0,12}, c={110,235,255}, m="Neon", glow=10},
				{limb="Head", s="Block", p={0.32,0.18,-0.65}, sz={0.22,0.16,0.16}, r={0,0,-12}, c={110,235,255}, m="Neon"},
				{limb="Head", s="Wedge", p={-0.42,0.75,0.1}, sz={0.26,0.75,0.35}, r={0,0,12}, c={40,48,68}, m="Fabric"},
				{limb="Head", s="Wedge", p={0.42,0.75,0.1}, sz={0.26,0.75,0.35}, r={0,0,-12}, c={40,48,68}, m="Fabric"},
				{limb="Torso", s="Block", p={0,0.45,-1.25}, sz={2.1,1.3,1.2}, r={-15,0,0}, c={185,220,255}, m="Fabric"},
				{limb="Torso", s="Block", p={0,0.92,0}, sz={0.3,0.3,3.2}, r={0,0,0}, c={95,225,255}, m="Neon", glow=14},
				{limb="Torso", s="Wedge", p={0,0.65,2.75}, sz={0.55,0.65,1.9}, r={25,0,0}, c={95,225,255}, m="Neon"},
			},
		},
	},
	{
		id = "FlameDrake", th = "🐉 มังกรเพลิง 4 ขา (Drake)", en = "🐉 Flame Drake (4-Leg)", col = Color3.fromRGB(215, 70, 35),
		data = {
			format = "craftsman_rig", v = 1, name = "FlameDrake", rigType = "Quadruped", scale = 1.45,
			body = {
				head = {c={155,32,38}, m="Slate"}, torso = {c={135,28,34}, m="Slate"},
				rArm = {c={145,30,36}, m="Slate"}, lArm = {c={145,30,36}, m="Slate"},
				rLeg = {c={130,26,32}, m="Slate"}, lLeg = {c={130,26,32}, m="Slate"},
			},
			parts = {
				{limb="Head", s="Block", p={0,-0.1,-0.95}, sz={0.95,0.75,1.2}, r={0,0,0}, c={165,38,42}, m="Slate"},
				{limb="Head", s="Block", p={-0.36,0.2,-0.62}, sz={0.26,0.18,0.18}, r={0,0,15}, c={255,215,65}, m="Neon", glow=10},
				{limb="Head", s="Block", p={0.36,0.2,-0.62}, sz={0.26,0.18,0.18}, r={0,0,-15}, c={255,215,65}, m="Neon"},
				{limb="Head", s="Wedge", p={-0.55,0.8,0.25}, sz={0.3,1.2,0.35}, r={-25,0,22}, c={45,32,35}, m="Slate"},
				{limb="Head", s="Wedge", p={0.55,0.8,0.25}, sz={0.3,1.2,0.35}, r={-25,0,-22}, c={45,32,35}, m="Slate"},
				{limb="Torso", s="Block", p={-2.2,1.1,0.1}, sz={3.6,0.32,1.4}, r={0,-15,28}, c={255,95,25}, m="Neon", glow=16},
				{limb="Torso", s="Block", p={2.2,1.1,0.1}, sz={3.6,0.32,1.4}, r={0,15,-28}, c={255,95,25}, m="Neon"},
				{limb="Torso", s="Block", p={0,0.4,3.1}, sz={0.7,0.7,2.8}, r={10,0,0}, c={145,30,36}, m="Slate"},
				{limb="Torso", s="Wedge", p={0,0.7,4.7}, sz={0.5,0.7,1.1}, r={20,0,0}, c={255,155,40}, m="Neon"},
			},
		},
	},
}

-- ================= 3. RigEngine (Spawns Real R6 Humanoid Rig + Welded 3D Parts + Live Animation!) =================
local RigEngine = {}
do
	local function toCol(c, def)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 180, c[2] or 180, c[3] or 180) end
		return def or Color3.fromRGB(160, 165, 175)
	end

	local function getSpawnPos(sc)
		local cam = Workspace.CurrentCamera
		if cam then
			local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lookFlat.Magnitude < 0.05 then lookFlat = Vector3.new(0, 0, -1) end
			local p = cam.CFrame.Position + lookFlat.Unit * 12
			return Vector3.new(p.X, 3 * sc, p.Z)
		end
		return Vector3.new(0, 3 * sc, 0)
	end

	local function createDetailPart(spec, limbPart, sc)
		local s = tostring(spec.s or "Block")
		local p
		if s == "Wedge" then p = Instance.new("WedgePart")
		elseif s == "CornerWedge" then p = Instance.new("CornerWedgePart")
		else
			p = Instance.new("Part")
			if s == "Cylinder" then p.Shape = Enum.PartType.Cylinder
			elseif s == "Sphere" or s == "Ball" then p.Shape = Enum.PartType.Ball
			else p.Shape = Enum.PartType.Block end
		end
		p.Name = tostring(spec.n or (limbPart.Name .. "_Detail"))
		local sz = spec.sz or {0.5, 0.5, 0.5}
		p.Size = Vector3.new(math.max(0.05, (sz[1] or 0.5) * sc), math.max(0.05, (sz[2] or 0.5) * sc), math.max(0.05, (sz[3] or 0.5) * sc))
		local pos = spec.p or {0, 0, 0}
		local rot = spec.r or {0, 0, 0}
		p.CFrame = limbPart.CFrame * CFrame.new((pos[1] or 0) * sc, (pos[2] or 0) * sc, (pos[3] or 0) * sc)
			* CFrame.Angles(math.rad(rot[1] or 0), math.rad(rot[2] or 0), math.rad(rot[3] or 0))
		p.Color = toCol(spec.c)
		p.Material = MAT_MAP[spec.m or "SmoothPlastic"] or Enum.Material.SmoothPlastic
		p.Transparency = math.clamp(tonumber(spec.tr) or 0, 0, 1)
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false; p.CanCollide = false; p.Massless = true
		if tonumber(spec.glow) and tonumber(spec.glow) > 0 then
			local pl = Instance.new("PointLight", p)
			pl.Color = p.Color; pl.Range = math.clamp(tonumber(spec.glow) * sc, 4, 48); pl.Brightness = 2.5
		end
		p.Parent = limbPart.Parent
		local w = Instance.new("WeldConstraint")
		w.Part0 = limbPart; w.Part1 = p; w.Parent = p
		return p
	end

	RigEngine.spawnRigFromData = function(data)
		if type(data) ~= "table" then return false, "Invalid Rig JSON!" end
		local sc = math.clamp((tonumber(data.scale) or 1.0) * (RigState.masterScale or 1.0), 0.5, 3.0)
		local body = type(data.body) == "table" and data.body or {}

		local rig = Instance.new("Model")
		rig.Name = tostring(data.name or "CraftsmanRig"):gsub("[^%w_]", "") .. "_" .. tostring(math.random(10, 99))

		local isQuad = (tostring(data.rigType or "Humanoid") == "Quadruped")
		local basePos = getSpawnPos(sc)
		if isQuad then basePos = Vector3.new(basePos.X, 2.5 * sc, basePos.Z) end
		local function mkLimb(n, sz, style, anc, cf)
			local p = Instance.new("Part")
			p.Name = n; p.Size = sz * sc; p.CFrame = cf
			p.Color = toCol(style and style.c, Color3.fromRGB(165, 170, 180))
			p.Material = MAT_MAP[style and style.m or "SmoothPlastic"] or Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.Anchored = anc; p.CanCollide = false; p.Parent = rig
			return p
		end

		local hrp, torso, head, rArm, lArm, rLeg, lLeg
		local function mkM(n, p0, p1, c0, c1, par)
			local m = Instance.new("Motor6D"); m.Name = n; m.Part0 = p0; m.Part1 = p1; m.C0 = c0; m.C1 = c1; m.Parent = par
			m:SetAttribute("OrigC0", c0)
		end

		if isQuad then
			-- 4-Legged Creature Rig (uses exact same 6 Motor6D names so ALL animations & skills work natively!)
			hrp   = mkLimb("HumanoidRootPart", Vector3.new(2, 1.6, 3.8), nil, true, CFrame.new(basePos)); hrp.Transparency = 1
			torso = mkLimb("Torso", Vector3.new(2.0, 1.6, 3.8), body.torso, false, CFrame.new(basePos))
			head  = mkLimb("Head", Vector3.new(1.4, 1.3, 1.4), body.head, false, CFrame.new(basePos + Vector3.new(0, 0.7 * sc, -2.3 * sc)))
			rArm  = mkLimb("Right Arm", Vector3.new(0.8, 2.0, 0.8), body.rArm, false, CFrame.new(basePos + Vector3.new(0.75 * sc, -1.5 * sc, -1.3 * sc)))
			lArm  = mkLimb("Left Arm",  Vector3.new(0.8, 2.0, 0.8), body.lArm, false, CFrame.new(basePos + Vector3.new(-0.75 * sc, -1.5 * sc, -1.3 * sc)))
			rLeg  = mkLimb("Right Leg", Vector3.new(0.8, 2.0, 0.8), body.rLeg, false, CFrame.new(basePos + Vector3.new(0.75 * sc, -1.5 * sc, 1.3 * sc)))
			lLeg  = mkLimb("Left Leg",  Vector3.new(0.8, 2.0, 0.8), body.lLeg, false, CFrame.new(basePos + Vector3.new(-0.75 * sc, -1.5 * sc, 1.3 * sc)))

			mkM("RootJoint", hrp, torso, CFrame.new(0,0,0), CFrame.new(0,0,0), hrp)
			mkM("Neck", torso, head, CFrame.new(0, 0.55*sc, -1.9*sc), CFrame.new(0, -0.15*sc, 0.5*sc), torso)
			mkM("Right Shoulder", torso, rArm, CFrame.new(0.75*sc, -0.5*sc, -1.3*sc), CFrame.new(0, 1.0*sc, 0), torso)
			mkM("Left Shoulder",  torso, lArm, CFrame.new(-0.75*sc, -0.5*sc, -1.3*sc), CFrame.new(0, 1.0*sc, 0), torso)
			mkM("Right Hip", torso, rLeg, CFrame.new(0.75*sc, -0.5*sc, 1.3*sc), CFrame.new(0, 1.0*sc, 0), torso)
			mkM("Left Hip",  torso, lLeg, CFrame.new(-0.75*sc, -0.5*sc, 1.3*sc), CFrame.new(0, 1.0*sc, 0), torso)
		else
			hrp   = mkLimb("HumanoidRootPart", Vector3.new(2, 2, 1), nil, true, CFrame.new(basePos)); hrp.Transparency = 1
			torso = mkLimb("Torso", Vector3.new(2, 2, 1), body.torso, false, CFrame.new(basePos))
			head  = mkLimb("Head", Vector3.new(2, 1, 1), body.head, false, CFrame.new(basePos + Vector3.new(0, 1.5 * sc, 0)))
			local hm = Instance.new("SpecialMesh", head); hm.MeshType = Enum.MeshType.Head; hm.Scale = Vector3.new(1.25, 1.25, 1.25)
			rArm  = mkLimb("Right Arm", Vector3.new(1, 2, 1), body.rArm, false, CFrame.new(basePos + Vector3.new(1.5 * sc, 0, 0)))
			lArm  = mkLimb("Left Arm", Vector3.new(1, 2, 1), body.lArm, false, CFrame.new(basePos + Vector3.new(-1.5 * sc, 0, 0)))
			rLeg  = mkLimb("Right Leg", Vector3.new(1, 2, 1), body.rLeg, false, CFrame.new(basePos + Vector3.new(0.5 * sc, -2 * sc, 0)))
			lLeg  = mkLimb("Left Leg", Vector3.new(1, 2, 1), body.lLeg, false, CFrame.new(basePos + Vector3.new(-0.5 * sc, -2 * sc, 0)))

			mkM("RootJoint", hrp, torso, CFrame.new(0,0,0)*CFrame.Angles(-math.pi/2,0,math.pi), CFrame.new(0,0,0)*CFrame.Angles(-math.pi/2,0,math.pi), hrp)
			mkM("Neck", torso, head, CFrame.new(0,1*sc,0)*CFrame.Angles(-math.pi/2,0,math.pi), CFrame.new(0,-0.5*sc,0)*CFrame.Angles(-math.pi/2,0,math.pi), torso)
			mkM("Right Shoulder", torso, rArm, CFrame.new(1*sc,0.5*sc,0)*CFrame.Angles(0,math.pi/2,0), CFrame.new(-0.5*sc,0.5*sc,0)*CFrame.Angles(0,math.pi/2,0), torso)
			mkM("Left Shoulder", torso, lArm, CFrame.new(-1*sc,0.5*sc,0)*CFrame.Angles(0,-math.pi/2,0), CFrame.new(0.5*sc,0.5*sc,0)*CFrame.Angles(0,-math.pi/2,0), torso)
			mkM("Right Hip", torso, rLeg, CFrame.new(1*sc,-1*sc,0)*CFrame.Angles(0,math.pi/2,0), CFrame.new(0.5*sc,1*sc,0)*CFrame.Angles(0,math.pi/2,0), torso)
			mkM("Left Hip", torso, lLeg, CFrame.new(-1*sc,-1*sc,0)*CFrame.Angles(0,-math.pi/2,0), CFrame.new(-0.5*sc,1*sc,0)*CFrame.Angles(0,-math.pi/2,0), torso)
		end

		local hum = Instance.new("Humanoid", rig)
		hum.RigType = Enum.HumanoidRigType.R6
		hum.HipHeight = 0
		Instance.new("Animator", hum)

		-- Default VFX_Impact attachment on Right Arm so Craftsman Director & Skill Studio work instantly!
		local att = Instance.new("Attachment", rArm); att.Name = "VFX_Impact"; att.Position = Vector3.new(0, -1 * sc, 0)

		-- Weld all custom 3D armor / horns / wings / weapons onto their target limbs!
		local limbMap = {Head = head, Torso = torso, ["Right Arm"] = rArm, ["Left Arm"] = lArm, ["Right Leg"] = rLeg, ["Left Leg"] = lLeg}
		local detailCount = 0
		if type(data.parts) == "table" then
			for i = 1, math.min(#data.parts, 60) do
				local sp = data.parts[i]
				if type(sp) == "table" then
					local targetLimb = limbMap[sp.limb or "Torso"] or torso
					createDetailPart(sp, targetLimb, sc)
					detailCount += 1
				end
			end
		end

		rig.PrimaryPart = hrp
		rig.Parent = Workspace
		RigState.currentRig = rig
		RigState.currentData = data
		Selection:Set({rig})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Spawn Rig") end)
		return true, string.format("%s (Rig + %d 3D Armor/Parts)", rig.Name, detailCount)
	end

	local SHORT_TO_MOTOR = {RT="RootJoint", NK="Neck", RS="Right Shoulder", LS="Left Shoulder", RH="Right Hip", LH="Left Hip"}
	local function arrToCF(arr)
		if type(arr) ~= "table" then return CFrame.identity end
		return CFrame.new(arr[1] or 0, arr[2] or 0, arr[3] or 0) * CFrame.Angles(math.rad(arr[4] or 0), math.rad(arr[5] or 0), math.rad(arr[6] or 0))
	end

	RigEngine.stopAnim = function()
		RigState.animToken += 1
		RigState.isAnimating = false
		local rig = RigState.currentRig
		if rig and rig.Parent then
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("Motor6D") then
					local orig = d:GetAttribute("OrigC0")
					if typeof(orig) == "CFrame" then d.C0 = orig end
				end
			end
		end
	end

	RigEngine.playTestAnim = function(animName)
		local rig = RigState.currentRig
		if not rig or not rig.Parent then
			local sel = Selection:Get()[1]
			local m = sel and (sel:IsA("Model") and sel or sel:FindFirstAncestorOfClass("Model"))
			if m and m:FindFirstChildOfClass("Humanoid") then rig = m; RigState.currentRig = m else return end
		end
		local anim = TEST_ANIMS[animName]
		if not anim then return end
		local motors = {}
		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("Motor6D") then
				if not d:GetAttribute("OrigC0") then d:SetAttribute("OrigC0", d.C0) end
				motors[d.Name] = d
			end
		end
		RigState.animToken += 1
		local myToken = RigState.animToken
		RigState.isAnimating = true
		task.spawn(function()
			local prev = {}
			repeat
				for _, f in ipairs(anim.frames) do
					if RigState.animToken ~= myToken or not rig.Parent then break end
					local t0 = os.clock()
					while os.clock() - t0 < f.d do
						if RigState.animToken ~= myToken or not rig.Parent then break end
						local a = TweenService:GetValue(math.clamp((os.clock() - t0) / f.d, 0, 1), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
						for short, mName in pairs(SHORT_TO_MOTOR) do
							local m = motors[mName]
							if m then
								local orig = m:GetAttribute("OrigC0") or m.C0
								local cf = arrToCF(prev[short]):Lerp(arrToCF(f.p[short]), a)
								-- Apply rotation in upright Torso space around exact joint pivot so arms/legs swing naturally!
								m.C0 = CFrame.new(orig.Position) * cf * orig.Rotation
							end
						end
						RunService.Heartbeat:Wait()
					end
					prev = f.p
				end
			until not anim.loop or RigState.animToken ~= myToken or not rig.Parent
			if RigState.animToken == myToken and not anim.loop then
				RigEngine.stopAnim()
			end
		end)
	end

	RigEngine.decodeAndSpawn = function(raw)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then return false, "JSON ไม่ถูกต้อง!" end
		return RigEngine.spawnRigFromData(dec)
	end

	RigEngine.loadLib = function()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_RigLib_v1") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then RigState.savedRigs = dec end
		end
	end
	RigEngine.saveLib = function()
		pcall(function() plugin:SetSetting("Craftsman_RigLib_v1", HttpService:JSONEncode(RigState.savedRigs)) end)
	end
	RigEngine.loadLib()
end

-- ================= 4. RigUI =================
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
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(235, 165, 55))
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.62, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "🤖 CRAFTSMAN RIG v1.0"; brand.TextColor3 = Color3.fromRGB(255, 215, 115); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.18, -2, 0, 22)); langBtn.Position = UDim2.new(0.62, 0, 0.5, -11)
	local delBtn = regT(mkBtn("🗑️ลบ", topBar, Color3.fromRGB(150, 58, 58), UDim2.new(0.18, -4, 0, 22)), "🗑️ลบ", "🗑️Del"); delBtn.Position = UDim2.new(0.81, 2, 0.5, -11)

	local statusLbl = mkLbl("เสกตัวละคร/บอสพร้อม Rig แล้วกดลองอนิเมชั่นได้เลย! 🤖", root, 18, Color3.fromRGB(255, 210, 110)); statusLbl.LayoutOrder = 1

	-- Pinned Live Animation Tester + Scale Bar
	local ctrlBox = Instance.new("Frame"); ctrlBox.Size = UDim2.new(1, 0, 0, 58); ctrlBox.BackgroundColor3 = Color3.fromRGB(26, 30, 40); ctrlBox.LayoutOrder = 2; ctrlBox.Parent = root
	Instance.new("UICorner", ctrlBox).CornerRadius = UDim.new(0, 6); stroke(ctrlBox)
	local cbp = Instance.new("UIPadding", ctrlBox); cbp.PaddingTop = UDim.new(0, 5); cbp.PaddingLeft = UDim.new(0, 6); cbp.PaddingRight = UDim.new(0, 6)
	local cbl = Instance.new("UIListLayout", ctrlBox); cbl.Padding = UDim.new(0, 5)

	local animRow = Instance.new("Frame"); animRow.Size = UDim2.new(1, 0, 0, 22); animRow.BackgroundTransparency = 1; animRow.Parent = ctrlBox
	local arl = Instance.new("UIListLayout", animRow); arl.FillDirection = Enum.FillDirection.Horizontal; arl.Padding = UDim.new(0, 3)
	for _, a in ipairs({{n="Idle",t="▶Idle",c=Color3.fromRGB(45,155,105)},{n="Walk",t="🚶Walk",c=Color3.fromRGB(55,125,205)},{n="Attack",t="⚔️ฟัน",c=Color3.fromRGB(215,95,40)},{n="BossRoar",t="🔥คำราม",c=Color3.fromRGB(145,65,205)}}) do
		local ab = mkBtn(a.t, animRow, a.c, UDim2.new(0.21, -2, 1, 0)); ab.TextSize = 10
		ab.MouseButton1Click:Connect(function() RigEngine.playTestAnim(a.n) end)
	end
	local stopBtn = mkBtn("⏹", animRow, Color3.fromRGB(150, 55, 55), UDim2.new(0.16, -2, 1, 0)); stopBtn.TextSize = 10
	stopBtn.MouseButton1Click:Connect(RigEngine.stopAnim)

	local scaleRow = Instance.new("Frame"); scaleRow.Size = UDim2.new(1, 0, 0, 22); scaleRow.BackgroundTransparency = 1; scaleRow.Parent = ctrlBox
	local srl = Instance.new("UIListLayout", scaleRow); srl.FillDirection = Enum.FillDirection.Horizontal; srl.Padding = UDim.new(0, 4)
	local scaleLbl = Instance.new("TextLabel"); scaleLbl.Size = UDim2.new(0.28, -3, 1, 0); scaleLbl.BackgroundTransparency = 1; scaleLbl.Text = "ขนาด: 1.0x"; scaleLbl.TextColor3 = Color3.fromRGB(215, 225, 240); scaleLbl.Font = Enum.Font.GothamBold; scaleLbl.TextSize = 10; scaleLbl.TextXAlignment = Enum.TextXAlignment.Left; scaleLbl.Parent = scaleRow
	for _, sc in ipairs({0.8, 1.0, 1.5, 2.0}) do
		mkBtn(tostring(sc) .. "x", scaleRow, Color3.fromRGB(52, 60, 78), UDim2.new(0.18, -3, 1, 0)).MouseButton1Click:Connect(function()
			RigState.masterScale = sc
			scaleLbl.Text = string.format((RigState.lang == "EN") and "Scale: %.1fx" or "ขนาด: %.1fx", sc)
		end)
	end

	-- 6 Built-in Rigged Character / Boss Cards
	regT(mkLbl("🤖 ตัวละคร & บอสพร้อม Rig (ใส่สกิลใน Director / Skill v2 ได้ทันที!):", root, 18, Color3.fromRGB(255, 205, 110)), "🤖 ตัวละคร & บอสพร้อม Rig (ใส่สกิลใน Director / Skill v2 ได้ทันที!):", "🤖 Rigged Characters & Bosses (Works with Director & Skill v2!):").LayoutOrder = 3
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 96); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.LayoutOrder = 4; grid.Parent = root
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 34); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, rpItem in ipairs(RIG_PRESETS) do
		local b = regT(mkBtn(rpItem.th, grid, rpItem.col), rpItem.th, rpItem.en); b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = RigEngine.spawnRigFromData(rpItem.data)
			statusLbl.Text = ok and ("✅ เสกสำเร็จ: " .. msg) or msg
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
			if ok then RigEngine.playTestAnim("BossRoar") end
		end)
	end

	-- AI Rig JSON Box
	regT(mkLbl("🤖 Pure Rig JSON (สั่ง AI ออกแบบตัวละคร/มอนสเตอร์ที่มี Rig!):", root, 18, Color3.fromRGB(145, 235, 185)), "🤖 Pure Rig JSON (สั่ง AI ออกแบบตัวละคร/มอนสเตอร์ที่มี Rig!):", "🤖 Pure Rig JSON (AI Custom Rigged Characters & Bosses):").LayoutOrder = 5
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 86); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง Rig JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.LayoutOrder = 6; jsonBox.Parent = root
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 115, 95))

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 28); jRow.BackgroundTransparency = 1; jRow.LayoutOrder = 7; jRow.Parent = root
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	local spawnJsonBtn = regT(mkBtn("📥 เสก Rig จาก JSON", jRow, Color3.fromRGB(50, 165, 105), UDim2.new(0.56, -2, 1, 0)), "📥 เสก Rig จาก JSON", "📥 Spawn Rig")
	local aiBtn = regT(mkBtn("🤖 AI Rig Prompt", jRow, Color3.fromRGB(140, 80, 205), UDim2.new(0.30, -2, 1, 0)), "🤖 AI Rig Prompt", "🤖 AI Prompt")
	local clrBtn = regT(mkBtn("ล้าง", jRow, Color3.fromRGB(95, 55, 60), UDim2.new(0.14, -2, 1, 0)), "ล้าง", "Clr")

	spawnJsonBtn.MouseButton1Click:Connect(function()
		local ok, msg = RigEngine.decodeAndSpawn(jsonBox.Text)
		statusLbl.Text = ok and ("✅ " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
		if ok then RigEngine.playTestAnim("Attack") end
	end)
	clrBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)
	aiBtn.MouseButton1Click:Connect(function()
		local p = [=[Generate ONLY a valid JSON for Craftsman Rig Studio (no markdown):
{"format":"craftsman_rig","v":1,"name":"BossName","scale":1.2,"body":{"head":{"c":[50,55,70],"m":"Metal"},"torso":{"c":[40,45,60],"m":"Metal"},"rArm":{"c":[55,60,75],"m":"Metal"},"lArm":{"c":[55,60,75],"m":"Metal"},"rLeg":{"c":[45,50,65],"m":"Metal"},"lLeg":{"c":[45,50,65],"m":"Metal"}},"parts":[{"limb":"Head","s":"Block","p":[0,0.1,-0.52],"sz":[1.0,0.3,0.18],"r":[0,0,0],"c":[80,235,255],"m":"Neon","glow":10},{"limb":"Right Arm","s":"Block","p":[0,-1.05,-2.5],"sz":[0.12,0.35,3.2],"r":[0,0,0],"c":[255,140,35],"m":"Neon","glow":12}]}
Rules: Optional "rigType":"Quadruped" for 4-legged animals/dragons (default "Humanoid"). limb = "Head","Torso","Right Arm","Left Arm","Right Leg","Left Leg". s = Block,Cylinder,Sphere,Wedge,CornerWedge. Max 50 parts. All parts auto-weld to the chosen limb and animate smoothly!
Character/Boss Idea: [DESCRIBE YOUR RIGGED CHARACTER HERE]]=]
		jsonBox.Text = p; print("[Craftsman AI Rig Prompt]\n" .. p)
		statusLbl.Text = (RigState.lang == "EN") and "🤖 AI Rig Prompt ready!" or "🤖 สร้าง AI Rig Prompt แล้ว! ก๊อปส่งให้ AI ได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(205, 165, 255)
	end)

	delBtn.MouseButton1Click:Connect(function()
		RigEngine.stopAnim()
		if RigState.currentRig and RigState.currentRig.Parent then
			RigState.currentRig:Destroy(); RigState.currentRig = nil
			statusLbl.Text = (RigState.lang == "EN") and "Deleted last Rig!" or "ลบตัวละครล่าสุดออกแล้ว!"
		end
	end)
	langBtn.MouseButton1Click:Connect(function()
		RigState.lang = (RigState.lang == "TH") and "EN" or "TH"
		local en = (RigState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		scaleLbl.Text = string.format(en and "Scale: %.1fx" or "ขนาด: %.1fx", RigState.masterScale)
		jsonBox.PlaceholderText = en and "Paste Rig JSON here..." or "วาง Rig JSON ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
	end)

	plugin.Unloading:Connect(RigEngine.stopAnim)
end
