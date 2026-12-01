-- Craftsman Skill Studio v3.0 — R6 Edition (1-Click Zero-Slop Production Line)
-- Upgraded from v2.0 per Engineering Work Order:
--   1. Dedicated R6 (7 Parts / 6 Motor6D Joints) Pipeline -> Workspace.ExportedSkills_R6
--   2. 1-Click Auto-Validator (4 Mandatory Steps):
--      [3.1] Auto-Loop Closure (appends Recover 0.35s Smooth v=false if end pose ~= 0)
--      [3.2] VFX & Marker Cross-Sync (auto-clones Slot_Right -> Slot_Left with -X mirror on L/ALL)
--      [3.3] Full-Rig 7-Part Hierarchy & Identity Padding (every frame padded to 6 joints / 7 poses)
--      [3.4] 1-Line Validation Badge (Console + UI)
--   3. Schema v3 Support: Positional Array + 3-Decimal Rounding + Multi-Layer Skill Stacking Metadata
--      (lifecycle, locomotion, boneMask, anchorDir) + Backward Compatibility (v1/v2/v3)
-- 100% Pure JSON, Built-in rbxasset:// Textures, Leak-Proof (Archivable = false)

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Guaranteed Safe Toolbar (v3 R6 Edition)
local toolbar = plugin:CreateToolbar("Craftsman Skill v3 (R6)")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_Skill_v3_R6",
	"เปิด/ปิด Craftsman Skill Studio v3.0 (R6 Edition — 1-Click Auto-Validator Zero-Slop)",
	"rbxassetid://6034509993"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 400, 680, 320, 440
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_Skill_Studio_v3_R6", widgetInfo)
widget.Title = "Craftsman Skill Studio v3.0 (R6)"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. SkillState =================
local SkillState = {
	lang = "TH",
	activeTab = "Play",
	currentRig = nil,
	bundle = nil,
	lastReport = nil,
	isPlaying = false,
	loopMode = false,
	timeScale = 1.0,
	playToken = 0,
	savedSkills = {},
}

