-- Craftsman Skill Studio v4.0 — R15 Edition (17-Part Hierarchy + ModuleScript/Chunking + X-Sheet Director)
-- Built from scratch Production Features:
--   1. Dedicated R15 (17 Parts / 16 Motor6D Parent-Child Hierarchy) -> Workspace.ExportedSkills_R15
--   2. 1-Click Auto-Validator (4 Mandatory Steps):
--      [3.1] Auto-Loop Closure (appends Recover 0.35s Smooth v=false if end pose ~= 0)
--      [3.2] VFX & Marker Cross-Sync (auto-clones Slot_Right -> Slot_Left with -X mirror on L/ALL)
--      [3.3] Full 17-Part R15 Parent-Child Hierarchy & Identity Padding
--      [3.4] 1-Line Validation Badge (Console + UI)
--   3. Large Payload Transport (Bypass Studio Textbox Limits):
--      - Direct Read from selected ModuleScript or StringValue
--      - Multi-Chunk Stream Assembler (100,000+ chars)
--      - Positional Array + 3-Decimal Rounding + Strict Schema Validation
--   4. Craftsman X-Sheet Director (craftsman_xsheet v3/v4):
--      - SharedLookupDictionary integration with Fallback Default ID + Yellow Warning
--      - Wildcard -1 Auto-Roll, Multi-Actor, Camera Director, Hitstop, 0-Leak Cleanup/Abort Hook
-- 100% Pure Data, Built-in rbxasset:// Textures, Leak-Proof (Archivable = false)

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Guaranteed Safe Toolbar (v4 R15 Edition — Separate from v3 R6)
local toolbar = plugin:CreateToolbar("Craftsman Skill v4 (R15)")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_Skill_v4_R15",
	"เปิด/ปิด Craftsman Skill Studio v4.0 (R15 Edition — 17 ข้อต่อ + ModuleScript + X-Sheet)",
	"rbxassetid://6034509993"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 410, 700, 330, 460
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_Skill_Studio_v4_R15", widgetInfo)
widget.Title = "Craftsman Skill Studio v4.0 (R15)"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. State =================
local State = {
	lang = "TH",
	activeTab = "Play",
	currentRig = nil,
	secondaryRig = nil,
	bundle = nil,
	xsheet = nil,
	lastReport = nil,
	chunks = {},
	isPlaying = false,
	loopMode = false,
	timeScale = 1.0,
	playToken = 0,
	savedCameraType = nil,
	savedCameraFOV = nil,
	savedSkills = {},
}