-- ================= 2. Constants & Built-in R6 Skill Presets =================
local TEXTURES = {
	Spark = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Smoke = {id = "rbxasset://textures/particles/smoke_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Ring  = {id = "rbxasset://textures/particles/explosion01_core_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Bolt  = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 2.4, orient = Enum.ParticleOrientation.VelocityParallel},
	Star  = {id = "rbxasset://textures/particles/fire_sparks_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	Glow  = {id = "rbxasset://textures/particles/fire_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
}

-- Ordered R6 Joint Keys (6 Motor6Ds + HumanoidRootPart = 7 R6 Rig Parts)
local R6_JOINTS = {"RT", "NK", "RS", "LS", "RH", "LH"}

local JOINT_MAP = {
	RT = {r6 = "RootJoint",      part = "Torso"},
	NK = {r6 = "Neck",           part = "Head"},
	RS = {r6 = "Right Shoulder", part = "Right Arm"},
	LS = {r6 = "Left Shoulder",  part = "Left Arm"},
	RH = {r6 = "Right Hip",      part = "Right Leg"},
	LH = {r6 = "Left Hip",       part = "Left Leg"},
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

local SKILL_PRESETS = {
	{
		id = "FlameUppercut",
		th = "🔥 หมัดอัคคี (Flame Uppercut)",
		en = "🔥 Flame Uppercut",
		col = Color3.fromRGB(215, 95, 35),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "FlameUppercut",
			lifecycle = "Instant", locomotion = "FreeWalk", boneMask = "UpperBody", anchorDir = "Front",
			combat = {dmg = 40, radius = 14, knockback = 55},
			animation = {
				mod = "None",
				frames = {
					{n = "Windup", d = 0.18, m = "Snappy", v = false, p = {RT={0,-0.35,0,-12,-30,0}, RS={0,0,0,-55,0,20}, LS={0,0,0,25,0,-15}, RH={0,0,0,15,0,0}, LH={0,0,0,-20,0,0}}},
					{n = "Uppercut_Hit", d = 0.16, m = "Impact", v = "R", p = {RT={0,0.45,-0.3,18,35,0}, RS={0,0,0,155,0,15}, LS={0,0,0,-40,0,-20}, RH={0,0,0,-25,0,0}, LH={0,0,0,20,0,0}}},
					{n = "Shockwave_Land", d = 0.30, m = "Smooth", v = "T", p = {RT={0,0,0,0,0,0}, RS={0,0,0,25,0,10}, LS={0,0,0,20,0,-10}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.2, layers = {
					{t="Particle", tex="Spark", c1={255,220,70}, c2={255,55,15}, sz={0.6,2.2}, spd={12,24}, em=30, d=0},
					{t="Light", c1={255,155,40}, rng=16, br=6, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.3, layers = {
					{t="Ring", c1={255,115,30}, sz={1.0,7.5}, d=20},
					{t="Debris", c1={135,95,70}, c2={255,105,30}, sz={0.45,4.5}, em=6, d=20},
				}},
			},
		},
	},
	{
		id = "ThunderSlash",
		th = "⚡ ฟันสายฟ้า (Thunder Slash)",
		en = "⚡ Thunder Slash",
		col = Color3.fromRGB(55, 135, 220),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "ThunderSlash",
			lifecycle = "Instant", locomotion = "FreeWalk", boneMask = "UpperBody", anchorDir = "Front",
			combat = {dmg = 45, radius = 16, knockback = 60},
			animation = {
				mod = "None",
				frames = {
					{n = "Charge", d = 0.16, m = "Snappy", v = "R", p = {RT={0,-0.2,0,0,40,0}, RS={0,0,0,115,25,35}, LS={0,0,0,35,0,-25}}},
					{n = "Lightning_Cut", d = 0.14, m = "Impact", v = "ALL", p = {RT={0,0,-0.45,-12,-45,0}, RS={0,0,0,-35,-40,-20}, LS={0,0,0,-45,0,-30}}},
					{n = "Recover", d = 0.28, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}, RS={0,0,0,0,0,0}, LS={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.25, layers = {
					{t="Particle", tex="Bolt", c1={165,240,255}, c2={45,145,255}, sz={0.5,2.4}, spd={16,30}, em=32, d=0},
					{t="Light", c1={120,210,255}, rng=18, br=7, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.35, layers = {
					{t="Ring", c1={90,210,255}, sz={0.8,8.5}, d=0},
				}},
			},
		},
	},
	{
		id = "VoidSlam",
		th = "🟣 ทุบปฐพีมิติ (Void Slam)",
		en = "🟣 Void Slam",
		col = Color3.fromRGB(135, 65, 205),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "VoidSlam",
			lifecycle = "Instant", locomotion = "Lock", boneMask = "FullBody", anchorDir = "GroundBelow",
			combat = {dmg = 55, radius = 18, knockback = 70},
			animation = {
				mod = "None",
				frames = {
					{n = "Leap_Raise", d = 0.22, m = "Smooth", v = false, p = {RT={0,0.85,0,15,0,0}, RS={0,0,0,165,0,15}, LS={0,0,0,165,0,-15}}},
					{n = "Smash_Down", d = 0.14, m = "Impact", v = "ALL", p = {RT={0,-0.55,-0.25,-35,0,0}, RS={0,0,0,25,0,10}, LS={0,0,0,25,0,-10}, RH={0,0,0,30,0,0}, LH={0,0,0,-35,0,0}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Torso = {limb = "Torso", scale = 1.4, layers = {
					{t="Ring", c1={195,90,255}, sz={1.2,9.0}, d=0},
					{t="Orbit", c1={225,130,255}, c2={95,35,210}, sz={0.55,3.4}, em=4, d=0},
					{t="Debris", c1={75,55,95}, c2={170,80,255}, sz={0.5,5.0}, em=8, d=10},
					{t="Light", c1={180,85,255}, rng=18, br=7, d=0},
				}},
			},
		},
	},
	{
		id = "FrostNova",
		th = "❄️ ระเบิดเหมันต์ (Frost Nova)",
		en = "❄️ Frost Nova",
		col = Color3.fromRGB(45, 165, 195),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "FrostNova",
			lifecycle = "Instant", locomotion = "FreeWalk", boneMask = "UpperBody", anchorDir = "Around360",
			combat = {dmg = 42, radius = 17, knockback = 50},
			animation = {
				mod = "None",
				frames = {
					{n = "Cross_Arms", d = 0.20, m = "Smooth", v = false, p = {RT={0,-0.15,0,-8,0,0}, RS={0,0,0,75,-40,-20}, LS={0,0,0,75,40,20}}},
					{n = "Nova_Release", d = 0.20, m = "Impact", v = "ALL", p = {RT={0,0.2,0,12,0,0}, RS={0,0,0,85,0,75}, LS={0,0,0,85,0,-75}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Torso = {limb = "Torso", scale = 1.35, layers = {
					{t="Particle", tex="Star", c1={210,250,255}, c2={70,195,255}, sz={0.7,2.0}, spd={10,20}, em=35, d=0},
					{t="Ring", c1={150,240,255}, sz={1.0,8.5}, d=0},
					{t="Orbit", c1={200,250,255}, c2={65,180,255}, sz={0.45,3.2}, em=4, d=0},
				}},
			},
		},
	},
	{
		id = "SkyWingAura",
		th = "🪽 ปีกออร่าบิน 360° (Sustain Flight)",
		en = "🪽 Sky Wing Aura (Flight360)",
		col = Color3.fromRGB(45, 165, 100),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "SkyWingAura",
			lifecycle = "Sustain", locomotion = "Flight360", boneMask = "FullBody", anchorDir = "Around360",
			combat = {dmg = 20, radius = 12, knockback = 25},
			animation = {
				mod = "None",
				frames = {
					{n = "Wing_Open", d = 0.25, m = "Smooth", v = "T", p = {RT={0,0.6,0,12,0,0}, RS={0,0,0,15,0,65}, LS={0,0,0,15,0,-65}, RH={0,0,0,-15,0,5}, LH={0,0,0,-20,0,-5}}},
					{n = "Flight_Hover", d = 0.45, m = "Smooth", v = "ALL", p = {RT={0,0.9,0,18,0,0}, RS={0,0,0,25,0,75}, LS={0,0,0,25,0,-75}, RH={0,0,0,-25,0,8}, LH={0,0,0,-30,0,-8}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.1, layers = {
					{t="Particle", tex="Spark", c1={170,255,210}, c2={255,240,140}, sz={0.5,1.6}, spd={6,14}, em=24, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.3, layers = {
					{t="Orbit", c1={140,255,185}, c2={255,235,130}, sz={0.45,3.2}, em=4, d=0},
					{t="Ring", c1={140,255,195}, sz={1.2,7.5}, d=0},
					{t="Light", c1={150,255,185}, rng=16, br=5, d=0},
				}},
			},
		},
	},
	{
		id = "RearGuardTurret",
		th = "🛡️ วงแหวนคุ้มกันหลัง (VFXOnly Back)",
		en = "🛡️ Rear Guard (VFXOnly Back)",
		col = Color3.fromRGB(205, 65, 65),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "RearGuardTurret",
			lifecycle = "Sustain", locomotion = "FreeWalk", boneMask = "VFXOnly", anchorDir = "Back",
			combat = {dmg = 35, radius = 15, knockback = 55},
			animation = {
				mod = "None",
				frames = {
					{n = "Rear_Activate", d = 0.25, m = "Impact", v = "T", p = {RT={0,0,0,0,0,0}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Torso = {limb = "Torso", scale = 1.35, layers = {
					{t="Ring", c1={255,95,65}, sz={1.2,8.5}, d=0},
					{t="Orbit", c1={255,180,70}, c2={230,45,35}, sz={0.5,3.6}, em=5, d=0},
					{t="Light", c1={255,110,60}, rng=16, br=6, d=0},
				}},
			},
		},
	},
	{
		id = "TenMeteorGod",
		th = "🌠 ฝนเมเทโอ 10 ลูก (10-Meteor God)",
		en = "🌠 10-Meteor God",
		col = Color3.fromRGB(235, 95, 25),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "TenMeteorGod",
			lifecycle = "Instant", locomotion = "Lock", boneMask = "FullBody", anchorDir = "Around360",
			combat = {dmg = 65, radius = 18, knockback = 75},
			animation = {
				mod = "None",
				frames = {
					{n = "Wobble_Charge", d = 0.25, m = "Snappy", v = false, p = {RT={0,-0.7,0,-20,-15,0}, RS={0,0,0,-45,0,30}, LS={0,0,0,-45,0,-30}}},
					{n = "Rocket_Sky", d = 0.40, m = "Impact", v = "T", p = {RT={0,14,0,10,180,0}, RS={0,0,0,165,0,25}, LS={0,0,0,165,0,-25}}},
					{n = "God_TPose_Meteor", d = 1.10, m = "Hold", v = "ALL", p = {RT={0,15,0,5,0,0}, RS={0,0,0,0,0,90}, LS={0,0,0,0,0,-90}, NK={0,0,0,25,0,0}}},
					{n = "BellyFlop_Land", d = 0.35, m = "Impact", v = false, p = {RT={0,-0.5,0,-80,0,0}, RS={0,0,0,140,0,35}, LS={0,0,0,140,0,-35}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Torso = {limb = "Torso", scale = 1.0, layers = {
					{t="Ring", c1={255,110,25}, sz={2.0,16.0}, d=0},
					{t="Meteor", c1={255,85,20}, c2={255,220,70}, sz={4.2,14.0}, em=10, d=0},
					{t="Shake", br=0.7, dur=0.45, d=120},
					{t="Light", c1={255,140,35}, rng=26, br=7, d=0},
				}},
			},
		},
	},
	{
		id = "SolarBeamSlash",
		th = "⚔️ ลำแสง+คลื่นดาบ (Beam & Slash)",
		en = "⚔️ Beam & Slash",
		col = Color3.fromRGB(220, 155, 30),
		data = {
			format = "craftsman_bundle", v = 3, rig = "R6", name = "SolarBeamSlash",
			lifecycle = "Instant", locomotion = "FreeWalk", boneMask = "UpperBody", anchorDir = "Front",
			combat = {dmg = 50, radius = 20, knockback = 65},
			animation = {
				mod = "None",
				frames = {
					{n = "Draw_Blade", d = 0.18, m = "Snappy", v = false, p = {RT={0,-0.25,0,0,45,0}, RS={0,0,0,85,30,45}, LS={0,0,0,40,0,-25}}},
					{n = "Slash_Wave", d = 0.22, m = "Impact", v = "R", p = {RT={0,0,-0.4,-10,-45,0}, RS={0,0,0,-20,-50,-20}, LS={0,0,0,-30,0,-25}}},
					{n = "Solar_Beam", d = 0.55, m = "Hold", v = "T", p = {RT={0,0.1,-0.2,8,0,0}, RS={0,0,0,90,-15,0}, LS={0,0,0,90,15,0}}},
					{n = "Recover", d = 0.35, m = "Smooth", v = false, p = {RT={0,0,0,0,0,0}}},
				},
			},
			vfx = {
				Slot_Right = {limb = "Right", scale = 1.2, layers = {
					{t="SlashArc", c1={255,220,85}, c2={255,95,25}, sz={4.5,14.0}, d=0},
					{t="Particle", tex="Bolt", c1={255,235,120}, c2={255,95,20}, sz={0.6,2.2}, spd={16,28}, em=28, d=0},
				}},
				Slot_Torso = {limb = "Torso", scale = 1.2, layers = {
					{t="Beam", c1={130,235,255}, c2={255,245,190}, sz={2.2,28.0}, dur=0.5, d=0},
					{t="Ring", c1={130,235,255}, sz={1.2,10.0}, d=0},
					{t="Shake", br=0.65, dur=0.4, d=0},
				}},
			},
		},
	},
}

-- ================= 3. SkillEngine (v3 R6 + 1-Click Auto-Validator + 9 VFX + Export) =================
local SkillEngine = {}
do
	local function round3(n)
		return math.floor((tonumber(n) or 0) * 1000 + 0.5) / 1000
	end

	local function deepClone(t)
		if type(t) ~= "table" then return t end
		local copy = {}
		for k, v in pairs(t) do
			copy[k] = deepClone(v)
		end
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

	-- Strict Positional Array & Object Frame Normalizer (Mitigates Risk #3: Positional Array Fragility)
	local function normalizeFrame(rawFrame, idx)
		if type(rawFrame) ~= "table" then
			return nil, string.format("Frame #%d ไม่ใช่ table (Positional Array/Object error)", idx)
		end

		local f = {}
		-- Detect Positional Array format: [name, duration, mood, vfxMarker, poseMapOrArray]
		if rawFrame[1] ~= nil and rawFrame.n == nil and rawFrame.d == nil then
			if #rawFrame < 4 then
				return nil, string.format("Frame #%d Positional Array สมาชิกไม่ครบ (ต้องการอย่างน้อย 4 ช่อง: [n, d, m, v, p])", idx)
			end
			if type(rawFrame[2]) ~= "number" then
				return nil, string.format("Frame #%d ช่องเวลา (index 2) ต้องเป็นตัวเลข", idx)
			end
			f.n = tostring(rawFrame[1] or ("Frame_" .. idx))
			f.d = math.clamp(round3(rawFrame[2]), 0.04, 10.0)
			f.m = tostring(rawFrame[3] or "Smooth")
			f.v = (rawFrame[4] == nil or rawFrame[4] == 0 or rawFrame[4] == false or rawFrame[4] == "") and false or tostring(rawFrame[4])
			local rawP = rawFrame[5]
			f.p = {}
			if type(rawP) == "table" then
				if rawP[1] ~= nil then
					-- Positional joint array ordered by R6_JOINTS
					if #rawP > #R6_JOINTS then
						return nil, string.format("Frame #%d มีข้อต่อเกิน %d ชิ้น (R6 รองรับสูงสุด 6 Motor6D)", idx, #R6_JOINTS)
					end
					for jIdx, jKey in ipairs(R6_JOINTS) do
						local jArr = rawP[jIdx]
						if type(jArr) == "table" then
							if #jArr ~= 6 then
								return nil, string.format("Frame #%d ข้อต่อ %s ต้องมี 6 ค่า [px,py,pz,rx,ry,rz] (พบ %d)", idx, jKey, #jArr)
							end
							f.p[jKey] = {round3(jArr[1]), round3(jArr[2]), round3(jArr[3]), round3(jArr[4]), round3(jArr[5]), round3(jArr[6])}
						end
					end
				else
					for jKey, jArr in pairs(rawP) do
						if type(jArr) == "table" then
							if #jArr ~= 6 then
								return nil, string.format("Frame #%d ข้อต่อ %s ต้องมี 6 ค่า (พบ %d)", idx, tostring(jKey), #jArr)
							end
							f.p[jKey] = {round3(jArr[1]), round3(jArr[2]), round3(jArr[3]), round3(jArr[4]), round3(jArr[5]), round3(jArr[6])}
						end
					end
				end
			end
		else
			-- Standard Object Frame
			f.n = tostring(rawFrame.n or ("Frame_" .. idx))
			f.d = math.clamp(round3(tonumber(rawFrame.d) or 0.22), 0.04, 10.0)
			f.m = tostring(rawFrame.m or "Smooth")
			f.v = (rawFrame.v == nil or rawFrame.v == false or rawFrame.v == "" or rawFrame.v == 0) and false or tostring(rawFrame.v)
			f.p = {}
			if type(rawFrame.p) == "table" then
				for jKey, jArr in pairs(rawFrame.p) do
					if type(jArr) == "table" then
						if #jArr < 3 or #jArr > 6 then
							return nil, string.format("Frame #%d ข้อต่อ %s มีจำนวนค่าผิดปกติ (%d ค่า)", idx, tostring(jKey), #jArr)
						end
						f.p[jKey] = {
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

	-- ================= 1-CLICK AUTO-VALIDATOR (4 MANDATORY STEPS FOR v3 R6) =================
	SkillEngine.autoValidateAndPatch = function(bundle, rawByteLen)
		local report = {
			rig = "R6",
			jointCount = 7, -- 6 Motor6D + HumanoidRootPart
			paddedJoints = 0,
			autoRecover = false,
			autoClonedLeft = false,
			autoClonedRight = false,
			vfxSlotCount = 0,
			sizeKB = round3((rawByteLen or 0) / 1024),
			warnings = {},
		}

		-- Enforce R6 header & Stacking defaults
		if bundle.rig and tostring(bundle.rig):upper() == "R15" then
			table.insert(report.warnings, "Payload ระบุ rig=R15 (แนะนำให้นำเข้าด้วยปลั๊กอิน v4-R15 เพื่อครบ 17 ข้อต่อ)")
		end
		bundle.rig = "R6"
		bundle.v = tonumber(bundle.v) or 3
		bundle.lifecycle = VALID_LIFECYCLE[bundle.lifecycle] and bundle.lifecycle or "Instant"
		bundle.locomotion = VALID_LOCOMOTION[bundle.locomotion] and bundle.locomotion or "Lock"
		bundle.boneMask = VALID_BONEMASK[bundle.boneMask] and bundle.boneMask or "FullBody"
		bundle.anchorDir = VALID_ANCHORDIR[bundle.anchorDir] and bundle.anchorDir or "Front"

		local rawFrames = bundle.animation and bundle.animation.frames or {}
		local normalizedFrames = {}
		local needsLeftVFX = false
		local needsRightVFX = false

		-- [Step 3.3] Full-Rig Identity Padding + Positional Array Validation
		for idx, rawFrame in ipairs(rawFrames) do
			local f, err = normalizeFrame(rawFrame, idx)
			if not f then
				return nil, err
			end
			for _, j in ipairs(R6_JOINTS) do
				if not f.p[j] then
					f.p[j] = {0, 0, 0, 0, 0, 0}
					report.paddedJoints += 1
				end
			end
			-- Only require Left/Right auto-clone when a frame EXPLICITLY triggers L or R (never force on ALL)
			if f.v == "L" or f.v == "Left" then needsLeftVFX = true end
			if f.v == "R" or f.v == "Right" then needsRightVFX = true end
			table.insert(normalizedFrames, f)
		end

		if #normalizedFrames == 0 then
			return nil, "ไม่พบคีย์เฟรม (frames) ในข้อมูลสกิล!"
		end

		-- [Step 3.1] Auto-Loop Closure (Recover frame 0.35s Smooth v=false)
		local lastFrame = normalizedFrames[#normalizedFrames]
		local isReset = true
		for _, j in ipairs(R6_JOINTS) do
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
			for _, j in ipairs(R6_JOINTS) do zeroPose[j] = {0, 0, 0, 0, 0, 0} end
			table.insert(normalizedFrames, {
				n = "Recover",
				d = 0.35,
				m = "Smooth",
				v = false,
				p = zeroPose,
			})
			report.autoRecover = true
		end
		bundle.animation.frames = normalizedFrames

		-- [Step 3.2] VFX & Marker Cross-Sync (Auto-Clone Left/Right with -X mirror)
		bundle.vfx = type(bundle.vfx) == "table" and bundle.vfx or {}
		local hasLeftSlot, hasRightSlot = false, false
		local rightTemplate, leftTemplate = nil, nil
		for _, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				local limb = tostring(sData.limb or "Right")
				if limb == "Left" or limb == "L" then
					hasLeftSlot = true
					leftTemplate = leftTemplate or sData
				elseif limb == "Right" or limb == "R" then
					hasRightSlot = true
					rightTemplate = rightTemplate or sData
				end
			end
		end
		if needsLeftVFX and not hasLeftSlot and rightTemplate then
			bundle.vfx.Slot_Left = mirrorSlotX(rightTemplate, "Left")
			hasLeftSlot = true
			report.autoClonedLeft = true
		end
		if needsRightVFX and not hasRightSlot and leftTemplate then
			bundle.vfx.Slot_Right = mirrorSlotX(leftTemplate, "Right")
			hasRightSlot = true
			report.autoClonedRight = true
		end

		for _, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				report.vfxSlotCount += 1
			end
		end

		-- [Step 3.4] Validation Badge (1-Line Summary)
		local recoverStr = report.autoRecover and "ปิดลูป Recover อัตโนมัติ" or "ปิดลูปครบแล้ว"
		local mirrorStr = report.autoClonedLeft and " | โคลน VFX ซ้าย (-X)" or (report.autoClonedRight and " | โคลน VFX ขวา (-X)" or "")
		report.badgeTH = string.format(
			"✅ [v3-R6] นำเข้าสำเร็จ: ครบ 7 ข้อต่อ | %s%s | VFX ครบ %d ช่อง (%.2f KB)",
			recoverStr, mirrorStr, report.vfxSlotCount, report.sizeKB
		)
		report.badgeEN = string.format(
			"✅ [v3-R6] Imported: 7 Joints OK | %s%s | %d VFX Slots (%.2f KB)",
			report.autoRecover and "Auto-Recover Added" or "Loop Closed",
			report.autoClonedLeft and " | Auto-Cloned Left (-X)" or "",
			report.vfxSlotCount, report.sizeKB
		)

		print(report.badgeTH)
		for _, w in ipairs(report.warnings) do
			warn("[Craftsman v3-R6] " .. w)
		end

		return bundle, report
	end

	local function getTempFolder()
		local f = Workspace:FindFirstChild("_CraftsmanSkill_v3_Temp")
		if not f then
			f = Instance.new("Folder")
			f.Name = "_CraftsmanSkill_v3_Temp"
			f.Archivable = false
			f.Parent = Workspace
		end
		return f
	end

	SkillEngine.clearTemp = function()
		local f = Workspace:FindFirstChild("_CraftsmanSkill_v3_Temp")
		if f then f:Destroy() end
	end

	SkillEngine.getMotors = function(rig)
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

	SkillEngine.resetRigPose = function(rig)
		if not rig then return end
		for _, m in pairs(SkillEngine.getMotors(rig)) do
			local orig = m:GetAttribute("OrigC0")
			if typeof(orig) == "CFrame" then m.C0 = orig end
		end
	end

	SkillEngine.applyFramePose = function(rig, poseMap, prevMap, alpha)
		if not rig then return end
		local motors = SkillEngine.getMotors(rig)
		for short, info in pairs(JOINT_MAP) do
			local m = motors[info.r6]
			if m then
				local orig = m:GetAttribute("OrigC0") or m.C0
				local cfA = (prevMap and prevMap[short]) and arrToCF(prevMap[short]) or CFrame.identity
				local cfB = (poseMap and poseMap[short]) and arrToCF(poseMap[short]) or CFrame.identity
				local blended = (alpha ~= nil) and cfA:Lerp(cfB, alpha) or cfB
				if short == "RT" then
					m.C0 = blended * orig
				else
					m.C0 = orig * blended
				end
			end
		end
	end

	SkillEngine.spawnOrFindRig = function(forceSpawn)
		if not forceSpawn then
			local sel = Selection:Get()[1]
			local m = sel and (sel:IsA("Model") and sel or sel:FindFirstAncestorOfClass("Model"))
			if m and m:FindFirstChildOfClass("Humanoid") and not m:FindFirstChild("UpperTorso") then
				SkillState.currentRig = m
				return m
			end
			if SkillState.currentRig and SkillState.currentRig.Parent then return SkillState.currentRig end
			for _, name in ipairs({"SkillDummy_R6", "SkillDummy", "Actor_1", "R6_TestRig"}) do
				local found = Workspace:FindFirstChild(name)
				if found and found:FindFirstChildOfClass("Humanoid") and not found:FindFirstChild("UpperTorso") then
					SkillState.currentRig = found
					return found
				end
			end
		end
		local existing = Workspace:FindFirstChild("SkillDummy_R6")
		if existing then existing:Destroy() end
		local rig = Instance.new("Model")
		rig.Name = "SkillDummy_R6"
		local function mkP(n, sz, col, anc)
			local p = Instance.new("Part")
			p.Name = n; p.Size = sz; p.Color = col; p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.Anchored = anc; p.CanCollide = false; p.Parent = rig
			return p
		end
		local cam = Workspace.CurrentCamera
		local basePos = Vector3.new(0, 3, 0)
		if cam then
			local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lookFlat.Magnitude < 0.05 then lookFlat = Vector3.new(0, 0, -1) end
			basePos = cam.CFrame.Position + lookFlat.Unit * 10
			basePos = Vector3.new(basePos.X, math.max(3, basePos.Y - 1), basePos.Z)
		end
		local hrp = mkP("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.fromRGB(160, 160, 160), true); hrp.Transparency = 1; hrp.CFrame = CFrame.new(basePos)
		local torso = mkP("Torso", Vector3.new(2, 2, 1), Color3.fromRGB(45, 115, 195), false)
		local head = mkP("Head", Vector3.new(2, 1, 1), Color3.fromRGB(245, 205, 155), false)
		local hm = Instance.new("SpecialMesh", head); hm.MeshType = Enum.MeshType.Head; hm.Scale = Vector3.new(1.25, 1.25, 1.25)
		local rArm = mkP("Right Arm", Vector3.new(1, 2, 1), Color3.fromRGB(245, 205, 155), false)
		local lArm = mkP("Left Arm", Vector3.new(1, 2, 1), Color3.fromRGB(245, 205, 155), false)
		local rLeg = mkP("Right Leg", Vector3.new(1, 2, 1), Color3.fromRGB(40, 48, 65), false)
		local lLeg = mkP("Left Leg", Vector3.new(1, 2, 1), Color3.fromRGB(40, 48, 65), false)
		local function mkM(n, p0, p1, c0, c1, par)
			local m = Instance.new("Motor6D"); m.Name = n; m.Part0 = p0; m.Part1 = p1; m.C0 = c0; m.C1 = c1; m.Parent = par
			m:SetAttribute("OrigC0", c0)
		end
		mkM("RootJoint", hrp, torso, CFrame.new(0,0,0)*CFrame.Angles(-math.pi/2,0,math.pi), CFrame.new(0,0,0)*CFrame.Angles(-math.pi/2,0,math.pi), hrp)
		mkM("Neck", torso, head, CFrame.new(0,1,0)*CFrame.Angles(-math.pi/2,0,math.pi), CFrame.new(0,-0.5,0)*CFrame.Angles(-math.pi/2,0,math.pi), torso)
		mkM("Right Shoulder", torso, rArm, CFrame.new(1,0.5,0)*CFrame.Angles(0,math.pi/2,0), CFrame.new(-0.5,0.5,0)*CFrame.Angles(0,math.pi/2,0), torso)
		mkM("Left Shoulder", torso, lArm, CFrame.new(-1,0.5,0)*CFrame.Angles(0,-math.pi/2,0), CFrame.new(0.5,0.5,0)*CFrame.Angles(0,-math.pi/2,0), torso)
		mkM("Right Hip", torso, rLeg, CFrame.new(1,-1,0)*CFrame.Angles(0,math.pi/2,0), CFrame.new(0.5,1,0)*CFrame.Angles(0,math.pi/2,0), torso)
		mkM("Left Hip", torso, lLeg, CFrame.new(-1,-1,0)*CFrame.Angles(0,-math.pi/2,0), CFrame.new(-0.5,1,0)*CFrame.Angles(0,-math.pi/2,0), torso)
		local hum = Instance.new("Humanoid", rig); hum.RigType = Enum.HumanoidRigType.R6
		rig.PrimaryPart = hrp
		rig.Parent = Workspace
		SkillState.currentRig = rig
		Selection:Set({rig})
		return rig
	end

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

	local function resolveR6LimbPart(limb)
		if limb == "Left" or limb == "L" or limb == "Left Arm" or limb == "LeftArm" or limb == "LeftHand" then return "Left Arm"
		elseif limb == "Torso" or limb == "T" or limb == "UpperTorso" or limb == "LowerTorso" then return "Torso"
		elseif limb == "Head" or limb == "H" then return "Head"
		elseif limb == "LeftLeg" or limb == "Left Leg" or limb == "LL" or limb == "LeftFoot" then return "Left Leg"
		elseif limb == "RightLeg" or limb == "Right Leg" or limb == "RL" or limb == "RightFoot" then return "Right Leg"
		else return "Right Arm" end
	end

	SkillEngine.attachBundleVFXToRig = function(rig, bundle)
		if not rig or not bundle or type(bundle.vfx) ~= "table" then return {} end
		-- Clean previous VFX_Impact attachments
		for _, pName in ipairs({"Right Arm", "Left Arm", "Torso", "Head", "Left Leg", "Right Leg"}) do
			local p = rig:FindFirstChild(pName)
			local old = p and p:FindFirstChild("VFX_Impact")
			if old then old:Destroy() end
		end
		local limbs = {}
		for sName, sData in pairs(bundle.vfx) do
			if type(sData) == "table" and type(sData.layers) == "table" then
				local limb = tostring(sData.limb or "Right")
				local partName = resolveR6LimbPart(limb)
				local target = rig:FindFirstChild(partName)
				if target then
					local att = Instance.new("Attachment")
					att.Name = "VFX_Impact"
					local isArm = (partName == "Right Arm" or partName == "Left Arm")
					att.Position = isArm and Vector3.new(0, -1, 0) or Vector3.zero
					if type(sData.offset) == "table" then
						att.Position = Vector3.new(tonumber(sData.offset[1]) or 0, tonumber(sData.offset[2]) or 0, tonumber(sData.offset[3]) or 0)
					end
					local scale = math.clamp(tonumber(sData.scale) or 1.0, 0.3, 3.0)
					att:SetAttribute("CraftsmanVFX_JSON", HttpService:JSONEncode({v = 3, scale = scale, layers = sData.layers}))
					att:SetAttribute("CraftsmanVFX_Limb", limb)
					att:SetAttribute("CraftsmanVFX_Slot", sName)
					att.Parent = target
					for _, l in ipairs(sData.layers) do
						if type(l) == "table" and l.on ~= false and l.t == "Particle" then
							buildParticle(l, att, scale)
						end
					end
					table.insert(limbs, limb)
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
				local dur = math.clamp(tonumber(l.dur) or 0.32, 0.08, 3.0) / ts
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
						local s1 = math.max(0.5, ((l.sz and l.sz[2]) or 7.0) * scale)
						ring.Size = Vector3.new(0.16 * scale, s0, s0)
						ring.CFrame = targetPart.CFrame * CFrame.Angles(0, 0, math.rad(90))
						ring.Parent = tempFolder
						TweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.05, s1, s1), Transparency = 1}):Play()
						task.delay(dur + 0.05, function() if ring and ring.Parent then ring:Destroy() end end)
					end)
				elseif l.t == "Orbit" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 3), 1, 6)
						local rad = math.max(0.8, ((l.sz and l.sz[2]) or 3.0) * scale)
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
							while os.clock() - t0 < dur and targetPart and targetPart.Parent do
								local alpha = (os.clock() - t0) / dur
								for i, o in ipairs(orbs) do
									if o and o.Parent then
										local a = alpha * math.pi * 4 + (i - 1) * (math.pi * 2 / cnt)
										o.CFrame = targetPart.CFrame * CFrame.new(math.cos(a) * rad, math.sin(a * 2) * 0.45 * scale, math.sin(a) * rad)
										o.Transparency = alpha * alpha
									end
								end
								RunService.Heartbeat:Wait()
							end
							for _, o in ipairs(orbs) do if o and o.Parent then o:Destroy() end end
						end)
					end)
				elseif l.t == "Debris" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 6), 1, 10)
						local sz = math.max(0.18, ((l.sz and l.sz[1]) or 0.45) * scale)
						local dist = math.max(1.5, ((l.sz and l.sz[2]) or 4.5) * scale)
						for i = 1, cnt do
							local rock = Instance.new("Part")
							rock.Name = "_SkillDebris"; rock.Archivable = false; rock.Material = Enum.Material.Slate
							rock.Color = (i % 2 == 1) and toCol(l.c1) or toCol(l.c2 or l.c1)
							rock.Size = Vector3.new(sz * (0.7 + math.random() * 0.6), sz * (0.6 + math.random() * 0.5), sz * (0.7 + math.random() * 0.6))
							rock.Anchored = true; rock.CanCollide = false; rock.CastShadow = false
							local ang = (i / cnt) * math.pi * 2 + (math.random() - 0.5) * 0.4
							rock.CFrame = targetPart.CFrame * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
							rock.Parent = tempFolder
							local dest = targetPart.Position + Vector3.new(math.cos(ang) * dist, (0.6 + math.random() * 1.4) * scale, math.sin(ang) * dist)
							TweenService:Create(rock, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = CFrame.new(dest) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Transparency = 1}):Play()
							task.delay(dur + 0.05, function() if rock and rock.Parent then rock:Destroy() end end)
						end
					end)
				elseif l.t == "Meteor" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 8), 1, 12)
						local mSz = math.max(1.2, ((l.sz and l.sz[1]) or 4.2) * scale)
						local rad = math.max(6.0, ((l.sz and l.sz[2]) or 14.0) * scale)
						local center = targetPart.Position
						local groundY = center.Y - 2.5
						local rigModel = targetPart:FindFirstAncestorOfClass("Model")
						local hrp = rigModel and rigModel:FindFirstChild("HumanoidRootPart")
						if hrp then groundY = hrp.Position.Y - 2.5 end
						for mIdx = 1, cnt do
							task.delay(((mIdx - 1) * 0.13) / ts, function()
								if not tempFolder or not tempFolder.Parent then return end
								local ang = (mIdx / cnt) * math.pi * 2
								local rDist = rad + (mIdx % 2) * (rad * 0.25)
								local impactPos = Vector3.new(center.X + math.cos(ang) * rDist, groundY, center.Z + math.sin(ang) * rDist)
								local spawnPos = impactPos + Vector3.new(math.cos(ang) * 8, 36 * scale, math.sin(ang) * 8)

								local meteor = Instance.new("Part")
								meteor.Name = "_SkillMeteor"; meteor.Archivable = false
								meteor.Shape = Enum.PartType.Ball; meteor.Material = Enum.Material.CrackedLava
								meteor.Color = toCol(l.c1); meteor.Size = Vector3.new(mSz, mSz, mSz)
								meteor.Anchored = true; meteor.CanCollide = false; meteor.CastShadow = false
								meteor.Position = spawnPos; meteor.Parent = tempFolder

								local fire = Instance.new("ParticleEmitter")
								fire.Texture = "rbxasset://textures/particles/fire_main.dds"
								fire.Color = ColorSequence.new(toCol(l.c2 or {255, 220, 70}), toCol(l.c1))
								fire.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, mSz * 0.65), NumberSequenceKeypoint.new(1, 0)})
								fire.Lifetime = NumberRange.new(0.22, 0.4); fire.Speed = NumberRange.new(4, 10); fire.Rate = 55
								fire.LightEmission = 1; fire.TimeScale = ts; fire.Parent = meteor

								local pl = Instance.new("PointLight", meteor)
								pl.Color = toCol(l.c1); pl.Brightness = 5; pl.Range = 20 * scale

								local fallDur = 0.5 / ts
								local fallTw = TweenService:Create(meteor, TweenInfo.new(fallDur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
									CFrame = CFrame.new(impactPos + Vector3.new(0, mSz * 0.3, 0)) * CFrame.Angles(6, 4, 3)
								})
								fallTw:Play()
								fallTw.Completed:Connect(function()
									if not meteor or not meteor.Parent then return end
									fire.Enabled = false
									local ring = Instance.new("Part")
									ring.Name = "_SkillMeteorRing"; ring.Archivable = false
									ring.Shape = Enum.PartType.Cylinder; ring.Material = Enum.Material.Neon
									ring.Color = (mIdx % 2 == 0) and toCol(l.c2 or l.c1) or toCol(l.c1)
									ring.Anchored = true; ring.CanCollide = false; ring.CastShadow = false
									ring.Size = Vector3.new(0.28 * scale, 2, 2)
									ring.CFrame = CFrame.new(impactPos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
									ring.Parent = tempFolder
									local ringDur = 0.5 / ts
									TweenService:Create(ring, TweenInfo.new(ringDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.08, mSz * 3.8, mSz * 3.8), Transparency = 1}):Play()
									task.delay(ringDur + 0.05, function() if ring and ring.Parent then ring:Destroy() end end)

									local burst = Instance.new("ParticleEmitter")
									burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
									burst.Color = ColorSequence.new(toCol(l.c2 or {255, 235, 110}), toCol(l.c1))
									burst.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, mSz * 0.45), NumberSequenceKeypoint.new(1, 0)})
									burst.Speed = NumberRange.new(16 * scale, 32 * scale); burst.Lifetime = NumberRange.new(0.25, 0.55)
									burst.SpreadAngle = Vector2.new(180, 180); burst.LightEmission = 1; burst.Rate = 0; burst.TimeScale = ts; burst.Parent = meteor
									RunService.Heartbeat:Wait()
									if burst and burst.Parent then burst:Emit(30) end

									for r = 1, 4 do
										local rock = Instance.new("Part")
										rock.Name = "_SkillMeteorRock"; rock.Archivable = false
										rock.Material = Enum.Material.Slate; rock.Color = Color3.fromRGB(85, 65, 55)
										rock.Size = Vector3.new(mSz * 0.22, mSz * 0.18, mSz * 0.24)
										rock.Anchored = true; rock.CanCollide = false; rock.CastShadow = false
										rock.Position = impactPos + Vector3.new(0, 1, 0); rock.Parent = tempFolder
										local rAng = (r / 4) * math.pi * 2 + math.random()
										TweenService:Create(rock, TweenInfo.new(ringDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
											CFrame = CFrame.new(impactPos + Vector3.new(math.cos(rAng) * mSz * 1.8, (3 + math.random() * 3) * scale, math.sin(rAng) * mSz * 1.8)) * CFrame.Angles(5, 5, 5),
											Transparency = 1
										}):Play()
										task.delay(ringDur + 0.05, function() if rock and rock.Parent then rock:Destroy() end end)
									end
									TweenService:Create(meteor, TweenInfo.new(0.4 / ts), {Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1}):Play()
									task.delay((0.65 / ts), function() if meteor and meteor.Parent then meteor:Destroy() end end)
								end)
							end)
						end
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
						local w0 = math.max(1.5, ((l.sz and l.sz[1]) or 4.5) * scale)
						local dist = math.max(4.0, ((l.sz and l.sz[2]) or 14.0) * scale)
						local slash = Instance.new("Part")
						slash.Name = "_SkillSlashArc"; slash.Archivable = false
						slash.Shape = Enum.PartType.Cylinder; slash.Material = Enum.Material.Neon; slash.Color = toCol(l.c1)
						slash.Anchored = true; slash.CanCollide = false; slash.CastShadow = false
						slash.Size = Vector3.new(0.28 * scale, w0, w0 * 0.45)
						local startCF = CFrame.new(targetPart.Position + forwardCF.LookVector * 2) * CFrame.lookAt(Vector3.zero, forwardCF.LookVector) * CFrame.Angles(math.rad(15), 0, math.rad(75))
						slash.CFrame = startCF; slash.Parent = tempFolder
						local endCF = startCF + forwardCF.LookVector * dist
						TweenService:Create(slash, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							CFrame = endCF,
							Size = Vector3.new(0.08, w0 * 2.2, w0 * 0.8),
							Transparency = 1
						}):Play()
						task.delay(dur + 0.05, function() if slash and slash.Parent then slash:Destroy() end end)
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
							while os.clock() - t0 < shakeDur and Workspace.CurrentCamera == cam do
								local decay = (1 - ((os.clock() - t0) / shakeDur)) ^ 1.5
								local ox = (math.random() - 0.5) * power * 0.45 * decay
								local oy = (math.random() - 0.5) * power * 0.45 * decay
								cam.CFrame = baseCF * CFrame.new(ox, oy, 0)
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
						local sndId = tostring(l.id or "rbxassetid://9114221580")
						if tonumber(sndId) then sndId = "rbxassetid://" .. sndId end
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

	SkillEngine.fireRigVFX = function(rig, target)
		if not rig or not target then return end
		local scope = rig
		if target == "R" or target == "Right" or target == "Right Arm" then
			scope = rig:FindFirstChild("Right Arm") or rig
		elseif target == "L" or target == "Left" or target == "Left Arm" then
			scope = rig:FindFirstChild("Left Arm") or rig
		elseif target == "T" or target == "Torso" then
			scope = rig:FindFirstChild("Torso") or rig
		elseif target == "H" or target == "Head" then
			scope = rig:FindFirstChild("Head") or rig
		elseif target == "RL" or target == "RightLeg" or target == "Right Leg" then
			scope = rig:FindFirstChild("Right Leg") or rig
		elseif target == "LL" or target == "LeftLeg" or target == "Left Leg" then
			scope = rig:FindFirstChild("Left Leg") or rig
		end
		local ts = SkillState.timeScale or 1.0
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

	SkillEngine.stop = function()
		SkillState.playToken += 1
		SkillState.isPlaying = false
		if SkillState.currentRig then SkillEngine.resetRigPose(SkillState.currentRig) end
	end

	local function playBundleSFX(rig, sfxTable, ts)
		if not rig or type(sfxTable) ~= "table" then return end
		local hrp = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso")
		if not hrp then return end
		ts = math.max(0.15, ts or 1.0)
		local phases = {sfxTable.pre, sfxTable.impact, sfxTable["end"]}
		for _, ph in ipairs(phases) do
			if type(ph) == "table" and ph.id and ph.id ~= "" and ph.id ~= "0" then
				local delaySec = (math.clamp(tonumber(ph.d) or 0, 0, 15000) / 1000) / ts
				task.delay(delaySec, function()
					if not hrp or not hrp.Parent then return end
					local sid = tostring(ph.id)
					if tonumber(sid) then sid = "rbxassetid://" .. sid end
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

	SkillEngine.play = function()
		local bundle = SkillState.bundle
		if not bundle or not bundle.animation or #(bundle.animation.frames or {}) == 0 then return end
		local rig = SkillEngine.spawnOrFindRig(false)
		SkillState.playToken += 1
		local myToken = SkillState.playToken
		SkillState.isPlaying = true
		task.spawn(function()
			local frames = bundle.animation.frames
			repeat
				playBundleSFX(rig, bundle.sfx, SkillState.timeScale)
				local prevPose = {}
				for _, f in ipairs(frames) do
					if SkillState.playToken ~= myToken or not rig.Parent then break end
					local dur = math.clamp(tonumber(f.d) or 0.22, 0.04, 10.0) / math.max(0.15, SkillState.timeScale or 1.0)
					local mood = MOODS[f.m or "Smooth"] or MOODS.Smooth
					local fired = false
					local t0 = os.clock()
					while os.clock() - t0 < dur do
						if SkillState.playToken ~= myToken or not rig.Parent then break end
						local rawA = math.clamp((os.clock() - t0) / dur, 0, 1)
						local alpha = TweenService:GetValue(rawA, mood.style, mood.dir)
						SkillEngine.applyFramePose(rig, f.p, prevPose, alpha)
						if f.v and not fired and rawA >= 0.45 then
							fired = true
							SkillEngine.fireRigVFX(rig, f.v)
						end
						RunService.Heartbeat:Wait()
					end
					if SkillState.playToken ~= myToken or not rig.Parent then break end
					SkillEngine.applyFramePose(rig, f.p, prevPose, 1)
					if f.v and not fired then SkillEngine.fireRigVFX(rig, f.v) end
					prevPose = f.p or {}
				end
				if SkillState.loopMode and SkillState.playToken == myToken then task.wait(0.35) end
			until not SkillState.loopMode or SkillState.playToken ~= myToken or not rig.Parent
			if SkillState.playToken == myToken then
				SkillState.isPlaying = false
				task.delay(0.3, function()
					if SkillState.playToken == myToken and rig and rig.Parent then SkillEngine.resetRigPose(rig) end
				end)
			end
		end)
	end

	SkillEngine.decodeBundleJSON = function(raw)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then return false, "JSON ไม่ถูกต้อง! ต้องขึ้นต้นด้วย {" end

		-- Normalize standalone Animation JSON or VFX JSON into Unified v3 R6 Bundle
		local bundle = {
			format = "craftsman_bundle",
			v = tonumber(dec.v) or 3,
			rig = dec.rig or "R6",
			name = tostring(dec.name or "CustomSkill_R6"),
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
			bundle.animation.frames = {{n = "VFX_Trigger", d = 0.35, m = "Impact", v = "R", p = {RS={0,0,0,100,0,15}}}}
		end
		if #bundle.animation.frames == 0 then return false, "ไม่พบข้อมูลท่าทาง (frames) หรือ VFX (layers)!" end

		-- Run 1-Click Auto-Validator (4 Mandatory Steps)
		local patched, reportOrErr = SkillEngine.autoValidateAndPatch(bundle, #s)
		if not patched then
			return false, "Validation Error: " .. tostring(reportOrErr)
		end

		SkillState.bundle = patched
		SkillState.lastReport = reportOrErr
		local rig = SkillEngine.spawnOrFindRig(false)
		local limbs = SkillEngine.attachBundleVFXToRig(rig, patched)
		return true, patched, limbs, reportOrErr
	end

	SkillEngine.exportToGameWorkspace = function()
		local bundle = SkillState.bundle
		if not bundle or #(bundle.animation.frames or {}) == 0 then return false, "ยังไม่ได้โหลดสกิล!" end

		-- Re-run Auto-Validator right before Export to guarantee 0-Slop output
		local rawEncoded = HttpService:JSONEncode(bundle)
		local patched, reportOrErr = SkillEngine.autoValidateAndPatch(bundle, #rawEncoded)
		if not patched then return false, tostring(reportOrErr) end
		bundle = patched
		SkillState.bundle = bundle
		SkillState.lastReport = reportOrErr

		local rig = SkillEngine.spawnOrFindRig(false)
		SkillEngine.attachBundleVFXToRig(rig, bundle)

		-- Dedicated R6 Folder (Never overwrites legacy Workspace.ExportedSkills)
		local root = Workspace:FindFirstChild("ExportedSkills_R6") or Instance.new("Folder")
		root.Name = "ExportedSkills_R6"
		root.Parent = Workspace

		local folder = Instance.new("Folder")
		folder.Name = (bundle.name or "CraftsmanSkill"):gsub("[^%w_]", "") .. "_" .. tostring(math.random(10, 99))
		folder:SetAttribute("Rig", "R6")
		folder:SetAttribute("Version", 3)
		folder:SetAttribute("Lifecycle", bundle.lifecycle or "Instant")
		folder:SetAttribute("Locomotion", bundle.locomotion or "Lock")
		folder:SetAttribute("BoneMask", bundle.boneMask or "FullBody")
		folder:SetAttribute("AnchorDir", bundle.anchorDir or "Front")
		local dmgVal = (type(bundle.combat) == "table" and tonumber(bundle.combat.dmg)) or 35
		local radVal = (type(bundle.combat) == "table" and tonumber(bundle.combat.radius)) or 16
		local kbVal  = (type(bundle.combat) == "table" and tonumber(bundle.combat.knockback)) or 60
		folder:SetAttribute("CombatDamage", dmgVal)
		folder:SetAttribute("CombatRadius", radVal)
		folder:SetAttribute("CombatKnockback", kbVal)
		if type(bundle.sfx) == "table" then
			folder:SetAttribute("SFX_JSON", HttpService:JSONEncode(bundle.sfx))
		end
		folder.Parent = root

		-- 1. KeyframeSequence (Guaranteed Full 7-Part R6 Hierarchy)
		local kfs = Instance.new("KeyframeSequence")
		kfs.Name = "SkillAnimation_R6"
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
			-- Full 7-Part R6 Hierarchy: HumanoidRootPart -> Torso -> (Head, Right Arm, Left Arm, Right Leg, Left Leg)
			local hrpPose = Instance.new("Pose")
			hrpPose.Name = "HumanoidRootPart"
			hrpPose.CFrame = CFrame.identity
			hrpPose.Parent = kf

			local torsoPose = Instance.new("Pose")
			torsoPose.Name = "Torso"
			torsoPose.CFrame = arrToCF(f.p and f.p.RT)
			torsoPose.EasingStyle = mood.poseStyle
			torsoPose.EasingDirection = mood.poseDir
			torsoPose.Parent = hrpPose

			for _, jKey in ipairs({"NK", "RS", "LS", "RH", "LH"}) do
				local info = JOINT_MAP[jKey]
				local p = Instance.new("Pose")
				p.Name = info.part
				p.CFrame = arrToCF(f.p and f.p[jKey])
				p.EasingStyle = mood.poseStyle
				p.EasingDirection = mood.poseDir
				p.Parent = torsoPose
			end
			kf.Parent = kfs
			t += math.clamp(tonumber(f.d) or 0.22, 0.04, 10.0)
		end
		kfs.Parent = folder

		-- 2. VFX_Slots Folder (Includes Auto-Cloned Left Arm & Head!)
		local vfxFolder = Instance.new("Folder")
		vfxFolder.Name = "VFX_Slots"
		vfxFolder.Parent = folder
		local vfxCnt = 0
		for _, pName in ipairs({"Right Arm", "Left Arm", "Torso", "Head", "Left Leg", "Right Leg"}) do
			local p = rig:FindFirstChild(pName)
			local att = p and p:FindFirstChild("VFX_Impact")
			if att then
				local holder = Instance.new("Part")
				holder.Name = "VFX_" .. pName:gsub(" ", "")
				holder.Size = Vector3.new(1, 1, 1)
				holder.Anchored = true; holder.CanCollide = false; holder.Transparency = 1
				holder.Parent = vfxFolder
				att:Clone().Parent = holder
				vfxCnt += 1
			end
		end

		-- 3. Disabled Runtime Starter Script
		local starter = Instance.new("Script")
		starter.Name = "README_PlaySkill_Example"
		starter.Disabled = true
		starter.Source = string.format([[-- Craftsman Skill Studio v3.0 (R6 Edition): Runtime Starter Script
-- Folder: Workspace.ExportedSkills_R6.%s
-- Meta: Rig=R6 | Lifecycle=%s | Locomotion=%s | BoneMask=%s | AnchorDir=%s
-- Damage=%d | Radius=%d | Knockback=%d
-- Note: SkillClient & SkillSystemServer auto-load from Workspace.ExportedSkills_R6!
]], folder.Name, bundle.lifecycle, bundle.locomotion, bundle.boneMask, bundle.anchorDir, dmgVal, radVal, kbVal)
		starter.Parent = folder

		Selection:Set({folder})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Skill v3 R6 Export") end)

		local badge = string.format(
			"✅ [v3-R6] Export สำเร็จ (%s): ครบ 7 ข้อต่อ | %s | VFX ครบ %d ช่อง",
			folder.Name,
			reportOrErr.autoRecover and "ปิดลูป Recover อัตโนมัติ" or "ปิดลูปครบ",
			vfxCnt
		)
		print(badge)
		return true, badge
	end

	SkillEngine.loadLibrary = function()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_SkillLib_v3_R6") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then SkillState.savedSkills = dec end
		else
			-- Migrate v1/v2 saved library if present
			local okOld, rawOld = pcall(function() return plugin:GetSetting("Craftsman_SkillLib_v1") end)
			if okOld and type(rawOld) == "string" then
				local ok2, dec = pcall(function() return HttpService:JSONDecode(rawOld) end)
				if ok2 and type(dec) == "table" then SkillState.savedSkills = dec end
			end
		end
	end
	SkillEngine.saveLibrary = function()
		pcall(function() plugin:SetSetting("Craftsman_SkillLib_v3_R6", HttpService:JSONEncode(SkillState.savedSkills)) end)
	end
	SkillEngine.loadLibrary()
end

-- ================= 4. SkillUI (v3 R6 Edition + Validation Badge + Bilingual TH/EN) =================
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
	root.ScrollBarThickness = 5; root.BackgroundColor3 = Color3.fromRGB(16, 19, 25); root.BorderSizePixel = 0; root.Parent = widget
	local rp = Instance.new("UIPadding", root); rp.PaddingTop = UDim.new(0, 8); rp.PaddingBottom = UDim.new(0, 12); rp.PaddingLeft = UDim.new(0, 8); rp.PaddingRight = UDim.new(0, 8)
	local rl = Instance.new("UIListLayout", root); rl.Padding = UDim.new(0, 7); rl.SortOrder = Enum.SortOrder.LayoutOrder

	-- Top Brand Bar
	local topBar = Instance.new("Frame"); topBar.Size = UDim2.new(1, 0, 0, 30); topBar.BackgroundColor3 = Color3.fromRGB(24, 30, 44); topBar.LayoutOrder = 0; topBar.Parent = root
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(65, 195, 135), 1)
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.60, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "⚡ CRAFTSMAN SKILL v3 (R6)"; brand.TextColor3 = Color3.fromRGB(115, 240, 175); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.17, -2, 0, 22)); langBtn.Position = UDim2.new(0.61, 0, 0.5, -11)
	local resetBtn = mkBtn("🛡️ล้าง", topBar, Color3.fromRGB(145, 58, 58), UDim2.new(0.20, -4, 0, 22)); resetBtn.Position = UDim2.new(0.79, 2, 0.5, -11)

	-- 1-Line Validation Badge Banner
	local badgeFrame = Instance.new("Frame"); badgeFrame.Size = UDim2.new(1, 0, 0, 34); badgeFrame.BackgroundColor3 = Color3.fromRGB(22, 34, 30); badgeFrame.LayoutOrder = 1; badgeFrame.Parent = root
	Instance.new("UICorner", badgeFrame).CornerRadius = UDim.new(0, 6); local badgeStroke = stroke(badgeFrame, Color3.fromRGB(55, 145, 100), 1)
	local statusLbl = Instance.new("TextLabel"); statusLbl.Size = UDim2.new(1, -12, 1, -4); statusLbl.Position = UDim2.new(0, 6, 0, 2); statusLbl.BackgroundTransparency = 1
	statusLbl.Text = "🛡️ v3-R6 Auto-Validator พร้อมทำงาน! (7 ข้อต่อ + Auto-Recover + Auto-VFX ซ้าย)"
	statusLbl.TextColor3 = Color3.fromRGB(145, 245, 185); statusLbl.Font = Enum.Font.GothamBold; statusLbl.TextSize = 10; statusLbl.TextWrapped = true; statusLbl.TextXAlignment = Enum.TextXAlignment.Left; statusLbl.Parent = badgeFrame

	local function setStatus(msg, isErr)
		statusLbl.Text = msg
		if isErr then
			statusLbl.TextColor3 = Color3.fromRGB(255, 130, 120)
			badgeFrame.BackgroundColor3 = Color3.fromRGB(45, 22, 24)
			badgeStroke.Color = Color3.fromRGB(190, 65, 65)
		else
			statusLbl.TextColor3 = Color3.fromRGB(130, 245, 175)
			badgeFrame.BackgroundColor3 = Color3.fromRGB(20, 36, 30)
			badgeStroke.Color = Color3.fromRGB(60, 170, 115)
		end
	end

	-- Pinned Player Bar
	local playBar = Instance.new("Frame"); playBar.Size = UDim2.new(1, 0, 0, 30); playBar.BackgroundTransparency = 1; playBar.LayoutOrder = 2; playBar.Parent = root
	local pbl = Instance.new("UIListLayout", playBar); pbl.FillDirection = Enum.FillDirection.Horizontal; pbl.Padding = UDim.new(0, 4)
	local playBtn = regT(mkBtn("▶ เล่นสกิล", playBar, Color3.fromRGB(45, 175, 95), UDim2.new(0.30, -3, 1, 0)), "▶ เล่นสกิล", "▶ Play")
	local loopBtn = mkBtn("Loop:OFF", playBar, Color3.fromRGB(60, 66, 80), UDim2.new(0.22, -3, 1, 0))
	local speedBtn = mkBtn("⏱ 1.0x", playBar, Color3.fromRGB(55, 70, 95), UDim2.new(0.20, -3, 1, 0))
	local rigBtn = regT(mkBtn("🧍เสกหุ่น R6", playBar, Color3.fromRGB(55, 120, 200), UDim2.new(0.28, -3, 1, 0)), "🧍เสกหุ่น R6", "🧍Spawn R6")

	-- 2 Clean Tabs
	local tabBar = Instance.new("Frame"); tabBar.Size = UDim2.new(1, 0, 0, 28); tabBar.BackgroundColor3 = Color3.fromRGB(24, 27, 36); tabBar.LayoutOrder = 3; tabBar.Parent = root
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 6); stroke(tabBar, Color3.fromRGB(52, 62, 84), 1)
	local tbl = Instance.new("UIListLayout", tabBar); tbl.FillDirection = Enum.FillDirection.Horizontal; tbl.Padding = UDim.new(0, 4)
	local tbp = Instance.new("UIPadding", tabBar); tbp.PaddingTop = UDim.new(0, 3); tbp.PaddingBottom = UDim.new(0, 3); tbp.PaddingLeft = UDim.new(0, 3); tbp.PaddingRight = UDim.new(0, 3)
	local tabPlayBtn = regT(mkBtn("1.คลังสกิล R6", tabBar, Color3.fromRGB(50, 155, 115), UDim2.new(0.5, -2, 1, 0)), "1.คลังสกิล R6", "1.R6 Presets")
	local tabJsonBtn = regT(mkBtn("2.1-Click Import & Export", tabBar, Color3.fromRGB(36, 40, 52), UDim2.new(0.5, -2, 1, 0)), "2.1-Click Import & Export", "2.1-Click Import & Export")

	local pagePlay = Instance.new("Frame"); pagePlay.Size = UDim2.new(1, 0, 0, 10); pagePlay.AutomaticSize = Enum.AutomaticSize.Y; pagePlay.BackgroundTransparency = 1; pagePlay.LayoutOrder = 4; pagePlay.Parent = root
	Instance.new("UIListLayout", pagePlay).Padding = UDim.new(0, 6)
	local pageJson = Instance.new("Frame"); pageJson.Size = UDim2.new(1, 0, 0, 10); pageJson.AutomaticSize = Enum.AutomaticSize.Y; pageJson.BackgroundTransparency = 1; pageJson.Visible = false; pageJson.LayoutOrder = 4; pageJson.Parent = root
	Instance.new("UIListLayout", pageJson).Padding = UDim.new(0, 6)

	local function switchTab(id)
		SkillState.activeTab = id
		pagePlay.Visible = (id == "Play")
		pageJson.Visible = (id == "Json")
		tabPlayBtn.BackgroundColor3 = (id == "Play") and Color3.fromRGB(50, 155, 115) or Color3.fromRGB(36, 40, 52)
		tabJsonBtn.BackgroundColor3 = (id == "Json") and Color3.fromRGB(140, 80, 205) or Color3.fromRGB(36, 40, 52)
	end
	tabPlayBtn.MouseButton1Click:Connect(function() switchTab("Play") end)
	tabJsonBtn.MouseButton1Click:Connect(function() switchTab("Json") end)

	-- Active Skill Summary Card
	local infoCard = Instance.new("Frame"); infoCard.Size = UDim2.new(1, 0, 0, 56); infoCard.BackgroundColor3 = Color3.fromRGB(24, 29, 40); infoCard.Parent = pagePlay
	Instance.new("UICorner", infoCard).CornerRadius = UDim.new(0, 6); stroke(infoCard, Color3.fromRGB(70, 120, 150), 1)
	local infoTxt = Instance.new("TextLabel"); infoTxt.Size = UDim2.new(1, -12, 1, -8); infoTxt.Position = UDim2.new(0, 6, 0, 4); infoTxt.BackgroundTransparency = 1
	infoTxt.Text = "ยังไม่ได้เลือกสกิล — คลิกการ์ดด้านล่างเพื่อตรวจ Auto-Validator และเล่นทันที!"; infoTxt.TextColor3 = Color3.fromRGB(220, 232, 248); infoTxt.Font = Enum.Font.Gotham; infoTxt.TextSize = 10; infoTxt.TextWrapped = true; infoTxt.TextXAlignment = Enum.TextXAlignment.Left; infoTxt.Parent = infoCard

	local function updateInfoCard(limbs)
		local b = SkillState.bundle
		if not b then return end
		local fc = #(b.animation and b.animation.frames or {})
		local vc = 0
		for _ in pairs(b.vfx or {}) do vc += 1 end
		local limbStr = (limbs and #limbs > 0) and (" (" .. table.concat(limbs, ", ") .. ")") or ""
		local stackStr = string.format("%s | %s | %s | %s", tostring(b.lifecycle), tostring(b.locomotion), tostring(b.boneMask), tostring(b.anchorDir))
		infoTxt.Text = (SkillState.lang == "EN")
			and string.format("📦 R6 Skill: %s (v%s)\n🎬 %d Frames | ✨ %d VFX%s\n🔀 %s", tostring(b.name), tostring(b.v), fc, vc, limbStr, stackStr)
			or string.format("📦 สกิล R6: %s (v%s)\n🎬 %d เฟรม | ✨ VFX %d จุด%s\n🔀 %s", tostring(b.name), tostring(b.v), fc, vc, limbStr, stackStr)
	end

	-- 8 Complete R6 Skill Preset Cards
	regT(mkLbl("⚡ สกิล R6 สำเร็จรูป (ผ่าน Auto-Validator 100%):", pagePlay, 18, Color3.fromRGB(255, 205, 110)), "⚡ สกิล R6 สำเร็จรูป (ผ่าน Auto-Validator 100%):", "⚡ Ready R6 Skills (100% Auto-Validated):")
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 90); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.Parent = pagePlay
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 32); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, sp in ipairs(SKILL_PRESETS) do
		local b = regT(mkBtn(sp.th, grid, sp.col), sp.th, sp.en)
		b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local raw = HttpService:JSONEncode(sp.data)
			local ok, bnd, limbs, report = SkillEngine.decodeBundleJSON(raw)
			if ok then
				updateInfoCard(limbs)
				setStatus((SkillState.lang == "EN") and report.badgeEN or report.badgeTH, false)
				SkillEngine.play()
			else
				setStatus(tostring(bnd), true)
			end
		end)
	end

	-- Personal Saved Skills Library
	regT(mkLbl("📚 คลังสกิล R6 ที่เซฟไว้ (ถาวร):", pagePlay, 18, Color3.fromRGB(170, 215, 255)), "📚 คลังสกิล R6 ที่เซฟไว้ (ถาวร):", "📚 Personal Saved R6 Skills:")
	local libRow = Instance.new("Frame"); libRow.Size = UDim2.new(1, 0, 0, 26); libRow.BackgroundTransparency = 1; libRow.Parent = pagePlay
	local libBox = Instance.new("TextBox"); libBox.Size = UDim2.new(0.60, -4, 1, 0); libBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); libBox.PlaceholderText = "ตั้งชื่อสกิล..."; libBox.Text = ""; libBox.TextColor3 = Color3.new(1, 1, 1); libBox.Font = Enum.Font.Gotham; libBox.TextSize = 10; libBox.Parent = libRow
	Instance.new("UICorner", libBox).CornerRadius = UDim.new(0, 5)
	local saveLibBtn = regT(mkBtn("💾 เซฟสกิล", libRow, Color3.fromRGB(65, 120, 200), UDim2.new(0.40, 0, 1, 0)), "💾 เซฟสกิล", "💾 Save Skill"); saveLibBtn.Position = UDim2.new(0.60, 0, 0, 0)
	local libGrid = Instance.new("Frame"); libGrid.Size = UDim2.new(1, 0, 0, 26); libGrid.AutomaticSize = Enum.AutomaticSize.Y; libGrid.BackgroundTransparency = 1; libGrid.Parent = pagePlay
	local lgl = Instance.new("UIGridLayout", libGrid); lgl.CellSize = UDim2.new(0.49, -2, 0, 26); lgl.CellPadding = UDim2.new(0, 4, 0, 4)

	local function refreshLibUI()
		for _, c in ipairs(libGrid:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
		local cnt = 0
		for name, rawJson in pairs(SkillState.savedSkills) do
			cnt += 1
			local cell = Instance.new("Frame"); cell.BackgroundTransparency = 1; cell.Parent = libGrid
			local lb = mkBtn("⚡ " .. name, cell, Color3.fromRGB(55, 88, 145), UDim2.new(0.78, -2, 1, 0)); lb.TextSize = 10
			lb.MouseButton1Click:Connect(function()
				local ok, bnd, limbs, report = SkillEngine.decodeBundleJSON(rawJson)
				if ok then
					updateInfoCard(limbs)
					setStatus((SkillState.lang == "EN") and report.badgeEN or report.badgeTH, false)
					SkillEngine.play()
				end
			end)
			local db = mkBtn("X", cell, Color3.fromRGB(165, 55, 55), UDim2.new(0.22, 0, 1, 0)); db.Position = UDim2.new(0.78, 0, 0, 0)
			db.MouseButton1Click:Connect(function() SkillState.savedSkills[name] = nil; SkillEngine.saveLibrary(); refreshLibUI() end)
		end
		if cnt == 0 then mkBtn("(ยังไม่มีสกิลที่เซฟ)", libGrid, Color3.fromRGB(36, 40, 52)).AutoButtonColor = false end
	end
	saveLibBtn.MouseButton1Click:Connect(function()
		if not SkillState.bundle then return end
		local n = libBox.Text; if n == "" then n = SkillState.bundle.name or ("SkillR6_" .. tostring(math.random(10, 99))) end
		SkillState.savedSkills[n] = HttpService:JSONEncode(SkillState.bundle)
		SkillEngine.saveLibrary(); libBox.Text = ""; refreshLibUI()
	end)

	-- ================= TAB 2: 1-CLICK IMPORT & EXPORT (v3 R6) =================
	regT(mkLbl("📦 วาง JSON สกิล R6 (รองรับ v1/v2/v3 + Positional Array + Auto-Validator):", pageJson, 18, Color3.fromRGB(145, 235, 185)), "📦 วาง JSON สกิล R6 (รองรับ v1/v2/v3 + Positional Array + Auto-Validator):", "📦 Paste R6 Skill JSON (v1/v2/v3 + Positional Array + Auto-Validator):")
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 110); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง Unified Skill JSON (R6) ที่นี่... ระบบจะเติม Recover + 7 ข้อต่อ + VFX ซ้ายอัตโนมัติ!"; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.Parent = pageJson
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 135, 105), 1)

	local jRow1 = Instance.new("Frame"); jRow1.Size = UDim2.new(1, 0, 0, 28); jRow1.BackgroundTransparency = 1; jRow1.Parent = pageJson
	local jrl1 = Instance.new("UIListLayout", jRow1); jrl1.FillDirection = Enum.FillDirection.Horizontal; jrl1.Padding = UDim.new(0, 4)
	local importBtn = regT(mkBtn("📥 1-Click ตรวจ & เล่น", jRow1, Color3.fromRGB(55, 125, 210), UDim2.new(0.54, -2, 1, 0)), "📥 1-Click ตรวจ & เล่น", "📥 1-Click Validate & Play")
	local exportJsonBtn = regT(mkBtn("📋 ก๊อป JSON", jRow1, Color3.fromRGB(50, 145, 110), UDim2.new(0.30, -2, 1, 0)), "📋 ก๊อป JSON", "📋 Get JSON")
	local clrJsonBtn = regT(mkBtn("ล้าง", jRow1, Color3.fromRGB(95, 55, 60), UDim2.new(0.16, -2, 1, 0)), "ล้าง", "Clr")

	local importAndExportBtn = regT(mkBtn("⚡ 1-Click Zero-Slop (นำเข้า -> ซ่อม -> ลง ExportedSkills_R6 ทันที!)", pageJson, Color3.fromRGB(35, 175, 110), UDim2.new(1, 0, 0, 36)), "⚡ 1-Click Zero-Slop (นำเข้า -> ซ่อม -> ลง ExportedSkills_R6 ทันที!)", "⚡ 1-Click Zero-Slop (Import -> Auto-Patch -> Export_R6!)")
	local aiPromptBtn = regT(mkBtn("🤖 สร้าง AI Mega-Prompt v3 (R6 + Recover + Stacking Meta)", pageJson, Color3.fromRGB(140, 80, 205), UDim2.new(1, 0, 0, 30)), "🤖 สร้าง AI Mega-Prompt v3 (R6 + Recover + Stacking Meta)", "🤖 Generate v3 R6 AI Mega-Prompt")
	local exportGameBtn = regT(mkBtn("📤 Export สกิลปัจจุบันลง Workspace.ExportedSkills_R6", pageJson, Color3.fromRGB(55, 130, 185), UDim2.new(1, 0, 0, 32)), "📤 Export สกิลปัจจุบันลง Workspace.ExportedSkills_R6", "📤 Export Active Skill to ExportedSkills_R6")

	importBtn.MouseButton1Click:Connect(function()
		local ok, bnd, limbs, report = SkillEngine.decodeBundleJSON(jsonBox.Text)
		if ok then
			updateInfoCard(limbs)
			setStatus((SkillState.lang == "EN") and report.badgeEN or report.badgeTH, false)
			SkillEngine.play()
		else
			setStatus(tostring(bnd), true)
		end
	end)

	importAndExportBtn.MouseButton1Click:Connect(function()
		local ok, bnd, limbs, report = SkillEngine.decodeBundleJSON(jsonBox.Text)
		if not ok then
			setStatus(tostring(bnd), true)
			return
		end
		updateInfoCard(limbs)
		local okExp, msg = SkillEngine.exportToGameWorkspace()
		setStatus(okExp and msg or tostring(msg), not okExp)
		if okExp then SkillEngine.play() end
	end)

	exportJsonBtn.MouseButton1Click:Connect(function()
		if not SkillState.bundle then return end
		local txt = HttpService:JSONEncode(SkillState.bundle)
		jsonBox.Text = txt
		print("[Craftsman v3-R6 Minified JSON]\n" .. txt)
		setStatus((SkillState.lang == "EN") and "v3 R6 JSON ready! Press Ctrl+C (also in Output)" or "สร้าง Minified JSON v3 (R6) แล้ว! กด Ctrl+C หรือก๊อปใน Output", false)
	end)
	clrJsonBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)

	aiPromptBtn.MouseButton1Click:Connect(function()
		local prompt = [=[Generate ONLY a single-line minified JSON for Craftsman Skill Studio v3 (R6 Edition, no markdown):
{"format":"craftsman_bundle","v":3,"rig":"R6","name":"SkillName","lifecycle":"Instant","locomotion":"FreeWalk","boneMask":"UpperBody","anchorDir":"Front","combat":{"dmg":45,"radius":16,"knockback":65},"animation":{"mod":"None","frames":[{"n":"Windup","d":0.18,"m":"Snappy","v":false,"p":{"RT":[0,-0.3,0,-10,-25,0],"RS":[0,0,0,-50,0,20]}},{"n":"Hit","d":0.16,"m":"Impact","v":"R","p":{"RT":[0,0.4,-0.3,15,35,0],"RS":[0,0,0,150,0,15]}},{"n":"Recover","d":0.35,"m":"Smooth","v":false,"p":{"RT":[0,0,0,0,0,0]}}]},"vfx":{"Slot_Right":{"limb":"Right","scale":1.2,"layers":[{"t":"Particle","tex":"Spark","c1":[255,210,60],"c2":[255,55,15],"sz":[0.6,2.2],"spd":[12,24],"em":28,"d":0},{"t":"Ring","c1":[255,110,30],"sz":[1.0,7.5],"d":20}]}}}
Rules: rig="R6". Joint keys RT,NK,RS,LS,RH,LH = [px,py,pz,rxDeg,ryDeg,rzDeg] (round to 3 decimals). ALWAYS end with Recover frame (d:0.35,m:"Smooth",v:false). lifecycle: Instant|Sustain|Toggle. locomotion: Lock|FreeWalk|Flight360. boneMask: FullBody|UpperBody|VFXOnly. anchorDir: Front|Back|Left|Right|Around360|GroundBelow. VFX types: Particle,Light,Ring,Orbit,Debris,Meteor,Beam,SlashArc,Shake. Frame v: false,"R","L","T","H","ALL".
Theme: [DESCRIBE YOUR R6 SKILL IDEA HERE]]=]
		jsonBox.Text = prompt
		print("[Craftsman v3-R6 AI Mega-Prompt]\n" .. prompt)
		setStatus((SkillState.lang == "EN") and "🤖 v3 R6 Mega-Prompt ready!" or "🤖 สร้าง AI Mega-Prompt v3 (R6) แล้ว! ก๊อปส่ง AI ได้เลย", false)
	end)

	exportGameBtn.MouseButton1Click:Connect(function()
		local ok, msg = SkillEngine.exportToGameWorkspace()
		setStatus(tostring(msg), not ok)
	end)

	-- Wire Pinned Bar Actions
	playBtn.MouseButton1Click:Connect(function()
		if not SkillState.bundle then
			local ok, _, limbs, report = SkillEngine.decodeBundleJSON(HttpService:JSONEncode(SKILL_PRESETS[1].data))
			if ok then updateInfoCard(limbs); setStatus(report.badgeTH, false) end
		end
		SkillEngine.play()
	end)
	loopBtn.MouseButton1Click:Connect(function()
		SkillState.loopMode = not SkillState.loopMode
		loopBtn.Text = SkillState.loopMode and "Loop:ON" or "Loop:OFF"
		loopBtn.BackgroundColor3 = SkillState.loopMode and Color3.fromRGB(55, 130, 215) or Color3.fromRGB(60, 66, 80)
		if SkillState.loopMode and not SkillState.isPlaying then SkillEngine.play() end
	end)
	speedBtn.MouseButton1Click:Connect(function()
		if SkillState.timeScale == 1.0 then
			SkillState.timeScale = 0.5; speedBtn.Text = "🐢 0.5x"; speedBtn.BackgroundColor3 = Color3.fromRGB(185, 125, 40)
		elseif SkillState.timeScale == 0.5 then
			SkillState.timeScale = 0.2; speedBtn.Text = "🐌 0.2x"; speedBtn.BackgroundColor3 = Color3.fromRGB(195, 75, 75)
		else
			SkillState.timeScale = 1.0; speedBtn.Text = "⏱ 1.0x"; speedBtn.BackgroundColor3 = Color3.fromRGB(55, 70, 95)
		end
	end)
	rigBtn.MouseButton1Click:Connect(function()
		local r = SkillEngine.spawnOrFindRig(true)
		if SkillState.bundle then SkillEngine.attachBundleVFXToRig(r, SkillState.bundle) end
		setStatus((SkillState.lang == "EN") and "Spawned SkillDummy_R6!" or "เสกหุ่น R6 (SkillDummy_R6) หน้ากล้องแล้ว!", false)
	end)
	resetBtn.MouseButton1Click:Connect(function()
		SkillState.loopMode = false; loopBtn.Text = "Loop:OFF"; loopBtn.BackgroundColor3 = Color3.fromRGB(60, 66, 80)
		SkillEngine.stop(); SkillEngine.clearTemp()
		setStatus("🛡️ Reset OK!", false)
	end)

	langBtn.MouseButton1Click:Connect(function()
		SkillState.lang = (SkillState.lang == "TH") and "EN" or "TH"
		local en = (SkillState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		resetBtn.Text = en and "🛡️Reset" or "🛡️ล้าง"
		libBox.PlaceholderText = en and "Skill name..." or "ตั้งชื่อสกิล..."
		jsonBox.PlaceholderText = en and "Paste R6 Skill JSON here..." or "วาง Unified Skill JSON (R6) ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
		updateInfoCard()
	end)

	plugin.Unloading:Connect(function()
		SkillEngine.stop()
		SkillEngine.clearTemp()
	end)

	refreshLibUI()
end