-- ================= 2. Constants: 17-Part R15 Hierarchy & Textures =================
local TEXTURES = {
	Spark = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Smoke = {id = "rbxasset://textures/particles/smoke_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Ring  = {id = "rbxasset://textures/particles/explosion01_core_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Bolt  = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 2.4, orient = Enum.ParticleOrientation.VelocityParallel},
	Star  = {id = "rbxasset://textures/particles/fire_sparks_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Glow  = {id = "rbxasset://textures/particles/fire_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
}

-- 16 Motor6D Joints + HumanoidRootPart = 17 R15 Rig Parts
local R15_JOINTS = {
	"RT",  -- Root (HumanoidRootPart -> LowerTorso)
	"UT",  -- Waist (LowerTorso -> UpperTorso)
	"NK",  -- Neck (UpperTorso -> Head)
	"LUA", -- LeftShoulder (UpperTorso -> LeftUpperArm)
	"LLA", -- LeftElbow (LeftUpperArm -> LeftLowerArm)
	"LH",  -- LeftWrist (LeftLowerArm -> LeftHand)
	"RUA", -- RightShoulder (UpperTorso -> RightUpperArm)
	"RLA", -- RightElbow (RightUpperArm -> RightLowerArm)
	"RH",  -- RightWrist (RightLowerArm -> RightHand)
	"LUL", -- LeftHip (LowerTorso -> LeftUpperLeg)
	"LLL", -- LeftKnee (LeftUpperLeg -> LeftLowerLeg)
	"LF",  -- LeftAnkle (LeftLowerLeg -> LeftFoot)
	"RUL", -- RightHip (LowerTorso -> RightUpperLeg)
	"RLL", -- RightKnee (RightUpperLeg -> RightLowerLeg)
	"RF",  -- RightAnkle (RightLowerLeg -> RightFoot)
}

-- Note: LT is accepted as alias for RT; WT for UT; RS -> RUA, LS -> LUA
local JOINT_ALIASES = {
	LT = "RT",
	WT = "UT",
	RS = "RUA",
	LS = "LUA",
}

local R15_MOTOR_MAP = {
	RT  = {motor = "Root",          part = "LowerTorso",    parent = "HumanoidRootPart"},
	UT  = {motor = "Waist",         part = "UpperTorso",    parent = "LowerTorso"},
	NK  = {motor = "Neck",          part = "Head",          parent = "UpperTorso"},
	LUA = {motor = "LeftShoulder",  part = "LeftUpperArm",  parent = "UpperTorso"},
	LLA = {motor = "LeftElbow",     part = "LeftLowerArm",  parent = "LeftUpperArm"},
	LH  = {motor = "LeftWrist",     part = "LeftHand",      parent = "LeftLowerArm"},
	RUA = {motor = "RightShoulder", part = "RightUpperArm", parent = "UpperTorso"},
	RLA = {motor = "RightElbow",    part = "RightLowerArm", parent = "RightUpperArm"},
	RH  = {motor = "RightWrist",    part = "RightHand",     parent = "RightLowerArm"},
	LUL = {motor = "LeftHip",       part = "LeftUpperLeg",  parent = "LowerTorso"},
	LLL = {motor = "LeftKnee",      part = "LeftLowerLeg",  parent = "LeftUpperLeg"},
	LF  = {motor = "LeftAnkle",     part = "LeftFoot",      parent = "LeftLowerLeg"},
	RUL = {motor = "RightHip",      part = "RightUpperLeg", parent = "LowerTorso"},
	RLL = {motor = "RightKnee",     part = "RightLowerLeg", parent = "RightUpperLeg"},
	RF  = {motor = "RightAnkle",    part = "RightFoot",     parent = "RightLowerLeg"},
}

-- Full 17-Part Tree Order for KeyframeSequence Export
local R15_TREE = {
	{key = "RT",  part = "LowerTorso",    parentPart = "HumanoidRootPart"},
	{key = "UT",  part = "UpperTorso",    parentPart = "LowerTorso"},
	{key = "NK",  part = "Head",          parentPart = "UpperTorso"},
	{key = "LUA", part = "LeftUpperArm",  parentPart = "UpperTorso"},
	{key = "LLA", part = "LeftLowerArm",  parentPart = "LeftUpperArm"},
	{key = "LH",  part = "LeftHand",      parentPart = "LeftLowerArm"},
	{key = "RUA", part = "RightUpperArm", parentPart = "UpperTorso"},
	{key = "RLA", part = "RightLowerArm", parentPart = "RightUpperArm"},
	{key = "RH",  part = "RightHand",     parentPart = "RightLowerArm"},
	{key = "LUL", part = "LeftUpperLeg",  parentPart = "LowerTorso"},
	{key = "LLL", part = "LeftLowerLeg",  parentPart = "LeftUpperLeg"},
	{key = "LF",  part = "LeftFoot",      parentPart = "LeftLowerLeg"},
	{key = "RUL", part = "RightUpperLeg", parentPart = "LowerTorso"},
	{key = "RLL", part = "RightLowerLeg", parentPart = "RightUpperLeg"},
	{key = "RF",  part = "RightFoot",     parentPart = "RightLowerLeg"},
}

local MOODS = {
	Smooth = {style = Enum.EasingStyle.Sine,   dir = Enum.EasingDirection.InOut, poseStyle = Enum.PoseEasingStyle.Cubic,    poseDir = Enum.PoseEasingDirection.InOut},
	Snappy = {style = Enum.EasingStyle.Quad,   dir = Enum.EasingDirection.Out,   poseStyle = Enum.PoseEasingStyle.Cubic,    poseDir = Enum.PoseEasingDirection.Out},
	Impact = {style = Enum.EasingStyle.Back,   dir = Enum.EasingDirection.Out,   poseStyle = Enum.PoseEasingStyle.Elastic,  poseDir = Enum.PoseEasingDirection.Out},
	Hold   = {style = Enum.EasingStyle.Linear, dir = Enum.EasingDirection.Out,   poseStyle = Enum.PoseEasingStyle.Constant, poseDir = Enum.PoseEasingDirection.Out},
}

local VALID_LIFECYCLE = {Instant = true, Sustain = true, Toggle = true}
local VALID_LOCOMOTION = {Lock = true, FreeWalk = true, Flight360 = true}
local VALID_BONEMASK = {FullBody = true, UpperBody = true, VFXOnly = true}
local VALID_ANCHORDIR = {Front = true, Back = true, Left = true, Right = true, Around360 = true, GroundBelow = true}

-- Built-in Pose Presets for X-Sheet Lookup IDs (used when playing X-Sheet in Studio)
local XSHEET_POSE_MAP = {
	[0]   = {}, -- Recover_Identity
	[101] = {RT={0,-0.45,0,-15,0,0}, UT={0,0,0,-18,-25,0}, RUA={0,0,0,-45,0,20}, RLA={0,0,0,55,0,0}, LUA={0,0,0,35,0,-15}, LUL={0,0,0,30,0,0}, LLL={0,0,0,-45,0,0}, RUL={0,0,0,-25,0,0}},
	[102] = {RT={0,1.4,-1.0,15,20,0}, UT={0,0,0,10,25,0}, RUA={0,0,0,135,10,20}, RLA={0,0,0,25,0,0}, LUA={0,0,0,-35,0,-25}, LUL={0,0,0,-25,0,0}, LLL={0,0,0,-35,0,0}},
	[103] = {RT={0,0.2,-0.5,-10,-40,0}, UT={0,0,0,-12,-35,0}, RUA={0,0,0,70,-55,-20}, RLA={0,0,0,30,0,0}, LUA={0,0,0,70,55,20}, LLA={0,0,0,30,0,0}},
	[104] = {RT={0,0.6,0,0,180,0}, UT={0,0,0,0,35,0}, RUA={0,0,0,10,0,85}, LUA={0,0,0,10,0,-85}},
	[105] = {RT={0,2.5,0,12,0,0}, UT={0,0,0,15,0,0}, RUA={0,0,0,160,0,25}, LUA={0,0,0,160,0,-25}, LUL={0,0,0,35,0,0}, LLL={0,0,0,-65,0,0}},
	[106] = {RT={0,-0.65,-0.25,-35,0,0}, UT={0,0,0,-25,0,0}, RUA={0,0,0,30,0,15}, RLA={0,0,0,20,0,0}, LUA={0,0,0,30,0,-15}, LLA={0,0,0,20,0,0}, RUL={0,0,0,40,0,0}, RLL={0,0,0,-75,0,0}},
	[205] = {UT={0,0,0,5,0,0}, RUA={0,0,0,55,-45,-15}, RLA={0,0,0,85,0,0}, LUA={0,0,0,55,45,15}, LLA={0,0,0,85,0,0}},
	[206] = {RT={0,0,0,0,45,0}, UT={0,0,0,0,35,0}, NK={0,0,0,0,25,0}},
	[207] = {RT={0,-0.2,0.4,18,0,0}, UT={0,0,0,22,0,0}, RUA={0,0,0,35,0,65}, LUA={0,0,0,35,0,-65}},
	[208] = {RT={0,1.5,2.5,55,0,0}, UT={0,0,0,25,0,0}, RUA={0,0,0,120,0,40}, LUA={0,0,0,120,0,-40}, LUL={0,0,0,40,0,0}, RUL={0,0,0,40,0,0}},
}

local R15_PRESETS = {
	{
		id = "AnimeSakugaSlash_R15",
		th = "⚔️ ฟันซาคุกะ R15 (17 ข้อต่อเต็ม)",
		en = "⚔️ Sakuga Slash R15 (17-Joint)",
		col = Color3.fromRGB(220, 85, 65),
		data = {
			format = "craftsman_bundle", v = 4, rig = "R15", name = "AnimeSakugaSlash_R15",
			lifecycle = "Instant", locomotion = "FreeWalk", boneMask = "UpperBody", anchorDir = "Front",
			combat = {dmg = 55, radius = 18, knockback = 70},
			animation = {
				mod = "None",
				frames = {
					{n = "Crouch_Draw", d = 0.20, m = "Snappy", v = false, p = {
						RT={0,-0.45,0,-12,-35,0}, UT={0,0,0,-15,-30,0}, NK={0,0,0,10,35,0},
						RUA={0,0,0,105,25,35}, RLA={0,0,0,65,0,0}, RH={0,0,0,15,0,0},
						LUA={0,0,0,45,35,-15}, LLA={0,0,0,55,0,0},
						LUL={0,0,0,35,0,0}, LLL={0,0,0,-65,0,0}, RUL={0,0,0,-25,0,0}, RLL={0,0,0,-25,0,0},
					}},
					{n = "Cross_Slash_Impact", d = 0.14, m = "Impact", v = "ALL", p = {
						RT={0,0.25,-0.6,-15,45,0}, UT={0,0,0,-10,40,0}, NK={0,0,0,5,-25,0},
						RUA={0,0,0,-25,-55,-20}, RLA={0,0,0,15,0,0}, RH={0,0,0,-20,0,0},
						LUA={0,0,0,-35,45,25}, LLA={0,0,0,25,0,0},
						LUL={0,0,0,-30,0,0}, LLL={0,0,0,-15,0,0}, RUL={0,0,0,35,0,0}, RLL={0,0,0,-40,0,0},
					}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.3, layers = {
					{t="SlashArc", c1={255,110,75}, c2={255,235,150}, sz={5.0,16.0}, d=0},
					{t="Particle", tex="Bolt", c1={255,215,120}, c2={255,60,40}, sz={0.6,2.2}, spd={16,32}, em=34, d=0},
					{t="Light", c1={255,120,60}, rng=18, br=7, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.4, layers = {
					{t="Ring", c1={255,95,60}, sz={1.2,10.0}, d=0},
					{t="Shake", br=0.65, dur=0.35, d=0},
				}},
			},
		},
	},
	{
		id = "SeraphFlight360_R15",
		th = "🪽 บิน 360° ออร่าเทพ (Sustain Flight)",
		en = "🪽 Seraph Flight360 (Sustain)",
		col = Color3.fromRGB(50, 175, 130),
		data = {
			format = "craftsman_bundle", v = 4, rig = "R15", name = "SeraphFlight360_R15",
			lifecycle = "Sustain", locomotion = "Flight360", boneMask = "FullBody", anchorDir = "Around360",
			combat = {dmg = 25, radius = 14, knockback = 30},
			animation = {
				mod = "None",
				frames = {
					{n = "Ascend", d = 0.30, m = "Smooth", v = "T", p = {
						RT={0,0.8,0,15,0,0}, UT={0,0,0,12,0,0}, NK={0,0,0,-10,0,0},
						RUA={0,0,0,15,0,70}, RLA={0,0,0,25,0,0}, LUA={0,0,0,15,0,-70}, LLA={0,0,0,25,0,0},
						LUL={0,0,0,-20,0,0}, LLL={0,0,0,-35,0,0}, RUL={0,0,0,-10,0,0}, RLL={0,0,0,-20,0,0},
					}},
					{n = "Hover_Pulse", d = 0.45, m = "Smooth", v = "ALL", p = {
						RT={0,1.1,0,20,0,0}, UT={0,0,0,16,0,0}, NK={0,0,0,-12,0,0},
						RUA={0,0,0,25,0,80}, RLA={0,0,0,20,0,0}, LUA={0,0,0,25,0,-80}, LLA={0,0,0,20,0,0},
						LUL={0,0,0,-25,0,0}, LLL={0,0,0,-40,0,0}, RUL={0,0,0,-15,0,0}, RLL={0,0,0,-25,0,0},
					}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.2, layers = {
					{t="Particle", tex="Spark", c1={170,255,220}, c2={255,245,155}, sz={0.5,1.8}, spd={8,18}, em=28, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.4, layers = {
					{t="Orbit", c1={130,255,205}, c2={255,240,145}, sz={0.5,3.8}, em=5, d=0},
					{t="Ring", c1={145,255,215}, sz={1.4,9.5}, d=0},
					{t="Light", c1={150,255,210}, rng=20, br=6, d=0},
				}},
			},
		},
	},
	{
		id = "TwinBeamBoss_R15",
		th = "🔵 ลำแสงคู่บอส R15 (Twin Beam)",
		en = "🔵 Twin Beam Boss R15",
		col = Color3.fromRGB(65, 125, 225),
		data = {
			format = "craftsman_bundle", v = 4, rig = "R15", name = "TwinBeamBoss_R15",
			lifecycle = "Instant", locomotion = "Lock", boneMask = "FullBody", anchorDir = "Front",
			combat = {dmg = 75, radius = 24, knockback = 85},
			animation = {
				mod = "None",
				frames = {
					{n = "Gather_Energy", d = 0.28, m = "Smooth", v = "T", p = {
						RT={0,-0.35,0,-10,0,0}, UT={0,0,0,-12,0,0},
						RUA={0,0,0,85,-35,10}, RLA={0,0,0,75,0,0}, LUA={0,0,0,85,35,-10}, LLA={0,0,0,75,0,0},
						LUL={0,0,0,25,0,0}, LLL={0,0,0,-45,0,0}, RUL={0,0,0,25,0,0}, RLL={0,0,0,-45,0,0},
					}},
					{n = "Fire_TwinBeam", d = 0.65, m = "Impact", v = "ALL", p = {
						RT={0,0.05,-0.3,8,0,0}, UT={0,0,0,10,0,0},
						RUA={0,0,0,92,-8,0}, RLA={0,0,0,5,0,0}, LUA={0,0,0,92,8,0}, LLA={0,0,0,5,0,0},
					}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.3, layers = {
					{t="Beam", c1={95,210,255}, c2={245,255,255}, sz={2.2,32.0}, dur=0.55, d=0},
					{t="Particle", tex="Bolt", c1={130,230,255}, c2={45,115,255}, sz={0.6,2.2}, spd={16,28}, em=28, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.4, layers = {
					{t="Ring", c1={95,215,255}, sz={1.5,12.0}, d=0},
					{t="Shake", br=0.8, dur=0.5, d=0},
					{t="Light", c1={105,215,255}, rng=24, br=8, d=0},
				}},
			},
		},
	},
	{
		id = "BlackholeMeteor_R15",
		th = "🟣 หลุมดำอุกกาบาต R15 (Boss Ult)",
		en = "🟣 Blackhole Meteor R15",
		col = Color3.fromRGB(145, 65, 215),
		data = {
			format = "craftsman_bundle", v = 4, rig = "R15", name = "BlackholeMeteor_R15",
			lifecycle = "Instant", locomotion = "Lock", boneMask = "FullBody", anchorDir = "Around360",
			combat = {dmg = 85, radius = 26, knockback = -150},
			animation = {
				mod = "None",
				frames = {
					{n = "Levitate_Cast", d = 0.35, m = "Smooth", v = "T", p = {
						RT={0,2.2,0,15,0,0}, UT={0,0,0,18,0,0}, NK={0,0,0,20,0,0},
						RUA={0,0,0,155,0,30}, RLA={0,0,0,20,0,0}, LUA={0,0,0,155,0,-30}, LLA={0,0,0,20,0,0},
						LUL={0,0,0,-20,0,0}, LLL={0,0,0,-40,0,0}, RUL={0,0,0,-20,0,0}, RLL={0,0,0,-40,0,0},
					}},
					{n = "Singularity_Drop", d = 0.70, m = "Impact", v = "ALL", p = {
						RT={0,-0.55,-0.2,-35,0,0}, UT={0,0,0,-25,0,0},
						RUA={0,0,0,25,0,15}, RLA={0,0,0,20,0,0}, LUA={0,0,0,25,0,-15}, LLA={0,0,0,20,0,0},
					}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Torso = {limb = "Torso", scale = 1.3, layers = {
					{t="Orbit", c1={205,95,255}, c2={95,35,220}, sz={0.7,4.5}, em=6, d=0},
					{t="Meteor", c1={175,65,255}, c2={245,180,255}, sz={3.8,14.0}, em=8, d=50},
					{t="Ring", c1={190,85,255}, sz={2.0,16.0}, d=0},
					{t="Shake", br=0.9, dur=0.55, d=80},
				}},
			},
		},
	},
}

-- Sample X-Sheet (Boss Showdown Sample)
local SAMPLE_XSHEET_JSON = [=[{"format":"craftsman_xsheet","v":3,"fps":60,"name":"BossShowdown_XSheet","timeline":[[0.0,[101,0,0,-2],[205,0,0,10],[1,45,0],[0],[1,1.0,0.8]],[0.22,[102,0,2,-10],[206,0,0,10],[3,70,2],[42,1.5,0],[4,1.2,1.0]],[0.42,[103,0,0,-9],[207,0,0,11],[4,32,4],[99,2.0,-150],[9,0.5,1.0]],[0.68,[0],[208,0,6,22],[1,60,1],[50,1.8,120],[2,0.9,1.0]]]}]=]

-- ================= 3. Engine (R15 17-Part + Auto-Validator + ModuleScript/Chunk + X-Sheet) =================
local Engine = {}
do
	local function round3(n)
		return math.floor((tonumber(n) or 0) * 1000 + 0.5) / 1000
	end

	local function deepClone(t)
		if type(t) ~= "table" then return t end
		local copy = {}
		for k, v in pairs(t) do copy[k] = deepClone(v) end
		return copy
	end

	local function toCol(c)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 255, c[2] or 200, c[3] or 80) end
		return Color3.fromRGB(255, 200, 80)
	end

	local function arrToCF(arr)
		if type(arr) ~= "table" then return CFrame.identity end
		local px, py, pz = tonumber(arr[1]) or 0, tonumber(arr[2]) or 0, tonumber(arr[3]) or 0
		local rx, ry, rz = math.rad(tonumber(arr[4]) or 0), math.rad(tonumber(arr[5]) or 0), math.rad(tonumber(arr[6]) or 0)
		return CFrame.new(px, py, pz) * CFrame.Angles(rx, ry, rz)
	end

	local function mirrorSlotX(slotData, targetLimb)
		local cloned = deepClone(slotData)
		cloned.limb = targetLimb
		if type(cloned.offset) == "table" and tonumber(cloned.offset[1]) then
			cloned.offset[1] = -tonumber(cloned.offset[1])
		end
		if type(cloned.layers) == "table" then
			for _, layer in ipairs(cloned.layers) do
				if type(layer) == "table" then
					if tonumber(layer.ox) then layer.ox = -tonumber(layer.ox) end
					if type(layer.offset) == "table" and tonumber(layer.offset[1]) then
						layer.offset[1] = -tonumber(layer.offset[1])
					end
				end
			end
		end
		return cloned
	end

	local function getTempFolder()
		local f = Workspace:FindFirstChild("_CraftsmanSkill_v4_Temp")
		if not f then
			f = Instance.new("Folder")
			f.Name = "_CraftsmanSkill_v4_Temp"
			f.Archivable = false
			f.Parent = Workspace
		end
		return f
	end

	-- 0-Memory-Leak Cleanup / Abort Hook
	Engine.cleanupAll = function()
		local f = Workspace:FindFirstChild("_CraftsmanSkill_v4_Temp")
		if f then f:Destroy() end
		local cam = Workspace.CurrentCamera
		if cam then
			if State.savedCameraType then
				cam.CameraType = State.savedCameraType
				State.savedCameraType = nil
			end
			if State.savedCameraFOV then
				cam.FieldOfView = State.savedCameraFOV
				State.savedCameraFOV = nil
			end
		end
	end

	-- Load SharedLookupDictionary from ReplicatedStorage (with safe Fallback Default IDs)
	Engine.getLookupDictionary = function()
		local mod = ReplicatedStorage:FindFirstChild("SharedLookupDictionary")
		if mod and mod:IsA("ModuleScript") then
			local ok, dict = pcall(require, mod)
			if ok and type(dict) == "table" then
				return dict
			end
		end
		-- Built-in fallback matching default X-Sheet lookup table
		return {
			Poses = {
				[0] = "Recover_Identity", [101] = "Dash_Windup_Crouch", [102] = "Air_Warp_Suspend",
				[103] = "CrossSlash_Hold", [104] = "Tornado_Spin_360", [105] = "Sky_Leap_Apex",
				[106] = "Ground_Slam_Impact", [205] = "Boss_ArmsCrossed_Idle", [206] = "Boss_Sudden_Turn",
				[207] = "Boss_Guard_Break", [208] = "Boss_Knockback_Launch",
			},
			VFX = {
				[0] = {type = "None"},
				[42] = {type = "TwinBeam_Ring", tex = "Ring", br = 5.5, layers = 4},
				[50] = {type = "Meteor_Quake", tex = "Bolt", br = 4.5, debris = true},
				[88] = {type = "Sakuga_InkSlash", tex = "Slash", br = 3.0, taper = true},
				[99] = {type = "Blackhole_Pull", tex = "Orbit", br = 6.0, pull = -150},
			},
			Cameras = {
				[1] = {mode = "Wide_Establish", fov = 50, lerp = 0.25},
				[2] = {mode = "OverShoulder", fov = 60, lerp = 0.15},
				[3] = {mode = "Snap_Zoom_Impact", fov = 75, lerp = 0.05},
				[4] = {mode = "Closeup_Hitstop", fov = 32, lerp = 0.02},
				[5] = {mode = "Orbit_360_Boss", fov = 55, lerp = 0.30},
			},
			SFX = {
				[1] = {id = "rbxassetid://1848354536", name = "BGM_Tension"},
				[2] = {id = "rbxassetid://138533090376585", name = "Heavy_SubBass_Boom"},
				[4] = {id = "rbxassetid://7118966167", name = "Anime_Air_Dash"},
				[9] = {id = "rbxassetid://0", name = "Hitstop_Silence", hitstop = 0.12},
			},
		}
	end

	local function pickRandomKey(tbl, excludeZero)
		local keys = {}
		for k in pairs(tbl or {}) do
			if not (excludeZero and k == 0) then table.insert(keys, k) end
		end
		if #keys == 0 then return 0 end
		return keys[math.random(1, #keys)]
	end

	-- Strict Positional Array & Object Frame Normalizer for R15
	local function normalizeR15Frame(rawFrame, idx)
		if type(rawFrame) ~= "table" then
			return nil, string.format("Frame #%d ไม่ใช่ table", idx)
		end

		local f = {}
		if rawFrame[1] ~= nil and rawFrame.n == nil and rawFrame.d == nil then
			if #rawFrame < 4 then
				return nil, string.format("Frame #%d Positional Array สมาชิกไม่ครบ (ต้องการ [n, d, m, v, p])", idx)
			end
			if type(rawFrame[2]) ~= "number" then
				return nil, string.format("Frame #%d ช่องเวลา (index 2) ต้องเป็นตัวเลข", idx)
			end
			f.n = tostring(rawFrame[1] or ("Frame_" .. idx))
			f.d = math.clamp(round3(rawFrame[2]), 0.04, 30.0)
			f.m = tostring(rawFrame[3] or "Smooth")
			f.v = (rawFrame[4] == nil or rawFrame[4] == 0 or rawFrame[4] == false or rawFrame[4] == "") and false or tostring(rawFrame[4])
			local rawP = rawFrame[5]
			f.p = {}
			if type(rawP) == "table" then
				if rawP[1] ~= nil then
					if #rawP > #R15_JOINTS then
						return nil, string.format("Frame #%d มีข้อต่อเกิน %d ชิ้น", idx, #R15_JOINTS)
					end
					for jIdx, jKey in ipairs(R15_JOINTS) do
						local jArr = rawP[jIdx]
						if type(jArr) == "table" then
							if #jArr ~= 6 then
								return nil, string.format("Frame #%d ข้อต่อ %s ต้องมี 6 ค่า (พบ %d)", idx, jKey, #jArr)
							end
							f.p[jKey] = {round3(jArr[1]), round3(jArr[2]), round3(jArr[3]), round3(jArr[4]), round3(jArr[5]), round3(jArr[6])}
						end
					end
				else
					for jKey, jArr in pairs(rawP) do
						local mapped = JOINT_ALIASES[jKey] or jKey
						if type(jArr) == "table" then
							if #jArr ~= 6 then
								return nil, string.format("Frame #%d ข้อต่อ %s ต้องมี 6 ค่า (พบ %d)", idx, tostring(jKey), #jArr)
							end
							f.p[mapped] = {round3(jArr[1]), round3(jArr[2]), round3(jArr[3]), round3(jArr[4]), round3(jArr[5]), round3(jArr[6])}
						end
					end
				end
			end
		else
			f.n = tostring(rawFrame.n or ("Frame_" .. idx))
			f.d = math.clamp(round3(tonumber(rawFrame.d) or 0.22), 0.04, 30.0)
			f.m = tostring(rawFrame.m or "Smooth")
			f.v = (rawFrame.v == nil or rawFrame.v == false or rawFrame.v == "" or rawFrame.v == 0) and false or tostring(rawFrame.v)
			f.p = {}
			if type(rawFrame.p) == "table" then
				for jKey, jArr in pairs(rawFrame.p) do
					local mapped = JOINT_ALIASES[jKey] or jKey
					if type(jArr) == "table" then
						if #jArr < 3 or #jArr > 6 then
							return nil, string.format("Frame #%d ข้อต่อ %s มีจำนวนค่าผิดปกติ (%d)", idx, tostring(jKey), #jArr)
						end
						f.p[mapped] = {
							round3(jArr[1]), round3(jArr[2]), round3(jArr[3]),
							round3(jArr[4]), round3(jArr[5]), round3(jArr[6]),
						}
					end
				end
			end
		end

		if not MOODS[f.m] then f.m = "Smooth" end
		return f, nil
	end

	-- ================= 1-CLICK AUTO-VALIDATOR (4 MANDATORY STEPS FOR v4 R15) =================
	Engine.autoValidateAndPatch = function(bundle, rawByteLen, sourceLabel)
		local report = {
			rig = "R15",
			partCount = 17,
			source = sourceLabel or "JSON",
			paddedJoints = 0,
			autoRecover = false,
			autoClonedLeft = false,
			autoClonedRight = false,
			vfxSlotCount = 0,
			sizeKB = round3((rawByteLen or 0) / 1024),
			warnings = {},
		}

		bundle.rig = "R15"
		bundle.v = tonumber(bundle.v) or 4
		bundle.lifecycle = VALID_LIFECYCLE[bundle.lifecycle] and bundle.lifecycle or "Instant"
		bundle.locomotion = VALID_LOCOMOTION[bundle.locomotion] and bundle.locomotion or "Lock"
		bundle.boneMask = VALID_BONEMASK[bundle.boneMask] and bundle.boneMask or "FullBody"
		bundle.anchorDir = VALID_ANCHORDIR[bundle.anchorDir] and bundle.anchorDir or "Front"

		local rawFrames = bundle.animation and bundle.animation.frames or {}
		local normalizedFrames = {}
		local needsLeftVFX, needsRightVFX = false, false

		-- [Step 3.3] Full 17-Part R15 Identity Padding
		for idx, rawFrame in ipairs(rawFrames) do
			local f, err = normalizeR15Frame(rawFrame, idx)
			if not f then return nil, err end
			for _, j in ipairs(R15_JOINTS) do
				if not f.p[j] then
					f.p[j] = {0, 0, 0, 0, 0, 0}
					report.paddedJoints += 1
				end
			end
			-- [Step 3.5] Lift-First Anti-Clip Guard (prevents R15 character from clipping into ground)
			local rt = f.p.RT
			if rt and f.n ~= "Recover" then
				local y = tonumber(rt[2]) or 0
				local rx = math.abs(tonumber(rt[4]) or 0)
				local rz = math.abs(tonumber(rt[6]) or 0)
				if (rx > 35 or rz > 35) and y < 1.2 then
					rt[2] = round3(math.max(y, 1.5 + math.min(2.5, (math.max(rx, rz) - 35) * 0.04)))
				elseif y < -0.35 then
					rt[2] = -0.35
				end
			end
			-- Only require Left/Right auto-clone when a frame EXPLICITLY triggers L or R (never force on ALL)
			if f.v == "L" or f.v == "Left" then needsLeftVFX = true end
			if f.v == "R" or f.v == "Right" then needsRightVFX = true end
			table.insert(normalizedFrames, f)
		end

		if #normalizedFrames == 0 then
			return nil, "ไม่พบคีย์เฟรม (frames) ในข้อมูลสกิล R15!"
		end

		-- [Step 3.1] Auto-Loop Closure (Recover 0.35s Smooth v=false)
		local lastFrame = normalizedFrames[#normalizedFrames]
		local isReset = true
		for _, j in ipairs(R15_JOINTS) do
			local arr = lastFrame.p[j]
			for i = 1, 6 do
				if math.abs(tonumber(arr[i]) or 0) > 0.0001 then
					isReset = false
					break
				end
			end
			if not isReset then break end
		end
		if not isReset then
			local zeroPose = {}
			for _, j in ipairs(R15_JOINTS) do zeroPose[j] = {0, 0, 0, 0, 0, 0} end
			table.insert(normalizedFrames, {
				n = "Recover", d = 0.35, m = "Smooth", v = false, p = zeroPose,
			})
			report.autoRecover = true
		end
		bundle.animation.frames = normalizedFrames

		-- [Step 3.2] VFX & Marker Cross-Sync (Auto-Clone Right -> Left with -X mirror)
		bundle.vfx = type(bundle.vfx) == "table" and bundle.vfx or {}
		local hasLeftSlot, hasRightSlot = false, false
		local rightTemplate, leftTemplate = nil, nil
		for _, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				local limb = tostring(sData.limb or "Right")
				if limb == "Left" or limb == "L" or limb == "LeftHand" or limb == "LeftLowerArm" then
					hasLeftSlot = true
					leftTemplate = leftTemplate or sData
				elseif limb == "Right" or limb == "R" or limb == "RightHand" or limb == "RightLowerArm" then
					hasRightSlot = true
					rightTemplate = rightTemplate or sData
				end
			end
		end
		if needsLeftVFX and not hasLeftSlot and rightTemplate then
			bundle.vfx.Slot_Left = mirrorSlotX(rightTemplate, "Left")
			report.autoClonedLeft = true
		end
		if needsRightVFX and not hasRightSlot and leftTemplate then
			bundle.vfx.Slot_Right = mirrorSlotX(leftTemplate, "Right")
			report.autoClonedRight = true
		end

		for _, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				report.vfxSlotCount += 1
			end
		end

		-- [Step 3.4] Validation Badge (1-Line Console + UI)
		report.badgeTH = string.format(
			"✅ [v4-R15] นำเข้าสำเร็จ: ครบ 17 ข้อต่อ | ผ่าน %s | %s | VFX %d ช่อง (%.2f KB)",
			report.source,
			report.autoRecover and "ปิดลูป Recover อัตโนมัติ" or "ปิดลูปครบ",
			report.vfxSlotCount,
			report.sizeKB
		)
		report.badgeEN = string.format(
			"✅ [v4-R15] Imported: 17 Parts OK | via %s | %s | %d VFX (%.2f KB)",
			report.source,
			report.autoRecover and "Auto-Recover" or "Loop Closed",
			report.vfxSlotCount,
			report.sizeKB
		)
		print(report.badgeTH)
		return bundle, report
	end

	-- ================= 17-Part R15 Rig Spawner & Motor6D Controller =================
	Engine.getMotors = function(rig)
		if not rig then return {} end
		local motors = {}
		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("Motor6D") then
				if not d:GetAttribute("OrigC0") then d:SetAttribute("OrigC0", d.C0) end
				motors[d.Name] = d
			end
		end
		return motors
	end

	Engine.resetRigPose = function(rig)
		if not rig then return end
		for _, m in pairs(Engine.getMotors(rig)) do
			local orig = m:GetAttribute("OrigC0")
			if typeof(orig) == "CFrame" then m.C0 = orig end
		end
	end

	Engine.applyFramePose = function(rig, poseMap, prevMap, alpha)
		if not rig then return end
		local motors = Engine.getMotors(rig)
		for _, jKey in ipairs(R15_JOINTS) do
			local info = R15_MOTOR_MAP[jKey]
			local m = motors[info.motor]
			if m then
				local orig = m:GetAttribute("OrigC0") or m.C0
				local cfA = (prevMap and prevMap[jKey]) and arrToCF(prevMap[jKey]) or CFrame.identity
				local cfB = (poseMap and poseMap[jKey]) and arrToCF(poseMap[jKey]) or CFrame.identity
				local blended = (alpha ~= nil) and cfA:Lerp(cfB, alpha) or cfB
				if jKey == "RT" then
					m.C0 = blended * orig
				else
					m.C0 = orig * blended
				end
			end
		end
	end

	Engine.spawnR15Rig = function(rigName, offsetPos, shirtColor)
		local existing = Workspace:FindFirstChild(rigName)
		if existing then existing:Destroy() end

		local rig = Instance.new("Model")
		rig.Name = rigName

		local cam = Workspace.CurrentCamera
		local basePos = Vector3.new(0, 3.2, 0)
		if cam then
			local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lookFlat.Magnitude < 0.05 then lookFlat = Vector3.new(0, 0, -1) end
			basePos = cam.CFrame.Position + lookFlat.Unit * 11
			basePos = Vector3.new(basePos.X, math.max(3.2, basePos.Y - 1), basePos.Z)
		end
		if offsetPos then basePos += offsetPos end

		local skin = Color3.fromRGB(245, 205, 160)
		local shirt = shirtColor or Color3.fromRGB(65, 110, 210)
		local pants = Color3.fromRGB(40, 48, 66)
		local shoe = Color3.fromRGB(28, 30, 38)

		local function mkP(n, sz, col, anc)
			local p = Instance.new("Part")
			p.Name = n; p.Size = sz; p.Color = col
			p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.Anchored = anc or false; p.CanCollide = false; p.Parent = rig
			return p
		end

		-- 17 R15 Parts
		local hrp = mkP("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.fromRGB(160, 160, 160), true)
		hrp.Transparency = 1; hrp.CFrame = CFrame.new(basePos)
		local lowerTorso = mkP("LowerTorso", Vector3.new(1.9, 0.5, 1.0), pants)
		local upperTorso = mkP("UpperTorso", Vector3.new(2.0, 1.5, 1.0), shirt)
		local head = mkP("Head", Vector3.new(1.2, 1.2, 1.2), skin)
		local hm = Instance.new("SpecialMesh", head); hm.MeshType = Enum.MeshType.Head; hm.Scale = Vector3.new(1.25, 1.25, 1.25)

		local lua = mkP("LeftUpperArm", Vector3.new(0.85, 0.95, 0.85), shirt)
		local lla = mkP("LeftLowerArm", Vector3.new(0.80, 0.85, 0.80), skin)
		local lh  = mkP("LeftHand",     Vector3.new(0.75, 0.35, 0.75), skin)

		local rua = mkP("RightUpperArm", Vector3.new(0.85, 0.95, 0.85), shirt)
		local rla = mkP("RightLowerArm", Vector3.new(0.80, 0.85, 0.80), skin)
		local rh  = mkP("RightHand",     Vector3.new(0.75, 0.35, 0.75), skin)

		local lul = mkP("LeftUpperLeg", Vector3.new(0.90, 0.95, 0.90), pants)
		local lll = mkP("LeftLowerLeg", Vector3.new(0.85, 0.90, 0.85), pants)
		local lf  = mkP("LeftFoot",     Vector3.new(0.85, 0.35, 0.95), shoe)

		local rul = mkP("RightUpperLeg", Vector3.new(0.90, 0.95, 0.90), pants)
		local rll = mkP("RightLowerLeg", Vector3.new(0.85, 0.90, 0.85), pants)
		local rf  = mkP("RightFoot",     Vector3.new(0.85, 0.35, 0.95), shoe)

		local function mkM(n, p0, p1, c0, c1, par)
			local m = Instance.new("Motor6D")
			m.Name = n; m.Part0 = p0; m.Part1 = p1; m.C0 = c0; m.C1 = c1; m.Parent = par
			m:SetAttribute("OrigC0", c0)
		end

		-- 16 R15 Motor6D Hierarchy Joints
		mkM("Root",          hrp,        lowerTorso, CFrame.new(0, -0.75, 0),    CFrame.new(0, -0.25, 0), lowerTorso)
		mkM("Waist",         lowerTorso, upperTorso, CFrame.new(0, 0.25, 0),     CFrame.new(0, -0.75, 0), upperTorso)
		mkM("Neck",          upperTorso, head,       CFrame.new(0, 0.75, 0),     CFrame.new(0, -0.6, 0),  head)

		mkM("LeftShoulder",  upperTorso, lua,        CFrame.new(-1.42, 0.45, 0), CFrame.new(0, 0.35, 0),  lua)
		mkM("LeftElbow",     lua,        lla,        CFrame.new(0, -0.45, 0),    CFrame.new(0, 0.40, 0),  lla)
		mkM("LeftWrist",     lla,        lh,         CFrame.new(0, -0.42, 0),    CFrame.new(0, 0.17, 0),  lh)

		mkM("RightShoulder", upperTorso, rua,        CFrame.new(1.42, 0.45, 0),  CFrame.new(0, 0.35, 0),  rua)
		mkM("RightElbow",    rua,        rla,        CFrame.new(0, -0.45, 0),    CFrame.new(0, 0.40, 0),  rla)
		mkM("RightWrist",    rla,        rh,         CFrame.new(0, -0.42, 0),    CFrame.new(0, 0.17, 0),  rh)

		mkM("LeftHip",       lowerTorso, lul,        CFrame.new(-0.48, -0.25, 0), CFrame.new(0, 0.47, 0), lul)
		mkM("LeftKnee",      lul,        lll,        CFrame.new(0, -0.47, 0),     CFrame.new(0, 0.45, 0), lll)
		mkM("LeftAnkle",     lll,        lf,         CFrame.new(0, -0.45, 0),     CFrame.new(0, 0.17, 0), lf)

		mkM("RightHip",      lowerTorso, rul,        CFrame.new(0.48, -0.25, 0),  CFrame.new(0, 0.47, 0), rul)
		mkM("RightKnee",     rul,        rll,        CFrame.new(0, -0.47, 0),     CFrame.new(0, 0.45, 0), rll)
		mkM("RightAnkle",    rll,        rf,         CFrame.new(0, -0.45, 0),     CFrame.new(0, 0.17, 0), rf)

		local hum = Instance.new("Humanoid", rig)
		hum.RigType = Enum.HumanoidRigType.R15
		rig.PrimaryPart = hrp
		rig.Parent = Workspace
		return rig
	end

	Engine.spawnOrFindRig = function(forceSpawn)
		if not forceSpawn then
			local sel = Selection:Get()[1]
			local m = sel and (sel:IsA("Model") and sel or sel:FindFirstAncestorOfClass("Model"))
			if m and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("UpperTorso") then
				State.currentRig = m
				return m
			end
			if State.currentRig and State.currentRig.Parent then return State.currentRig end
			for _, name in ipairs({"SkillDummy_R15", "Actor_1_R15", "R15_TestRig"}) do
				local found = Workspace:FindFirstChild(name)
				if found and found:FindFirstChildOfClass("Humanoid") and found:FindFirstChild("UpperTorso") then
					State.currentRig = found
					return found
				end
			end
		end
		local rig = Engine.spawnR15Rig("SkillDummy_R15", nil, Color3.fromRGB(65, 110, 210))
		State.currentRig = rig
		Selection:Set({rig})
		return rig
	end

	-- ================= VFX Attachment & 3D Layer Playback =================
	local function buildParticle(l, parent, scale)
		local pe = Instance.new("ParticleEmitter")
		local tx = TEXTURES[l.tex or "Spark"] or TEXTURES.Spark
		pe.Texture = tx.id; pe.Orientation = tx.orient; pe.Squash = NumberSequence.new(tx.squash)
		pe.Color = ColorSequence.new(toCol(l.c1), toCol(l.c2 or l.c1))
		local s1 = ((l.sz and l.sz[1]) or 0.9) * scale
		local s2 = ((l.sz and l.sz[2]) or 0) * scale
		pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, s1), NumberSequenceKeypoint.new(1, s2)})
		pe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1)})
		pe.Speed = NumberRange.new(((l.spd and l.spd[1]) or 8) * scale, ((l.spd and l.spd[2]) or 18) * scale)
		pe.Lifetime = NumberRange.new((l.life and l.life[1]) or 0.22, (l.life and l.life[2]) or 0.45)
		pe.SpreadAngle = Vector2.new(l.spr or 180, l.spr or 180)
		pe.LightEmission = l.glow or 0.85
		pe.Drag = l.drag or 2.5
		pe.Rate = 0; pe.Enabled = true
		pe:SetAttribute("DelayMs", l.d or 0)
		pe:SetAttribute("EmitCount", math.clamp(math.floor(l.emit or l.em or 25), 1, 120))
		pe.Parent = parent
		return pe
	end

	local function resolveR15LimbPart(limb)
		if limb == "Left" or limb == "L" or limb == "LeftHand" or limb == "Left Arm" or limb == "LeftArm" then return "LeftHand"
		elseif limb == "LeftLowerArm" then return "LeftLowerArm"
		elseif limb == "RightLowerArm" then return "RightLowerArm"
		elseif limb == "Torso" or limb == "T" or limb == "UpperTorso" then return "UpperTorso"
		elseif limb == "LowerTorso" or limb == "LT" then return "LowerTorso"
		elseif limb == "Head" or limb == "H" then return "Head"
		elseif limb == "LeftFoot" or limb == "LeftLeg" or limb == "Left Leg" or limb == "LL" then return "LeftFoot"
		elseif limb == "RightFoot" or limb == "RightLeg" or limb == "Right Leg" or limb == "RL" then return "RightFoot"
		else return "RightHand" end
	end

	Engine.attachBundleVFXToRig = function(rig, bundle)
		if not rig or not bundle or type(bundle.vfx) ~= "table" then return {} end
		for _, pName in ipairs({"RightHand", "LeftHand", "RightLowerArm", "LeftLowerArm", "UpperTorso", "LowerTorso", "Head", "LeftFoot", "RightFoot"}) do
			local p = rig:FindFirstChild(pName)
			local old = p and p:FindFirstChild("VFX_Impact")
			if old then old:Destroy() end
		end
		local limbs = {}
		for sName, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				local limb = tostring(sData.limb or "Right")
				local partName = resolveR15LimbPart(limb)
				local target = rig:FindFirstChild(partName)
				if target then
					local att = Instance.new("Attachment")
					att.Name = "VFX_Impact"
					att.Position = Vector3.zero
					if type(sData.offset) == "table" then
						att.Position = Vector3.new(tonumber(sData.offset[1]) or 0, tonumber(sData.offset[2]) or 0, tonumber(sData.offset[3]) or 0)
					end
					local scale = math.clamp(tonumber(sData.scale) or 1.0, 0.3, 3.0)
					att:SetAttribute("CraftsmanVFX_JSON", HttpService:JSONEncode({v = 4, scale = scale, layers = sData.layers}))
					att:SetAttribute("CraftsmanVFX_Limb", limb)
					att:SetAttribute("CraftsmanVFX_Slot", sName)
					att.Parent = target
					for _, l in ipairs(sData.layers) do
						if type(l) == "table" and l.on ~= false and l.t == "Particle" then
							buildParticle(l, att, scale)
						end
					end
					table.insert(limbs, partName)
				end
			end
		end
		return limbs
	end

	local function play3DLayers(layers, targetPart, scale, ts)
		if not targetPart or not targetPart.Parent or type(layers) ~= "table" then return end
		scale = math.clamp(tonumber(scale) or 1.0, 0.3, 3.0)
		ts = math.max(0.15, ts or 1.0)
		local tempFolder = getTempFolder()
		for _, l in ipairs(layers) do
			if type(l) == "table" and l.on ~= false then
				local delaySec = (math.clamp(tonumber(l.d) or 0, 0, 5000) / 1000) / ts
				local dur = math.clamp(tonumber(l.dur) or 0.35, 0.08, 4.0) / ts
				if l.t == "Light" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local pl = Instance.new("PointLight")
						pl.Archivable = false; pl.Color = toCol(l.c1)
						pl.Brightness = math.clamp(tonumber(l.br) or 5, 0.5, 16)
						pl.Range = math.clamp((tonumber(l.rng) or 16) * scale, 2, 48)
						pl.Parent = targetPart
						TweenService:Create(pl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0}):Play()
						task.delay(dur + 0.05, function() if pl and pl.Parent then pl:Destroy() end end)
					end)
				elseif l.t == "Ring" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local ring = Instance.new("Part")
						ring.Name = "_SkillRing"; ring.Archivable = false
						ring.Shape = Enum.PartType.Cylinder; ring.Material = Enum.Material.Neon; ring.Color = toCol(l.c1)
						ring.Anchored = true; ring.CanCollide = false; ring.CastShadow = false
						local s0 = math.max(0.2, ((l.sz and l.sz[1]) or 0.8) * scale)
						local s1 = math.max(0.5, ((l.sz and l.sz[2]) or 8.0) * scale)
						ring.Size = Vector3.new(0.16 * scale, s0, s0)
						ring.CFrame = targetPart.CFrame * CFrame.Angles(0, 0, math.rad(90))
						ring.Parent = tempFolder
						TweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.05, s1, s1), Transparency = 1}):Play()
						task.delay(dur + 0.05, function() if ring and ring.Parent then ring:Destroy() end end)
					end)
				elseif l.t == "Orbit" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 4), 1, 8)
						local rad = math.max(0.8, ((l.sz and l.sz[2]) or 3.5) * scale)
						local orbSz = math.max(0.2, ((l.sz and l.sz[1]) or 0.5) * scale)
						local orbs = {}
						for i = 1, cnt do
							local o = Instance.new("Part")
							o.Name = "_SkillOrb"; o.Archivable = false; o.Shape = Enum.PartType.Ball; o.Material = Enum.Material.Neon
							o.Color = (i % 2 == 1) and toCol(l.c1) or toCol(l.c2 or l.c1)
							o.Size = Vector3.new(orbSz, orbSz, orbSz); o.Anchored = true; o.CanCollide = false; o.CastShadow = false
							o.Parent = tempFolder; table.insert(orbs, o)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and targetPart and targetPart.Parent and tempFolder.Parent do
								local alpha = (os.clock() - t0) / dur
								for i, o in ipairs(orbs) do
									if o and o.Parent then
										local a = alpha * math.pi * 4 + (i - 1) * (math.pi * 2 / cnt)
										o.CFrame = targetPart.CFrame * CFrame.new(math.cos(a) * rad, math.sin(a * 2) * 0.5 * scale, math.sin(a) * rad)
										o.Transparency = alpha * alpha
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, o in ipairs(orbs) do if o and o.Parent then o:Destroy() end end
						end)
					end)
				elseif l.t == "Beam" then
					-- Massive 3D Multi-Layer Anime Beam Cannon (Long Reach + Shockwave Rings + Far Impact Explosion!)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local forwardCF = hrp and hrp.CFrame or targetPart.CFrame
						local look = forwardCF.LookVector
						local thick = math.max(2.6, ((l.sz and l.sz[1]) or 4.5) * scale)
						local len = math.max(45.0, ((l.sz and l.sz[2]) or 68.0) * scale)
						local startPos = targetPart.Position + look * 1.5
						local beamCF = CFrame.new(startPos + look * (len * 0.5)) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0)

						-- 1. Outer Plasma Shell
						local beam = Instance.new("Part")
						beam.Name = "_SkillBeam"; beam.Archivable = false
						beam.Shape = Enum.PartType.Cylinder; beam.Material = Enum.Material.Neon; beam.Color = toCol(l.c1)
						beam.Anchored = true; beam.CanCollide = false; beam.CastShadow = false; beam.Transparency = 0.25
						beam.Size = Vector3.new(len, thick * 0.35, thick * 0.35); beam.CFrame = beamCF; beam.Parent = tempFolder

						-- 2. White-Hot Inner Core
						local core = Instance.new("Part")
						core.Name = "_SkillBeamCore"; core.Archivable = false
						core.Shape = Enum.PartType.Cylinder; core.Material = Enum.Material.Neon; core.Color = Color3.fromRGB(255, 255, 255)
						core.Anchored = true; core.CanCollide = false; core.CastShadow = false
						core.Size = Vector3.new(len, thick * 0.18, thick * 0.18); core.CFrame = beamCF; core.Parent = tempFolder

						-- 3. ForceField Aura Jacket for 3D Depth
						local jacket = Instance.new("Part")
						jacket.Name = "_SkillBeamJacket"; jacket.Archivable = false
						jacket.Shape = Enum.PartType.Cylinder; jacket.Material = Enum.Material.ForceField; jacket.Color = toCol(l.c2 or l.c1)
						jacket.Anchored = true; jacket.CanCollide = false; jacket.CastShadow = false; jacket.Transparency = 0.1
						jacket.Size = Vector3.new(len, thick * 0.5, thick * 0.5); jacket.CFrame = beamCF; jacket.Parent = tempFolder

						-- Snap-Expand to HUGE size at mid-phase then taper out
						local expandT = math.max(0.08, dur * 0.25)
						TweenService:Create(beam, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 1.55, thick * 1.55)}):Play()
						TweenService:Create(core, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 0.72, thick * 0.72)}):Play()
						TweenService:Create(jacket, TweenInfo.new(expandT, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(len, thick * 2.1, thick * 2.1)}):Play()

						-- 4. 5 Depth Shockwave Rings spaced along the beam!
						for rIdx = 1, 5 do
							local rPos = startPos + look * (len * (rIdx / 5.5))
							local bRing = Instance.new("Part")
							bRing.Name = "_BeamDepthRing"; bRing.Archivable = false
							bRing.Shape = Enum.PartType.Cylinder; bRing.Material = Enum.Material.Neon
							bRing.Color = (rIdx % 2 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c2 or l.c1)
							bRing.Anchored = true; bRing.CanCollide = false; bRing.CastShadow = false; bRing.Transparency = 0.2
							bRing.Size = Vector3.new(0.4 * scale, thick * 1.2, thick * 1.2)
							bRing.CFrame = CFrame.new(rPos) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0)
							bRing.Parent = tempFolder
							TweenService:Create(bRing, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								Size = Vector3.new(0.15, thick * 3.6, thick * 3.6),
								CFrame = CFrame.new(rPos + look * (8 * scale)) * CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, math.rad(90), 0),
								Transparency = 1
							}):Play()
							task.delay(dur + 0.06, function() if bRing and bRing.Parent then bRing:Destroy() end end)
						end

						-- 5. Far-End Impact Sphere Explosion
						local endBlast = Instance.new("Part")
						endBlast.Name = "_BeamEndBlast"; endBlast.Archivable = false; endBlast.Shape = Enum.PartType.Ball
						endBlast.Material = Enum.Material.Neon; endBlast.Color = toCol(l.c1)
						endBlast.Anchored = true; endBlast.CanCollide = false; endBlast.CastShadow = false
						endBlast.Size = Vector3.new(thick, thick, thick); endBlast.Position = startPos + look * len; endBlast.Parent = tempFolder
						TweenService:Create(endBlast, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = Vector3.new(thick * 4.2, thick * 4.2, thick * 4.2), Transparency = 1
						}):Play()

						task.delay(expandT + dur * 0.25, function()
							if beam and beam.Parent then TweenService:Create(beam, TweenInfo.new(dur * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1}):Play() end
							if core and core.Parent then TweenService:Create(core, TweenInfo.new(dur * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = Vector3.new(len, 0.05, 0.05), Transparency = 1}):Play() end
							if jacket and jacket.Parent then TweenService:Create(jacket, TweenInfo.new(dur * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = Vector3.new(len, 0.1, 0.1), Transparency = 1}):Play() end
						end)
						task.delay(dur + 0.12, function()
							if beam and beam.Parent then beam:Destroy() end
							if core and core.Parent then core:Destroy() end
							if jacket and jacket.Parent then jacket:Destroy() end
							if endBlast and endBlast.Parent then endBlast:Destroy() end
						end)
					end)
				elseif l.t == "SlashArc" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local forwardCF = hrp and hrp.CFrame or targetPart.CFrame
						local w0 = math.max(1.5, ((l.sz and l.sz[1]) or 5.0) * scale)
						local dist = math.max(4.0, ((l.sz and l.sz[2]) or 16.0) * scale)
						local slash = Instance.new("Part")
						slash.Name = "_SkillSlashArc"; slash.Archivable = false
						slash.Shape = Enum.PartType.Cylinder; slash.Material = Enum.Material.Neon; slash.Color = toCol(l.c1)
						slash.Anchored = true; slash.CanCollide = false; slash.CastShadow = false
						slash.Size = Vector3.new(0.28 * scale, w0, w0 * 0.45)
						local startCF = CFrame.new(targetPart.Position + forwardCF.LookVector * 2) * CFrame.lookAt(Vector3.zero, forwardCF.LookVector) * CFrame.Angles(math.rad(15), 0, math.rad(75))
						slash.CFrame = startCF; slash.Parent = tempFolder
						TweenService:Create(slash, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							CFrame = startCF + forwardCF.LookVector * dist,
							Size = Vector3.new(0.08, w0 * 2.2, w0 * 0.8),
							Transparency = 1,
						}):Play()
						task.delay(dur + 0.05, function() if slash and slash.Parent then slash:Destroy() end end)
					end)
				elseif l.t == "Meteor" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 6), 1, 10)
						local mSz = math.max(1.2, ((l.sz and l.sz[1]) or 3.8) * scale)
						local rad = math.max(6.0, ((l.sz and l.sz[2]) or 14.0) * scale)
						local center = targetPart.Position
						for mIdx = 1, cnt do
							task.delay(((mIdx - 1) * 0.12) / ts, function()
								if not tempFolder or not tempFolder.Parent then return end
								local ang = (mIdx / cnt) * math.pi * 2
								local impactPos = Vector3.new(center.X + math.cos(ang) * rad, center.Y - 2.2, center.Z + math.sin(ang) * rad)
								local meteor = Instance.new("Part")
								meteor.Name = "_SkillMeteor"; meteor.Archivable = false; meteor.Shape = Enum.PartType.Ball
								meteor.Material = Enum.Material.CrackedLava; meteor.Color = toCol(l.c1)
								meteor.Size = Vector3.new(mSz, mSz, mSz); meteor.Anchored = true; meteor.CanCollide = false; meteor.CastShadow = false
								meteor.Position = impactPos + Vector3.new(math.cos(ang) * 6, 32 * scale, math.sin(ang) * 6)
								meteor.Parent = tempFolder
								local tw = TweenService:Create(meteor, TweenInfo.new(0.45 / ts, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = impactPos})
								tw:Play()
								tw.Completed:Connect(function()
									if meteor and meteor.Parent then
										TweenService:Create(meteor, TweenInfo.new(0.3 / ts), {Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1}):Play()
										task.delay(0.35 / ts, function() if meteor and meteor.Parent then meteor:Destroy() end end)
									end
								end)
							end)
						end
					end)
				elseif l.t == "NeedleBurst" then
					-- [AAA Brush #1] Razor-sharp pointed WedgePart needles (white-hot + black ink + color)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 26), 8, 40)
						local len = math.max(3.0, ((l.sz and l.sz[2]) or 11.0) * scale)
						local thick = math.clamp(((l.sz and l.sz[1]) or 0.16) * scale, 0.06, 0.48)
						local origin = targetPart.Position
						for i = 1, cnt do
							local dir = Vector3.new(math.random() - 0.5, (math.random() - 0.35) * 0.9, math.random() - 0.5)
							if dir.Magnitude < 0.01 then dir = Vector3.new(0, 1, 0) end
							dir = dir.Unit
							-- WedgePart gives a genuine razor-sharp pointed tip!
							local ndl = Instance.new("WedgePart")
							ndl.Name = "_SakugaNeedle"; ndl.Archivable = false
							local isInk = (i % 3 == 0)
							ndl.Material = isInk and Enum.Material.SmoothPlastic or Enum.Material.Neon
							ndl.Color = (i % 4 == 0) and Color3.fromRGB(255, 255, 255) or (isInk and Color3.fromRGB(10, 8, 16) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)))
							ndl.Anchored = true; ndl.CanCollide = false; ndl.CastShadow = false
							local nLen = len * (0.55 + math.random() * 0.85)
							local roll = math.random() * math.pi * 2
							ndl.Size = Vector3.new(thick * 0.45, thick * 1.6, 0.5)
							local startCF = CFrame.lookAt(origin + dir * 0.6, origin + dir * 10) * CFrame.Angles(0, 0, roll)
							ndl.CFrame = startCF; ndl.Parent = tempFolder
							local endCF = CFrame.lookAt(origin + dir * (nLen * 0.72), origin + dir * (nLen * 2)) * CFrame.Angles(0, 0, roll)
							TweenService:Create(ndl, TweenInfo.new(dur * 0.32, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								Size = Vector3.new(thick * 0.35, thick * 1.4, nLen), CFrame = endCF
							}):Play()
							task.delay(dur * 0.36, function()
								if ndl and ndl.Parent then
									TweenService:Create(ndl, TweenInfo.new(dur * 0.64, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
										Size = Vector3.new(0.02, 0.04, nLen * 1.25), Transparency = 1
									}):Play()
								end
							end)
							task.delay(dur + 0.08, function() if ndl and ndl.Parent then ndl:Destroy() end end)
						end
					end)
				elseif l.t == "InkSlash" then
					-- [AAA Brush #2] Curved 12-segment tapered Sakuga crescent slash (White Core + Color + Black Ink)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local baseCF = (hrp and hrp.CFrame or targetPart.CFrame) * CFrame.Angles(math.rad(tonumber(l.tilt) or 18), 0, math.rad(tonumber(l.spin) or -25))
						local rad = math.max(3.0, ((l.sz and l.sz[2]) or 9.0) * scale)
						local maxW = math.max(0.5, ((l.sz and l.sz[1]) or 1.6) * scale)
						local segs = 12
						local arcSpan = math.rad(210)
						for pass = 1, 3 do
							local col = (pass == 1) and Color3.fromRGB(12, 10, 18) or ((pass == 2) and toCol(l.c1) or Color3.fromRGB(255, 255, 255))
							local wMult = (pass == 1) and 1.35 or ((pass == 2) and 1.0 or 0.42)
							local yOff = (pass == 1) and -0.14 or ((pass == 2) and 0 or 0.12)
							for s = 1, segs do
								local frac = (s - 0.5) / segs
								local taper = math.sin(frac * math.pi)
								local a1 = -arcSpan * 0.5 + ((s - 1) / segs) * arcSpan
								local a2 = -arcSpan * 0.5 + (s / segs) * arcSpan
								local p1 = baseCF * CFrame.new(math.sin(a1) * rad, yOff, -math.cos(a1) * rad)
								local p2 = baseCF * CFrame.new(math.sin(a2) * rad, yOff, -math.cos(a2) * rad)
								local segLen = (p2.Position - p1.Position).Magnitude * 1.15
								local part = Instance.new("Part")
								part.Name = "_SakugaSlashSeg"; part.Archivable = false
								part.Material = (pass == 1) and Enum.Material.SmoothPlastic or Enum.Material.Neon
								part.Color = col; part.Anchored = true; part.CanCollide = false; part.CastShadow = false
								part.Size = Vector3.new(maxW * taper * wMult, 0.12 * scale, segLen)
								part.CFrame = CFrame.lookAt((p1.Position + p2.Position) * 0.5, p2.Position)
								part.Parent = tempFolder
								local expCF = CFrame.lookAt(((p1.Position + p2.Position) * 0.5) + ((p1.Position + p2.Position) * 0.5 - baseCF.Position).Unit * (rad * 0.35), p2.Position)
								TweenService:Create(part, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
									CFrame = expCF, Size = Vector3.new(0.05, 0.05, segLen * 1.3), Transparency = 1
								}):Play()
								task.delay(dur + 0.06, function() if part and part.Parent then part:Destroy() end end)
							end
						end
					end)
				elseif l.t == "MangaText" then
					-- [AAA Brush #3] 3D Floating Anime/Manga Typography (UIStroke Ink + UIGradient Chromatic + Pop-in)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local anchor = Instance.new("Part")
						anchor.Name = "_MangaTextAnchor"; anchor.Archivable = false; anchor.Transparency = 1
						anchor.Anchored = true; anchor.CanCollide = false; anchor.Size = Vector3.new(1, 1, 1)
						anchor.CFrame = targetPart.CFrame * CFrame.new((math.random() - 0.5) * 3, 2.8 * scale, (math.random() - 0.5) * 2)
						anchor.Parent = tempFolder

						local bb = Instance.new("BillboardGui")
						bb.Archivable = false; bb.AlwaysOnTop = true
						local szW = math.clamp(((l.sz and l.sz[1]) or 7.5) * scale, 3, 18)
						bb.Size = UDim2.new(0.5, 0, 0.25, 0)
						bb.Parent = anchor

						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1
						lbl.Text = tostring(l.txt or "斬!!")
						lbl.Font = Enum.Font.GothamBlack; lbl.TextScaled = true
						lbl.TextColor3 = Color3.new(1, 1, 1)
						lbl.Rotation = (math.random() - 0.5) * 22
						lbl.Parent = bb

						local st = Instance.new("UIStroke")
						st.Color = Color3.fromRGB(10, 8, 16); st.Thickness = 4; st.Parent = lbl

						local grad = Instance.new("UIGradient")
						grad.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, toCol(l.c1)),
							ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
							ColorSequenceKeypoint.new(1, toCol(l.c2 or l.c1)),
						})
						grad.Rotation = 90; grad.Parent = lbl

						local popDur = math.max(0.12, dur * 0.28)
						TweenService:Create(bb, TweenInfo.new(popDur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
							Size = UDim2.new(szW, 0, szW * 0.45, 0)
						}):Play()
						TweenService:Create(anchor, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							CFrame = anchor.CFrame + Vector3.new(0, 2.2 * scale, 0)
						}):Play()
						task.delay(dur * 0.55, function()
							if lbl and lbl.Parent then
								TweenService:Create(lbl, TweenInfo.new(dur * 0.45), {TextTransparency = 1}):Play()
								TweenService:Create(st, TweenInfo.new(dur * 0.45), {Transparency = 1}):Play()
							end
						end)
						task.delay(dur + 0.08, function() if anchor and anchor.Parent then anchor:Destroy() end end)
					end)
				elseif l.t == "MagicSeal" then
					-- [AAA Brush #4] Complex 3-Layer Sacred Geometry (12-gon Outer + Interlocking Hexagram Star + Corner Needles)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rad = math.max(3.5, ((l.sz and l.sz[2]) or 9.0) * scale)
						local center = targetPart.Position
						local parts = {}
						-- Layer 1: Outer 12-gon ring
						for i = 1, 12 do
							local bar = Instance.new("Part")
							bar.Name = "_MagicSealOuter"; bar.Archivable = false; bar.Material = Enum.Material.Neon
							bar.Color = (i % 2 == 0) and toCol(l.c1) or Color3.fromRGB(255, 255, 255)
							bar.Anchored = true; bar.CanCollide = false; bar.CastShadow = false; bar.Parent = tempFolder
							table.insert(parts, {p = bar, kind = "poly", sides = 12, r = rad, idx = i, dir = 1.0, phase = 0})
						end
						-- Layer 2: Interlocking Hexagram (2 counter-rotated triangles)
						for tri = 0, 1 do
							for i = 1, 3 do
								local bar = Instance.new("Part")
								bar.Name = "_MagicSealStar"; bar.Archivable = false; bar.Material = Enum.Material.Neon
								bar.Color = (tri == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)
								bar.Anchored = true; bar.CanCollide = false; bar.CastShadow = false; bar.Parent = tempFolder
								table.insert(parts, {p = bar, kind = "poly", sides = 3, r = rad * 0.92, idx = i, dir = -1.5, phase = tri * (math.pi / 3)})
							end
						end
						-- Layer 3: Inner Diamond + 6 Sharp Radial Wedge Spikes
						for i = 1, 6 do
							local sp = Instance.new("WedgePart")
							sp.Name = "_MagicSealSpike"; sp.Archivable = false; sp.Material = Enum.Material.Neon
							sp.Color = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c1)
							sp.Size = Vector3.new(0.14 * scale, 0.35 * scale, rad * 0.35)
							sp.Anchored = true; sp.CanCollide = false; sp.CastShadow = false; sp.Parent = tempFolder
							table.insert(parts, {p = sp, kind = "spike", sides = 6, r = rad * 1.08, idx = i, dir = 1.0, phase = 0})
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								local scA = 1 - (1 - math.min(1, a * 3.5)) ^ 3
								for _, item in ipairs(parts) do
									if item.p and item.p.Parent then
										local ang = (item.idx / item.sides) * math.pi * 2 + item.phase + a * math.pi * 1.8 * item.dir
										if item.kind == "poly" then
											local nextAng = ((item.idx + 1) / item.sides) * math.pi * 2 + item.phase + a * math.pi * 1.8 * item.dir
											local r = item.r * scA
											local p1 = center + Vector3.new(math.cos(ang) * r, -1.5, math.sin(ang) * r)
											local p2 = center + Vector3.new(math.cos(nextAng) * r, -1.5, math.sin(nextAng) * r)
											item.p.Size = Vector3.new(0.14 * scale, 0.14 * scale, (p2 - p1).Magnitude * 1.04)
											item.p.CFrame = CFrame.lookAt((p1 + p2) * 0.5, p2)
										else
											local r = item.r * scA
											local pos = center + Vector3.new(math.cos(ang) * r, -1.5, math.sin(ang) * r)
											item.p.CFrame = CFrame.lookAt(pos, center + Vector3.new(math.cos(ang) * (r + 5), -1.5, math.sin(ang) * (r + 5)))
										end
										item.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, item in ipairs(parts) do if item.p and item.p.Parent then item.p:Destroy() end end
						end)
					end)
				elseif l.t == "Lightning" then
					-- [AAA Brush #5] Procedural Fractal Zig-Zag Lightning Bolts
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local branches = math.clamp(math.floor(l.emit or l.em or 4), 1, 8)
						local reach = math.max(4.0, ((l.sz and l.sz[2]) or 12.0) * scale)
						local origin = targetPart.Position
						for b = 1, branches do
							local dir = Vector3.new(math.random() - 0.5, (math.random() - 0.3) * 0.8, math.random() - 0.5)
							dir = (dir.Magnitude > 0.05) and dir.Unit or Vector3.new(1, 0, 0)
							local prevPt = origin
							local steps = 6
							for s = 1, steps do
								local jitter = Vector3.new((math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2) * scale
								local nextPt = origin + dir * (reach * (s / steps)) + ((s < steps) and jitter or Vector3.zero)
								local seg = Instance.new("Part")
								seg.Name = "_SakugaBolt"; seg.Archivable = false; seg.Material = Enum.Material.Neon
								seg.Color = (s % 2 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c1)
								seg.Anchored = true; seg.CanCollide = false; seg.CastShadow = false
								local dLen = (nextPt - prevPt).Magnitude
								seg.Size = Vector3.new(0.18 * scale, 0.18 * scale, dLen)
								seg.CFrame = CFrame.lookAt((prevPt + nextPt) * 0.5, nextPt)
								seg.Parent = tempFolder
								TweenService:Create(seg, TweenInfo.new(dur * 0.65, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
									Size = Vector3.new(0.03, 0.03, dLen), Transparency = 1
								}):Play()
								task.delay(dur * 0.7, function() if seg and seg.Parent then seg:Destroy() end end)
								prevPt = nextPt
							end
						end
					end)
				elseif l.t == "ImpactFrame" then
					-- [AAA Brush #6] 0.07s Anime Impact Frame Highlight Flash on Rig
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						if not rigModel then return end
						local hl = Instance.new("Highlight")
						hl.Name = "_SakugaImpactFrame"; hl.Archivable = false
						hl.FillColor = Color3.fromRGB(255, 255, 255); hl.FillTransparency = 0.05
						hl.OutlineColor = toCol(l.c1); hl.OutlineTransparency = 0
						hl.Parent = rigModel
						task.delay(0.05, function()
							if hl and hl.Parent then
								hl.FillColor = Color3.fromRGB(10, 8, 16)
								hl.OutlineColor = toCol(l.c2 or {255, 255, 255})
							end
						end)
						task.delay(0.11, function() if hl and hl.Parent then hl:Destroy() end end)
					end)
				elseif l.t == "Afterimage" then
					-- [AAA Brush #7] Sandevistan Chromatic Ghost Clones
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						if not rigModel then return end
						local c1, c2 = toCol(l.c1), toCol(l.c2 or l.c1)
						for g = 1, 3 do
							task.delay((g - 1) * 0.06 / ts, function()
								if not rigModel or not rigModel.Parent or not tempFolder.Parent then return end
								local col = c1:Lerp(c2, (g - 1) / 2)
								for _, bp in ipairs(rigModel:GetChildren()) do
									if bp:IsA("BasePart") and bp.Name ~= "HumanoidRootPart" then
										local ghost = Instance.new("Part")
										ghost.Name = "_SandevistanGhost"; ghost.Archivable = false
										ghost.Size = bp.Size; ghost.CFrame = bp.CFrame
										ghost.Material = Enum.Material.Neon; ghost.Color = col; ghost.Transparency = 0.45
										ghost.Anchored = true; ghost.CanCollide = false; ghost.CastShadow = false
										ghost.Parent = tempFolder
										TweenService:Create(ghost, TweenInfo.new(dur * 0.8), {Transparency = 1}):Play()
										task.delay(dur * 0.85, function() if ghost and ghost.Parent then ghost:Destroy() end end)
									end
								end
							end)
						end
					end)
				elseif l.t == "PhantomBlades" then
					-- [AAA Brush #8] Floating Energy Sword Array launching forward
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local baseCF = hrp and hrp.CFrame or targetPart.CFrame
						local cnt = math.clamp(math.floor(l.emit or l.em or 6), 3, 12)
						local dist = math.max(10, ((l.sz and l.sz[2]) or 20) * scale)
						for i = 1, cnt do
							local ang = ((i - (cnt + 1) * 0.5) / math.max(1, cnt)) * math.rad(130)
							local spawnCF = baseCF * CFrame.new(math.sin(ang) * 4.5 * scale, 2.2 * scale + math.cos(ang) * 2.5 * scale, 2.0)
							local blade = Instance.new("WedgePart")
							blade.Name = "_PhantomBlade"; blade.Archivable = false; blade.Material = Enum.Material.Neon
							blade.Color = (i % 2 == 0) and toCol(l.c2 or {255, 255, 255}) or toCol(l.c1)
							blade.Size = Vector3.new(0.22 * scale, 0.65 * scale, 4.2 * scale)
							blade.Anchored = true; blade.CanCollide = false; blade.CastShadow = false
							blade.CFrame = spawnCF; blade.Parent = tempFolder
							task.delay((0.12 + (i - 1) * 0.04) / ts, function()
								if blade and blade.Parent then
									TweenService:Create(blade, TweenInfo.new(dur * 0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
										CFrame = spawnCF + baseCF.LookVector * dist, Transparency = 1
									}):Play()
								end
							end)
							task.delay(dur + 0.35, function() if blade and blade.Parent then blade:Destroy() end end)
						end
					end)
				elseif l.t == "VoidTear" then
					-- [AAA Brush #9] Dimensional Black-White Rift slicing open in midair
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local baseCF = (hrp and hrp.CFrame or targetPart.CFrame) * CFrame.new(0, 1.5, -5 * scale) * CFrame.Angles(0, 0, math.rad(28))
						local len = math.max(6, ((l.sz and l.sz[2]) or 14) * scale)
						local rim = Instance.new("Part")
						rim.Name = "_VoidTearRim"; rim.Archivable = false; rim.Material = Enum.Material.Neon
						rim.Color = toCol(l.c1); rim.Anchored = true; rim.CanCollide = false; rim.CastShadow = false
						rim.Size = Vector3.new(0.1, 0.1, len); rim.CFrame = baseCF; rim.Parent = tempFolder
						local core = Instance.new("Part")
						core.Name = "_VoidTearCore"; core.Archivable = false; core.Material = Enum.Material.SmoothPlastic
						core.Color = Color3.fromRGB(8, 6, 14); core.Anchored = true; core.CanCollide = false; core.CastShadow = false
						core.Size = Vector3.new(0.15, 0.05, len * 0.96); core.CFrame = baseCF; core.Parent = tempFolder
						TweenService:Create(rim, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(0.25, 1.8 * scale, len)}):Play()
						TweenService:Create(core, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(0.32, 1.2 * scale, len * 0.94)}):Play()
						task.delay(dur * 0.65, function()
							if rim and rim.Parent then TweenService:Create(rim, TweenInfo.new(dur * 0.35), {Size = Vector3.new(0.05, 0.02, len), Transparency = 1}):Play() end
							if core and core.Parent then TweenService:Create(core, TweenInfo.new(dur * 0.35), {Size = Vector3.new(0.05, 0.01, len), Transparency = 1}):Play() end
						end)
						task.delay(dur + 0.08, function()
							if rim and rim.Parent then rim:Destroy() end
							if core and core.Parent then core:Destroy() end
						end)
					end)
				elseif l.t == "Equalizer" then
					-- [AAA Brush #10] 3D BPM Equalizer Soundwave Ring
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local bars = 16
						local rad = math.max(3.5, ((l.sz and l.sz[2]) or 7.5) * scale)
						local c1, c2 = toCol(l.c1), toCol(l.c2 or l.c1)
						local center = targetPart.Position
						local list = {}
						for i = 1, bars do
							local b = Instance.new("Part")
							b.Name = "_EqBar"; b.Archivable = false; b.Material = Enum.Material.Neon
							b.Color = c1:Lerp(c2, i / bars); b.Anchored = true; b.CanCollide = false; b.CastShadow = false
							b.Size = Vector3.new(0.35 * scale, 1.0, 0.35 * scale); b.Parent = tempFolder
							table.insert(list, b)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, b in ipairs(list) do
									if b and b.Parent then
										local ang = (i / bars) * math.pi * 2 + a * 2.5
										local h = (1.0 + math.abs(math.sin(a * 14 + i * 0.9)) * 4.5) * scale * (1 - a * 0.5)
										b.Size = Vector3.new(0.35 * scale, h, 0.35 * scale)
										b.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * rad, -2 + h * 0.5, math.sin(ang) * rad))
										b.Transparency = (a > 0.7) and ((a - 0.7) / 0.3) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, b in ipairs(list) do if b and b.Parent then b:Destroy() end end
						end)
					end)
				elseif l.t == "HelixRibbon" then
					-- [AAA #11] Dual Counter-Rotating DNA Helix Spirals
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rad = math.max(2.0, ((l.sz and l.sz[2]) or 4.5) * scale)
						local hMax = math.max(6.0, ((l.sz and l.sz[1]) or 10.0) * scale)
						local center = targetPart.Position
						local dots = {}
						for s = 1, 2 do
							for i = 1, 10 do
								local p = Instance.new("Part")
								p.Name = "_HelixNode"; p.Archivable = false; p.Shape = Enum.PartType.Ball; p.Material = Enum.Material.Neon
								p.Color = (s == 1) and toCol(l.c1) or toCol(l.c2 or {255, 255, 255})
								p.Size = Vector3.new(0.42 * scale, 0.42 * scale, 0.42 * scale)
								p.Anchored = true; p.CanCollide = false; p.CastShadow = false; p.Parent = tempFolder
								table.insert(dots, {p = p, s = s, i = i})
							end
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for _, d in ipairs(dots) do
									if d.p and d.p.Parent then
										local phase = (d.i / 10) * math.pi * 2 + a * 8 + (d.s == 2 and math.pi or 0)
										local y = -2 + (d.i / 10) * hMax * math.min(1, a * 2.5)
										local r = rad * (1 - (d.i / 14) * 0.4)
										d.p.CFrame = CFrame.new(center + Vector3.new(math.cos(phase) * r, y, math.sin(phase) * r))
										d.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, d in ipairs(dots) do if d.p and d.p.Parent then d.p:Destroy() end end
						end)
					end)
				elseif l.t == "HollowRing" then
					-- [AAA #12] Complex 3-Layer Orbital Ring (Outer Ink+Neon + Tilted Counter-Ring + 10 Razor Spikes!)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local segs = 16; local r0 = math.max(1.2, ((l.sz and l.sz[1]) or 2.0) * scale)
						local r1 = math.max(5.0, ((l.sz and l.sz[2]) or 13.0) * scale)
						local center = targetPart.Position; local items = {}
						for layerIdx = 1, 2 do
							local tiltCF = (layerIdx == 1) and CFrame.identity or CFrame.Angles(math.rad(28), 0, math.rad(-22))
							for i = 1, segs do
								local b = Instance.new("WedgePart")
								b.Name = "_HollowRingSeg"; b.Archivable = false
								local isInk = (layerIdx == 1 and i % 4 == 0)
								b.Material = isInk and Enum.Material.SmoothPlastic or Enum.Material.Neon
								b.Color = isInk and Color3.fromRGB(10, 8, 16) or ((layerIdx == 2) and Color3.fromRGB(255, 255, 255) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)))
								b.Anchored = true; b.CanCollide = false; b.CastShadow = false; b.Parent = tempFolder
								table.insert(items, {p = b, kind = "seg", i = i, mult = (layerIdx == 1) and 1.0 or 0.72, dir = (layerIdx == 1) and 1.5 or -2.6, tilt = tiltCF})
							end
						end
						for i = 1, 10 do
							local sp = Instance.new("WedgePart")
							sp.Name = "_RingSpike"; sp.Archivable = false; sp.Material = Enum.Material.Neon
							sp.Color = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c1)
							sp.Anchored = true; sp.CanCollide = false; sp.CastShadow = false; sp.Parent = tempFolder
							table.insert(items, {p = sp, kind = "spike", i = i, mult = 1.08, dir = 1.5, tilt = CFrame.identity})
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local rawA = (os.clock() - t0) / dur
								local a = 1 - (1 - rawA) ^ 3
								local rBase = r0 + (r1 - r0) * a
								for _, it in ipairs(items) do
									if it.p and it.p.Parent then
										local r = rBase * it.mult
										if it.kind == "seg" then
											local a1 = (it.i / segs) * math.pi * 2 + rawA * it.dir * 2
											local a2 = ((it.i + 1) / segs) * math.pi * 2 + rawA * it.dir * 2
											local p1 = center + (it.tilt * Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r))
											local p2 = center + (it.tilt * Vector3.new(math.cos(a2) * r, 0, math.sin(a2) * r))
											it.p.Size = Vector3.new(0.16 * scale * (1 - rawA * 0.65), 0.35 * scale * (1 - rawA * 0.65), (p2 - p1).Magnitude * 1.18)
											it.p.CFrame = CFrame.lookAt((p1 + p2) * 0.5, p2)
										else
											local ang = (it.i / 10) * math.pi * 2 + rawA * 3
											local dirV = Vector3.new(math.cos(ang), 0, math.sin(ang))
											it.p.Size = Vector3.new(0.12 * scale, 0.3 * scale, 2.2 * scale * (1 - rawA * 0.5))
											it.p.CFrame = CFrame.lookAt(center + dirV * r, center + dirV * (r + 5))
										end
										it.p.Transparency = rawA * rawA
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, it in ipairs(items) do if it.p and it.p.Parent then it.p:Destroy() end end
						end)
					end)
				elseif l.t == "InkSplatter" then
					-- [AAA #13] High-Speed Ink Droplets with Gravity Arc
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 18), 6, 28)
						local origin = targetPart.Position; local drops = {}
						for i = 1, cnt do
							local d = Instance.new("Part")
							d.Name = "_InkDrop"; d.Archivable = false; d.Shape = Enum.PartType.Ball
							d.Material = (i % 3 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic
							d.Color = (i % 3 == 0) and toCol(l.c1) or Color3.fromRGB(10, 8, 16)
							local s = (0.25 + math.random() * 0.45) * scale
							d.Size = Vector3.new(s, s, s * 1.8); d.Anchored = true; d.CanCollide = false; d.CastShadow = false
							d.Position = origin; d.Parent = tempFolder
							local vel = Vector3.new((math.random() - 0.5) * 32, 8 + math.random() * 18, (math.random() - 0.5) * 32) * scale
							table.insert(drops, {p = d, pos = origin, vel = vel})
						end
						local t0 = os.clock(); local last = t0
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local now = os.clock(); local dt = now - last; last = now
								local a = (now - t0) / dur
								for _, item in ipairs(drops) do
									if item.p and item.p.Parent then
										item.vel = item.vel * math.max(0.85, 1 - dt * 2.5) + Vector3.new(0, -45 * dt, 0)
										item.pos += item.vel * dt
										item.p.CFrame = CFrame.lookAt(item.pos, item.pos + item.vel)
										item.p.Transparency = (a > 0.6) and ((a - 0.6) / 0.4) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, item in ipairs(drops) do if item.p and item.p.Parent then item.p:Destroy() end end
						end)
					end)
				elseif l.t == "PrismShards" then
					-- [AAA #14] Dimensional Glass/Neon Spinning Crystal Shards
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 14), 6, 24)
						local dist = math.max(5.0, ((l.sz and l.sz[2]) or 10.0) * scale)
						local origin = targetPart.Position
						for i = 1, cnt do
							local sh = Instance.new("WedgePart")
							sh.Name = "_PrismShard"; sh.Archivable = false
							sh.Material = (i % 2 == 0) and Enum.Material.Glass or Enum.Material.Neon
							sh.Color = (i % 3 == 0) and Color3.fromRGB(255, 255, 255) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1))
							sh.Size = Vector3.new(0.12 * scale, (0.7 + math.random() * 1.1) * scale, (0.9 + math.random() * 1.3) * scale)
							sh.Anchored = true; sh.CanCollide = false; sh.CastShadow = false; sh.Transparency = 0.2
							sh.CFrame = CFrame.new(origin) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
							sh.Parent = tempFolder
							local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
							dir = (dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 1, 0)
							TweenService:Create(sh, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								CFrame = CFrame.new(origin + dir * dist) * CFrame.Angles(math.random() * 10, math.random() * 10, math.random() * 10),
								Transparency = 1
							}):Play()
							task.delay(dur + 0.06, function() if sh and sh.Parent then sh:Destroy() end end)
						end
					end)
				elseif l.t == "Crater3D" then
					-- [AAA #15] REAL 3-Beat Ground Detonation (Core Flash + Ballistic Flying Rocks + Fire/Smoke Plume + Crater Rim!)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rad = math.max(4.0, ((l.sz and l.sz[2]) or 8.5) * scale)
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local basePos = Vector3.new(targetPart.Position.X, (hrp and hrp.Position.Y or targetPart.Position.Y) - 2.6, targetPart.Position.Z)

						-- Beat 1: Instant White-Hot Detonation Flash + Light
						local flash = Instance.new("Part")
						flash.Name = "_BlastCore"; flash.Archivable = false; flash.Shape = Enum.PartType.Ball
						flash.Material = Enum.Material.Neon; flash.Color = Color3.fromRGB(255, 255, 255)
						flash.Anchored = true; flash.CanCollide = false; flash.CastShadow = false
						flash.Size = Vector3.new(1.5, 1.5, 1.5); flash.Position = basePos + Vector3.new(0, 1.2, 0); flash.Parent = tempFolder
						local pl = Instance.new("PointLight", flash); pl.Color = toCol(l.c1); pl.Brightness = 10; pl.Range = rad * 3.5

						local fireBall = Instance.new("Part")
						fireBall.Name = "_BlastFire"; fireBall.Archivable = false; fireBall.Shape = Enum.PartType.Ball
						fireBall.Material = Enum.Material.Neon; fireBall.Color = toCol(l.c1); fireBall.Transparency = 0.15
						fireBall.Anchored = true; fireBall.CanCollide = false; fireBall.CastShadow = false
						fireBall.Size = Vector3.new(2, 2, 2); fireBall.Position = flash.Position; fireBall.Parent = tempFolder

						TweenService:Create(flash, TweenInfo.new(0.16 / ts, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = Vector3.new(rad * 1.4, rad * 1.4, rad * 1.4), Transparency = 1
						}):Play()
						TweenService:Create(fireBall, TweenInfo.new(math.max(0.28, dur * 0.55), Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = Vector3.new(rad * 2.1, rad * 1.8, rad * 2.1), Transparency = 1
						}):Play()

						-- Rising Fire + Dark Smoke Plume
						local smokeHost = Instance.new("Part")
						smokeHost.Name = "_BlastPlume"; smokeHost.Archivable = false; smokeHost.Transparency = 1
						smokeHost.Size = Vector3.new(rad * 0.8, 0.5, rad * 0.8); smokeHost.Position = basePos + Vector3.new(0, 0.5, 0)
						smokeHost.Anchored = true; smokeHost.CanCollide = false; smokeHost.Parent = tempFolder
						local firePe = Instance.new("ParticleEmitter", smokeHost)
						firePe.Texture = "rbxasset://textures/particles/fire_main.dds"
						firePe.Color = ColorSequence.new(Color3.fromRGB(255, 250, 200), toCol(l.c1))
						firePe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2.2 * scale), NumberSequenceKeypoint.new(1, 0)})
						firePe.Speed = NumberRange.new(14 * scale, 32 * scale); firePe.Lifetime = NumberRange.new(0.3, 0.65)
						firePe.SpreadAngle = Vector2.new(75, 75); firePe.LightEmission = 1; firePe.Drag = 3; firePe.Rate = 0
						local smokePe = Instance.new("ParticleEmitter", smokeHost)
						smokePe.Texture = "rbxasset://textures/particles/smoke_main.dds"
						smokePe.Color = ColorSequence.new(Color3.fromRGB(24, 20, 28), Color3.fromRGB(45, 40, 50))
						smokePe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2.8 * scale), NumberSequenceKeypoint.new(1, 7.5 * scale)})
						smokePe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1)})
						smokePe.Speed = NumberRange.new(10 * scale, 24 * scale); smokePe.Lifetime = NumberRange.new(0.55, 1.1)
						smokePe.SpreadAngle = Vector2.new(85, 85); smokePe.LightEmission = 0; smokePe.Drag = 2.5; smokePe.Rate = 0
						firePe:Emit(28); smokePe:Emit(22)

						-- Beat 2: 12 Ballistic Flying Rock Chunks with Real Gravity Arc!
						local chunks = {}
						for i = 1, 12 do
							local rk = Instance.new("Part")
							rk.Name = "_BlastRock"; rk.Archivable = false; rk.Material = Enum.Material.Slate
							rk.Color = (i % 3 == 0) and toCol(l.c1) or Color3.fromRGB(64, 56, 62)
							local sz = (0.55 + math.random() * 0.95) * scale
							rk.Size = Vector3.new(sz, sz * 0.75, sz * 1.1)
							rk.Anchored = true; rk.CanCollide = false; rk.CastShadow = false
							rk.Position = basePos + Vector3.new(0, 0.8, 0); rk.Parent = tempFolder
							local ang = (i / 12) * math.pi * 2 + (math.random() - 0.5) * 0.4
							local spd = (14 + math.random() * 20) * scale
							local vel = Vector3.new(math.cos(ang) * spd, (18 + math.random() * 22) * scale, math.sin(ang) * spd)
							table.insert(chunks, {p = rk, pos = rk.Position, vel = vel, rot = Vector3.new(math.random()*10, math.random()*10, math.random()*10)})
						end
						local t0 = os.clock(); local last = t0; local flyDur = math.max(0.7, dur * 1.15)
						task.spawn(function()
							while os.clock() - t0 < flyDur and tempFolder.Parent do
								local now = os.clock(); local dt = now - last; last = now
								local a = (now - t0) / flyDur
								for _, c in ipairs(chunks) do
									if c.p and c.p.Parent then
										c.vel += Vector3.new(0, -60 * dt, 0)
										c.pos += c.vel * dt
										if c.pos.Y < basePos.Y then
											c.pos = Vector3.new(c.pos.X, basePos.Y, c.pos.Z)
											c.vel = Vector3.new(c.vel.X * 0.55, math.abs(c.vel.Y) * 0.35, c.vel.Z * 0.55)
										end
										c.p.CFrame = CFrame.new(c.pos) * CFrame.Angles(c.rot.X * a * 3, c.rot.Y * a * 3, c.rot.Z * a * 3)
										c.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, c in ipairs(chunks) do if c.p and c.p.Parent then c.p:Destroy() end end
						end)

						-- Beat 3: Crater Rim Slabs slamming up then sinking smoothly
						for i = 1, 8 do
							local ang = (i / 8) * math.pi * 2
							local pos = basePos + Vector3.new(math.cos(ang) * rad, -1.2, math.sin(ang) * rad)
							local slab = Instance.new("Part")
							slab.Name = "_CraterSlab"; slab.Archivable = false; slab.Material = Enum.Material.Slate
							slab.Color = Color3.fromRGB(58, 52, 62)
							slab.Size = Vector3.new(2.0 * scale, 1.2 * scale, 1.6 * scale)
							slab.Anchored = true; slab.CanCollide = false; slab.CastShadow = false
							local upCF = CFrame.lookAt(pos + Vector3.new(0, 1.3 * scale, 0), basePos + Vector3.new(0, 4, 0))
							slab.CFrame = CFrame.new(pos); slab.Parent = tempFolder
							TweenService:Create(slab, TweenInfo.new(0.12 / ts, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {CFrame = upCF}):Play()
							task.delay(flyDur * 0.7, function()
								if slab and slab.Parent then
									TweenService:Create(slab, TweenInfo.new(flyDur * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
										CFrame = CFrame.new(pos - Vector3.new(0, 1.6, 0)), Transparency = 1
									}):Play()
								end
							end)
							task.delay(flyDur + 0.15, function() if slab and slab.Parent then slab:Destroy() end end)
						end
						task.delay(flyDur + 0.35, function()
							if flash and flash.Parent then flash:Destroy() end
							if fireBall and fireBall.Parent then fireBall:Destroy() end
							if smokeHost and smokeHost.Parent then smokeHost:Destroy() end
						end)
					end)
				elseif l.t == "DomainDome" then
					-- [AAA #16] Expanding 3D Domain Expansion Sphere
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rad = math.max(8, ((l.sz and l.sz[2]) or 22) * scale)
						local dome = Instance.new("Part")
						dome.Name = "_DomainDome"; dome.Archivable = false; dome.Shape = Enum.PartType.Ball
						dome.Material = Enum.Material.ForceField; dome.Color = toCol(l.c1)
						dome.Anchored = true; dome.CanCollide = false; dome.CastShadow = false; dome.Transparency = 0.25
						dome.Size = Vector3.new(2, 2, 2); dome.Position = targetPart.Position; dome.Parent = tempFolder
						TweenService:Create(dome, TweenInfo.new(dur * 0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Size = Vector3.new(rad, rad, rad)}):Play()
						task.delay(dur * 0.65, function()
							if dome and dome.Parent then TweenService:Create(dome, TweenInfo.new(dur * 0.35), {Transparency = 1}):Play() end
						end)
						task.delay(dur + 0.08, function() if dome and dome.Parent then dome:Destroy() end end)
					end)
				elseif l.t == "SpeedlineCone" then
					-- [AAA #17] 18 Anime Speedlines converging in a 3D Cone
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local origin = targetPart.Position
						for i = 1, 18 do
							local ang = (i / 18) * math.pi * 2
							local rOut = (8 + math.random() * 6) * scale
							local startPos = origin + Vector3.new(math.cos(ang) * rOut, (math.random() - 0.3) * 8 * scale, math.sin(ang) * rOut)
							local ln = Instance.new("Part")
							ln.Name = "_Speedline"; ln.Archivable = false; ln.Material = Enum.Material.Neon
							ln.Color = (i % 3 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c1)
							ln.Anchored = true; ln.CanCollide = false; ln.CastShadow = false
							ln.Size = Vector3.new(0.08 * scale, 0.08 * scale, 4.5 * scale)
							ln.CFrame = CFrame.lookAt(startPos, origin); ln.Parent = tempFolder
							TweenService:Create(ln, TweenInfo.new(dur * 0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								CFrame = CFrame.lookAt(origin + (startPos - origin).Unit * 1.5, origin), Transparency = 1
							}):Play()
							task.delay(dur * 0.6, function() if ln and ln.Parent then ln:Destroy() end end)
						end
					end)
				elseif l.t == "EnergyChains" then
					-- [AAA #18] Whipping Sine-Wave Energy Chains
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local baseCF = hrp and hrp.CFrame or targetPart.CFrame
						local links = 14; local len = math.max(8, ((l.sz and l.sz[2]) or 16) * scale); local parts = {}
						for i = 1, links do
							local lk = Instance.new("Part")
							lk.Name = "_ChainLink"; lk.Archivable = false; lk.Material = Enum.Material.Neon
							lk.Color = (i % 2 == 0) and toCol(l.c2 or {255, 255, 255}) or toCol(l.c1)
							lk.Size = Vector3.new(0.28 * scale, 0.55 * scale, (len / links) * 1.1)
							lk.Anchored = true; lk.CanCollide = false; lk.CastShadow = false; lk.Parent = tempFolder
							table.insert(parts, lk)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								local ext = math.min(1, a * 3)
								for i, lk in ipairs(parts) do
									if lk and lk.Parent then
										local frac = i / links
										local waveX = math.sin(frac * 8 - a * 18) * 1.8 * scale * frac
										local waveY = math.cos(frac * 6 - a * 14) * 1.0 * scale * frac
										lk.CFrame = baseCF * CFrame.new(waveX, waveY, -frac * len * ext) * CFrame.Angles(0, 0, i * 0.8)
										lk.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, lk in ipairs(parts) do if lk and lk.Parent then lk:Destroy() end end
						end)
					end)
				elseif l.t == "PetalSwarm" then
					-- [AAA #19] Swirling 3D Sakura Petals / Cyber Glitch Swarm
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = 20; local rad = math.max(4, ((l.sz and l.sz[2]) or 8) * scale)
						local center = targetPart.Position; local list = {}
						for i = 1, cnt do
							local pt = Instance.new("Part")
							pt.Name = "_Petal"; pt.Archivable = false; pt.Material = Enum.Material.Neon
							pt.Color = (i % 3 == 0) and Color3.fromRGB(255, 255, 255) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1))
							pt.Size = Vector3.new(0.45 * scale, 0.06 * scale, 0.65 * scale)
							pt.Anchored = true; pt.CanCollide = false; pt.CastShadow = false; pt.Parent = tempFolder
							table.insert(list, {p = pt, ang = math.random() * 6.28, r = (0.35 + math.random() * 0.75) * rad, y0 = (math.random() - 0.4) * 5})
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, item in ipairs(list) do
									if item.p and item.p.Parent then
										local ang = item.ang + a * 5
										item.p.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * item.r, item.y0 + a * 4 * scale, math.sin(ang) * item.r)) * CFrame.Angles(a * 6 + i, a * 8, i)
										item.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, item in ipairs(list) do if item.p and item.p.Parent then item.p:Destroy() end end
						end)
					end)
				elseif l.t == "WireframeCubes" then
					-- [AAA #20] Floating Dimensional Neon Wireframe Cubes (SelectionBox)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local origin = targetPart.Position
						for i = 1, 8 do
							local cb = Instance.new("Part")
							cb.Name = "_WireCube"; cb.Archivable = false; cb.Transparency = 0.78
							cb.Material = Enum.Material.Neon; cb.Color = toCol(l.c1)
							local sz = (1.2 + math.random() * 1.4) * scale
							cb.Size = Vector3.new(sz, sz, sz); cb.Anchored = true; cb.CanCollide = false; cb.CastShadow = false
							cb.CFrame = CFrame.new(origin) * CFrame.Angles(i, i, 0); cb.Parent = tempFolder
							local sb = Instance.new("SelectionBox")
							sb.Adornee = cb; sb.Color3 = (i % 2 == 0) and toCol(l.c2 or {255, 255, 255}) or toCol(l.c1)
							sb.LineThickness = 0.06; sb.Parent = cb
							local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
							dir = (dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 1, 0)
							TweenService:Create(cb, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								CFrame = CFrame.new(origin + dir * (7 * scale)) * CFrame.Angles(6, 5, 4), Transparency = 1
							}):Play()
							task.delay(dur + 0.06, function() if cb and cb.Parent then cb:Destroy() end end)
						end
					end)
				elseif l.t == "DragonWave" then
					-- [AAA #21] Coiling Serpentine Plasma/Water Dragon Wave
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						local baseCF = hrp and hrp.CFrame or targetPart.CFrame
						local nodes = 12; local dist = math.max(12, ((l.sz and l.sz[2]) or 22) * scale); local segs = {}
						for i = 1, nodes do
							local s = Instance.new("Part")
							s.Name = "_DragonSeg"; s.Archivable = false; s.Shape = Enum.PartType.Ball; s.Material = Enum.Material.Neon
							s.Color = (i == 1) and Color3.fromRGB(255, 255, 255) or toCol(l.c1):Lerp(toCol(l.c2 or l.c1), i / nodes)
							local sz = (2.2 - (i / nodes) * 1.4) * scale
							s.Size = Vector3.new(sz, sz, sz); s.Anchored = true; s.CanCollide = false; s.CastShadow = false; s.Parent = tempFolder
							table.insert(segs, s)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, s in ipairs(segs) do
									if s and s.Parent then
										local prog = math.max(0, a * 1.25 - (i - 1) * 0.05)
										local z = -prog * dist
										local x = math.sin(prog * 10) * 2.6 * scale
										local y = math.cos(prog * 8) * 1.8 * scale + 1.2
										s.CFrame = baseCF * CFrame.new(x, y, z)
										s.Transparency = (a > 0.7) and ((a - 0.7) / 0.3) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, s in ipairs(segs) do if s and s.Parent then s:Destroy() end end
						end)
					end)
				elseif l.t == "LaserGrid" then
					-- [AAA #22] Vergil Judgement Cut End — 14 Criss-Crossing Razor Laser Cuts
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position; local span = math.max(10, ((l.sz and l.sz[2]) or 18) * scale)
						for i = 1, 14 do
							task.delay((i - 1) * 0.02 / ts, function()
								if not tempFolder.Parent then return end
								local cut = Instance.new("Part")
								cut.Name = "_JudgementCut"; cut.Archivable = false; cut.Material = Enum.Material.Neon
								cut.Color = (i % 3 == 0) and Color3.fromRGB(255, 255, 255) or ((i % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1))
								cut.Anchored = true; cut.CanCollide = false; cut.CastShadow = false
								local off = Vector3.new((math.random() - 0.5) * span * 0.6, (math.random() - 0.2) * span * 0.45, (math.random() - 0.5) * span * 0.6)
								cut.Size = Vector3.new(0.12 * scale, 0.12 * scale, span * 1.2)
								cut.CFrame = CFrame.new(center + off) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
								cut.Parent = tempFolder
								TweenService:Create(cut, TweenInfo.new(dur * 0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
									Size = Vector3.new(0.45 * scale, 0.04, span * 1.5), Transparency = 1
								}):Play()
								task.delay(dur * 0.6, function() if cut and cut.Parent then cut:Destroy() end end)
							end)
						end
					end)
				elseif l.t == "ClockGear" then
					-- [AAA #23] Giant 3D Time-Stop Rotating Clock Gears
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rad = math.max(4, ((l.sz and l.sz[2]) or 8) * scale)
						local center = targetPart.Position + Vector3.new(0, 3 * scale, 0)
						local teeth = 12; local parts = {}
						for i = 1, teeth do
							local t = Instance.new("Part")
							t.Name = "_ClockTooth"; t.Archivable = false; t.Material = Enum.Material.Neon
							t.Color = (i % 2 == 0) and toCol(l.c1) or toCol(l.c2 or {255, 225, 110})
							t.Size = Vector3.new(0.55 * scale, 1.1 * scale, 0.35 * scale)
							t.Anchored = true; t.CanCollide = false; t.CastShadow = false; t.Parent = tempFolder
							table.insert(parts, t)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, t in ipairs(parts) do
									if t and t.Parent then
										local ang = (i / teeth) * math.pi * 2 + a * math.pi * 1.5
										t.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * rad, math.sin(ang) * rad, 0)) * CFrame.Angles(0, 0, ang)
										t.Transparency = (a > 0.7) and ((a - 0.7) / 0.3) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, t in ipairs(parts) do if t and t.Parent then t:Destroy() end end
						end)
					end)
				elseif l.t == "RuneOrbit" then
					-- [AAA #24] Floating 3D Kanji/Rune Halos orbiting the caster
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local glyphs = {"火", "雷", "空", "滅", "極", "斬"}
						local rad = math.max(3.5, ((l.sz and l.sz[2]) or 5.5) * scale)
						local center = targetPart.Position; local nodes = {}
						for i, g in ipairs(glyphs) do
							local p = Instance.new("Part")
							p.Name = "_RuneNode"; p.Archivable = false; p.Transparency = 1
							p.Size = Vector3.new(1, 1, 1); p.Anchored = true; p.CanCollide = false; p.Parent = tempFolder
							local bb = Instance.new("BillboardGui"); bb.Archivable = false; bb.AlwaysOnTop = true
							bb.Size = UDim2.new(2.2 * scale, 0, 2.2 * scale, 0); bb.Parent = p
							local lb = Instance.new("TextLabel"); lb.Size = UDim2.new(1, 0, 1, 0); lb.BackgroundTransparency = 1
							lb.Text = g; lb.Font = Enum.Font.GothamBlack; lb.TextScaled = true
							lb.TextColor3 = (i % 2 == 0) and toCol(l.c2 or {255, 255, 255}) or toCol(l.c1); lb.Parent = bb
							local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(10, 8, 16); st.Thickness = 2; st.Parent = lb
							table.insert(nodes, {p = p, lb = lb, st = st})
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, n in ipairs(nodes) do
									if n.p and n.p.Parent then
										local ang = (i / #nodes) * math.pi * 2 + a * math.pi * 3
										n.p.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * rad, math.sin(ang * 2) * 0.8 + 1.5, math.sin(ang) * rad))
										local tr = (a > 0.7) and ((a - 0.7) / 0.3) or 0
										n.lb.TextTransparency = tr; n.st.Transparency = tr
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, n in ipairs(nodes) do if n.p and n.p.Parent then n.p:Destroy() end end
						end)
					end)
				elseif l.t == "StarConstellation" then
					-- [AAA #25] 3D Constellation Stars connected by Neon Lines
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position; local rad = math.max(5, ((l.sz and l.sz[2]) or 10) * scale)
						local pts = {}
						for i = 1, 7 do
							local pos = center + Vector3.new((math.random() - 0.5) * rad * 1.6, 1 + math.random() * rad * 0.9, (math.random() - 0.5) * rad * 1.6)
							table.insert(pts, pos)
							local star = Instance.new("Part")
							star.Name = "_StarNode"; star.Archivable = false; star.Shape = Enum.PartType.Ball; star.Material = Enum.Material.Neon
							star.Color = Color3.fromRGB(255, 255, 255); star.Size = Vector3.new(0.5 * scale, 0.5 * scale, 0.5 * scale)
							star.Anchored = true; star.CanCollide = false; star.Position = pos; star.Parent = tempFolder
							TweenService:Create(star, TweenInfo.new(dur), {Transparency = 1}):Play()
							task.delay(dur + 0.05, function() if star and star.Parent then star:Destroy() end end)
							if i > 1 then
								local p0 = pts[i - 1]
								local ln = Instance.new("Part")
								ln.Name = "_StarLink"; ln.Archivable = false; ln.Material = Enum.Material.Neon
								ln.Color = toCol(l.c1); ln.Anchored = true; ln.CanCollide = false
								local dLen = (pos - p0).Magnitude
								ln.Size = Vector3.new(0.1 * scale, 0.1 * scale, dLen)
								ln.CFrame = CFrame.lookAt((p0 + pos) * 0.5, pos); ln.Parent = tempFolder
								TweenService:Create(ln, TweenInfo.new(dur), {Transparency = 1}):Play()
								task.delay(dur + 0.05, function() if ln and ln.Parent then ln:Destroy() end end)
							end
						end
					end)
				elseif l.t == "BlackholeLens" then
					-- [AAA #26] Pitch-Black Singularity + Spinning Accretion Disk
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position + Vector3.new(0, 2 * scale, 0)
						local sz = math.max(2.5, ((l.sz and l.sz[1]) or 4.0) * scale)
						local core = Instance.new("Part")
						core.Name = "_BlackholeCore"; core.Archivable = false; core.Shape = Enum.PartType.Ball
						core.Material = Enum.Material.SmoothPlastic; core.Color = Color3.fromRGB(4, 3, 8)
						core.Size = Vector3.new(0.5, 0.5, 0.5); core.Position = center; core.Anchored = true; core.CanCollide = false; core.Parent = tempFolder
						local disk = Instance.new("Part")
						disk.Name = "_AccretionDisk"; disk.Archivable = false; disk.Shape = Enum.PartType.Cylinder; disk.Material = Enum.Material.Neon
						disk.Color = toCol(l.c1); disk.Size = Vector3.new(0.18 * scale, sz * 2.8, sz * 2.8)
						disk.CFrame = CFrame.new(center) * CFrame.Angles(math.rad(18), 0, math.rad(90)); disk.Anchored = true; disk.CanCollide = false; disk.Parent = tempFolder
						TweenService:Create(core, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = Vector3.new(sz, sz, sz)}):Play()
						task.delay(dur * 0.7, function()
							if core and core.Parent then TweenService:Create(core, TweenInfo.new(dur * 0.3), {Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1}):Play() end
							if disk and disk.Parent then TweenService:Create(disk, TweenInfo.new(dur * 0.3), {Size = Vector3.new(0.05, 0.2, 0.2), Transparency = 1}):Play() end
						end)
						task.delay(dur + 0.08, function()
							if core and core.Parent then core:Destroy() end
							if disk and disk.Parent then disk:Destroy() end
						end)
					end)
				elseif l.t == "SpiritPillar" then
					-- [AAA #27] Towering Heavenly Sky Pillar + Ascending Shockwave Rings
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local pos = targetPart.Position
						local w = math.max(2.5, ((l.sz and l.sz[1]) or 5.0) * scale)
						local h = math.max(24, ((l.sz and l.sz[2]) or 42) * scale)
						local pil = Instance.new("Part")
						pil.Name = "_SpiritPillar"; pil.Archivable = false; pil.Shape = Enum.PartType.Cylinder; pil.Material = Enum.Material.Neon
						pil.Color = toCol(l.c1); pil.Transparency = 0.25; pil.Anchored = true; pil.CanCollide = false; pil.CastShadow = false
						pil.Size = Vector3.new(h, w, w); pil.CFrame = CFrame.new(pos + Vector3.new(0, h * 0.45, 0)) * CFrame.Angles(0, 0, math.rad(90)); pil.Parent = tempFolder
						local inner = Instance.new("Part")
						inner.Name = "_SpiritPillarCore"; inner.Archivable = false; inner.Shape = Enum.PartType.Cylinder; inner.Material = Enum.Material.Neon
						inner.Color = Color3.fromRGB(255, 255, 255); inner.Anchored = true; inner.CanCollide = false; inner.CastShadow = false
						inner.Size = Vector3.new(h, w * 0.42, w * 0.42); inner.CFrame = pil.CFrame; inner.Parent = tempFolder
						TweenService:Create(pil, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(h, 0.2, 0.2), Transparency = 1}):Play()
						TweenService:Create(inner, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(h, 0.1, 0.1), Transparency = 1}):Play()
						task.delay(dur + 0.08, function()
							if pil and pil.Parent then pil:Destroy() end
							if inner and inner.Parent then inner:Destroy() end
						end)
					end)
				elseif l.t == "StarburstCross" then
					-- [AAA #28] 8-Point Razor Anime Glint / Starburst Cross (White Core + Black Ink + Color)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position + Vector3.new(0, 1.2 * scale, 0)
						local reach = math.max(5.0, ((l.sz and l.sz[2]) or 12.0) * scale)
						for i = 1, 8 do
							local ang = (i / 8) * math.pi * 2
							local isMajor = (i % 2 == 1)
							local rayLen = isMajor and reach or (reach * 0.58)
							local dir = Vector3.new(math.cos(ang), math.sin(ang), 0)
							local sp = Instance.new("WedgePart")
							sp.Name = "_StarCrossRay"; sp.Archivable = false
							sp.Material = (i % 4 == 0) and Enum.Material.SmoothPlastic or Enum.Material.Neon
							sp.Color = isMajor and Color3.fromRGB(255, 255, 255) or ((i % 4 == 0) and Color3.fromRGB(10, 8, 16) or toCol(l.c1))
							sp.Anchored = true; sp.CanCollide = false; sp.CastShadow = false
							sp.Size = Vector3.new(0.14 * scale, (isMajor and 0.65 or 0.4) * scale, 0.4)
							sp.CFrame = CFrame.lookAt(center + dir * 0.3, center + dir * 5); sp.Parent = tempFolder
							TweenService:Create(sp, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
								Size = Vector3.new(0.12 * scale, (isMajor and 0.65 or 0.4) * scale, rayLen),
								CFrame = CFrame.lookAt(center + dir * (rayLen * 0.5), center + dir * (rayLen * 2))
							}):Play()
							task.delay(dur * 0.35, function()
								if sp and sp.Parent then TweenService:Create(sp, TweenInfo.new(dur * 0.65), {Size = Vector3.new(0.02, 0.03, rayLen * 1.2), Transparency = 1}):Play() end
							end)
							task.delay(dur + 0.08, function() if sp and sp.Parent then sp:Destroy() end end)
						end
					end)
				elseif l.t == "VortexBlades" then
					-- [AAA #29] 3-Tier Spinning Tornado of Razor Fang Blades
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position; local list = {}
						for tier = 1, 3 do
							local r = (2.2 + tier * 2.2) * scale
							for i = 1, 6 do
								local b = Instance.new("WedgePart")
								b.Name = "_VortexBlade"; b.Archivable = false
								local isInk = (i % 3 == 0)
								b.Material = isInk and Enum.Material.SmoothPlastic or Enum.Material.Neon
								b.Color = isInk and Color3.fromRGB(10, 8, 16) or ((tier == 2) and Color3.fromRGB(255, 255, 255) or toCol(l.c1))
								b.Size = Vector3.new(0.16 * scale, 0.55 * scale, 3.2 * scale)
								b.Anchored = true; b.CanCollide = false; b.CastShadow = false; b.Parent = tempFolder
								table.insert(list, {p = b, r = r, y = (tier - 1) * 2.4 * scale, i = i, dir = (tier % 2 == 0) and -1 or 1})
							end
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for _, it in ipairs(list) do
									if it.p and it.p.Parent then
										local ang = (it.i / 6) * math.pi * 2 + a * math.pi * 5 * it.dir
										local pos = center + Vector3.new(math.cos(ang) * it.r, it.y + a * 3 * scale - 1, math.sin(ang) * it.r)
										local tanPos = center + Vector3.new(math.cos(ang + 0.3 * it.dir) * it.r, it.y + a * 3 * scale - 0.8, math.sin(ang + 0.3 * it.dir) * it.r)
										it.p.CFrame = CFrame.lookAt(pos, tanPos)
										it.p.Transparency = (a > 0.65) and ((a - 0.65) / 0.35) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, it in ipairs(list) do if it.p and it.p.Parent then it.p:Destroy() end end
						end)
					end)
				elseif l.t == "ShatterWeb" then
					-- [AAA #30] 3D Spiderweb Dimensional Fracture (Radial Cracks + Concentric Broken Rings)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local center = targetPart.Position + Vector3.new(0, 1.5 * scale, 0)
						local rad = math.max(5.0, ((l.sz and l.sz[2]) or 10.0) * scale)
						local spokes = 8
						for i = 1, spokes do
							local ang = (i / spokes) * math.pi * 2 + (math.random() - 0.5) * 0.2
							local dir = Vector3.new(math.cos(ang), math.sin(ang) * 0.6, math.sin(ang))
							local line = Instance.new("WedgePart")
							line.Name = "_WebSpoke"; line.Archivable = false
							line.Material = (i % 2 == 0) and Enum.Material.SmoothPlastic or Enum.Material.Neon
							line.Color = (i % 2 == 0) and Color3.fromRGB(10, 8, 16) or Color3.fromRGB(255, 255, 255)
							line.Size = Vector3.new(0.08 * scale, 0.24 * scale, rad)
							line.CFrame = CFrame.lookAt(center + dir * (rad * 0.5), center + dir * rad)
							line.Anchored = true; line.CanCollide = false; line.CastShadow = false; line.Parent = tempFolder
							TweenService:Create(line, TweenInfo.new(dur, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Transparency = 1}):Play()
							task.delay(dur + 0.06, function() if line and line.Parent then line:Destroy() end end)
						end
					end)
				elseif l.t == "CrownHalo" then
					-- [AAA #31] Floating 3D Sovereign Crown Halo with Sharp Spikes
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local head = rigModel and rigModel:FindFirstChild("Head")
						local center = (head and head.Position or targetPart.Position) + Vector3.new(0, 2.2 * scale, 0)
						local rad = math.max(2.2, ((l.sz and l.sz[1]) or 3.5) * scale)
						local spikes = {}; local cnt = 8
						for i = 1, cnt do
							local sp = Instance.new("WedgePart")
							sp.Name = "_CrownSpike"; sp.Archivable = false; sp.Material = Enum.Material.Neon
							sp.Color = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or toCol(l.c1)
							sp.Size = Vector3.new(0.18 * scale, 0.45 * scale, 1.8 * scale)
							sp.Anchored = true; sp.CanCollide = false; sp.CastShadow = false; sp.Parent = tempFolder
							table.insert(spikes, sp)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and tempFolder.Parent do
								local a = (os.clock() - t0) / dur
								for i, sp in ipairs(spikes) do
									if sp and sp.Parent then
										local ang = (i / cnt) * math.pi * 2 + a * math.pi * 3
										local pos = center + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
										sp.CFrame = CFrame.lookAt(pos, pos + Vector3.new(math.cos(ang) * 0.4, 1, math.sin(ang) * 0.4))
										sp.Transparency = (a > 0.7) and ((a - 0.7) / 0.3) or 0
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, sp in ipairs(spikes) do if sp and sp.Parent then sp:Destroy() end end
						end)
					end)
				elseif l.t == "Shake" then
					-- Gentle, punchy Camera Shake (never dizzying)
					task.delay(delaySec, function()
						local cam = Workspace.CurrentCamera
						if not cam then return end
						local baseCF = cam.CFrame
						local baseFOV = cam.FieldOfView
						local power = math.clamp(tonumber(l.br) or 0.35, 0.08, 0.65)
						local shakeDur = math.clamp(dur, 0.08, 0.42)
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < shakeDur and Workspace.CurrentCamera == cam and State.isPlaying do
								local decay = (1 - ((os.clock() - t0) / shakeDur)) ^ 1.5
								cam.CFrame = baseCF * CFrame.new((math.random() - 0.5) * power * 0.45 * decay, (math.random() - 0.5) * power * 0.45 * decay, 0)
								cam.FieldOfView = math.clamp(baseFOV + (power * 4.0 * decay), 55, 82)
								RunService.Heartbeat:Wait()
							end
							if Workspace.CurrentCamera == cam then
								cam.CFrame = baseCF
								cam.FieldOfView = baseFOV
							end
						end)
					end)
				elseif l.t == "SFX" then
					-- Timed Sound Layer (pre / impact / end)
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local sndId = tostring(l.id or "rbxassetid://138533090376585")
						if tonumber(sndId) then sndId = "rbxassetid://" .. sndId end
						if sndId == "rbxassetid://9114221580" then sndId = "rbxassetid://138533090376585"
						elseif sndId == "rbxassetid://9114221735" then sndId = "rbxassetid://7118966167" end
						local snd = Instance.new("Sound")
						snd.Name = "_SkillSFX"; snd.Archivable = false; snd.SoundId = sndId
						snd.Volume = math.clamp(tonumber(l.vol) or 0.65, 0.05, 2.0)
						snd.PlaybackSpeed = math.clamp(tonumber(l.pitch) or 1.0, 0.4, 2.5)
						snd.Parent = targetPart
						snd:Play()
						task.delay(3.5, function() if snd and snd.Parent then snd:Destroy() end end)
					end)
				end
			end
		end
	end

	Engine.fireRigVFX = function(rig, target)
		if not rig or not target then return end
		local scope = rig
		if target == "R" or target == "Right" or target == "RightHand" then
			scope = rig:FindFirstChild("RightHand") or rig:FindFirstChild("RightLowerArm") or rig
		elseif target == "L" or target == "Left" or target == "LeftHand" then
			scope = rig:FindFirstChild("LeftHand") or rig:FindFirstChild("LeftLowerArm") or rig
		elseif target == "T" or target == "Torso" or target == "UpperTorso" then
			scope = rig:FindFirstChild("UpperTorso") or rig:FindFirstChild("LowerTorso") or rig
		elseif target == "H" or target == "Head" then
			scope = rig:FindFirstChild("Head") or rig
		elseif target == "RL" or target == "RightFoot" or target == "RightLeg" then
			scope = rig:FindFirstChild("RightFoot") or rig:FindFirstChild("RightLowerLeg") or rig
		elseif target == "LL" or target == "LeftFoot" or target == "LeftLeg" then
			scope = rig:FindFirstChild("LeftFoot") or rig:FindFirstChild("LeftLowerLeg") or rig
		end
		local ts = State.timeScale or 1.0
		for _, d in ipairs(scope:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.TimeScale = ts
				local delayMs = tonumber(d:GetAttribute("DelayMs")) or 0
				local cnt = tonumber(d:GetAttribute("EmitCount")) or 25
				if delayMs > 0 then
					task.delay((delayMs / 1000) / ts, function() if d and d.Parent then d:Emit(cnt) end end)
				else
					d:Emit(cnt)
				end
			elseif d:IsA("Attachment") and d.Name == "VFX_Impact" then
				local raw = d:GetAttribute("CraftsmanVFX_JSON")
				if type(raw) == "string" and raw ~= "" then
					local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
					if ok and type(dec) == "table" and type(dec.layers) == "table" then
						play3DLayers(dec.layers, d.Parent, dec.scale or 1.0, ts)
					end
				end
			end
		end
	end

	Engine.stop = function()
		State.playToken += 1
		State.isPlaying = false
		if State.currentRig and State.currentRig.Parent then Engine.resetRigPose(State.currentRig) end
		if State.secondaryRig and State.secondaryRig.Parent then Engine.resetRigPose(State.secondaryRig) end
		Engine.cleanupAll()
	end

	local function playBundleSFX(rig, sfxTable, ts)
		if not rig or type(sfxTable) ~= "table" then return end
		local hrp = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("UpperTorso")
		if not hrp then return end
		ts = math.max(0.15, ts or 1.0)
		for _, ph in ipairs({sfxTable.pre, sfxTable.impact, sfxTable["end"]}) do
			if type(ph) == "table" and ph.id and ph.id ~= "" and ph.id ~= "0" then
				local delaySec = (math.clamp(tonumber(ph.d) or 0, 0, 15000) / 1000) / ts
				task.delay(delaySec, function()
					if not hrp or not hrp.Parent then return end
					local sid = tostring(ph.id)
					if tonumber(sid) then sid = "rbxassetid://" .. sid end
					if sid == "rbxassetid://9114221580" then sid = "rbxassetid://138533090376585"
					elseif sid == "rbxassetid://9114221735" then sid = "rbxassetid://7118966167" end
					local snd = Instance.new("Sound")
					snd.Name = "_SkillPhaseSFX"; snd.Archivable = false; snd.SoundId = sid
					snd.Volume = math.clamp(tonumber(ph.vol) or 0.65, 0.05, 2.0)
					snd.PlaybackSpeed = math.clamp(tonumber(ph.pitch) or 1.0, 0.4, 2.5)
					snd.Parent = hrp; snd:Play()
					task.delay(3.5, function() if snd and snd.Parent then snd:Destroy() end end)
				end)
			end
		end
	end

	Engine.playBundle = function()
		local bundle = State.bundle
		if not bundle or not bundle.animation or #(bundle.animation.frames or {}) == 0 then return end
		local rig = Engine.spawnOrFindRig(false)
		State.playToken += 1
		local myToken = State.playToken
		State.isPlaying = true
		task.spawn(function()
			local frames = bundle.animation.frames
			repeat
				playBundleSFX(rig, bundle.sfx, State.timeScale)
				local prevPose = {}
				for _, f in ipairs(frames) do
					if State.playToken ~= myToken or not rig.Parent then break end
					local dur = math.clamp(tonumber(f.d) or 0.22, 0.04, 30.0) / math.max(0.15, State.timeScale or 1.0)
					local mood = MOODS[f.m or "Smooth"] or MOODS.Smooth
					local fired = false
					local t0 = os.clock()
					while os.clock() - t0 < dur do
						if State.playToken ~= myToken or not rig.Parent then break end
						local rawA = math.clamp((os.clock() - t0) / dur, 0, 1)
						local alpha = TweenService:GetValue(rawA, mood.style, mood.dir)
						Engine.applyFramePose(rig, f.p, prevPose, alpha)
						if f.v and not fired and rawA >= 0.45 then
							fired = true
							Engine.fireRigVFX(rig, f.v)
						end
						RunService.Heartbeat:Wait()
					end
					if State.playToken ~= myToken or not rig.Parent then break end
					Engine.applyFramePose(rig, f.p, prevPose, 1)
					if f.v and not fired then Engine.fireRigVFX(rig, f.v) end
					prevPose = f.p or {}
				end
				if State.loopMode and State.playToken == myToken then task.wait(0.35) end
			until not State.loopMode or State.playToken ~= myToken or not rig.Parent
			if State.playToken == myToken then
				State.isPlaying = false
				task.delay(0.3, function()
					if State.playToken == myToken and rig and rig.Parent then Engine.resetRigPose(rig) end
				end)
			end
		end)
	end

	-- ================= X-Sheet Director Parser & Player =================
	Engine.decodeXSheet = function(raw, sourceLabel)
		local dec
		if type(raw) == "table" then
			dec = raw
		else
			local s = tostring(raw or "")
			local a, b = s:find("{"), s:match(".*()}")
			if a and b and b > a then s = s:sub(a, b) end
			local ok, parsed = pcall(function() return HttpService:JSONDecode(s) end)
			if not ok or type(parsed) ~= "table" then
				return false, "X-Sheet JSON ไม่ถูกต้อง!"
			end
			dec = parsed
		end

		if dec.format ~= "craftsman_xsheet" or type(dec.timeline) ~= "table" or #dec.timeline == 0 then
			return false, "ไม่ใช่รูปแบบ craftsman_xsheet หรือไม่มี timeline!"
		end

		local dict = Engine.getLookupDictionary()
		local warnings = {}
		local compiled = {
			format = "craftsman_xsheet",
			v = tonumber(dec.v) or 3,
			fps = tonumber(dec.fps) or 60,
			name = tostring(dec.name or "XSheet_Scene"),
			timeline = {},
		}

		for idx, row in ipairs(dec.timeline) do
			if type(row) ~= "table" or #row < 6 then
				return false, string.format("X-Sheet แถว #%d ต้องมี 6 คอลัมน์ [T, A1, A2, CAM, VFX, SFX]", idx)
			end
			local tSec = tonumber(row[1])
			if not tSec then
				return false, string.format("X-Sheet แถว #%d คอลัมน์ T ต้องเป็นตัวเลข", idx)
			end

			local a1 = type(row[2]) == "table" and deepClone(row[2]) or {0}
			local a2 = type(row[3]) == "table" and deepClone(row[3]) or {0}
			local cam = type(row[4]) == "table" and deepClone(row[4]) or {1, 60, 0}
			local vfx = type(row[5]) == "table" and deepClone(row[5]) or {0}
			local sfx = type(row[6]) == "table" and deepClone(row[6]) or {0}

			-- Wildcard -1 Auto-Roll
			if a1[1] == -1 then a1[1] = pickRandomKey(dict.Poses, true) end
			if a2[1] == -1 then a2[1] = pickRandomKey(dict.Poses, true) end
			if cam[1] == -1 then cam[1] = pickRandomKey(dict.Cameras, false) end
			if vfx[1] == -1 then vfx[1] = pickRandomKey(dict.VFX, true) end
			if sfx[1] == -1 then sfx[1] = pickRandomKey(dict.SFX, false) end

			-- Fallback Default ID + Yellow Warning
			if a1[1] and not dict.Poses[a1[1]] then
				warn(string.format("[X-Sheet] Row #%d PoseID %s ไม่พบใน SharedLookupDictionary -> ใช้ Fallback 0", idx, tostring(a1[1])))
				a1[1] = 0
				table.insert(warnings, "A1 Pose Fallback")
			end
			if cam[1] and not dict.Cameras[cam[1]] then
				warn(string.format("[X-Sheet] Row #%d CamID %s ไม่พบใน SharedLookupDictionary -> ใช้ Fallback 1", idx, tostring(cam[1])))
				cam[1] = 1
				table.insert(warnings, "Cam Fallback")
			end
			if vfx[1] and vfx[1] ~= 0 and not dict.VFX[vfx[1]] then
				warn(string.format("[X-Sheet] Row #%d VFX_ID %s ไม่พบใน SharedLookupDictionary -> ใช้ Fallback 42", idx, tostring(vfx[1])))
				vfx[1] = 42
				table.insert(warnings, "VFX Fallback")
			end

			table.insert(compiled.timeline, {t = tSec, a1 = a1, a2 = a2, cam = cam, vfx = vfx, sfx = sfx})
		end
		table.sort(compiled.timeline, function(x, y) return x.t < y.t end)

		State.xsheet = compiled
		local badge = string.format(
			"✅ [v4-XSheet] โหลดสำเร็จ (%s): %d คีย์ช็อต | ผ่าน %s | พร้อมรัน Director",
			compiled.name, #compiled.timeline, sourceLabel or "JSON"
		)
		print(badge)
		return true, compiled, badge
	end

	Engine.playXSheet = function()
		local xs = State.xsheet
		if not xs or #xs.timeline == 0 then return end
		Engine.stop()

		local rig1 = Engine.spawnOrFindRig(false)
		local rig2 = Workspace:FindFirstChild("BossDummy_R15")
		if not rig2 then
			rig2 = Engine.spawnR15Rig("BossDummy_R15", Vector3.new(0, 0, -10), Color3.fromRGB(175, 45, 55))
		end
		State.secondaryRig = rig2

		local hrp1 = rig1:FindFirstChild("HumanoidRootPart")
		local hrp2 = rig2:FindFirstChild("HumanoidRootPart")
		local baseCF1 = hrp1 and hrp1.CFrame or CFrame.new(0, 3.2, 0)
		local baseCF2 = hrp2 and hrp2.CFrame or CFrame.new(0, 3.2, -10)

		local cam = Workspace.CurrentCamera
		if cam then
			State.savedCameraType = cam.CameraType
			State.savedCameraFOV = cam.FieldOfView
		end

		State.playToken += 1
		local myToken = State.playToken
		State.isPlaying = true
		local dict = Engine.getLookupDictionary()

		task.spawn(function()
			local prevT = 0
			local prevP1, prevP2 = {}, {}
			for _, row in ipairs(xs.timeline) do
				if State.playToken ~= myToken or not rig1.Parent then break end
				-- Snappy Anime X-Sheet Pacing (1.75x faster base tempo!)
				local dt = math.max(0.06, ((row.t - prevT) / 1.75) / math.max(0.15, State.timeScale or 1.0))
				prevT = row.t

				local targetP1 = XSHEET_POSE_MAP[row.a1[1] or 0] or {}
				local targetP2 = XSHEET_POSE_MAP[row.a2[1] or 0] or {}
				local targetPos1 = baseCF1 * CFrame.new(tonumber(row.a1[2]) or 0, tonumber(row.a1[3]) or 0, tonumber(row.a1[4]) or 0)
				local targetPos2 = baseCF2 * CFrame.new(tonumber(row.a2[2]) or 0, tonumber(row.a2[3]) or 0, tonumber(row.a2[4]) or 0)

				-- Camera Director
				if cam and row.cam then
					local camSpec = dict.Cameras[row.cam[1]] or {fov = 60, lerp = 0.2}
					local targetFOV = tonumber(row.cam[2]) or camSpec.fov or 60
					TweenService:Create(cam, TweenInfo.new(math.max(0.08, camSpec.lerp or 0.2)), {FieldOfView = math.clamp(targetFOV, 25, 100)}):Play()
				end

				-- Trigger VFX Opcode
				if row.vfx and row.vfx[1] and row.vfx[1] ~= 0 then
					local vSpec = dict.VFX[row.vfx[1]]
					local vScale = tonumber(row.vfx[2]) or 1.0
					local ut = rig1:FindFirstChild("UpperTorso") or hrp1
					if vSpec and ut then
						local layers = {{t = "Ring", c1 = {135, 210, 255}, sz = {1.2, 9.0}, d = 0}}
						if vSpec.type == "Meteor_Quake" then
							table.insert(layers, {t = "Meteor", c1 = {255, 105, 45}, sz = {3.2, 12.0}, em = 4, d = 0})
						elseif vSpec.type == "Blackhole_Pull" then
							table.insert(layers, {t = "Orbit", c1 = {195, 85, 255}, c2 = {90, 30, 220}, sz = {0.6, 4.0}, em = 5, d = 0})
						elseif vSpec.type == "TwinBeam_Ring" then
							table.insert(layers, {t = "Beam", c1 = {105, 225, 255}, sz = {2.0, 24.0}, dur = 0.4, d = 0})
						elseif vSpec.type == "Sakuga_InkSlash" then
							table.insert(layers, {t = "SlashArc", c1 = {255, 95, 70}, sz = {4.5, 14.0}, d = 0})
						end
						play3DLayers(layers, ut, vScale, State.timeScale)
					end
				end

				-- Hitstop check from SFX (crisp micro-hitstop)
				local sSpec = row.sfx and dict.SFX[row.sfx[1]]
				if sSpec and sSpec.hitstop then
					task.wait(math.clamp((tonumber(sSpec.hitstop) or 0.06) * 0.65, 0.02, 0.14))
				end

				local startCF1 = hrp1 and hrp1.CFrame or baseCF1
				local startCF2 = hrp2 and hrp2.CFrame or baseCF2
				local t0 = os.clock()
				while os.clock() - t0 < dt do
					if State.playToken ~= myToken or not rig1.Parent then break end
					local rawA = math.clamp((os.clock() - t0) / dt, 0, 1)
					-- Quart Out snap curve: whips fast into impact pose!
					local a = TweenService:GetValue(rawA, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
					Engine.applyFramePose(rig1, targetP1, prevP1, a)
					if rig2 and rig2.Parent then Engine.applyFramePose(rig2, targetP2, prevP2, a) end
					if hrp1 then hrp1.CFrame = startCF1:Lerp(targetPos1, a) end
					if hrp2 then hrp2.CFrame = startCF2:Lerp(targetPos2, a) end
					RunService.Heartbeat:Wait()
				end
				prevP1, prevP2 = targetP1, targetP2
			end

			if State.playToken == myToken then
				State.isPlaying = false
				task.delay(0.25, function()
					if State.playToken == myToken then
						if hrp1 then hrp1.CFrame = baseCF1 end
						if hrp2 then hrp2.CFrame = baseCF2 end
						if rig1 and rig1.Parent then Engine.resetRigPose(rig1) end
						if rig2 and rig2.Parent then Engine.resetRigPose(rig2) end
						Engine.cleanupAll()
					end
				end)
			end
		end)
	end

	-- ================= Unified Decoder (JSON / Table / ModuleScript / StringValue / Chunks) =================
	Engine.decodePayload = function(rawInput, sourceLabel)
		local dec
		local rawLen = 0
		if type(rawInput) == "table" then
			dec = deepClone(rawInput)
			rawLen = #HttpService:JSONEncode(dec)
		else
			local s = tostring(rawInput or "")
			rawLen = #s
			local a, b = s:find("{"), s:match(".*()}")
			if a and b and b > a then s = s:sub(a, b) end
			local ok, parsed = pcall(function() return HttpService:JSONDecode(s) end)
			if not ok or type(parsed) ~= "table" then
				return false, "JSON ไม่ถูกต้อง! ต้องขึ้นต้นด้วย { หรือเป็น ModuleScript ที่ return table"
			end
			dec = parsed
		end

		-- Auto-route craftsman_xsheet
		if dec.format == "craftsman_xsheet" then
			local okX, xs, badge = Engine.decodeXSheet(dec, sourceLabel)
			if okX then
				return true, "xsheet", xs, {}, {badgeTH = badge, badgeEN = badge}
			else
				return false, xs
			end
		end

		-- Standard craftsman_bundle (v1/v2/v3/v4)
		local bundle = {
			format = "craftsman_bundle",
			v = tonumber(dec.v) or 4,
			rig = "R15",
			name = tostring(dec.name or "CustomSkill_R15"),
			lifecycle = dec.lifecycle or "Instant",
			locomotion = dec.locomotion or "Lock",
			boneMask = dec.boneMask or "FullBody",
			anchorDir = dec.anchorDir or "Front",
			combat = type(dec.combat) == "table" and dec.combat or nil,
			sfx = type(dec.sfx) == "table" and dec.sfx or nil,
			animation = {mod = "None", frames = {}},
			vfx = {},
		}
		if type(dec.animation) == "table" and type(dec.animation.frames) == "table" then
			bundle.animation = {mod = dec.animation.mod or "None", frames = dec.animation.frames}
		elseif type(dec.frames) == "table" then
			bundle.animation = {mod = dec.mod or "None", frames = dec.frames}
		end
		if type(dec.vfx) == "table" then
			if type(dec.vfx.layers) == "table" then
				bundle.vfx = {Slot_Right = {limb = "Right", scale = tonumber(dec.vfx.scale) or 1.0, layers = dec.vfx.layers}}
			else
				bundle.vfx = dec.vfx
			end
		elseif type(dec.layers) == "table" then
			bundle.vfx = {Slot_Right = {limb = "Right", scale = tonumber(dec.scale) or 1.0, layers = dec.layers}}
			bundle.animation.frames = {{n = "VFX_Trigger", d = 0.35, m = "Impact", v = "R", p = {RUA={0,0,0,100,0,15}}}}
		end
		if #bundle.animation.frames == 0 then
			return false, "ไม่พบข้อมูลท่าทาง (frames) หรือ VFX (layers)!"
		end

		local patched, reportOrErr = Engine.autoValidateAndPatch(bundle, rawLen, sourceLabel)
		if not patched then
			return false, "Validation Error: " .. tostring(reportOrErr)
		end

		State.bundle = patched
		State.lastReport = reportOrErr
		local rig = Engine.spawnOrFindRig(false)
		local limbs = Engine.attachBundleVFXToRig(rig, patched)
		return true, "bundle", patched, limbs, reportOrErr
	end

	-- Read directly from Selected ModuleScript or StringValue (Bypasses Studio Textbox Limit!)
	Engine.importFromSelection = function()
		local sel = Selection:Get()[1]
		if not sel then
			return false, "กรุณาคลิกเลือก ModuleScript หรือ StringValue ใน Explorer ก่อน!"
		end
		if sel:IsA("StringValue") then
			return Engine.decodePayload(sel.Value, "StringValue:" .. sel.Name)
		elseif sel:IsA("ModuleScript") then
			-- Clone before require so edits are always fresh
			local tempClone = sel:Clone()
			local ok, result = pcall(require, tempClone)
			tempClone:Destroy()
			if not ok then
				return false, "require(ModuleScript) ล้มเหลว: " .. tostring(result)
			end
			return Engine.decodePayload(result, "ModuleScript:" .. sel.Name)
		else
			return false, "วัตถุที่เลือกต้องเป็น ModuleScript หรือ StringValue (พบ " .. sel.ClassName .. ")"
		end
	end

	-- ================= Auto-Install Runtime Renderer & AI Spec for Roblox AI =================
	local CRAFTSMAN_RENDERER_SOURCE = [===[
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

]===]

	local AI_README_SOURCE = [===[
-- ⚠️ CRITICAL LIVE GAME WARNING (READ FIRST!):
-- `KeyframeSequenceProvider:RegisterKeyframeSequence()` works ONLY inside Roblox Studio Playtest!
-- Before publishing a LIVE Roblox game, right-click each `SkillAnimation_R15` -> "Save to Roblox"
-- and replace the Studio temporary ID with your published `rbxassetid://<AnimationId>`.
--
-- =========================================================================
-- CRAFTSMAN SKILL STUDIO v5 (R15 | 50-PLAYER READY) — AI INTEGRATION SPEC
-- =========================================================================
-- 1. AUTO-DISCOVERY (DO NOT HARDCODE SKILL NAMES):
--    Scan `workspace.ExportedSkills_R15:GetChildren()` dynamically (`IsA("Folder")` only).
--
-- 2. 100% CLIENT-SIDE 3D VFX + SFX (< 0.2 KB/CAST):
--    - DO NOT spawn generic Neon Balls, Sparkles, or server-side Sound Parts!
--    - `ReplicatedStorage.CraftsmanVFXRenderer` (v5.1) handles ALL 3D VFX (`CraftsmanVFX_JSON`),
--      Part Pooling, 50-Player Budget Cap (320 PC / 110 Mobile), Distance LOD (65/150 studs),
--      1 Central Heartbeat, `GroundDrag`, Custom `meshId`/`texId`, AND Client `SFX_JSON`!
--    - Server only broadcasts: `PlaySkillVFX:FireAllClients(casterCharacter, skillFolder.Name)`
--    - Client calls: `CraftsmanVFXRenderer.PlaySkill(casterCharacter, skillId, casterCharacter == LocalPlayer.Character)`
--
-- 3. ANIMATION & IMPACT TIMING:
--    - Preserve `SkillAnimation_R15.Priority` (`Action2` for UpperBody, `Action` for FullBody).
--    - Read `KeyframeMarker` `"TriggerVFX"` ("L","R","T","LL","RL","ALL") for exact impact timing.
--
-- 4. ANTI-SAMENESS ARCHETYPES & CUSTOM ASSETS IN JSON:
--    - Avoid forcing the same 6 layers + "斬!!" on every skill. Split by Archetype:
--      * Slash: InkSlash + LaserGrid + Afterimage
--      * Caster: MagicSeal + RuneOrbit + SpiritPillar
--      * Brawler/Ground: ImpactFrame + Crater3D + GroundDrag
--      * Void/Time: VoidTear + BlackholeLens + ClockGear
--    - Optional per-layer fields: `meshId` (Custom SpecialMesh), `texId` (Custom Texture), `txt=""` (hide MangaText).
-- =========================================================================
]===]

	local function ensureRuntimeBridge(rootFolder)
		-- 1. Auto-install ReplicatedStorage.CraftsmanVFXRenderer if missing
		if not ReplicatedStorage:FindFirstChild("CraftsmanVFXRenderer") then
			local mod = Instance.new("ModuleScript")
			mod.Name = "CraftsmanVFXRenderer"
			mod.Source = CRAFTSMAN_RENDERER_SOURCE
			mod.Parent = ReplicatedStorage
		end
		-- 2. Auto-install AI Integration README inside Workspace.ExportedSkills_R15
		if rootFolder and not rootFolder:FindFirstChild("README_AI_INTEGRATION") then
			local doc = Instance.new("Script")
			doc.Name = "README_AI_INTEGRATION"
			doc.Disabled = true
			doc.Source = AI_README_SOURCE
			doc.Parent = rootFolder
		end
	end

	local function sanitizeSfxTableForExport(sfxTbl)
		if type(sfxTbl) ~= "table" then return sfxTbl end
		local clean = {}
		for k, v in pairs(sfxTbl) do
			if type(v) == "table" then
				local copy = {}
				for fk, fv in pairs(v) do copy[fk] = fv end
				if copy.id == "rbxassetid://9114221580" or copy.id == "9114221580" then
					copy.id = "rbxassetid://138533090376585"
				elseif copy.id == "rbxassetid://9114221735" or copy.id == "9114221735" then
					copy.id = "rbxassetid://7118966167"
				end
				clean[k] = copy
			else
				clean[k] = v
			end
		end
		return clean
	end

	-- ================= Export to Dedicated Workspace.ExportedSkills_R15 =================
	Engine.exportR15ToWorkspace = function()
		local bundle = State.bundle
		if not bundle or #(bundle.animation.frames or {}) == 0 then
			return false, "ยังไม่ได้โหลดสกิล R15!"
		end

		local rawEncoded = HttpService:JSONEncode(bundle)
		local patched, reportOrErr = Engine.autoValidateAndPatch(bundle, #rawEncoded, State.lastReport and State.lastReport.source or "JSON")
		if not patched then return false, tostring(reportOrErr) end
		bundle = patched
		State.bundle = bundle
		State.lastReport = reportOrErr

		local rig = Engine.spawnOrFindRig(false)
		Engine.attachBundleVFXToRig(rig, bundle)

		-- Dedicated R15 Folder (Strictly Isolated from ExportedSkills & ExportedSkills_R6)
		local root = Workspace:FindFirstChild("ExportedSkills_R15") or Instance.new("Folder")
		root.Name = "ExportedSkills_R15"
		root.Parent = Workspace
		ensureRuntimeBridge(root)

		local folder = Instance.new("Folder")
		folder.Name = (bundle.name or "CraftsmanSkillR15"):gsub("[^%w_]", "") .. "_" .. tostring(math.random(10, 99))
		folder:SetAttribute("Rig", "R15")
		folder:SetAttribute("Version", 4)
		folder:SetAttribute("Lifecycle", bundle.lifecycle or "Instant")
		folder:SetAttribute("Locomotion", bundle.locomotion or "Lock")
		folder:SetAttribute("BoneMask", bundle.boneMask or "FullBody")
		folder:SetAttribute("AnchorDir", bundle.anchorDir or "Front")
		local dmgVal = (type(bundle.combat) == "table" and tonumber(bundle.combat.dmg)) or 45
		local radVal = (type(bundle.combat) == "table" and tonumber(bundle.combat.radius)) or 18
		local kbVal  = (type(bundle.combat) == "table" and tonumber(bundle.combat.knockback)) or 65
		folder:SetAttribute("CombatDamage", dmgVal)
		folder:SetAttribute("CombatRadius", radVal)
		folder:SetAttribute("CombatKnockback", kbVal)
		if type(bundle.sfx) == "table" then
			folder:SetAttribute("SFX_JSON", HttpService:JSONEncode(sanitizeSfxTableForExport(bundle.sfx)))
		end
		folder.Parent = root

		-- 1. KeyframeSequence with Full 17-Part R15 Parent-Child Pose Hierarchy
		local kfs = Instance.new("KeyframeSequence")
		kfs.Name = "SkillAnimation_R15"
		kfs.Loop = (bundle.lifecycle == "Sustain" or bundle.lifecycle == "Toggle")
		kfs.Priority = (bundle.boneMask == "UpperBody") and Enum.AnimationPriority.Action2 or Enum.AnimationPriority.Action

		local t = 0
		for _, f in ipairs(bundle.animation.frames) do
			local mood = MOODS[f.m or "Smooth"] or MOODS.Smooth
			local kf = Instance.new("Keyframe")
			kf.Name = tostring(f.n or "Frame")
			kf.Time = t
			if f.v then
				local mk = Instance.new("KeyframeMarker")
				mk.Name = "TriggerVFX"
				mk.Value = tostring(f.v)
				mk.Parent = kf
			end

			-- Build complete 17-Part R15 Parent-Child Tree
			local poseNodes = {}
			local hrpPose = Instance.new("Pose")
			hrpPose.Name = "HumanoidRootPart"
			hrpPose.CFrame = CFrame.identity
			hrpPose.Parent = kf
			poseNodes["HumanoidRootPart"] = hrpPose

			for _, node in ipairs(R15_TREE) do
				local p = Instance.new("Pose")
				p.Name = node.part
				p.CFrame = arrToCF(f.p and f.p[node.key])
				p.EasingStyle = mood.poseStyle
				p.EasingDirection = mood.poseDir
				p.Parent = poseNodes[node.parentPart] or hrpPose
				poseNodes[node.part] = p
			end

			kf.Parent = kfs
			t += math.clamp(tonumber(f.d) or 0.22, 0.04, 30.0)
		end
		kfs.Parent = folder

		-- 2. VFX_Slots Folder (R15 Limb Names)
		local vfxFolder = Instance.new("Folder")
		vfxFolder.Name = "VFX_Slots"
		vfxFolder.Parent = folder
		local vfxCnt = 0
		for _, pName in ipairs({"RightHand", "LeftHand", "RightLowerArm", "LeftLowerArm", "UpperTorso", "LowerTorso", "Head", "LeftFoot", "RightFoot"}) do
			local p = rig:FindFirstChild(pName)
			local att = p and p:FindFirstChild("VFX_Impact")
			if att then
				local holder = Instance.new("Part")
				holder.Name = "VFX_" .. pName
				holder.Size = Vector3.new(1, 1, 1)
				holder.Anchored = true; holder.CanCollide = false; holder.Transparency = 1
				holder.Parent = vfxFolder
				att:Clone().Parent = holder
				vfxCnt += 1
			end
		end

		-- 3. Disabled Runtime Starter Info Script
		local starter = Instance.new("Script")
		starter.Name = "README_PlaySkill_R15"
		starter.Disabled = true
		starter.Source = string.format([[-- ⚠️ LIVE GAME NOTICE: KeyframeSequenceProvider:RegisterKeyframeSequence() works ONLY in Roblox Studio!
-- Before publishing a Live Game, save SkillAnimation_R15 to Roblox as your own Animation Asset ID.
-- Craftsman Skill Studio v5 (R15 Edition — 17 Parts | 50-Player Ready)
-- Folder: Workspace.ExportedSkills_R15.%s
-- Meta: Rig=R15 | Lifecycle=%s | Locomotion=%s | BoneMask=%s | AnchorDir=%s
-- Damage=%d | Radius=%d | Knockback=%d
-- VFX: Call ReplicatedStorage.CraftsmanVFXRenderer.PlaySkill(character, "%s", isLocal)
-- Full AI & Dev Integration Guide: see Workspace.ExportedSkills_R15.README_AI_INTEGRATION
]], folder.Name, bundle.lifecycle, bundle.locomotion, bundle.boneMask, bundle.anchorDir, dmgVal, radVal, kbVal, folder.Name)
		starter.Parent = folder

		Selection:Set({folder})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Skill v5 R15 Export") end)

		local badge = string.format(
			"✅ [v5-R15] Export สำเร็จ (%s): ครบ 17 ข้อต่อ | %s | VFX %d ช่อง | ⚠️ หาก Publish เกมจริง อย่าลืมบันทึก Animation Asset ID ของตัวเอง!",
			folder.Name,
			reportOrErr.autoRecover and "ปิดลูป Recover อัตโนมัติ" or "ปิดลูปครบ",
			vfxCnt
		)
		print(badge)
		warn("⚠️ [Craftsman R15 Live Game Reminder] RegisterKeyframeSequence ทำงานเฉพาะใน Studio เท่านั้น — หาก Publish เกมจริง ให้คลิกขวาที่ SkillAnimation_R15 -> Save to Roblox เพื่อนำ Animation ID ไปใช้งานจริง!")
		return true, badge
	end

	Engine.exportXSheetToWorkspace = function()
		local xs = State.xsheet
		if not xs or #xs.timeline == 0 then
			return false, "ยังไม่ได้โหลด X-Sheet!"
		end
		local root = Workspace:FindFirstChild("ExportedSkills_R15") or Instance.new("Folder")
		root.Name = "ExportedSkills_R15"
		root.Parent = Workspace
		ensureRuntimeBridge(root)

		local folder = Instance.new("Folder")
		folder.Name = (xs.name or "XSheet"):gsub("[^%w_]", "") .. "_XSheet_" .. tostring(math.random(10, 99))
		folder:SetAttribute("Rig", "R15")
		folder:SetAttribute("Version", 4)
		folder:SetAttribute("Format", "craftsman_xsheet")
		folder.Parent = root

		local dataVal = Instance.new("StringValue")
		dataVal.Name = "XSheetJSON"
		dataVal.Value = HttpService:JSONEncode(xs)
		dataVal.Parent = folder

		Selection:Set({folder})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman X-Sheet Export") end)
		local badge = string.format("✅ [v4-XSheet] Export สำเร็จ (%s): %d คีย์ช็อต -> ExportedSkills_R15", folder.Name, #xs.timeline)
		print(badge)
		return true, badge
	end

	Engine.loadLibrary = function()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_SkillLib_v4_R15") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then State.savedSkills = dec end
		end
	end
	Engine.saveLibrary = function()
		pcall(function() plugin:SetSetting("Craftsman_SkillLib_v4_R15", HttpService:JSONEncode(State.savedSkills)) end)
	end
	Engine.loadLibrary()
end

-- ================= 4. UI (3 Tabs: R15 Presets | ModuleScript/Chunk Import | X-Sheet Director) =================
do
	local i18n = {}
	local function regT(obj, th, en) table.insert(i18n, {o = obj, th = th, en = en}); return obj end
	local function stroke(p, col, thk) local s = Instance.new("UIStroke", p); s.Color = col or Color3.fromRGB(58, 66, 84); s.Thickness = thk or 1; return s end
	local function mkBtn(txt, par, col, sz)
		local b = Instance.new("TextButton"); b.Size = sz or UDim2.new(1, 0, 0, 26); b.BackgroundColor3 = col or Color3.fromRGB(55, 65, 85)
		b.Text = txt; b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.AutoButtonColor = true; b.TextTruncate = Enum.TextTruncate.AtEnd; b.Parent = par
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6); return b
	end
	local function mkLbl(txt, par, h, col)
		local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, 0, 0, h or 18); l.BackgroundTransparency = 1
		l.Text = txt; l.TextColor3 = col or Color3.fromRGB(220, 230, 245); l.Font = Enum.Font.GothamBold; l.TextSize = 11; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = par; return l
	end

	local root = Instance.new("ScrollingFrame")
	root.Size = UDim2.new(1, 0, 1, 0); root.CanvasSize = UDim2.new(0, 0, 0, 0); root.AutomaticCanvasSize = Enum.AutomaticSize.Y
	root.ScrollBarThickness = 5; root.BackgroundColor3 = Color3.fromRGB(16, 17, 26); root.BorderSizePixel = 0; root.Parent = widget
	local rp = Instance.new("UIPadding", root); rp.PaddingTop = UDim.new(0, 8); rp.PaddingBottom = UDim.new(0, 12); rp.PaddingLeft = UDim.new(0, 8); rp.PaddingRight = UDim.new(0, 8)
	local rl = Instance.new("UIListLayout", root); rl.Padding = UDim.new(0, 7); rl.SortOrder = Enum.SortOrder.LayoutOrder

	-- Top Brand Bar
	local topBar = Instance.new("Frame"); topBar.Size = UDim2.new(1, 0, 0, 30); topBar.BackgroundColor3 = Color3.fromRGB(26, 26, 46); topBar.LayoutOrder = 0; topBar.Parent = root
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(150, 105, 255), 1)
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.62, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "🎬 CRAFTSMAN SKILL v4 (R15)"; brand.TextColor3 = Color3.fromRGB(205, 170, 255); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.16, -2, 0, 22)); langBtn.Position = UDim2.new(0.62, 0, 0.5, -11)
	local resetBtn = mkBtn("🛑หยุด", topBar, Color3.fromRGB(165, 55, 60), UDim2.new(0.20, -4, 0, 22)); resetBtn.Position = UDim2.new(0.79, 2, 0.5, -11)

	-- Validation Badge Banner
	local badgeFrame = Instance.new("Frame"); badgeFrame.Size = UDim2.new(1, 0, 0, 36); badgeFrame.BackgroundColor3 = Color3.fromRGB(26, 24, 44); badgeFrame.LayoutOrder = 1; badgeFrame.Parent = root
	Instance.new("UICorner", badgeFrame).CornerRadius = UDim.new(0, 6); local badgeStroke = stroke(badgeFrame, Color3.fromRGB(130, 95, 215), 1)
	local statusLbl = Instance.new("TextLabel"); statusLbl.Size = UDim2.new(1, -12, 1, -4); statusLbl.Position = UDim2.new(0, 6, 0, 2); statusLbl.BackgroundTransparency = 1
	statusLbl.Text = "🎬 v4-R15 พร้อมใช้งาน! (17 ข้อต่อ Hierarchy + ModuleScript + X-Sheet Director)"
	statusLbl.TextColor3 = Color3.fromRGB(210, 185, 255); statusLbl.Font = Enum.Font.GothamBold; statusLbl.TextSize = 10; statusLbl.TextWrapped = true; statusLbl.TextXAlignment = Enum.TextXAlignment.Left; statusLbl.Parent = badgeFrame

	local function setStatus(msg, isErr)
		statusLbl.Text = msg
		if isErr then
			statusLbl.TextColor3 = Color3.fromRGB(255, 130, 120)
			badgeFrame.BackgroundColor3 = Color3.fromRGB(45, 22, 24)
			badgeStroke.Color = Color3.fromRGB(190, 65, 65)
		else
			statusLbl.TextColor3 = Color3.fromRGB(145, 245, 195)
			badgeFrame.BackgroundColor3 = Color3.fromRGB(22, 34, 34)
			badgeStroke.Color = Color3.fromRGB(70, 175, 130)
		end
	end

	-- Pinned Player Bar
	local playBar = Instance.new("Frame"); playBar.Size = UDim2.new(1, 0, 0, 30); playBar.BackgroundTransparency = 1; playBar.LayoutOrder = 2; playBar.Parent = root
	local pbl = Instance.new("UIListLayout", playBar); pbl.FillDirection = Enum.FillDirection.Horizontal; pbl.Padding = UDim.new(0, 4)
	local playBtn = regT(mkBtn("▶ เล่น R15", playBar, Color3.fromRGB(45, 175, 95), UDim2.new(0.29, -3, 1, 0)), "▶ เล่น R15", "▶ Play R15")
	local loopBtn = mkBtn("Loop:OFF", playBar, Color3.fromRGB(60, 66, 80), UDim2.new(0.22, -3, 1, 0))
	local speedBtn = mkBtn("⏱ 1.0x", playBar, Color3.fromRGB(55, 70, 95), UDim2.new(0.20, -3, 1, 0))
	local rigBtn = regT(mkBtn("🧍เสกหุ่น R15", playBar, Color3.fromRGB(120, 80, 210), UDim2.new(0.29, -3, 1, 0)), "🧍เสกหุ่น R15", "🧍Spawn R15")

	-- 3 Clean Tabs
	local tabBar = Instance.new("Frame"); tabBar.Size = UDim2.new(1, 0, 0, 28); tabBar.BackgroundColor3 = Color3.fromRGB(24, 27, 38); tabBar.LayoutOrder = 3; tabBar.Parent = root
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 6); stroke(tabBar, Color3.fromRGB(58, 66, 92), 1)
	local tbl = Instance.new("UIListLayout", tabBar); tbl.FillDirection = Enum.FillDirection.Horizontal; tbl.Padding = UDim.new(0, 3)
	local tbp = Instance.new("UIPadding", tabBar); tbp.PaddingTop = UDim.new(0, 3); tbp.PaddingBottom = UDim.new(0, 3); tbp.PaddingLeft = UDim.new(0, 3); tbp.PaddingRight = UDim.new(0, 3)
	local tabPlayBtn = regT(mkBtn("1.สกิล R15", tabBar, Color3.fromRGB(125, 75, 215), UDim2.new(0.333, -2, 1, 0)), "1.สกิล R15", "1.R15 Skills")
	local tabImportBtn = regT(mkBtn("2.นำเข้าใหญ่", tabBar, Color3.fromRGB(36, 40, 54), UDim2.new(0.333, -2, 1, 0)), "2.นำเข้าใหญ่", "2.Heavy Import")
	local tabXSheetBtn = regT(mkBtn("3.X-Sheet", tabBar, Color3.fromRGB(36, 40, 54), UDim2.new(0.333, -2, 1, 0)), "3.X-Sheet", "3.X-Sheet")

	local pagePlay = Instance.new("Frame"); pagePlay.Size = UDim2.new(1, 0, 0, 10); pagePlay.AutomaticSize = Enum.AutomaticSize.Y; pagePlay.BackgroundTransparency = 1; pagePlay.LayoutOrder = 4; pagePlay.Parent = root
	Instance.new("UIListLayout", pagePlay).Padding = UDim.new(0, 6)
	local pageImport = Instance.new("Frame"); pageImport.Size = UDim2.new(1, 0, 0, 10); pageImport.AutomaticSize = Enum.AutomaticSize.Y; pageImport.BackgroundTransparency = 1; pageImport.Visible = false; pageImport.LayoutOrder = 4; pageImport.Parent = root
	Instance.new("UIListLayout", pageImport).Padding = UDim.new(0, 6)
	local pageXSheet = Instance.new("Frame"); pageXSheet.Size = UDim2.new(1, 0, 0, 10); pageXSheet.AutomaticSize = Enum.AutomaticSize.Y; pageXSheet.BackgroundTransparency = 1; pageXSheet.Visible = false; pageXSheet.LayoutOrder = 4; pageXSheet.Parent = root
	Instance.new("UIListLayout", pageXSheet).Padding = UDim.new(0, 6)

	local function switchTab(id)
		State.activeTab = id
		pagePlay.Visible = (id == "Play")
		pageImport.Visible = (id == "Import")
		pageXSheet.Visible = (id == "XSheet")
		tabPlayBtn.BackgroundColor3 = (id == "Play") and Color3.fromRGB(125, 75, 215) or Color3.fromRGB(36, 40, 54)
		tabImportBtn.BackgroundColor3 = (id == "Import") and Color3.fromRGB(50, 145, 195) or Color3.fromRGB(36, 40, 54)
		tabXSheetBtn.BackgroundColor3 = (id == "XSheet") and Color3.fromRGB(205, 115, 45) or Color3.fromRGB(36, 40, 54)
	end
	tabPlayBtn.MouseButton1Click:Connect(function() switchTab("Play") end)
	tabImportBtn.MouseButton1Click:Connect(function() switchTab("Import") end)
	tabXSheetBtn.MouseButton1Click:Connect(function() switchTab("XSheet") end)

	-- ================= TAB 1: R15 PRESETS & LIBRARY =================
	local infoCard = Instance.new("Frame"); infoCard.Size = UDim2.new(1, 0, 0, 56); infoCard.BackgroundColor3 = Color3.fromRGB(24, 28, 42); infoCard.Parent = pagePlay
	Instance.new("UICorner", infoCard).CornerRadius = UDim.new(0, 6); stroke(infoCard, Color3.fromRGB(95, 85, 165), 1)
	local infoTxt = Instance.new("TextLabel"); infoTxt.Size = UDim2.new(1, -12, 1, -8); infoTxt.Position = UDim2.new(0, 6, 0, 4); infoTxt.BackgroundTransparency = 1
	infoTxt.Text = "ยังไม่ได้เลือกสกิล R15 — คลิกการ์ดด้านล่างหรือนำเข้าผ่าน ModuleScript!"; infoTxt.TextColor3 = Color3.fromRGB(220, 232, 248); infoTxt.Font = Enum.Font.Gotham; infoTxt.TextSize = 10; infoTxt.TextWrapped = true; infoTxt.TextXAlignment = Enum.TextXAlignment.Left; infoTxt.Parent = infoCard

	local function updateInfoCard(limbs)
		local b = State.bundle
		if not b then return end
		local fc = #(b.animation and b.animation.frames or {})
		local vc = 0
		for _ in pairs(b.vfx or {}) do vc += 1 end
		local limbStr = (limbs and #limbs > 0) and (" (" .. table.concat(limbs, ", ") .. ")") or ""
		local stackStr = string.format("%s | %s | %s | %s", tostring(b.lifecycle), tostring(b.locomotion), tostring(b.boneMask), tostring(b.anchorDir))
		infoTxt.Text = (State.lang == "EN")
			and string.format("📦 R15 Skill: %s (17 Parts)\n🎬 %d Frames | ✨ %d VFX%s\n🔀 %s", tostring(b.name), fc, vc, limbStr, stackStr)
			or string.format("📦 สกิล R15: %s (ครบ 17 ข้อต่อ)\n🎬 %d เฟรม | ✨ VFX %d จุด%s\n🔀 %s", tostring(b.name), fc, vc, limbStr, stackStr)
	end

	regT(mkLbl("⚡ สกิล R15 สำเร็จรูป (17 ข้อต่อ Hierarchy เต็มสูบ):", pagePlay, 18, Color3.fromRGB(255, 205, 110)), "⚡ สกิล R15 สำเร็จรูป (17 ข้อต่อ Hierarchy เต็มสูบ):", "⚡ Ready R15 Skills (Full 17-Part Hierarchy):")
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 74); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.Parent = pagePlay
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 34); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, sp in ipairs(R15_PRESETS) do
		local b = regT(mkBtn(sp.th, grid, sp.col), sp.th, sp.en)
		b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, kind, bnd, limbs, report = Engine.decodePayload(sp.data, "Preset")
			if ok and kind == "bundle" then
				updateInfoCard(limbs)
				setStatus((State.lang == "EN") and report.badgeEN or report.badgeTH, false)
				Engine.playBundle()
			else
				setStatus(tostring(kind), true)
			end
		end)
	end

	regT(mkLbl("📚 คลังสกิล R15 ที่เซฟไว้ (ถาวร):", pagePlay, 18, Color3.fromRGB(170, 215, 255)), "📚 คลังสกิล R15 ที่เซฟไว้ (ถาวร):", "📚 Personal Saved R15 Skills:")
	local libRow = Instance.new("Frame"); libRow.Size = UDim2.new(1, 0, 0, 26); libRow.BackgroundTransparency = 1; libRow.Parent = pagePlay
	local libBox = Instance.new("TextBox"); libBox.Size = UDim2.new(0.60, -4, 1, 0); libBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); libBox.PlaceholderText = "ตั้งชื่อสกิล R15..."; libBox.Text = ""; libBox.TextColor3 = Color3.new(1, 1, 1); libBox.Font = Enum.Font.Gotham; libBox.TextSize = 10; libBox.Parent = libRow
	Instance.new("UICorner", libBox).CornerRadius = UDim.new(0, 5)
	local saveLibBtn = regT(mkBtn("💾 เซฟสกิล", libRow, Color3.fromRGB(65, 120, 200), UDim2.new(0.40, 0, 1, 0)), "💾 เซฟสกิล", "💾 Save Skill"); saveLibBtn.Position = UDim2.new(0.60, 0, 0, 0)
	local libGrid = Instance.new("Frame"); libGrid.Size = UDim2.new(1, 0, 0, 26); libGrid.AutomaticSize = Enum.AutomaticSize.Y; libGrid.BackgroundTransparency = 1; libGrid.Parent = pagePlay
	local lgl = Instance.new("UIGridLayout", libGrid); lgl.CellSize = UDim2.new(0.49, -2, 0, 26); lgl.CellPadding = UDim2.new(0, 4, 0, 4)

	local function refreshLibUI()
		for _, c in ipairs(libGrid:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
		local cnt = 0
		for name, rawJson in pairs(State.savedSkills) do
			cnt += 1
			local cell = Instance.new("Frame"); cell.BackgroundTransparency = 1; cell.Parent = libGrid
			local lb = mkBtn("🎬 " .. name, cell, Color3.fromRGB(75, 70, 155), UDim2.new(0.78, -2, 1, 0)); lb.TextSize = 10
			lb.MouseButton1Click:Connect(function()
				local ok, kind, _, limbs, report = Engine.decodePayload(rawJson, "Library")
				if ok and kind == "bundle" then
					updateInfoCard(limbs)
					setStatus((State.lang == "EN") and report.badgeEN or report.badgeTH, false)
					Engine.playBundle()
				end
			end)
			local db = mkBtn("X", cell, Color3.fromRGB(165, 55, 55), UDim2.new(0.22, 0, 1, 0)); db.Position = UDim2.new(0.78, 0, 0, 0)
			db.MouseButton1Click:Connect(function() State.savedSkills[name] = nil; Engine.saveLibrary(); refreshLibUI() end)
		end
		if cnt == 0 then mkBtn("(ยังไม่มีสกิล R15 ที่เซฟ)", libGrid, Color3.fromRGB(36, 40, 52)).AutoButtonColor = false end
	end
	saveLibBtn.MouseButton1Click:Connect(function()
		if not State.bundle then return end
		local n = libBox.Text; if n == "" then n = State.bundle.name or ("SkillR15_" .. tostring(math.random(10, 99))) end
		State.savedSkills[n] = HttpService:JSONEncode(State.bundle)
		Engine.saveLibrary(); libBox.Text = ""; refreshLibUI()
	end)

	-- ================= TAB 2: HEAVY PAYLOAD IMPORT (MODULESCRIPT / CHUNKS / JSON) =================
	regT(mkLbl("🚀 นำเข้าข้อมูลขนาดใหญ่ (บายพาสข้อจำกัด Textbox สำหรับ R15 / คัตซีนยาว):", pageImport, 18, Color3.fromRGB(130, 215, 255)), "🚀 นำเข้าข้อมูลขนาดใหญ่ (บายพาสข้อจำกัด Textbox สำหรับ R15 / คัตซีนยาว):", "🚀 Heavy Payload Import (Bypass Textbox Limits):")

	local modImportBtn = regT(mkBtn("📦 อ่านตรงจาก ModuleScript / StringValue ที่เลือกใน Explorer", pageImport, Color3.fromRGB(55, 130, 220), UDim2.new(1, 0, 0, 34)), "📦 อ่านตรงจาก ModuleScript / StringValue ที่เลือกใน Explorer", "📦 Import Selected ModuleScript / StringValue")
	local modImportExportBtn = regT(mkBtn("⚡ 1-Click: อ่าน ModuleScript -> Auto-Validator -> Export_R15!", pageImport, Color3.fromRGB(40, 175, 120), UDim2.new(1, 0, 0, 34)), "⚡ 1-Click: อ่าน ModuleScript -> Auto-Validator -> Export_R15!", "⚡ 1-Click: ModuleScript -> Auto-Validate -> Export_R15!")

	regT(mkLbl("🧩 Multi-Chunk Stream หรือวาง JSON ตรง:", pageImport, 18, Color3.fromRGB(190, 220, 255)), "🧩 Multi-Chunk Stream หรือวาง JSON ตรง:", "🧩 Multi-Chunk Stream or Direct JSON:")
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 95); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(190, 235, 255)
	jsonBox.PlaceholderText = "วาง JSON สกิล R15 หรือก้อน Chunk ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.Parent = pageImport
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(65, 115, 165), 1)

	local chunkRow = Instance.new("Frame"); chunkRow.Size = UDim2.new(1, 0, 0, 26); chunkRow.BackgroundTransparency = 1; chunkRow.Parent = pageImport
	local crl = Instance.new("UIListLayout", chunkRow); crl.FillDirection = Enum.FillDirection.Horizontal; crl.Padding = UDim.new(0, 4)
	local addChunkBtn = mkBtn("➕ เพิ่ม Chunk (0)", chunkRow, Color3.fromRGB(70, 95, 155), UDim2.new(0.42, -2, 1, 0))
	local mergeChunkBtn = mkBtn("🔗 รวม & นำเข้า", chunkRow, Color3.fromRGB(50, 150, 125), UDim2.new(0.38, -2, 1, 0))
	local clrChunkBtn = mkBtn("ล้าง", chunkRow, Color3.fromRGB(120, 55, 65), UDim2.new(0.20, -2, 1, 0))

	local jRow2 = Instance.new("Frame"); jRow2.Size = UDim2.new(1, 0, 0, 28); jRow2.BackgroundTransparency = 1; jRow2.Parent = pageImport
	local jrl2 = Instance.new("UIListLayout", jRow2); jrl2.FillDirection = Enum.FillDirection.Horizontal; jrl2.Padding = UDim.new(0, 4)
	local importJsonBtn = regT(mkBtn("📥 นำเข้า JSON & เล่น", jRow2, Color3.fromRGB(115, 75, 205), UDim2.new(0.55, -2, 1, 0)), "📥 นำเข้า JSON & เล่น", "📥 Import JSON & Play")
	local exportR15Btn = regT(mkBtn("📤 Export_R15", jRow2, Color3.fromRGB(45, 165, 105), UDim2.new(0.45, -2, 1, 0)), "📤 Export_R15", "📤 Export_R15")

	local aiPromptBtn = regT(mkBtn("🤖 สร้าง AI Mega-Prompt v4 (R15 17-Joints + Stacking)", pageImport, Color3.fromRGB(130, 75, 195), UDim2.new(1, 0, 0, 30)), "🤖 สร้าง AI Mega-Prompt v4 (R15 17-Joints + Stacking)", "🤖 Generate v4 R15 AI Mega-Prompt")

	local function handleImportResult(ok, kind, payload, limbs, report)
		if not ok then
			setStatus(tostring(kind), true)
			return false
		end
		if kind == "xsheet" then
			setStatus(report.badgeTH, false)
			switchTab("XSheet")
			Engine.playXSheet()
		else
			updateInfoCard(limbs)
			setStatus((State.lang == "EN") and report.badgeEN or report.badgeTH, false)
			Engine.playBundle()
		end
		return true
	end

	modImportBtn.MouseButton1Click:Connect(function()
		handleImportResult(Engine.importFromSelection())
	end)
	modImportExportBtn.MouseButton1Click:Connect(function()
		local ok, kind, payload, limbs, report = Engine.importFromSelection()
		if not handleImportResult(ok, kind, payload, limbs, report) then return end
		if kind == "bundle" then
			local okE, msg = Engine.exportR15ToWorkspace()
			setStatus(tostring(msg), not okE)
		else
			local okE, msg = Engine.exportXSheetToWorkspace()
			setStatus(tostring(msg), not okE)
		end
	end)

	addChunkBtn.MouseButton1Click:Connect(function()
		if jsonBox.Text == "" then return end
		table.insert(State.chunks, jsonBox.Text)
		jsonBox.Text = ""
		addChunkBtn.Text = string.format("➕ เพิ่ม Chunk (%d)", #State.chunks)
		setStatus(string.format("🧩 เก็บ Chunk #%d แล้ว (รวม %d ก้อน)", #State.chunks, #State.chunks), false)
	end)
	mergeChunkBtn.MouseButton1Click:Connect(function()
		if jsonBox.Text ~= "" then table.insert(State.chunks, jsonBox.Text); jsonBox.Text = "" end
		if #State.chunks == 0 then setStatus("ยังไม่มี Chunk ที่เก็บไว้!", true); return end
		local merged = table.concat(State.chunks, "")
		local chunkCnt = #State.chunks
		State.chunks = {}
		addChunkBtn.Text = "➕ เพิ่ม Chunk (0)"
		handleImportResult(Engine.decodePayload(merged, string.format("Multi-Chunk(%d)", chunkCnt)))
	end)
	clrChunkBtn.MouseButton1Click:Connect(function()
		State.chunks = {}; jsonBox.Text = ""; addChunkBtn.Text = "➕ เพิ่ม Chunk (0)"
	end)
	importJsonBtn.MouseButton1Click:Connect(function()
		handleImportResult(Engine.decodePayload(jsonBox.Text, "JSON"))
	end)
	exportR15Btn.MouseButton1Click:Connect(function()
		local ok, msg = Engine.exportR15ToWorkspace()
		setStatus(tostring(msg), not ok)
	end)
	aiPromptBtn.MouseButton1Click:Connect(function()
		local prompt = [=[Generate ONLY a valid JSON for Craftsman Skill Studio v4 (R15 17-Joints, no markdown):
{"format":"craftsman_bundle","v":4,"rig":"R15","name":"SkillR15","lifecycle":"Instant","locomotion":"FreeWalk","boneMask":"UpperBody","anchorDir":"Front","combat":{"dmg":55,"radius":18,"knockback":70},"animation":{"mod":"None","frames":[{"n":"Windup","d":0.2,"m":"Snappy","v":false,"p":{"RT":[0,-0.4,0,-12,-30,0],"UT":[0,0,0,-15,-25,0],"RUA":[0,0,0,100,20,30],"RLA":[0,0,0,60,0,0]}},{"n":"Impact","d":0.16,"m":"Impact","v":"ALL","p":{"RT":[0,0.2,-0.5,-10,40,0],"RUA":[0,0,0,-25,-50,-20],"RLA":[0,0,0,15,0,0]}},{"n":"Recover","d":0.35,"m":"Smooth","v":false,"p":{"RT":[0,0,0,0,0,0]}}]},"vfx":{"Slot_Right":{"limb":"Right","scale":1.3,"layers":[{"t":"SlashArc","c1":[255,110,75],"c2":[255,235,150],"sz":[5.0,16.0],"d":0}]}}}
R15 Joints: RT,UT,NK,LUA,LLA,LH,RUA,RLA,RH,LUL,LLL,LF,RUL,RLL,RF = [px,py,pz,rxDeg,ryDeg,rzDeg] (round to 3 decimals). ALWAYS end with Recover frame. For long R15 skills (>25KB), output as Luau ModuleScript returning the table.
Theme: [DESCRIBE YOUR R15 SKILL HERE]]=]
		jsonBox.Text = prompt
		print("[Craftsman v4-R15 AI Mega-Prompt]\n" .. prompt)
		setStatus("🤖 สร้าง AI Mega-Prompt v4 (R15) แล้ว!", false)
	end)

	-- ================= TAB 3: X-SHEET DIRECTOR (craftsman_xsheet) =================
	regT(mkLbl("🎬 ตารางสตอรีบอร์ดตัวเลข (craftsman_xsheet v3/v4 — 6 คอลัมน์):", pageXSheet, 18, Color3.fromRGB(255, 190, 110)), "🎬 ตารางสตอรีบอร์ดตัวเลข (craftsman_xsheet v3/v4 — 6 คอลัมน์):", "🎬 Numeric X-Sheet Director (6-Column Timeline):")
	local xsBox = Instance.new("TextBox")
	xsBox.Size = UDim2.new(1, 0, 0, 110); xsBox.BackgroundColor3 = Color3.fromRGB(18, 16, 22); xsBox.TextColor3 = Color3.fromRGB(255, 225, 165)
	xsBox.PlaceholderText = "วาง craftsman_xsheet JSON ที่นี่... (รองรับ Wildcard -1 และ SharedLookupDictionary)"; xsBox.Text = SAMPLE_XSHEET_JSON; xsBox.Font = Enum.Font.Code; xsBox.TextSize = 10
	xsBox.MultiLine = true; xsBox.TextWrapped = true; xsBox.ClipsDescendants = true; xsBox.ClearTextOnFocus = false; xsBox.Parent = pageXSheet
	Instance.new("UICorner", xsBox).CornerRadius = UDim.new(0, 6); stroke(xsBox, Color3.fromRGB(195, 115, 45), 1)

	local xsRow = Instance.new("Frame"); xsRow.Size = UDim2.new(1, 0, 0, 30); xsRow.BackgroundTransparency = 1; xsRow.Parent = pageXSheet
	local xsrl = Instance.new("UIListLayout", xsRow); xsrl.FillDirection = Enum.FillDirection.Horizontal; xsrl.Padding = UDim.new(0, 4)
	local xsPlayBtn = regT(mkBtn("▶ รันฉาก X-Sheet", xsRow, Color3.fromRGB(215, 115, 40), UDim2.new(0.54, -2, 1, 0)), "▶ รันฉาก X-Sheet", "▶ Play X-Sheet")
	local xsExportBtn = regT(mkBtn("📤 Export X-Sheet", xsRow, Color3.fromRGB(45, 160, 110), UDim2.new(0.46, -2, 1, 0)), "📤 Export X-Sheet", "📤 Export X-Sheet")
	local xsSampleBtn = regT(mkBtn("📋 โหลดตัวอย่าง Boss Showdown ", pageXSheet, Color3.fromRGB(70, 78, 105), UDim2.new(1, 0, 0, 26)), "📋 โหลดตัวอย่าง Boss Showdown ", "📋 Load Boss Showdown Sample")

	xsPlayBtn.MouseButton1Click:Connect(function()
		local ok, _, badge = Engine.decodeXSheet(xsBox.Text, "XSheetBox")
		if ok then
			setStatus(badge, false)
			Engine.playXSheet()
		else
			setStatus(tostring(badge or "X-Sheet Error"), true)
		end
	end)
	xsExportBtn.MouseButton1Click:Connect(function()
		local ok, _, badge = Engine.decodeXSheet(xsBox.Text, "XSheetBox")
		if not ok then setStatus(tostring(badge), true); return end
		local okE, msg = Engine.exportXSheetToWorkspace()
		setStatus(tostring(msg), not okE)
	end)
	xsSampleBtn.MouseButton1Click:Connect(function()
		xsBox.Text = SAMPLE_XSHEET_JSON
		setStatus("📋 โหลดตัวอย่าง X-Sheet Boss Showdown แล้ว!", false)
	end)

	-- Wire Pinned Bar Actions
	playBtn.MouseButton1Click:Connect(function()
		if State.activeTab == "XSheet" and State.xsheet then
			Engine.playXSheet()
			return
		end
		if not State.bundle then
			local ok, _, _, limbs, report = Engine.decodePayload(R15_PRESETS[1].data, "Preset")
			if ok then updateInfoCard(limbs); setStatus(report.badgeTH, false) end
		end
		Engine.playBundle()
	end)
	loopBtn.MouseButton1Click:Connect(function()
		State.loopMode = not State.loopMode
		loopBtn.Text = State.loopMode and "Loop:ON" or "Loop:OFF"
		loopBtn.BackgroundColor3 = State.loopMode and Color3.fromRGB(55, 130, 215) or Color3.fromRGB(60, 66, 80)
		if State.loopMode and not State.isPlaying then Engine.playBundle() end
	end)
	speedBtn.MouseButton1Click:Connect(function()
		if State.timeScale == 1.0 then
			State.timeScale = 1.5; speedBtn.Text = "⚡ 1.5x"; speedBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 115)
		elseif State.timeScale == 1.5 then
			State.timeScale = 2.0; speedBtn.Text = "🚀 2.0x"; speedBtn.BackgroundColor3 = Color3.fromRGB(215, 95, 45)
		elseif State.timeScale == 2.0 then
			State.timeScale = 0.5; speedBtn.Text = "🐢 0.5x"; speedBtn.BackgroundColor3 = Color3.fromRGB(185, 125, 40)
		else
			State.timeScale = 1.0; speedBtn.Text = "⏱ 1.0x"; speedBtn.BackgroundColor3 = Color3.fromRGB(55, 70, 95)
		end
	end)
	rigBtn.MouseButton1Click:Connect(function()
		local r = Engine.spawnOrFindRig(true)
		if State.bundle then Engine.attachBundleVFXToRig(r, State.bundle) end
		setStatus("🧍 เสกหุ่น R15 (SkillDummy_R15 — 17 ชิ้น) หน้ากล้องแล้ว!", false)
	end)
	resetBtn.MouseButton1Click:Connect(function()
		State.loopMode = false; loopBtn.Text = "Loop:OFF"; loopBtn.BackgroundColor3 = Color3.fromRGB(60, 66, 80)
		Engine.stop()
		setStatus("🛑 หยุดและคืนค่ากล้อง + ล้าง Temp 0-Leak สำเร็จ!", false)
	end)
	langBtn.MouseButton1Click:Connect(function()
		State.lang = (State.lang == "TH") and "EN" or "TH"
		local en = (State.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		resetBtn.Text = en and "🛑Abort" or "🛑หยุด"
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
		updateInfoCard()
	end)

	plugin.Unloading:Connect(function()
		Engine.stop()
	end)

	refreshLibUI()
end

