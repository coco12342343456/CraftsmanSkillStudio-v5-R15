-- R6 Pose & VFX Sequencer Plugin (v3.0 Universal Craftsman Edition)
-- Features:
--   * Easy Mode (Mini-Game Card UI) & Pro Mode (36-DOF Math Table + 6-Joint Mask)
--   * 32 Categorized R6 Poses + Permanent Personal Pose Collection
--   * 6-Joint Mask (Mix Upper Body + Lower Body freely!)
--   * Math Motion Modifiers: Shock (ไฟช็อต), Breathe (หายใจ/ลอย), Spin (หมุนควง)
--   * Timeline Scrubber, Undo Stack, & Random Combo Generator
--   * 100% Safe Share Code (Pure JSON numbers only — zero scripts/viruses, AI-compatible!)
--   * Bake 30 FPS Export to KeyframeSequence + KeyframeSequence Importer

local Selection = game:GetService("Selection")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("R6 Sequencer")
local toggleBtn = toolbar:CreateButton(
	"R6_PoseVFX",
	"เปิด/ปิด R6+R15 Craftsman Sequencer v4.5",
	"rbxassetid://4458901886"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false,
	false,
	395,
	740,
	330,
	480
)

local widget = plugin:CreateDockWidgetPluginGui("R6_PoseVFX_Sequencer_Widget_v3", widgetInfo)
widget.Title = "Craftsman Director Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

local JOINT_INFO = {
	{part = "Torso", joint = "RootJoint", short = "Root", label = "Root (ลำตัว)", group = "Lower"},
	{part = "Head", joint = "Neck", short = "Neck", label = "Neck (หัว)", group = "Upper"},
	{part = "Right Arm", joint = "Right Shoulder", short = "RArm", label = "R.Arm (แขนขวา)", group = "Upper"},
	{part = "Left Arm", joint = "Left Shoulder", short = "LArm", label = "L.Arm (แขนซ้าย)", group = "Upper"},
	{part = "Right Leg", joint = "Right Hip", short = "RLeg", label = "R.Leg (ขาขวา)", group = "Lower"},
	{part = "Left Leg", joint = "Left Hip", short = "LLeg", label = "L.Leg (ขาซ้าย)", group = "Lower"},
}

local MOODS = {
	{name = "Smooth", label = "∿ละมุน", tween = Enum.EasingStyle.Sine, dir = Enum.EasingDirection.InOut, poseStyle = Enum.PoseEasingStyle.Cubic, poseDir = Enum.PoseEasingDirection.InOut, color = Color3.fromRGB(60, 145, 210)},
	{name = "Snap", label = "⚡กระแทก", tween = Enum.EasingStyle.Exponential, dir = Enum.EasingDirection.Out, poseStyle = Enum.PoseEasingStyle.Cubic, poseDir = Enum.PoseEasingDirection.Out, color = Color3.fromRGB(220, 85, 65)},
	{name = "Back", label = "⤴ดีดกลับ", tween = Enum.EasingStyle.Back, dir = Enum.EasingDirection.Out, poseStyle = Enum.PoseEasingStyle.Elastic, poseDir = Enum.PoseEasingDirection.Out, color = Color3.fromRGB(165, 90, 220)},
	{name = "Hold", label = "⏸หยุดกึ๊ก", tween = Enum.EasingStyle.Linear, dir = Enum.EasingDirection.Out, poseStyle = Enum.PoseEasingStyle.Constant, poseDir = Enum.PoseEasingDirection.Out, color = Color3.fromRGB(205, 155, 45)},
}

local MOOD_BY_NAME = {}
for i, m in ipairs(MOODS) do
	m.index = i
	MOOD_BY_NAME[m.name] = m
end

local MODIFIERS = {
	{name = "None", label = "ปกติ", color = Color3.fromRGB(55, 60, 74)},
	{name = "Shock", label = "⚡ไฟช็อต", color = Color3.fromRGB(225, 175, 35)},
	{name = "Breathe", label = "🌊หายใจ", color = Color3.fromRGB(55, 155, 195)},
	{name = "Spin", label = "🌀ควง", color = Color3.fromRGB(155, 85, 210)},
	{name = "Circle", label = "⭕วงกลม", color = Color3.fromRGB(210, 95, 145)},
}

local function deg(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local PRESET_POSES = {
	-- NPC / Life
	Idle = {RootJoint = CFrame.new(0, 0, 0), Neck = CFrame.identity, ["Right Shoulder"] = deg(0, 0, 8), ["Left Shoulder"] = deg(0, 0, -8), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, 5)},
	Wave = {RootJoint = deg(0, -8, 10), Neck = deg(0, 8, -10), ["Right Shoulder"] = deg(25, 0, 145), ["Left Shoulder"] = deg(0, 0, -10), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, 5)},
	Sit = {RootJoint = CFrame.new(0, 0, -1.2) * deg(-5, 0, 0), Neck = deg(5, 0, 0), ["Right Shoulder"] = deg(0, 0, 20), ["Left Shoulder"] = deg(0, 0, -20), ["Right Hip"] = deg(0, -10, 88), ["Left Hip"] = deg(0, 10, -88)},
	Think = {RootJoint = deg(5, 0, -10), Neck = deg(15, 10, 10), ["Right Shoulder"] = deg(-30, 40, 100), ["Left Shoulder"] = deg(-15, -45, -55), ["Right Hip"] = deg(0, 0, -8), ["Left Hip"] = deg(0, 0, 8)},
	Bow = {RootJoint = CFrame.new(0, -0.3, -0.4) * deg(50, 0, 0), Neck = deg(15, 0, 0), ["Right Shoulder"] = deg(0, 0, -15), ["Left Shoulder"] = deg(0, 0, 15), ["Right Hip"] = deg(0, 0, -45), ["Left Hip"] = deg(0, 0, 45)},
	Point = {RootJoint = CFrame.new(0, -0.1, 0) * deg(8, 0, 25), Neck = deg(-5, 0, -22), ["Right Shoulder"] = deg(0, 0, 92), ["Left Shoulder"] = deg(0, -15, 25), ["Right Hip"] = deg(0, 0, 10), ["Left Hip"] = deg(0, 0, 15)},
	Sleep = {RootJoint = CFrame.new(0, 0, -2.3) * deg(-90, 0, 0), Neck = deg(10, 20, 0), ["Right Shoulder"] = deg(0, -20, 130), ["Left Shoulder"] = deg(0, 20, -25), ["Right Hip"] = deg(0, -15, 10), ["Left Hip"] = deg(0, 15, -20)},
	Cheer = {RootJoint = CFrame.new(0, 0, 0.6) * deg(-12, 0, 0), Neck = deg(-15, 0, 0), ["Right Shoulder"] = deg(20, 0, 160), ["Left Shoulder"] = deg(20, 0, -160), ["Right Hip"] = deg(0, 0, -20), ["Left Hip"] = deg(0, 0, 20)},

	-- Combat / Defense / Death
	Windup = {RootJoint = CFrame.new(0, 0.2, -0.15) * deg(-10, 0, -40), Neck = deg(10, 0, 35), ["Right Shoulder"] = deg(0, -25, -60), ["Left Shoulder"] = deg(0, 20, -80), ["Right Hip"] = deg(0, 0, -25), ["Left Hip"] = deg(0, 0, -25)},
	Punch = {RootJoint = CFrame.new(0, -0.6, -0.15) * deg(18, 0, 50), Neck = deg(-15, 0, -40), ["Right Shoulder"] = deg(0, 15, 95), ["Left Shoulder"] = deg(0, -15, 45), ["Right Hip"] = deg(0, 0, 30), ["Left Hip"] = deg(0, 0, 35)},
	Kick = {RootJoint = CFrame.new(0, 0, 0.3) * deg(-28, 0, -30), Neck = deg(22, 0, 25), ["Right Shoulder"] = deg(0, 0, -55), ["Left Shoulder"] = deg(0, 0, 55), ["Right Hip"] = deg(0, 0, 120), ["Left Hip"] = deg(0, 0, 15)},
	Slam = {RootJoint = CFrame.new(0, -0.5, -1.0) * deg(45, 0, 0), Neck = deg(-35, 0, 0), ["Right Shoulder"] = deg(0, 15, 110), ["Left Shoulder"] = deg(0, -15, -110), ["Right Hip"] = deg(0, 0, 60), ["Left Hip"] = deg(0, 0, -60)},
	Guard = {RootJoint = CFrame.new(0, 0, -0.2) * deg(10, 0, -20), Neck = deg(-10, 0, 18), ["Right Shoulder"] = deg(-25, 35, 85), ["Left Shoulder"] = deg(-25, -35, -85), ["Right Hip"] = deg(0, 0, -20), ["Left Hip"] = deg(0, 0, -15)},
	Parry = {RootJoint = CFrame.new(0, 0.1, -0.1) * deg(-12, 0, 35), Neck = deg(10, 0, -30), ["Right Shoulder"] = deg(35, -30, 125), ["Left Shoulder"] = deg(0, 0, 40), ["Right Hip"] = deg(0, 0, 25), ["Left Hip"] = deg(0, 0, 20)},
	Hit = {RootJoint = CFrame.new(0, 0.7, 0.1) * deg(-35, 0, 20), Neck = deg(-30, 0, -15), ["Right Shoulder"] = deg(0, -30, 40), ["Left Shoulder"] = deg(0, 30, -40), ["Right Hip"] = deg(0, 0, 25), ["Left Hip"] = deg(0, 0, -25)},
	Kneel = {RootJoint = CFrame.new(0, 0, -1.3) * deg(22, 0, 0), Neck = deg(25, 0, 0), ["Right Shoulder"] = deg(0, 0, 35), ["Left Shoulder"] = deg(0, 0, -35), ["Right Hip"] = deg(0, 0, 80), ["Left Hip"] = deg(0, 0, 45)},
	Dead = {RootJoint = CFrame.new(0, 1.0, -2.4) * deg(-90, 0, 18), Neck = deg(15, -35, 25), ["Right Shoulder"] = deg(45, -35, 115), ["Left Shoulder"] = deg(50, 30, -135), ["Right Hip"] = deg(-25, -20, -10), ["Left Hip"] = deg(-30, 25, 15)},
	PowerUp = {RootJoint = CFrame.new(0, 0, -0.35) * deg(-22, 0, 0), Neck = deg(-28, 0, 0), ["Right Shoulder"] = deg(-30, -25, -35), ["Left Shoulder"] = deg(-30, 25, 35), ["Right Hip"] = deg(-15, 0, -20), ["Left Hip"] = deg(-15, 0, 20)},

	-- Aerial / Movement
	Crouch = {RootJoint = CFrame.new(0, 0, -0.9) * deg(20, 0, 0), Neck = deg(-18, 0, 0), ["Right Shoulder"] = deg(0, -15, -35), ["Left Shoulder"] = deg(0, 15, 35), ["Right Hip"] = deg(0, 0, 55), ["Left Hip"] = deg(0, 0, -55)},
	HighJump = {RootJoint = CFrame.new(0, 0, 5.5) * deg(-15, 0, 0), Neck = deg(10, 0, 0), ["Right Shoulder"] = deg(0, 0, 150), ["Left Shoulder"] = deg(0, 0, -150), ["Right Hip"] = deg(0, 0, 45), ["Left Hip"] = deg(0, 0, 20)},
	AirFlip = {RootJoint = CFrame.new(0, 0, 5.0) * deg(175, 0, 0), Neck = deg(25, 0, 0), ["Right Shoulder"] = deg(0, 20, 75), ["Left Shoulder"] = deg(0, -20, -75), ["Right Hip"] = deg(0, 0, 85), ["Left Hip"] = deg(0, 0, -85)},
	Dash = {RootJoint = CFrame.new(0, -2.5, 0.2) * deg(35, 0, 0), Neck = deg(-30, 0, 0), ["Right Shoulder"] = deg(0, -10, -70), ["Left Shoulder"] = deg(0, 10, 70), ["Right Hip"] = deg(0, 0, -45), ["Left Hip"] = deg(0, 0, -30)},
	Land = {RootJoint = CFrame.new(0, 0, -1.1) * deg(30, 0, -10), Neck = deg(-25, 0, 10), ["Right Shoulder"] = deg(-20, 15, 55), ["Left Shoulder"] = deg(0, 20, 60), ["Right Hip"] = deg(0, 0, 65), ["Left Hip"] = deg(0, 0, 35)},
	Float = {RootJoint = CFrame.new(0, 0, 3.2) * deg(-18, 0, 0), Neck = deg(15, 0, 0), ["Right Shoulder"] = deg(25, -15, 25), ["Left Shoulder"] = deg(25, 15, -25), ["Right Hip"] = deg(0, 0, -15), ["Left Hip"] = deg(0, 0, -25)},

	-- Funny / Weird / JoJo
	Slip = {RootJoint = CFrame.new(0, 0.8, 0.9) * deg(-75, 15, 0), Neck = deg(30, -15, 0), ["Right Shoulder"] = deg(35, 0, 140), ["Left Shoulder"] = deg(40, 0, -135), ["Right Hip"] = deg(0, 0, 110), ["Left Hip"] = deg(0, 0, -120)},
	JoJoPose = {RootJoint = CFrame.new(0, 0.2, -0.1) * deg(-38, 18, -28), Neck = deg(25, -20, 35), ["Right Shoulder"] = deg(-25, 45, 135), ["Left Shoulder"] = deg(35, -25, -45), ["Right Hip"] = deg(0, 0, 35), ["Left Hip"] = deg(0, 0, 25)},
	Flex = {RootJoint = CFrame.new(0, 0, -0.15) * deg(-15, 0, 0), Neck = deg(10, 0, 0), ["Right Shoulder"] = deg(85, 0, 115), ["Left Shoulder"] = deg(85, 0, -115), ["Right Hip"] = deg(-20, 0, -15), ["Left Hip"] = deg(-20, 0, 15)},
	TPose = {RootJoint = CFrame.identity, Neck = CFrame.identity, ["Right Shoulder"] = deg(90, 0, 0), ["Left Shoulder"] = deg(90, 0, 0), ["Right Hip"] = CFrame.identity, ["Left Hip"] = CFrame.identity},
	CrossArms = {RootJoint = deg(-5, 0, -12), Neck = deg(5, 0, 12), ["Right Shoulder"] = deg(-15, 55, 65), ["Left Shoulder"] = deg(-15, -55, -65), ["Right Hip"] = deg(0, 0, -8), ["Left Hip"] = deg(0, 0, 8)},
	Panic = {RootJoint = CFrame.new(0, 0.3, 0.2) * deg(-20, 0, 15), Neck = deg(-15, 0, -20), ["Right Shoulder"] = deg(-30, 35, 145), ["Left Shoulder"] = deg(-30, -35, -145), ["Right Hip"] = deg(0, 0, 40), ["Left Hip"] = deg(0, 0, 25)},
	Dab = {RootJoint = CFrame.new(0, 0, -0.15) * deg(15, -10, -25), Neck = deg(35, 0, 20), ["Right Shoulder"] = deg(-35, 55, 125), ["Left Shoulder"] = deg(65, -20, -145), ["Right Hip"] = deg(0, 0, -15), ["Left Hip"] = deg(0, 0, -15)},
	SpinFall = {RootJoint = CFrame.new(0, 0.5, -1.6) * deg(110, 45, 70), Neck = deg(-25, 25, 0), ["Right Shoulder"] = deg(55, 0, 120), ["Left Shoulder"] = deg(-45, 0, -80), ["Right Hip"] = deg(30, 0, 90), ["Left Hip"] = deg(-30, 0, -60)},

	-- Sports (กีฬา)
	RunStart = {RootJoint = CFrame.new(0, 0, -0.9) * deg(55, 0, 0), Neck = deg(-45, 0, 0), ["Right Shoulder"] = deg(0, 0, 85), ["Left Shoulder"] = deg(0, 0, -85), ["Right Hip"] = deg(0, 0, 75), ["Left Hip"] = deg(0, 0, 25)},
	SoccerKick = {RootJoint = CFrame.new(0, 0, 0.15) * deg(-22, 0, -25), Neck = deg(18, 0, 20), ["Right Shoulder"] = deg(25, 0, -40), ["Left Shoulder"] = deg(30, 0, -70), ["Right Hip"] = deg(0, 0, 95), ["Left Hip"] = deg(0, 0, 25)},
	Basketball = {RootJoint = CFrame.new(0, 0, 2.2) * deg(-12, 0, 10), Neck = deg(-15, 0, -8), ["Right Shoulder"] = deg(-10, 15, 155), ["Left Shoulder"] = deg(-10, -20, -130), ["Right Hip"] = deg(0, 0, -15), ["Left Hip"] = deg(0, 0, 20)},
	GolfSwing = {RootJoint = CFrame.new(0, 0, -0.2) * deg(20, 0, 55), Neck = deg(-10, 0, -45), ["Right Shoulder"] = deg(-20, 45, 110), ["Left Shoulder"] = deg(-20, -45, -105), ["Right Hip"] = deg(0, 0, 20), ["Left Hip"] = deg(0, 0, -15)},
	Swim = {RootJoint = CFrame.new(0, 0, 0.4) * deg(85, 0, 15), Neck = deg(-55, 0, -10), ["Right Shoulder"] = deg(10, 0, 165), ["Left Shoulder"] = deg(15, 0, 20), ["Right Hip"] = deg(0, 0, -25), ["Left Hip"] = deg(0, 0, 25)},
	Boxing = {RootJoint = CFrame.new(0, 0, -0.2) * deg(12, 0, -25), Neck = deg(-10, 0, 22), ["Right Shoulder"] = deg(-20, 35, 95), ["Left Shoulder"] = deg(-15, -25, -105), ["Right Hip"] = deg(0, 0, -20), ["Left Hip"] = deg(0, 0, -20)},
	Serve = {RootJoint = CFrame.new(0, 0, 1.8) * deg(-25, 0, -20), Neck = deg(-20, 0, 15), ["Right Shoulder"] = deg(15, -15, 165), ["Left Shoulder"] = deg(0, 15, -80), ["Right Hip"] = deg(0, 0, -30), ["Left Hip"] = deg(0, 0, 15)},
	Victory = {RootJoint = CFrame.new(0, 0, 0.3) * deg(-10, 0, 0), Neck = deg(-12, 0, 0), ["Right Shoulder"] = deg(35, 0, 165), ["Left Shoulder"] = deg(35, 0, -165), ["Right Hip"] = deg(-15, 0, -10), ["Left Hip"] = deg(-15, 0, 10)},

	-- Cooking & Jobs (ทำอาหาร / แต่งบ้าน / อาชีพ)
	ChopFood = {RootJoint = CFrame.new(0, 0, -0.1) * deg(15, 0, 0), Neck = deg(25, 0, 0), ["Right Shoulder"] = deg(-10, 15, 65), ["Left Shoulder"] = deg(-15, -25, -55), ["Right Hip"] = deg(0, 0, -10), ["Left Hip"] = deg(0, 0, 10)},
	FlipPan = {RootJoint = CFrame.new(0, 0, 0.1) * deg(-12, 0, 20), Neck = deg(-15, 0, -15), ["Right Shoulder"] = deg(0, 10, 125), ["Left Shoulder"] = deg(15, 0, 25), ["Right Hip"] = deg(0, 0, 10), ["Left Hip"] = deg(0, 0, -10)},
	SaltBae = {RootJoint = CFrame.new(0, 0, 0) * deg(-10, 12, -22), Neck = deg(12, -10, 20), ["Right Shoulder"] = deg(-25, 45, 130), ["Left Shoulder"] = deg(20, 0, 15), ["Right Hip"] = deg(0, 0, -12), ["Left Hip"] = deg(0, 0, 12)},
	CarryBox = {RootJoint = CFrame.new(0, 0, -0.15) * deg(-8, 0, 0), Neck = deg(8, 0, 0), ["Right Shoulder"] = deg(-15, 20, 75), ["Left Shoulder"] = deg(-15, -20, -75), ["Right Hip"] = deg(0, 0, 15), ["Left Hip"] = deg(0, 0, -15)},
	Hammer = {RootJoint = CFrame.new(0, 0, -0.1) * deg(12, 0, -15), Neck = deg(10, 0, 12), ["Right Shoulder"] = deg(10, 15, 140), ["Left Shoulder"] = deg(-10, -20, -50), ["Right Hip"] = deg(0, 0, -15), ["Left Hip"] = deg(0, 0, 15)},
	PaintWall = {RootJoint = CFrame.new(0, 0, 0.2) * deg(-15, 0, 15), Neck = deg(-25, 0, -10), ["Right Shoulder"] = deg(10, 0, 155), ["Left Shoulder"] = deg(0, 0, 15), ["Right Hip"] = deg(0, 0, -10), ["Left Hip"] = deg(0, 0, 10)},
	TypePC = {RootJoint = CFrame.new(0, 0, -1.1) * deg(10, 0, 0), Neck = deg(12, 0, 0), ["Right Shoulder"] = deg(-15, 25, 58), ["Left Shoulder"] = deg(-15, -25, -58), ["Right Hip"] = deg(0, -8, 88), ["Left Hip"] = deg(0, 8, -88)},
	DriveCar = {RootJoint = CFrame.new(0, 0, -1.15) * deg(-10, 0, 0), Neck = deg(8, 0, 0), ["Right Shoulder"] = deg(-10, 20, 72), ["Left Shoulder"] = deg(-10, -20, -72), ["Right Hip"] = deg(0, -10, 85), ["Left Hip"] = deg(0, 10, -85)},

	-- Gymnastics (ยิมนาสติก)
	Handstand = {RootJoint = CFrame.new(0, 0, 0.5) * deg(180, 0, 0), Neck = deg(-25, 0, 0), ["Right Shoulder"] = deg(5, 0, 175), ["Left Shoulder"] = deg(5, 0, -175), ["Right Hip"] = deg(0, 0, 8), ["Left Hip"] = deg(0, 0, -8)},
	Split = {RootJoint = CFrame.new(0, 0, -2.0) * deg(0, 0, 0), Neck = deg(0, 0, 0), ["Right Shoulder"] = deg(70, 0, 0), ["Left Shoulder"] = deg(70, 0, 0), ["Right Hip"] = deg(-88, 0, 0), ["Left Hip"] = deg(-88, 0, 0)},
	Bridge = {RootJoint = CFrame.new(0, 0, -0.6) * deg(-125, 0, 0), Neck = deg(-30, 0, 0), ["Right Shoulder"] = deg(0, 0, 150), ["Left Shoulder"] = deg(0, 0, -150), ["Right Hip"] = deg(0, 0, -55), ["Left Hip"] = deg(0, 0, 55)},
	StarJump = {RootJoint = CFrame.new(0, 0, 4.2) * deg(0, 0, 0), Neck = deg(-10, 0, 0), ["Right Shoulder"] = deg(130, 0, 0), ["Left Shoulder"] = deg(130, 0, 0), ["Right Hip"] = deg(-45, 0, 0), ["Left Hip"] = deg(-45, 0, 0)},
	Balance1L = {RootJoint = CFrame.new(0, 0, 0.1) * deg(35, 0, 0), Neck = deg(-30, 0, 0), ["Right Shoulder"] = deg(85, 0, 0), ["Left Shoulder"] = deg(85, 0, 0), ["Right Hip"] = deg(0, 0, -105), ["Left Hip"] = deg(0, 0, -35)},
	PikeAir = {RootJoint = CFrame.new(0, 0, 4.0) * deg(45, 0, 0), Neck = deg(20, 0, 0), ["Right Shoulder"] = deg(0, 0, 95), ["Left Shoulder"] = deg(0, 0, -95), ["Right Hip"] = deg(0, 0, 100), ["Left Hip"] = deg(0, 0, -100)},
	Cartwheel = {RootJoint = CFrame.new(0, 0, 1.5) * deg(0, 90, 0), Neck = deg(0, -15, 0), ["Right Shoulder"] = deg(145, 0, 0), ["Left Shoulder"] = deg(145, 0, 0), ["Right Hip"] = deg(-55, 0, 0), ["Left Hip"] = deg(-55, 0, 0)},
	TaDa = {RootJoint = CFrame.new(0, 0, 0.15) * deg(-15, 0, 0), Neck = deg(-10, 0, 0), ["Right Shoulder"] = deg(65, 0, 135), ["Left Shoulder"] = deg(65, 0, -135), ["Right Hip"] = deg(-10, 0, 20), ["Left Hip"] = deg(-10, 0, 10)},

	-- Dance (ท่าเต้น)
	DiscoUp = {RootJoint = CFrame.new(0, 0, 0.1) * deg(-8, 12, -15), Neck = deg(5, -10, 15), ["Right Shoulder"] = deg(35, 0, 150), ["Left Shoulder"] = deg(25, -20, 20), ["Right Hip"] = deg(-15, 0, 15), ["Left Hip"] = deg(10, 0, -10)},
	DiscoDown = {RootJoint = CFrame.new(0, 0, -0.35) * deg(15, -12, 18), Neck = deg(-10, 10, -15), ["Right Shoulder"] = deg(-20, 35, 35), ["Left Shoulder"] = deg(25, 0, -30), ["Right Hip"] = deg(15, 0, 25), ["Left Hip"] = deg(-15, 0, 15)},
	HipLeft = {RootJoint = CFrame.new(-0.4, 0, -0.1) * deg(0, -18, 15), Neck = deg(0, 15, -15), ["Right Shoulder"] = deg(40, 0, 85), ["Left Shoulder"] = deg(40, 0, -45), ["Right Hip"] = deg(-25, 0, 10), ["Left Hip"] = deg(20, 0, -15)},
	HipRight = {RootJoint = CFrame.new(0.4, 0, -0.1) * deg(0, 18, -15), Neck = deg(0, -15, 15), ["Right Shoulder"] = deg(40, 0, 45), ["Left Shoulder"] = deg(40, 0, -85), ["Right Hip"] = deg(20, 0, -15), ["Left Hip"] = deg(-25, 0, 10)},
	Robot1 = {RootJoint = CFrame.new(0, 0, 0) * deg(0, 0, 25), Neck = deg(0, 0, -35), ["Right Shoulder"] = deg(0, 0, 90), ["Left Shoulder"] = deg(90, 0, 0), ["Right Hip"] = deg(0, 0, 15), ["Left Hip"] = deg(0, 0, 15)},
	Robot2 = {RootJoint = CFrame.new(0, 0, 0) * deg(0, 0, -25), Neck = deg(0, 0, 35), ["Right Shoulder"] = deg(90, 0, 0), ["Left Shoulder"] = deg(0, 0, -90), ["Right Hip"] = deg(0, 0, -15), ["Left Hip"] = deg(0, 0, -15)},
	Moonwalk = {RootJoint = CFrame.new(0, 0.5, -0.15) * deg(15, 0, 10), Neck = deg(-12, 0, -10), ["Right Shoulder"] = deg(0, 0, -35), ["Left Shoulder"] = deg(0, 0, -55), ["Right Hip"] = deg(0, 0, -35), ["Left Hip"] = deg(0, 0, -45)},
	BreakSpin = {RootJoint = CFrame.new(0, 0, -0.3) * deg(180, 0, 45), Neck = deg(0, 0, 0), ["Right Shoulder"] = deg(65, 0, 60), ["Left Shoulder"] = deg(65, 0, -60), ["Right Hip"] = deg(-55, 0, 45), ["Left Hip"] = deg(-55, 0, -45)},

	-- Content Creator / Atomic Moves (สายคอนเทนต์ / ท่าพื้นฐาน)
	ReachR = {RootJoint = deg(5, 0, 18), Neck = deg(0, 0, -15), ["Right Shoulder"] = deg(0, 0, 92), ["Left Shoulder"] = deg(0, 0, -8), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, 5)},
	ReachL = {RootJoint = deg(5, 0, -18), Neck = deg(0, 0, 15), ["Right Shoulder"] = deg(0, 0, 8), ["Left Shoulder"] = deg(0, 0, -92), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, 5)},
	ArmsUp = {RootJoint = CFrame.new(0, 0, 0.1) * deg(-5, 0, 0), Neck = deg(-10, 0, 0), ["Right Shoulder"] = deg(10, 0, 172), ["Left Shoulder"] = deg(10, 0, -172), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, 5)},
	LegUpR = {RootJoint = CFrame.new(0, 0, 0.1) * deg(-12, 0, -10), Neck = deg(10, 0, 10), ["Right Shoulder"] = deg(40, 0, 0), ["Left Shoulder"] = deg(40, 0, 0), ["Right Hip"] = deg(0, 0, 95), ["Left Hip"] = deg(0, 0, 5)},
	LegUpL = {RootJoint = CFrame.new(0, 0, 0.1) * deg(-12, 0, 10), Neck = deg(10, 0, -10), ["Right Shoulder"] = deg(40, 0, 0), ["Left Shoulder"] = deg(40, 0, 0), ["Right Hip"] = deg(0, 0, -5), ["Left Hip"] = deg(0, 0, -95)},
	Turn180 = {RootJoint = deg(0, 0, 180), Neck = deg(0, 0, -25), ["Right Shoulder"] = deg(0, 0, 15), ["Left Shoulder"] = deg(0, 0, -15), ["Right Hip"] = deg(0, 0, -8), ["Left Hip"] = deg(0, 0, 8)},
	Selfie = {RootJoint = deg(-8, 10, -15), Neck = deg(10, -12, 18), ["Right Shoulder"] = deg(-15, 25, 118), ["Left Shoulder"] = deg(-20, -35, -80), ["Right Hip"] = deg(0, 0, -10), ["Left Hip"] = deg(0, 0, 10)},
	Wai = {RootJoint = CFrame.new(0, 0, -0.1) * deg(15, 0, 0), Neck = deg(18, 0, 0), ["Right Shoulder"] = deg(-30, 55, 78), ["Left Shoulder"] = deg(-30, -55, -78), ["Right Hip"] = deg(0, 0, -10), ["Left Hip"] = deg(0, 0, 10)},
}

local POSE_CATEGORIES = {
	{name = "Content", label = "คอนเทนต์", color = Color3.fromRGB(40, 155, 185), poses = {"ReachR", "ReachL", "ArmsUp", "LegUpR", "LegUpL", "Turn180", "Selfie", "Wai"}},
	{name = "NPC", label = "NPC/ชีวิต", color = Color3.fromRGB(58, 120, 165), poses = {"Idle", "Wave", "Sit", "Think", "Bow", "Point", "Sleep", "Cheer"}},
	{name = "Combat", label = "รุก/รับ/ตาย", color = Color3.fromRGB(165, 65, 70), poses = {"Windup", "Punch", "Kick", "Slam", "Guard", "Parry", "Hit", "Kneel", "Dead", "PowerUp"}},
	{name = "Aerial", label = "กระโดด/พุ่ง", color = Color3.fromRGB(60, 130, 120), poses = {"Crouch", "HighJump", "AirFlip", "Dash", "Land", "Float"}},
	{name = "Funny", label = "ฮา/เก๊ก", color = Color3.fromRGB(150, 90, 185), poses = {"Slip", "JoJoPose", "Flex", "TPose", "CrossArms", "Panic", "Dab", "SpinFall"}},
	{name = "Sports", label = "กีฬา", color = Color3.fromRGB(45, 145, 95), poses = {"RunStart", "SoccerKick", "Basketball", "GolfSwing", "Swim", "Boxing", "Serve", "Victory"}},
	{name = "Jobs", label = "ครัว/อาชีพ", color = Color3.fromRGB(195, 125, 45), poses = {"ChopFood", "FlipPan", "SaltBae", "CarryBox", "Hammer", "PaintWall", "TypePC", "DriveCar"}},
	{name = "Gym", label = "ยิมนาสติก", color = Color3.fromRGB(190, 75, 130), poses = {"Handstand", "Split", "Bridge", "StarJump", "Balance1L", "PikeAir", "Cartwheel", "TaDa"}},
	{name = "Dance", label = "ท่าเต้น", color = Color3.fromRGB(95, 105, 215), poses = {"DiscoUp", "DiscoDown", "HipLeft", "HipRight", "Robot1", "Robot2", "Moonwalk", "BreakSpin"}},
}

-- State (Multi-Actor 1..9 Director System!)
local actors = {}
for i = 1, 9 do
	actors[i] = {rig = nil, timeline = {}, modifier = "None", scale = 1}
end
local activeActorIdx = 1
local currentRig = nil
local timeline = actors[1].timeline
local undoStack = {}
local selectedFrameIdx = nil
local selectedJointName = "RootJoint"
local selectedCategory = "Content"
local activeModifier = "None"
local proMode = false
local blendMode = false
local jointMask = {RootJoint = true, Neck = true, ["Right Shoulder"] = true, ["Left Shoulder"] = true, ["Right Hip"] = true, ["Left Hip"] = true}
local isPlaying = false
local loopPlayback = false
local customPoses = {}

local function spawnActorRig(slotIdx)
	local name = "Actor_" .. slotIdx
	local existing = Workspace:FindFirstChild(name)
	if existing then return existing end
	local rig = Instance.new("Model")
	rig.Name = name
	local function mkP(n, sz, col, cf, cc)
		local p = Instance.new("Part")
		p.Name = n; p.Size = sz; p.Color = col; p.CFrame = cf
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = cc; p.Parent = rig
		return p
	end
	local offsetX = (slotIdx - 1) * 5
	local baseCF = CFrame.new(offsetX, 3, 0)
	local hrp = mkP("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.fromRGB(163, 162, 165), baseCF, false)
	hrp.Transparency = 1; hrp.Anchored = true
	local palette = {
		Color3.fromRGB(52, 120, 200), Color3.fromRGB(205, 65, 65), Color3.fromRGB(55, 175, 105),
		Color3.fromRGB(165, 80, 210), Color3.fromRGB(220, 140, 40), Color3.fromRGB(45, 175, 195),
		Color3.fromRGB(215, 85, 150), Color3.fromRGB(70, 75, 90), Color3.fromRGB(230, 195, 55),
	}
	local torsoCol = palette[slotIdx] or palette[1]
	local torso = mkP("Torso", Vector3.new(2, 2, 1), torsoCol, baseCF, true)
	local head = mkP("Head", Vector3.new(2, 1, 1), Color3.fromRGB(245, 205, 48), baseCF * CFrame.new(0, 1.5, 0), true)
	local hm = Instance.new("SpecialMesh"); hm.MeshType = Enum.MeshType.Head; hm.Scale = Vector3.new(1.25, 1.25, 1.25); hm.Parent = head
	local leftArm = mkP("Left Arm", Vector3.new(1, 2, 1), Color3.fromRGB(245, 205, 48), baseCF * CFrame.new(-1.5, 0, 0), false)
	local rightArm = mkP("Right Arm", Vector3.new(1, 2, 1), Color3.fromRGB(245, 205, 48), baseCF * CFrame.new(1.5, 0, 0), false)
	local leftLeg = mkP("Left Leg", Vector3.new(1, 2, 1), Color3.fromRGB(38, 44, 58), baseCF * CFrame.new(-0.5, -2, 0), false)
	local rightLeg = mkP("Right Leg", Vector3.new(1, 2, 1), Color3.fromRGB(38, 44, 58), baseCF * CFrame.new(0.5, -2, 0), false)
	local function mkM(n, p0, p1, c0, c1, par)
		local m = Instance.new("Motor6D"); m.Name = n; m.Part0 = p0; m.Part1 = p1; m.C0 = c0; m.C1 = c1; m.Parent = par
	end
	mkM("RootJoint", hrp, torso, CFrame.Angles(-math.pi/2, 0, math.pi), CFrame.Angles(-math.pi/2, 0, math.pi), hrp)
	mkM("Neck", torso, head, CFrame.new(0, 1, 0) * CFrame.Angles(-math.pi/2, 0, math.pi), CFrame.new(0, -0.5, 0) * CFrame.Angles(-math.pi/2, 0, math.pi), torso)
	mkM("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0) * CFrame.Angles(0, math.pi/2, 0), CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, math.pi/2, 0), torso)
	mkM("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -math.pi/2, 0), CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -math.pi/2, 0), torso)
	mkM("Right Hip", torso, rightLeg, CFrame.new(1, -1, 0) * CFrame.Angles(0, math.pi/2, 0), CFrame.new(0.5, 1, 0) * CFrame.Angles(0, math.pi/2, 0), torso)
	mkM("Left Hip", torso, leftLeg, CFrame.new(-1, -1, 0) * CFrame.Angles(0, -math.pi/2, 0), CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -math.pi/2, 0), torso)
	local hum = Instance.new("Humanoid"); hum.RigType = Enum.HumanoidRigType.R6; hum.Parent = rig
	local att = Instance.new("Attachment"); att.Name = "VFX_Impact"; att.Position = Vector3.new(0, -1, 0); att.Parent = rightArm
	local pe = Instance.new("ParticleEmitter"); pe.Enabled = false; pe.Color = ColorSequence.new(torsoCol, Color3.new(1, 1, 1))
	pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0)})
	pe.Lifetime = NumberRange.new(0.25, 0.45); pe.Speed = NumberRange.new(8, 16); pe.SpreadAngle = Vector2.new(180, 180); pe.Drag = 4; pe.Parent = att
	rig.PrimaryPart = hrp
	rig.Parent = Workspace
	pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Spawn Actor") end)
	return rig
end

local function applyOutfitColors(rig, headC, torsoC, armC, legC)
	if not rig then return end
	local bc = rig:FindFirstChildOfClass("BodyColors")
	if bc then bc:Destroy() end
	local map = {
		Head = headC, Torso = torsoC, UpperTorso = torsoC, LowerTorso = torsoC,
		["Right Arm"] = armC, ["Left Arm"] = armC, RightUpperArm = armC, LeftUpperArm = armC, RightLowerArm = armC, LeftLowerArm = armC, RightHand = headC, LeftHand = headC,
		["Right Leg"] = legC, ["Left Leg"] = legC, RightUpperLeg = legC, LeftUpperLeg = legC, RightLowerLeg = legC, LeftLowerLeg = legC, RightFoot = legC, LeftFoot = legC,
	}
	for _, p in ipairs(rig:GetDescendants()) do
		if p:IsA("BasePart") and map[p.Name] then p.Color = map[p.Name] end
	end
end

local function applyClothingIDs(rig, shirtId, pantsId)
	if not rig then return end
	if shirtId and shirtId ~= "" then
		local num = shirtId:match("%d+")
		if num then
			local s = rig:FindFirstChildOfClass("Shirt") or Instance.new("Shirt")
			s.ShirtTemplate = "rbxassetid://" .. num
			s.Parent = rig
		end
	end
	if pantsId and pantsId ~= "" then
		local num = pantsId:match("%d+")
		if num then
			local p = rig:FindFirstChildOfClass("Pants") or Instance.new("Pants")
			p.PantsTemplate = "rbxassetid://" .. num
			p.Parent = rig
		end
	end
end

-- Helpers
local function clonePose(poseTable)
	local copy = {}
	for k, v in pairs(poseTable) do copy[k] = v end
	return copy
end

local function cloneTimeline(tl)
	local copy = {}
	for i, f in ipairs(tl) do
		copy[i] = {name = f.name, duration = f.duration, mood = f.mood, vfx = f.vfx, poses = clonePose(f.poses)}
	end
	return copy
end

local function pushUndo()
	table.insert(undoStack, cloneTimeline(timeline))
	if #undoStack > 20 then table.remove(undoStack, 1) end
end

local function cfToArray(cf)
	local p = cf.Position
	local rx, ry, rz = cf:ToEulerAnglesXYZ()
	return {
		math.floor(p.X * 100 + 0.5) / 100,
		math.floor(p.Y * 100 + 0.5) / 100,
		math.floor(p.Z * 100 + 0.5) / 100,
		math.floor(math.deg(rx) + 0.5),
		math.floor(math.deg(ry) + 0.5),
		math.floor(math.deg(rz) + 0.5),
	}
end

local function arrayToCF(arr)
	if type(arr) ~= "table" or #arr < 6 then return CFrame.identity end
	local x = math.clamp(tonumber(arr[1]) or 0, -50, 50)
	local y = math.clamp(tonumber(arr[2]) or 0, -50, 50)
	local z = math.clamp(tonumber(arr[3]) or 0, -50, 50)
	local rx = math.clamp(tonumber(arr[4]) or 0, -360, 360)
	local ry = math.clamp(tonumber(arr[5]) or 0, -360, 360)
	local rz = math.clamp(tonumber(arr[6]) or 0, -360, 360)
	return CFrame.new(x, y, z) * deg(rx, ry, rz)
end

-- Permanent Custom Poses
local function loadCustomPoses()
	local ok, data = pcall(function() return plugin:GetSetting("R6_CustomPoses_v3") end)
	if ok and type(data) == "string" then
		local ok2, decoded = pcall(function() return HttpService:JSONDecode(data) end)
		if ok2 and type(decoded) == "table" then
			for name, raw in pairs(decoded) do
				local p = {}
				for j, arr in pairs(raw) do p[j] = arrayToCF(arr) end
				customPoses[name] = p
			end
		end
	end
end

local function saveCustomPoses()
	local toSave = {}
	for name, pose in pairs(customPoses) do
		local raw = {}
		for j, cf in pairs(pose) do raw[j] = cfToArray(cf) end
		toSave[name] = raw
	end
	pcall(function() plugin:SetSetting("R6_CustomPoses_v3", HttpService:JSONEncode(toSave)) end)
end
loadCustomPoses()

local function getRigMotors(rig)
	if not rig then return nil end
	local motors = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") then
			if not d:GetAttribute("OrigC0") then d:SetAttribute("OrigC0", d.C0) end
			motors[d.Name] = d
		end
	end
	return motors
end

-- Math Modifier Overlay (pure math on top of any pose at time t!)
local function applyMathModifier(poseTable, modName, t)
	if modName == "None" then return poseTable end
	local out = clonePose(poseTable)
	if modName == "Shock" then
		for _, info in ipairs(JOINT_INFO) do
			local base = out[info.joint] or CFrame.identity
			local s1 = math.sin(t * 75 + #info.joint * 1.7) * 14
			local s2 = math.cos(t * 92 + #info.joint * 2.3) * 14
			local s3 = math.sin(t * 63 + #info.joint) * 12
			out[info.joint] = base * deg(s1, s2, s3)
		end
	elseif modName == "Breathe" then
		local w = math.sin(t * 4.5)
		out["RootJoint"] = (out["RootJoint"] or CFrame.identity) * CFrame.new(0, 0, w * 0.25)
		out["Right Shoulder"] = (out["Right Shoulder"] or CFrame.identity) * deg(0, 0, w * 8)
		out["Left Shoulder"] = (out["Left Shoulder"] or CFrame.identity) * deg(0, 0, -w * 8)
		out["Neck"] = (out["Neck"] or CFrame.identity) * deg(w * 5, 0, 0)
	elseif modName == "Spin" then
		out["RootJoint"] = (out["RootJoint"] or CFrame.identity) * deg(0, 0, (t * 540) % 360)
	elseif modName == "Circle" then
		local ang = t * 6
		out["RootJoint"] = (out["RootJoint"] or CFrame.identity) * CFrame.new(math.cos(ang) * 0.6, math.sin(ang) * 0.6, math.sin(ang * 2) * 0.25) * deg(math.sin(ang) * 14, math.cos(ang) * 14, 0)
		out["Right Shoulder"] = (out["Right Shoulder"] or CFrame.identity) * deg(math.cos(ang) * 35, 0, math.sin(ang) * 35)
		out["Left Shoulder"] = (out["Left Shoulder"] or CFrame.identity) * deg(-math.cos(ang) * 35, 0, -math.sin(ang) * 35)
	end
	return out
end

-- Interactive 3D Body Pins + Live ArcHandles Rotation Gizmo (CoreGui — never dirties Workspace!)
local isR15Rig
local pinsBtn
local playBtn
local pinsEnabled = false
local smartFollow = true
local pinFolder = nil
local pinAdornments = {}

local function clearBodyPins()
	if pinFolder then
		pinFolder:Destroy()
		pinFolder = nil
	end
	pinAdornments = {}
end

local function zoomCameraToPart(part)
	local cam = Workspace.CurrentCamera
	if not cam or not part then return end
	local targetPos = part.Position
	local lookDir = (cam.CFrame.Position - targetPos)
	if lookDir.Magnitude < 0.1 then lookDir = Vector3.new(0, 1, -5) end
	local goalCF = CFrame.lookAt(targetPos + lookDir.Unit * 5.2 + Vector3.new(0, 0.5, 0), targetPos)
	task.spawn(function()
		local startCF = cam.CFrame
		for i = 1, 10 do
			cam.CFrame = startCF:Lerp(goalCF, i / 10)
			RunService.Heartbeat:Wait()
		end
	end)
end

local function applySmartFollowToFrame(f, jointName, rxDeg, ryDeg, rzDeg, posZ)
	if not smartFollow or not f then return end
	if jointName == "Right Shoulder" then
		f.poses["RootJoint"] = deg(rzDeg * 0.12, 0, rzDeg * 0.25)
		f.poses["Neck"] = deg(-rzDeg * 0.08, 0, -rzDeg * 0.20)
		f.poses["Left Shoulder"] = deg(0, 0, -rzDeg * 0.30)
	elseif jointName == "Left Shoulder" then
		f.poses["RootJoint"] = deg(-rzDeg * 0.12, 0, rzDeg * 0.25)
		f.poses["Neck"] = deg(rzDeg * 0.08, 0, -rzDeg * 0.20)
		f.poses["Right Shoulder"] = deg(0, 0, -rzDeg * 0.30)
	elseif jointName == "RootJoint" and (posZ or 0) > 0.5 then
		f.poses["Right Hip"] = deg(0, 0, math.clamp(posZ * 12, 0, 55))
		f.poses["Left Hip"] = deg(0, 0, -math.clamp(posZ * 12, 0, 55))
	end
end

local function refreshBodyPins()
	clearBodyPins()
	if not pinsEnabled or not currentRig then return end
	-- Never call plugin:Activate(true) — Handles/ArcHandles work natively in CoreGui without stealing Studio's mouse!
	-- Defensive CoreGui wrapper so future Studio updates can never crash the plugin
	local okPin = pcall(function()
		pinFolder = Instance.new("Folder")
		pinFolder.Name = "R6Craftsman_3DPins"
		pinFolder.Parent = CoreGui
	end)
	if not okPin or not pinFolder then return end

	local r15PartMap = {
		Torso = "UpperTorso", Head = "Head",
		["Right Arm"] = "RightUpperArm", ["Left Arm"] = "LeftUpperArm",
		["Right Leg"] = "RightUpperLeg", ["Left Leg"] = "LeftUpperLeg",
	}
	local r15 = isR15Rig(currentRig)
	local activePart = nil
	for _, info in ipairs(JOINT_INFO) do
		local pName = r15 and r15PartMap[info.part] or info.part
		local part = currentRig:FindFirstChild(pName)
		if part and part:IsA("BasePart") then
			local isSel = (info.joint == selectedJointName)
			if isSel then activePart = part end
			local sph = Instance.new("SphereHandleAdornment")
			sph.Name = "Pin_" .. info.short
			sph.Adornee = part
			sph.Radius = isSel and 0.44 or 0.30
			sph.AlwaysOnTop = true
			sph.ZIndex = 10
			sph.Transparency = 0.18
			sph.Color3 = isSel and Color3.fromRGB(255, 235, 50)
				or (info.group == "Upper" and Color3.fromRGB(70, 195, 255) or Color3.fromRGB(95, 235, 145))
			sph.Parent = pinFolder
			pinAdornments[info.joint] = sph

			-- Click any 3D Pin -> Zoom Camera in + Select Joint + Attach 3D Rotate Rings!
			sph.MouseButton1Down:Connect(function()
				selectedJointName = info.joint
				zoomCameraToPart(part)
				if refreshJointEditor then refreshJointEditor() end
				if refreshMatrixGrid then refreshMatrixGrid() end
				refreshBodyPins()
			end)
		end
	end

	-- Floating 3D Viewport Status Banner + 6 Quick-Joint Selector Buttons + [+ New KF] + [ESC]
	local pinGui = Instance.new("ScreenGui")
	pinGui.Name = "Craftsman_PinBanner"
	pinGui.Parent = pinFolder

	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(0, 460, 0, 58)
	banner.Position = UDim2.new(0.5, -230, 0, 10)
	banner.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	banner.BackgroundTransparency = 0.06
	banner.Parent = pinGui
	Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 8)
	local bst = Instance.new("UIStroke", banner); bst.Color = Color3.fromRGB(240, 185, 45); bst.Thickness = 1.5

	local bLbl = Instance.new("TextLabel")
	bLbl.Size = UDim2.new(0.58, 0, 0, 24)
	bLbl.Position = UDim2.new(0, 10, 0, 3)
	bLbl.BackgroundTransparency = 1
	bLbl.Text = "📍 3D Gizmo: " .. tostring(selectedJointName) .. " (ลากลูกศร/วงแหวนได้เลย!)"
	bLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
	bLbl.Font = Enum.Font.GothamBold
	bLbl.TextSize = 11
	bLbl.TextXAlignment = Enum.TextXAlignment.Left
	bLbl.Parent = banner

	local stampBtn = Instance.new("TextButton")
	stampBtn.Size = UDim2.new(0.22, -4, 0, 20)
	stampBtn.Position = UDim2.new(0.59, 0, 0, 5)
	stampBtn.BackgroundColor3 = Color3.fromRGB(48, 155, 105)
	stampBtn.Text = "+ New KF"
	stampBtn.TextColor3 = Color3.new(1, 1, 1)
	stampBtn.Font = Enum.Font.GothamBold
	stampBtn.TextSize = 10
	stampBtn.Parent = banner
	Instance.new("UICorner", stampBtn).CornerRadius = UDim.new(0, 5)
	stampBtn.MouseButton1Click:Connect(function()
		local f = selectedFrameIdx and timeline[selectedFrameIdx]
		if f and addOrBlendPose then
			local oldBlend = blendMode
			blendMode = false
			addOrBlendPose("3DPose", f.poses, f.duration, f.mood, false)
			blendMode = oldBlend
		end
	end)

	local exitPinBtn = Instance.new("TextButton")
	exitPinBtn.Size = UDim2.new(0.17, -4, 0, 20)
	exitPinBtn.Position = UDim2.new(0.82, 0, 0, 5)
	exitPinBtn.BackgroundColor3 = Color3.fromRGB(175, 60, 60)
	exitPinBtn.Text = "ESC ปิด"
	exitPinBtn.TextColor3 = Color3.new(1, 1, 1)
	exitPinBtn.Font = Enum.Font.GothamBold
	exitPinBtn.TextSize = 10
	exitPinBtn.Parent = banner
	Instance.new("UICorner", exitPinBtn).CornerRadius = UDim.new(0, 5)
	exitPinBtn.MouseButton1Click:Connect(function()
		pinsEnabled = false
		pinsBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 62)
		clearBodyPins()
	end)

	-- 6 Quick-Joint Switcher Pills right on the 3D Banner!
	local jRow = Instance.new("Frame")
	jRow.Size = UDim2.new(1, -16, 0, 22)
	jRow.Position = UDim2.new(0, 8, 0, 30)
	jRow.BackgroundTransparency = 1
	jRow.Parent = banner
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	for _, info in ipairs(JOINT_INFO) do
		local isSel = (info.joint == selectedJointName)
		local jb = Instance.new("TextButton")
		jb.Size = UDim2.new(1/6, -3, 1, 0)
		jb.BackgroundColor3 = isSel and Color3.fromRGB(235, 185, 40) or Color3.fromRGB(40, 46, 60)
		jb.Text = info.short
		jb.TextColor3 = isSel and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
		jb.Font = Enum.Font.GothamBold
		jb.TextSize = 10
		jb.Parent = jRow
		Instance.new("UICorner", jb).CornerRadius = UDim.new(0, 4)
		jb.MouseButton1Click:Connect(function()
			selectedJointName = info.joint
			local pName = r15 and r15PartMap[info.part] or info.part
			local targetP = currentRig and currentRig:FindFirstChild(pName)
			if targetP then zoomCameraToPart(targetP) end
			if refreshJointEditor then refreshJointEditor() end
			if refreshMatrixGrid then refreshMatrixGrid() end
			refreshBodyPins()
		end)
	end

	-- Attach BOTH live 3D Move/Pull Arrows (Handles) + Rotate Rings (ArcHandles) so user can grab & drag in 3D!
	if activePart then
		local moveH = Instance.new("Handles")
		moveH.Name = "PinMoveGizmo"
		moveH.Style = Enum.HandlesStyle.Movement
		moveH.Adornee = activePart
		moveH.AlwaysOnTop = true
		moveH.Color3 = Color3.fromRGB(80, 220, 255)
		moveH.Parent = pinFolder

		local moveStartCF = nil
		moveH.MouseButton1Down:Connect(function()
			if #timeline == 0 then
				table.insert(timeline, {name = "PinPose", baseName = "PinPose", duration = 0.22, mood = "Smooth", vfx = false, poses = clonePose(PRESET_POSES.Idle)})
				selectedFrameIdx = 1
				if refreshTimelineUI then refreshTimelineUI() end
			end
			local f = selectedFrameIdx and timeline[selectedFrameIdx]
			if f then
				pushUndo()
				moveStartCF = f.poses[selectedJointName] or CFrame.identity
			end
		end)
		moveH.MouseDrag:Connect(function(face, distance)
			local f = selectedFrameIdx and timeline[selectedFrameIdx]
			if not f or not moveStartCF then return end
			local dir = Vector3.FromNormalId(face) * distance
			local newCF = moveStartCF
			if selectedJointName == "RootJoint" then
				-- Dragging RootJoint arrows moves the whole character smoothly in 3D space!
				-- (R6 RootJoint C0 maps +Y world -> +Z local, -Z world -> -Y local)
				newCF = CFrame.new(dir.X, dir.Z, dir.Y) * moveStartCF
			else
				-- Dragging Arm/Leg/Head arrows pulls & swings that limb naturally in the drag direction!
				local pullDeg = math.clamp(distance * 28, -150, 150)
				if face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
					local sign = (face == Enum.NormalId.Top) and 1 or -1
					newCF = moveStartCF * deg(0, 0, sign * pullDeg)
				elseif face == Enum.NormalId.Front or face == Enum.NormalId.Back then
					local sign = (face == Enum.NormalId.Front) and 1 or -1
					newCF = moveStartCF * deg(0, sign * pullDeg, 0)
				else
					local sign = (face == Enum.NormalId.Right) and 1 or -1
					newCF = moveStartCF * deg(sign * pullDeg, 0, 0)
				end
			end
			f.poses[selectedJointName] = newCF
			local rx, ry, rz = newCF:ToEulerAnglesXYZ()
			applySmartFollowToFrame(f, selectedJointName, math.deg(rx), math.deg(ry), math.deg(rz), newCF.Position.Z)
			if currentRig then applyPose(currentRig, f.poses) end
			if refreshJointEditor then refreshJointEditor() end
			if refreshPoseCoach then refreshPoseCoach() end
		end)

		local arc = Instance.new("ArcHandles")
		arc.Name = "PinRotateGizmo"
		arc.Adornee = activePart
		arc.AlwaysOnTop = true
		arc.Parent = pinFolder

		local dragStartCF = nil
		arc.MouseButton1Down:Connect(function()
			if #timeline == 0 then
				table.insert(timeline, {name = "PinPose", duration = 0.22, mood = "Smooth", vfx = false, poses = clonePose(PRESET_POSES.Idle)})
				selectedFrameIdx = 1
				if refreshTimelineUI then refreshTimelineUI() end
			end
			local f = selectedFrameIdx and timeline[selectedFrameIdx]
			if f then
				pushUndo()
				dragStartCF = f.poses[selectedJointName] or CFrame.identity
			end
		end)
		arc.MouseDrag:Connect(function(axis, relativeAngle)
			local f = selectedFrameIdx and timeline[selectedFrameIdx]
			if not f or not dragStartCF then return end
			local rot = CFrame.identity
			if axis == Enum.Axis.X then rot = CFrame.Angles(relativeAngle, 0, 0)
			elseif axis == Enum.Axis.Y then rot = CFrame.Angles(0, relativeAngle, 0)
			elseif axis == Enum.Axis.Z then rot = CFrame.Angles(0, 0, relativeAngle) end
			local newCF = dragStartCF * rot
			f.poses[selectedJointName] = newCF
			local rx, ry, rz = newCF:ToEulerAnglesXYZ()
			applySmartFollowToFrame(f, selectedJointName, math.deg(rx), math.deg(ry), math.deg(rz), newCF.Position.Z)
			if currentRig then applyPose(currentRig, f.poses) end
			if refreshJointEditor then refreshJointEditor() end
			if refreshPoseCoach then refreshPoseCoach() end
		end)
	end
end

plugin.Unloading:Connect(clearBodyPins)

isR15Rig = function(rig)
	if not rig then return false end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum and hum.RigType == Enum.HumanoidRigType.R15 then return true end
	return rig:FindFirstChild("UpperTorso") ~= nil
end

-- Convert R6 joint offset CFrame into R15 joint CFrames automatically!
local function r6OffsetToR15(jointName, cf)
	local p = cf.Position
	local rx, ry, rz = cf:ToEulerAnglesXYZ()
	if jointName == "RootJoint" then
		-- R6 RootJoint: local +Z is UP, local -Y is FORWARD, +RX leans forward, +RZ twists left
		-- R15 Root: +Y is UP, -Z is FORWARD, -RX leans forward, +RY twists left
		return CFrame.new(p.X, p.Z, p.Y) * CFrame.Angles(-rx, rz, -ry)
	elseif jointName == "Neck" then
		return CFrame.Angles(-rx, rz, -ry)
	elseif jointName == "Right Shoulder" then
		-- R6 Right Shoulder (+90° Y): +RZ swings arm forward/up, +RX abducts outward
		return CFrame.Angles(rz, ry, rx)
	elseif jointName == "Left Shoulder" then
		-- R6 Left Shoulder (-90° Y): -RZ swings arm forward/up, +RX abducts outward
		return CFrame.Angles(-rz, ry, -rx)
	elseif jointName == "Right Hip" then
		return CFrame.Angles(rz, ry, rx)
	elseif jointName == "Left Hip" then
		return CFrame.Angles(-rz, ry, -rx)
	end
	return cf
end

local R6_TO_R15_JOINT = {
	RootJoint = "Root",
	Neck = "Neck",
	["Right Shoulder"] = "RightShoulder",
	["Left Shoulder"] = "LeftShoulder",
	["Right Hip"] = "RightHip",
	["Left Hip"] = "LeftHip",
}

local function ensureRigMovable(rig)
	if not rig then return end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	for _, p in ipairs(rig:GetDescendants()) do
		if p:IsA("BasePart") then
			if p == hrp then
				p.Anchored = true
			elseif not p:IsDescendantOf(rig:FindFirstChild("Prop_Right") or rig) or p.Parent == rig then
				p.Anchored = false
			end
		end
	end
end

local function applyPose(rig, poseTable)
	local motors = getRigMotors(rig)
	if not motors then return end
	if isR15Rig(rig) then
		for _, info in ipairs(JOINT_INFO) do
			local r15Name = R6_TO_R15_JOINT[info.joint]
			local m = motors[r15Name]
			if m then
				local baseC0 = m:GetAttribute("OrigC0") or m.C0
				local r6Offset = poseTable[info.joint] or CFrame.identity
				m.Transform = CFrame.identity
				m.C0 = baseC0 * r6OffsetToR15(info.joint, r6Offset)
			end
		end
	else
		for _, info in ipairs(JOINT_INFO) do
			local m = motors[info.joint]
			if m then
				local baseC0 = m:GetAttribute("OrigC0") or m.C0
				m.Transform = CFrame.identity
				m.C0 = baseC0 * (poseTable[info.joint] or CFrame.identity)
			end
		end
	end
end

local function resetRig(rig)
	local motors = getRigMotors(rig)
	if not motors then return end
	for _, m in pairs(motors) do
		if m:GetAttribute("OrigC0") then m.C0 = m:GetAttribute("OrigC0") end
	end
end

-- ================= UNIFIED VFX PLAYER (5-Layer Live Preview + Rig Attach + Bundle Collector) =================
-- Isolated in a do..end block (uses only 1 top-level local!) so Director Studio plays all 5 VFX types natively.
local UnifiedVFXPlayer = {}
do
	local TEX_MAP = {
		Spark = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
		Smoke = {id = "rbxasset://textures/particles/smoke_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
		Ring  = {id = "rbxasset://textures/particles/explosion01_core_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
		Bolt  = {id = "rbxasset://textures/particles/sparkles_main.dds", squash = 2.4, orient = Enum.ParticleOrientation.VelocityParallel},
		Star  = {id = "rbxasset://textures/particles/fire_sparks_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
		Glow  = {id = "rbxasset://textures/particles/fire_main.dds", squash = 0, orient = Enum.ParticleOrientation.FacingCamera},
	}

	local function toCol(c)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 255, c[2] or 200, c[3] or 80) end
		return Color3.fromRGB(255, 200, 80)
	end

	local function getTempFolder()
		local f = Workspace:FindFirstChild("_CraftsmanVFX_Temp")
		if not f then
			f = Instance.new("Folder")
			f.Name = "_CraftsmanVFX_Temp"
			f.Archivable = false
			f.Parent = Workspace
		end
		return f
	end

	local function buildParticle(l, parent, scale)
		local pe = Instance.new("ParticleEmitter")
		local tx = TEX_MAP[l.tex or "Spark"] or TEX_MAP.Spark
		pe.Texture = tx.id
		pe.Orientation = tx.orient
		pe.Squash = NumberSequence.new(tx.squash)
		pe.Color = ColorSequence.new(toCol(l.c1), toCol(l.c2 or l.c1))
		local s1 = ((l.sz and l.sz[1]) or 1.0) * scale
		local s2 = ((l.sz and l.sz[2]) or 0) * scale
		pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, s1), NumberSequenceKeypoint.new(1, s2)})
		pe.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1)})
		pe.Speed = NumberRange.new(((l.spd and l.spd[1]) or 8) * scale, ((l.spd and l.spd[2]) or 18) * scale)
		pe.Lifetime = NumberRange.new((l.life and l.life[1]) or 0.22, (l.life and l.life[2]) or 0.45)
		pe.SpreadAngle = Vector2.new(l.spr or 180, l.spr or 180)
		pe.LightEmission = l.glow or 0.85
		pe.Drag = l.drag or 2.5
		pe.Rate = 0
		pe.Enabled = true
		pe:SetAttribute("DelayMs", l.d or 0)
		pe:SetAttribute("EmitCount", math.clamp(math.floor(l.emit or l.em or 25), 1, 120))
		pe.Parent = parent
		return pe
	end

	UnifiedVFXPlayer.play3DAndLightLayers = function(layers, targetPart, scale)
		if not targetPart or not targetPart.Parent or type(layers) ~= "table" then return end
		scale = math.clamp(tonumber(scale) or 1.0, 0.3, 3.0)
		local tempFolder = getTempFolder()
		for _, l in ipairs(layers) do
			if type(l) == "table" and l.on ~= false then
				local delaySec = math.clamp(tonumber(l.d) or 0, 0, 5000) / 1000
				local dur = math.clamp(tonumber(l.dur) or 0.3, 0.08, 3.0)
				if l.t == "Light" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local pl = Instance.new("PointLight")
						pl.Archivable = false
						pl.Color = toCol(l.c1)
						pl.Brightness = math.clamp(tonumber(l.br) or 5, 0.5, 16)
						pl.Range = math.clamp((tonumber(l.rng) or 16) * scale, 2, 48)
						pl.Parent = targetPart
						local tw = TweenService:Create(pl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Brightness = 0})
						tw:Play()
						task.delay(dur + 0.05, function() if pl and pl.Parent then pl:Destroy() end end)
					end)
				elseif l.t == "Ring" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local ring = Instance.new("Part")
						ring.Name = "_CraftsmanVFX_Ring"
						ring.Archivable = false
						ring.Shape = Enum.PartType.Cylinder
						ring.Material = Enum.Material.Neon
						ring.Color = toCol(l.c1)
						ring.Anchored = true; ring.CanCollide = false; ring.CastShadow = false
						local s0 = math.max(0.2, ((l.sz and l.sz[1]) or 0.8) * scale)
						local s1 = math.max(0.5, ((l.sz and l.sz[2]) or 6.5) * scale)
						ring.Size = Vector3.new(0.16 * scale, s0, s0)
						ring.CFrame = targetPart.CFrame * CFrame.Angles(0, 0, math.rad(90))
						ring.Parent = tempFolder
						local tw = TweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.05, s1, s1), Transparency = 1})
						tw:Play()
						task.delay(dur + 0.05, function() if ring and ring.Parent then ring:Destroy() end end)
					end)
				elseif l.t == "Orbit" then
					task.delay(delaySec, function()
						if not targetPart or not targetPart.Parent then return end
						local cnt = math.clamp(math.floor(l.emit or l.em or 3), 1, 6)
						local rad = math.max(0.8, ((l.sz and l.sz[2]) or 3.0) * scale)
						local orbSz = math.max(0.2, ((l.sz and l.sz[1]) or 0.55) * scale)
						local orbs = {}
						for i = 1, cnt do
							local o = Instance.new("Part")
							o.Name = "_CraftsmanVFX_Orb"
							o.Archivable = false
							o.Shape = Enum.PartType.Ball
							o.Material = Enum.Material.Neon
							o.Color = (i % 2 == 1) and toCol(l.c1) or toCol(l.c2 or l.c1)
							o.Size = Vector3.new(orbSz, orbSz, orbSz)
							o.Anchored = true; o.CanCollide = false; o.CastShadow = false
							o.Parent = tempFolder
							table.insert(orbs, o)
						end
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < dur and targetPart and targetPart.Parent do
								local alpha = (os.clock() - t0) / dur
								local angBase = alpha * math.pi * 4
								for i, o in ipairs(orbs) do
									if o and o.Parent then
										local a = angBase + (i - 1) * (math.pi * 2 / cnt)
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
							rock.Name = "_CraftsmanVFX_Debris"
							rock.Archivable = false
							rock.Material = Enum.Material.Slate
							rock.Color = (i % 2 == 1) and toCol(l.c1) or toCol(l.c2 or l.c1)
							rock.Size = Vector3.new(sz * (0.7 + math.random() * 0.6), sz * (0.6 + math.random() * 0.5), sz * (0.7 + math.random() * 0.6))
							rock.Anchored = true; rock.CanCollide = false; rock.CastShadow = false
							local ang = (i / cnt) * math.pi * 2 + (math.random() - 0.5) * 0.4
							rock.CFrame = targetPart.CFrame * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
							rock.Parent = tempFolder
							local dest = targetPart.Position + Vector3.new(math.cos(ang) * dist, (0.6 + math.random() * 1.4) * scale, math.sin(ang) * dist)
							local tw = TweenService:Create(rock, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = CFrame.new(dest) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Transparency = 1})
							tw:Play()
							task.delay(dur + 0.05, function() if rock and rock.Parent then rock:Destroy() end end)
						end
					end)
				end
			end
		end
	end

	UnifiedVFXPlayer.playFromAttachment = function(att)
		if not att or not att.Parent then return end
		local raw = att:GetAttribute("CraftsmanVFX_JSON")
		if type(raw) ~= "string" or raw == "" then return end
		local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
		if ok and type(dec) == "table" and type(dec.layers) == "table" then
			UnifiedVFXPlayer.play3DAndLightLayers(dec.layers, att.Parent, dec.scale or 1.0)
		end
	end

	UnifiedVFXPlayer.attachSlotToRig = function(rig, slotName, slotData)
		if not rig or type(slotData) ~= "table" or type(slotData.layers) ~= "table" then return nil end
		local limb = tostring(slotData.limb or "Right")
		local isR15 = rig:FindFirstChild("UpperTorso") ~= nil
		local partName = (limb == "Left" or limb == "L") and (isR15 and "LeftHand" or "Left Arm")
			or ((limb == "Torso" or limb == "T") and (isR15 and "UpperTorso" or "Torso")
			or (isR15 and "RightHand" or "Right Arm"))
		local target = rig:FindFirstChild(partName)
		if not target then return nil end
		local old = target:FindFirstChild("VFX_Impact")
		if old then old:Destroy() end
		local att = Instance.new("Attachment")
		att.Name = "VFX_Impact"
		att.Position = (limb ~= "Torso" and limb ~= "T" and not isR15) and Vector3.new(0, -1, 0) or Vector3.zero
		local scale = math.clamp(tonumber(slotData.scale) or 1.0, 0.3, 3.0)
		att:SetAttribute("CraftsmanVFX_JSON", HttpService:JSONEncode({v = 1, scale = scale, layers = slotData.layers}))
		att:SetAttribute("CraftsmanVFX_Limb", limb)
		att:SetAttribute("CraftsmanVFX_Slot", tostring(slotName or ("Slot_" .. limb)))
		att.Parent = target
		for _, l in ipairs(slotData.layers) do
			if type(l) == "table" and l.on ~= false and l.t == "Particle" then
				buildParticle(l, att, scale)
			end
		end
		return limb
	end

	UnifiedVFXPlayer.collectRigVFXSlots = function(rig)
		local slots = {}
		local count = 0
		if not rig then return slots, 0 end
		local isR15 = rig:FindFirstChild("UpperTorso") ~= nil
		local checks = {
			{limb = "Right", part = isR15 and "RightHand" or "Right Arm"},
			{limb = "Left",  part = isR15 and "LeftHand" or "Left Arm"},
			{limb = "Torso", part = isR15 and "UpperTorso" or "Torso"},
		}
		for _, ch in ipairs(checks) do
			local p = rig:FindFirstChild(ch.part)
			local att = p and p:FindFirstChild("VFX_Impact")
			if att then
				local raw = att:GetAttribute("CraftsmanVFX_JSON")
				if type(raw) == "string" and raw ~= "" then
					local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
					if ok and type(dec) == "table" and type(dec.layers) == "table" and #dec.layers > 0 then
						local sName = tostring(att:GetAttribute("CraftsmanVFX_Slot") or ("Slot_" .. ch.limb))
						slots[sName] = {limb = ch.limb, scale = tonumber(dec.scale) or 1.0, layers = dec.layers}
						count += 1
					end
				end
			end
		end
		return slots, count
	end
end

-- Targeted VFX emitter: fires ALL 5 VFX types (Particle + Light + 3D Ring/Orbit/Debris) on R / L / T / ALL
local function triggerRigVFX(rig, target)
	if not rig then return end
	local scope = rig
	if target == "R" or target == "Right" then
		scope = rig:FindFirstChild("Right Arm") or rig:FindFirstChild("RightHand") or rig:FindFirstChild("RightUpperArm") or rig
	elseif target == "L" or target == "Left" then
		scope = rig:FindFirstChild("Left Arm") or rig:FindFirstChild("LeftHand") or rig:FindFirstChild("LeftUpperArm") or rig
	elseif target == "T" or target == "Torso" then
		scope = rig:FindFirstChild("Torso") or rig:FindFirstChild("UpperTorso") or rig
	end
	for _, d in ipairs(scope:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			local delayMs = tonumber(d:GetAttribute("DelayMs")) or 0
			local cnt = tonumber(d:GetAttribute("EmitCount")) or 25
			if delayMs > 0 then
				task.delay(delayMs / 1000, function() if d and d.Parent then d:Emit(cnt) end end)
			else
				d:Emit(cnt)
			end
		elseif d:IsA("Attachment") and d.Name == "VFX_Impact" then
			UnifiedVFXPlayer.playFromAttachment(d)
		end
	end
end

local function getTotalDuration()
	local total = 0
	for _, f in ipairs(timeline) do total += math.max(0.05, f.duration) end
	return total
end

local function sampleAnyTimelineAt(tl, modName, t)
	if #tl == 0 then return PRESET_POSES.Idle end
	local acc = 0
	local prevPose = PRESET_POSES.Idle
	for _, step in ipairs(tl) do
		local dur = math.max(0.01, step.duration)
		if t <= acc + dur then
			local localT = t - acc
			if step.mood == "Hold" then
				return applyMathModifier(step.poses, modName, t)
			end
			local moodInfo = MOOD_BY_NAME[step.mood] or MOODS[1]
			local alpha = TweenService:GetValue(math.clamp(localT / dur, 0, 1), moodInfo.tween, moodInfo.dir)
			local blended = {}
			for _, info in ipairs(JOINT_INFO) do
				local a = prevPose[info.joint] or CFrame.identity
				local b = step.poses[info.joint] or CFrame.identity
				blended[info.joint] = a:Lerp(b, alpha)
			end
			return applyMathModifier(blended, modName, t)
		end
		acc += dur
		prevPose = step.poses
	end
	return applyMathModifier(tl[#tl].poses, modName, t)
end

local function sampleTimelineAt(t)
	return sampleAnyTimelineAt(timeline, activeModifier, t)
end

-- Build UI
local rootFrame = Instance.new("ScrollingFrame")
rootFrame.Size = UDim2.fromScale(1, 1)
rootFrame.CanvasSize = UDim2.new(0, 0, 0, 1200)
rootFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
rootFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
rootFrame.BorderSizePixel = 0
rootFrame.ScrollBarThickness = 5
rootFrame.ScrollBarImageColor3 = Color3.fromRGB(80, 95, 125)
rootFrame.Parent = widget

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 18)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.Parent = rootFrame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = rootFrame

local function addStroke(parent, col, thick)
	local st = Instance.new("UIStroke")
	st.Color = col or Color3.fromRGB(46, 52, 68)
	st.Thickness = thick or 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = parent
	return st
end

local function makeLabel(text, parent, order, sizeY, color)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, sizeY or 18)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color or Color3.fromRGB(215, 224, 240)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	if order then lbl.LayoutOrder = order end
	lbl.Parent = parent
	return lbl
end

local function makeButton(text, parent, color, size)
	local btn = Instance.new("TextButton")
	btn.Size = size or UDim2.new(1, 0, 0, 26)
	btn.BackgroundColor3 = color or Color3.fromRGB(52, 112, 205)
	btn.Text = text
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 11
	btn.AutoButtonColor = true
	btn.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = btn
	addStroke(btn, Color3.fromRGB(255, 255, 255), 0.5).Transparency = 0.85
	return btn
end

-- Bilingual Language System (TH / EN)
local currentLang = "TH"
local L_UI = {} -- registered {obj, th, en}
local function regLang(obj, th, en)
	table.insert(L_UI, {obj = obj, th = th, en = en})
	obj.Text = (currentLang == "EN") and en or th
	return obj
end

-- Pro Studio Top Bar: Brand + EN/TH + ? Guide + Easy/Pro
local topBrandBar = Instance.new("Frame")
topBrandBar.Size = UDim2.new(1, 0, 0, 30)
topBrandBar.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
topBrandBar.LayoutOrder = 0
topBrandBar.Parent = rootFrame
Instance.new("UICorner", topBrandBar).CornerRadius = UDim.new(0, 6)
addStroke(topBrandBar, Color3.fromRGB(60, 125, 215), 1)

local brandLbl = Instance.new("TextLabel")
brandLbl.Size = UDim2.new(0.46, 0, 1, 0)
brandLbl.Position = UDim2.new(0, 8, 0, 0)
brandLbl.BackgroundTransparency = 1
brandLbl.Text = "🎬 CRAFTSMAN v6.5"
brandLbl.TextColor3 = Color3.fromRGB(115, 195, 255)
brandLbl.Font = Enum.Font.GothamBlack
brandLbl.TextSize = 12
brandLbl.TextXAlignment = Enum.TextXAlignment.Left
brandLbl.Parent = topBrandBar

local langBtn = makeButton("TH/EN", topBrandBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.16, -2, 0, 22))
langBtn.Position = UDim2.new(0.46, 0, 0.5, -11)

local guideBtn = makeButton("? คู่มือ", topBrandBar, Color3.fromRGB(65, 115, 175), UDim2.new(0.18, -2, 0, 22))
guideBtn.Position = UDim2.new(0.62, 2, 0.5, -11)

local modeBtn = makeButton("Easy", topBrandBar, Color3.fromRGB(45, 145, 110), UDim2.new(0.18, -4, 0, 22))
modeBtn.Position = UDim2.new(0.81, 2, 0.5, -11)

-- Collapsible Built-in Bilingual Quick Guide Panel
local guidePanel = Instance.new("Frame")
guidePanel.Size = UDim2.new(1, 0, 0, 176)
guidePanel.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
guidePanel.Visible = false
guidePanel.LayoutOrder = 0
guidePanel.Parent = rootFrame
Instance.new("UICorner", guidePanel).CornerRadius = UDim.new(0, 6)
addStroke(guidePanel, Color3.fromRGB(70, 130, 210), 1)

local guideText = Instance.new("TextLabel")
guideText.Size = UDim2.new(1, -12, 1, -10)
guideText.Position = UDim2.new(0, 6, 0, 5)
guideText.BackgroundTransparency = 1
guideText.TextWrapped = true
guideText.TextYAlignment = Enum.TextYAlignment.Top
guideText.TextXAlignment = Enum.TextXAlignment.Left
guideText.Font = Enum.Font.Gotham
guideText.TextSize = 10
guideText.TextColor3 = Color3.fromRGB(220, 232, 248)
guideText.Parent = guidePanel

local GUIDE_TH = [[📖 คู่มือใช้งานด่วน (Craftsman Studio v6.5):
1. กดช่องนักแสดง 1-9 แล้วกด '+เสกตัว' (หรือเลือกหุ่น R6/R15 ในแมพแล้วกด 'ใช้Rig')
2. จิ้มการ์ดท่า 72 ท่าเพื่อต่อเฟรม (เลือก 'ท่อนบน/ท่อนล่าง' เพื่อผสมท่าข้ามสายได้!)
3. กด '👗แต่งตัว' เปลี่ยนสี/เสื้อ/ขยายขนาดตัว | กด '🎥กล้อง' ปรับมุมหนัง/แถบดำ/แพน A→B
4. กด '📊ตารางแกน' ดูเมทริกซ์ 6 ข้อต่อ x เฟรม | ใช้ '✂ตัด 📋ก๊อป 📌วาง ⚡แบ่งครึ่ง'
5. กด '▶ Play' หรือ '🎬 ALL(1-9)' เล่นพร้อมกันทั้งกองถ่าย | กด 'สร้าง Share Code' แชร์ปลอดไวรัส 100%]]

local GUIDE_EN = [[📖 Quick Start Guide (Craftsman Studio v6.5):
1. Pick Actor Slot 1-9 & click '+Spawn' (or select any R6/R15 rig & click 'Use Rig').
2. Click any of 72 Pose Cards to build combos (use 'Upper/Lower' to mix body halves!).
3. Open '👗Outfit' for costumes/IDs/Scale | Open '🎥Cam' for angles, 21:9 bars, Shake & Pan A→B.
4. Toggle '📊Matrix' for 6-Joint x Frame Grid | Use '✂Cut 📋Copy 📌Paste ⚡Split' & ms tools.
5. Hit '▶ Play' or '🎬 ALL(1-9)' for multi-actor scenes! Share via 100% script-free JSON Code.]]

guideText.Text = GUIDE_TH
guideBtn.MouseButton1Click:Connect(function()
	guidePanel.Visible = not guidePanel.Visible
end)

-- Emergency Safe Reset Button inside Guide Panel (clears stuck Pins/Cinema/Playback/Corrupt State!)
local safeResetBtn = makeButton("🛡️ Safe Reset (ล้างบั๊ก/รีเซ็ต UI ฉุกเฉิน)", guidePanel, Color3.fromRGB(165, 75, 65), UDim2.new(1, -12, 0, 22))
safeResetBtn.Position = UDim2.new(0, 6, 1, -26)
safeResetBtn.MouseButton1Click:Connect(function()
	isPlaying = false
	pinsEnabled = false
	autoCamRecord = false
	pcall(clearBodyPins)
	pcall(function() if cinemaGui then cinemaGui:Destroy(); cinemaGui = nil end end)
	for i = 1, 9 do
		if actors[i] and actors[i].rig and actors[i].rig.Parent then
			pcall(resetRig, actors[i].rig)
		end
	end
	if playBtn then playBtn.Text = "▶ Play" end
	if playAllBtn then playAllBtn.Text = "🎬 ALL(1-9)" end
	if pinsBtn then pinsBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 62) end
	statusLbl.Text = (currentLang == "EN") and "🛡️ Safe Reset complete! Ready." or "🛡️ Safe Reset เรียบร้อย! เคลียร์สถานะทั้งหมดแล้ว"
	statusLbl.TextColor3 = Color3.fromRGB(120, 235, 160)
end)

-- Header: Status Row
local headerRow = Instance.new("Frame")
headerRow.Size = UDim2.new(1, 0, 0, 18)
headerRow.BackgroundTransparency = 1
headerRow.LayoutOrder = 1
headerRow.Parent = rootFrame

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.fromScale(1, 1)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Ready — กด '+เสกตัว' หรือเลือกหุ่น R6/R15"
statusLbl.TextColor3 = Color3.fromRGB(255, 205, 100)
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Parent = headerRow

-- Rig & Director Row
local rigRow = Instance.new("Frame")
rigRow.Size = UDim2.new(1, 0, 0, 26)
rigRow.BackgroundTransparency = 1
rigRow.LayoutOrder = 2
rigRow.Parent = rootFrame
local rrl = Instance.new("UIListLayout")
rrl.FillDirection = Enum.FillDirection.Horizontal
rrl.Padding = UDim.new(0, 4)
rrl.Parent = rigRow

local selectRigBtn = makeButton("ใช้Rig", rigRow, Color3.fromRGB(55, 120, 210), UDim2.new(0.16, -3, 1, 0))
local spawnActorBtn = makeButton("+เสกตัว", rigRow, Color3.fromRGB(45, 150, 105), UDim2.new(0.18, -3, 1, 0))
local wardrobeToggleBtn = makeButton("👗แต่งตัว", rigRow, Color3.fromRGB(190, 90, 155), UDim2.new(0.20, -3, 1, 0))
local cameraToggleBtn = makeButton("🎥กล้อง", rigRow, Color3.fromRGB(45, 140, 175), UDim2.new(0.18, -3, 1, 0))
local randomComboBtn = makeButton("🎲สุ่ม", rigRow, Color3.fromRGB(145, 85, 190), UDim2.new(0.14, -3, 1, 0))
local resetRigBtn = makeButton("Reset", rigRow, Color3.fromRGB(135, 65, 68), UDim2.new(0.14, -3, 1, 0))

-- Collapsible Hollywood Camera & Cinema Studio Panel
local camFrame = Instance.new("Frame")
local toggleCinemaBars
local barsBtn
local camABtn
local camBBtn
local panBtn
local autoCamRecord = false
local applyCameraTrackAt
do
camFrame.Size = UDim2.new(1, 0, 0, 144)
camFrame.BackgroundColor3 = Color3.fromRGB(26, 32, 42)
camFrame.Visible = false
camFrame.LayoutOrder = 2
camFrame.Parent = rootFrame
Instance.new("UICorner", camFrame).CornerRadius = UDim.new(0, 6)
local cfp = Instance.new("UIPadding", camFrame); cfp.PaddingTop = UDim.new(0, 6); cfp.PaddingLeft = UDim.new(0, 6); cfp.PaddingRight = UDim.new(0, 6)
local cfl = Instance.new("UIListLayout", camFrame); cfl.Padding = UDim.new(0, 5)

local camAngleRow = Instance.new("Frame"); camAngleRow.Size = UDim2.new(1, 0, 0, 24); camAngleRow.BackgroundTransparency = 1; camAngleRow.Parent = camFrame
local carl = Instance.new("UIListLayout", camAngleRow); carl.FillDirection = Enum.FillDirection.Horizontal; carl.Padding = UDim.new(0, 4)

local function focusCam(offsetCF, fov)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local targetPos = Vector3.new(0, 3.5, 0)
	if currentRig and currentRig.PrimaryPart then
		targetPos = currentRig.PrimaryPart.Position + Vector3.new(0, 0.8, 0)
	end
	cam.CFrame = CFrame.lookAt(targetPos + offsetCF, targetPos)
	if fov then cam.FieldOfView = fov end
end

makeButton("หน้าตรง", camAngleRow, Color3.fromRGB(50, 110, 160), UDim2.new(0.20, -3, 1, 0)).MouseButton1Click:Connect(function() focusCam(Vector3.new(0, 0.5, -10), 65) end)
makeButton("โคลสอัพ", camAngleRow, Color3.fromRGB(50, 110, 160), UDim2.new(0.20, -3, 1, 0)).MouseButton1Click:Connect(function() focusCam(Vector3.new(1.2, 1.3, -4.5), 40) end)
makeButton("มุมเสย", camAngleRow, Color3.fromRGB(165, 85, 65), UDim2.new(0.20, -3, 1, 0)).MouseButton1Click:Connect(function() focusCam(Vector3.new(4, -2.0, -7.5), 55) end)
makeButton("มุมสูง", camAngleRow, Color3.fromRGB(55, 130, 115), UDim2.new(0.20, -3, 1, 0)).MouseButton1Click:Connect(function() focusCam(Vector3.new(0, 14, -7), 65) end)
makeButton("กว้าง1-9", camAngleRow, Color3.fromRGB(125, 85, 175), UDim2.new(0.20, -3, 1, 0)).MouseButton1Click:Connect(function()
	local cam = Workspace.CurrentCamera
	if cam then cam.CFrame = CFrame.lookAt(Vector3.new(15, 9, -24), Vector3.new(15, 3, 0)); cam.FieldOfView = 70 end
end)

local camFxRow = Instance.new("Frame"); camFxRow.Size = UDim2.new(1, 0, 0, 24); camFxRow.BackgroundTransparency = 1; camFxRow.Parent = camFrame
local cfxrl = Instance.new("UIListLayout", camFxRow); cfxrl.FillDirection = Enum.FillDirection.Horizontal; cfxrl.Padding = UDim.new(0, 4)

local cinemaGui = nil
toggleCinemaBars = function()
	if cinemaGui then
		cinemaGui:Destroy(); cinemaGui = nil
		return false
	end
	cinemaGui = Instance.new("ScreenGui")
	cinemaGui.Name = "DirectorStudio_CinemaBars"
	cinemaGui.IgnoreGuiInset = true
	cinemaGui.Parent = CoreGui
	local topB = Instance.new("Frame"); topB.Size = UDim2.new(1, 0, 0.11, 0); topB.BackgroundColor3 = Color3.new(0, 0, 0); topB.BorderSizePixel = 0; topB.Parent = cinemaGui
	local botB = Instance.new("Frame"); botB.Size = UDim2.new(1, 0, 0.11, 0); botB.Position = UDim2.new(0, 0, 0.89, 0); botB.BackgroundColor3 = Color3.new(0, 0, 0); botB.BorderSizePixel = 0; botB.Parent = cinemaGui
	return true
end
plugin.Unloading:Connect(function() if cinemaGui then cinemaGui:Destroy() end end)

local function doCameraShake(intensity, dur)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local orig = cam.CFrame
	task.spawn(function()
		local elapsed = 0
		while elapsed < (dur or 0.25) do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local mag = (intensity or 0.6) * (1 - elapsed / (dur or 0.25))
			cam.CFrame = orig * CFrame.new((math.random()-0.5)*mag, (math.random()-0.5)*mag, 0)
		end
		cam.CFrame = orig
	end)
end

barsBtn = makeButton("🎬แถบดำ", camFxRow, Color3.fromRGB(55, 60, 74), UDim2.new(0.24, -3, 1, 0))
barsBtn.MouseButton1Click:Connect(function()
	local on = toggleCinemaBars()
	barsBtn.BackgroundColor3 = on and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(55, 60, 74)
end)
makeButton("💥สั่นกล้อง", camFxRow, Color3.fromRGB(190, 70, 65), UDim2.new(0.25, -3, 1, 0)).MouseButton1Click:Connect(function() doCameraShake(0.9, 0.3) end)
makeButton("FOV35", camFxRow, Color3.fromRGB(60, 70, 90), UDim2.new(0.17, -3, 1, 0)).MouseButton1Click:Connect(function() if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = 35 end end)
makeButton("FOV70", camFxRow, Color3.fromRGB(60, 70, 90), UDim2.new(0.17, -3, 1, 0)).MouseButton1Click:Connect(function() if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = 70 end end)
makeButton("FOV100", camFxRow, Color3.fromRGB(60, 70, 90), UDim2.new(0.17, -3, 1, 0)).MouseButton1Click:Connect(function() if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = 100 end end)

local camDollyRow = Instance.new("Frame"); camDollyRow.Size = UDim2.new(1, 0, 0, 24); camDollyRow.BackgroundTransparency = 1; camDollyRow.Parent = camFrame
local cdrl = Instance.new("UIListLayout", camDollyRow); cdrl.FillDirection = Enum.FillDirection.Horizontal; cdrl.Padding = UDim.new(0, 4)

local camA, camB = nil, nil
camABtn = makeButton("เซฟ Cam A", camDollyRow, Color3.fromRGB(65, 95, 135), UDim2.new(0.32, -3, 1, 0))
camBBtn = makeButton("เซฟ Cam B", camDollyRow, Color3.fromRGB(65, 95, 135), UDim2.new(0.32, -3, 1, 0))
panBtn = makeButton("▶ แพน A→B", camDollyRow, Color3.fromRGB(50, 160, 105), UDim2.new(0.36, -2, 1, 0))

camABtn.MouseButton1Click:Connect(function()
	if Workspace.CurrentCamera then camA = Workspace.CurrentCamera.CFrame; camABtn.BackgroundColor3 = Color3.fromRGB(55, 145, 105) end
end)
camBBtn.MouseButton1Click:Connect(function()
	if Workspace.CurrentCamera then camB = Workspace.CurrentCamera.CFrame; camBBtn.BackgroundColor3 = Color3.fromRGB(55, 145, 105) end
end)
panBtn.MouseButton1Click:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam or not camA or not camB then return end
	task.spawn(function()
		local dur = math.max(0.6, getTotalDuration())
		local elapsed = 0
		while elapsed < dur do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local a = TweenService:GetValue(math.clamp(elapsed / dur, 0, 1), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			cam.CFrame = camA:Lerp(camB, a)
		end
	end)
end)

cameraToggleBtn.MouseButton1Click:Connect(function()
	camFrame.Visible = not camFrame.Visible
end)

-- Moon-Style Auto-Camera Keyframe Track (Records Camera CFrame & FOV per frame automatically!)
local playCamTrack = true

local autoCamRow = Instance.new("Frame")
autoCamRow.Size = UDim2.new(1, 0, 0, 24); autoCamRow.BackgroundTransparency = 1; autoCamRow.Parent = camFrame
local acrl = Instance.new("UIListLayout", autoCamRow); acrl.FillDirection = Enum.FillDirection.Horizontal; acrl.Padding = UDim.new(0, 4)

local autoCamBtn = makeButton("🔴 Auto-Cam: OFF", autoCamRow, Color3.fromRGB(58, 62, 74), UDim2.new(0.42, -3, 1, 0))
local playCamBtn = makeButton("🎥 PlayCam: ON", autoCamRow, Color3.fromRGB(48, 145, 115), UDim2.new(0.36, -3, 1, 0))
local clearCamBtn = makeButton("ล้างกล้อง", autoCamRow, Color3.fromRGB(130, 62, 65), UDim2.new(0.22, -2, 1, 0))

autoCamBtn.MouseButton1Click:Connect(function()
	autoCamRecord = not autoCamRecord
	autoCamBtn.Text = autoCamRecord and "🔴 Auto-Cam: ON" or "🔴 Auto-Cam: OFF"
	autoCamBtn.BackgroundColor3 = autoCamRecord and Color3.fromRGB(205, 55, 55) or Color3.fromRGB(58, 62, 74)
	if autoCamRecord and selectedFrameIdx and timeline[selectedFrameIdx] and Workspace.CurrentCamera then
		timeline[selectedFrameIdx].camCF = Workspace.CurrentCamera.CFrame
		timeline[selectedFrameIdx].camFOV = Workspace.CurrentCamera.FieldOfView
	end
end)

playCamBtn.MouseButton1Click:Connect(function()
	playCamTrack = not playCamTrack
	playCamBtn.Text = playCamTrack and "🎥 PlayCam: ON" or "🎥 PlayCam: OFF"
	playCamBtn.BackgroundColor3 = playCamTrack and Color3.fromRGB(48, 145, 115) or Color3.fromRGB(58, 62, 74)
end)

clearCamBtn.MouseButton1Click:Connect(function()
	for _, f in ipairs(timeline) do f.camCF = nil; f.camFOV = nil end
	statusLbl.Text = (currentLang == "EN") and "Cleared camera track!" or "ล้างมุมกล้องใน Timeline แล้ว!"
end)

-- Defensive Studio Armor: bind CurrentCamera even if Studio replaces CurrentCamera mid-session!
local camConn = nil
local function bindAutoCamListener()
	if camConn then pcall(function() camConn:Disconnect() end); camConn = nil end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	camConn = cam:GetPropertyChangedSignal("CFrame"):Connect(function()
		if not autoCamRecord or isPlaying then return end
		local f = selectedFrameIdx and timeline[selectedFrameIdx]
		if f and Workspace.CurrentCamera then
			f.camCF = Workspace.CurrentCamera.CFrame
			f.camFOV = Workspace.CurrentCamera.FieldOfView
		end
	end)
end
bindAutoCamListener()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindAutoCamListener)
plugin.Unloading:Connect(function()
	isPlaying = false
	if camConn then pcall(function() camConn:Disconnect() end) end
end)

applyCameraTrackAt = function(tl, t)
	if not playCamTrack or not Workspace.CurrentCamera or #tl == 0 then return end
	local camKeys = {}
	local acc = 0
	for _, step in ipairs(tl) do
		local dur = math.max(0.01, step.duration)
		if step.camCF then
			table.insert(camKeys, {time = acc, cf = step.camCF, fov = step.camFOV or 70, mood = step.mood})
		end
		acc += dur
	end
	if #camKeys == 0 then return end
	if #camKeys == 1 or t <= camKeys[1].time then
		Workspace.CurrentCamera.CFrame = camKeys[1].cf
		Workspace.CurrentCamera.FieldOfView = camKeys[1].fov
		return
	end
	for i = 1, #camKeys - 1 do
		local a, b = camKeys[i], camKeys[i + 1]
		if t >= a.time and t <= b.time then
			local span = math.max(0.01, b.time - a.time)
			local moodInfo = MOOD_BY_NAME[b.mood] or MOODS[1]
			local alpha = TweenService:GetValue(math.clamp((t - a.time) / span, 0, 1), moodInfo.tween, moodInfo.dir)
			Workspace.CurrentCamera.CFrame = a.cf:Lerp(b.cf, alpha)
			Workspace.CurrentCamera.FieldOfView = a.fov + (b.fov - a.fov) * alpha
			return
		end
	end
	local last = camKeys[#camKeys]
	Workspace.CurrentCamera.CFrame = last.cf
	Workspace.CurrentCamera.FieldOfView = last.fov
end
end

-- Dynamic Actor Pills Bar (Shows only active slots + [+ Add Actor] up to 9 — saves 60% space!)
local castRow = Instance.new("Frame")
castRow.Size = UDim2.new(1, 0, 0, 26)
castRow.BackgroundTransparency = 1
castRow.LayoutOrder = 2
castRow.Parent = rootFrame
local crl = Instance.new("UIListLayout")
crl.FillDirection = Enum.FillDirection.Horizontal
crl.Padding = UDim.new(0, 4)
crl.Parent = castRow

local visibleActorsCount = 1
local castButtons = {}
local addActorPillBtn = nil

local function refreshCastUI()
	for i = 1, 9 do
		local a = actors[i]
		local isSel = (i == activeActorIdx)
		local hasRig = (a.rig ~= nil and a.rig.Parent ~= nil)
		local hasFrames = (#a.timeline > 0)
		local show = (i <= visibleActorsCount) or hasRig or hasFrames or isSel
		if castButtons[i] then
			castButtons[i].Visible = show
			castButtons[i].BackgroundColor3 = isSel and Color3.fromRGB(60, 145, 235)
				or ((hasRig and hasFrames) and Color3.fromRGB(48, 135, 88)
				or (hasRig and Color3.fromRGB(70, 85, 108) or Color3.fromRGB(36, 40, 48)))
			castButtons[i].Text = "#" .. tostring(i) .. (hasFrames and "•" or "")
		end
	end
	if addActorPillBtn then
		addActorPillBtn.Visible = (visibleActorsCount < 9)
	end
end

-- Collapsible Dress-Up Wardrobe + Prop Attachment Panel
local wardrobeFrame = Instance.new("Frame")
local scaleLbl
local wearBtn
do
	wardrobeFrame.Size = UDim2.new(1, 0, 0, 114)
	wardrobeFrame.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	wardrobeFrame.Visible = false
	wardrobeFrame.LayoutOrder = 2
	wardrobeFrame.Parent = rootFrame
	local wfc = Instance.new("UICorner"); wfc.CornerRadius = UDim.new(0, 6); wfc.Parent = wardrobeFrame
	local wfp = Instance.new("UIPadding"); wfp.PaddingTop = UDim.new(0, 6); wfp.PaddingLeft = UDim.new(0, 6); wfp.PaddingRight = UDim.new(0, 6); wfp.Parent = wardrobeFrame
	local wfl = Instance.new("UIListLayout"); wfl.Padding = UDim.new(0, 5); wfl.Parent = wardrobeFrame

	local outfitRow = Instance.new("Frame")
	outfitRow.Size = UDim2.new(1, 0, 0, 24); outfitRow.BackgroundTransparency = 1; outfitRow.Parent = wardrobeFrame
	local orl = Instance.new("UIListLayout"); orl.FillDirection = Enum.FillDirection.Horizontal; orl.Padding = UDim.new(0, 4); orl.Parent = outfitRow

	local OUTFITS = {
		{n = "Hero", h = Color3.fromRGB(245, 205, 48), t = Color3.fromRGB(210, 45, 45), a = Color3.fromRGB(45, 105, 210), l = Color3.fromRGB(35, 55, 130)},
		{n = "Ninja", h = Color3.fromRGB(40, 42, 48), t = Color3.fromRGB(25, 25, 30), a = Color3.fromRGB(165, 35, 35), l = Color3.fromRGB(22, 22, 26)},
		{n = "Cyber", h = Color3.fromRGB(220, 240, 255), t = Color3.fromRGB(25, 35, 55), a = Color3.fromRGB(0, 225, 255), l = Color3.fromRGB(35, 45, 70)},
		{n = "Gold", h = Color3.fromRGB(255, 225, 95), t = Color3.fromRGB(240, 185, 40), a = Color3.fromRGB(255, 210, 70), l = Color3.fromRGB(185, 135, 25)},
		{n = "Anime", h = Color3.fromRGB(255, 220, 195), t = Color3.fromRGB(245, 245, 250), a = Color3.fromRGB(150, 75, 215), l = Color3.fromRGB(45, 35, 65)},
	}
	for _, o in ipairs(OUTFITS) do
		local ob = makeButton(o.n, outfitRow, o.t, UDim2.new(0.165, -3, 1, 0))
		ob.MouseButton1Click:Connect(function() applyOutfitColors(currentRig, o.h, o.t, o.a, o.l) end)
	end
	local randOutfitBtn = makeButton("🎲สุ่ม", outfitRow, Color3.fromRGB(145, 85, 185), UDim2.new(0.175, -3, 1, 0))
	randOutfitBtn.MouseButton1Click:Connect(function()
		applyOutfitColors(currentRig,
			Color3.fromHSV(math.random(), 0.25, 0.95),
			Color3.fromHSV(math.random(), 0.75, 0.85),
			Color3.fromHSV(math.random(), 0.7, 0.9),
			Color3.fromHSV(math.random(), 0.6, 0.45))
	end)

	local clothRow = Instance.new("Frame")
	clothRow.Size = UDim2.new(1, 0, 0, 24); clothRow.BackgroundTransparency = 1; clothRow.Parent = wardrobeFrame
	local clrl = Instance.new("UIListLayout"); clrl.FillDirection = Enum.FillDirection.Horizontal; clrl.Padding = UDim.new(0, 4); clrl.Parent = clothRow

	local shirtBox = Instance.new("TextBox")
	shirtBox.Size = UDim2.new(0.36, -3, 1, 0); shirtBox.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	shirtBox.PlaceholderText = "Shirt ID..."; shirtBox.Text = ""; shirtBox.TextColor3 = Color3.new(1, 1, 1); shirtBox.Font = Enum.Font.Code; shirtBox.TextSize = 10; shirtBox.Parent = clothRow
	Instance.new("UICorner", shirtBox).CornerRadius = UDim.new(0, 4)

	local pantsBox = Instance.new("TextBox")
	pantsBox.Size = UDim2.new(0.36, -3, 1, 0); pantsBox.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	pantsBox.PlaceholderText = "Pants ID..."; pantsBox.Text = ""; pantsBox.TextColor3 = Color3.new(1, 1, 1); pantsBox.Font = Enum.Font.Code; pantsBox.TextSize = 10; pantsBox.Parent = clothRow
	Instance.new("UICorner", pantsBox).CornerRadius = UDim.new(0, 4)

	wearBtn = makeButton("สวมชุด", clothRow, Color3.fromRGB(60, 145, 205), UDim2.new(0.28, -2, 1, 0))
	wearBtn.MouseButton1Click:Connect(function() applyClothingIDs(currentRig, shirtBox.Text, pantsBox.Text) end)

	local scaleRow = Instance.new("Frame")
	scaleRow.Size = UDim2.new(1, 0, 0, 22); scaleRow.BackgroundTransparency = 1; scaleRow.Parent = wardrobeFrame
	local scrl = Instance.new("UIListLayout"); scrl.FillDirection = Enum.FillDirection.Horizontal; scrl.Padding = UDim.new(0, 4); scrl.Parent = scaleRow
	scaleLbl = Instance.new("TextLabel"); scaleLbl.Size = UDim2.new(0.34, -3, 1, 0); scaleLbl.BackgroundTransparency = 1; scaleLbl.Text = "ขนาดตัว: 1.0x"; scaleLbl.TextColor3 = Color3.fromRGB(220, 230, 245); scaleLbl.Font = Enum.Font.GothamBold; scaleLbl.TextSize = 10; scaleLbl.TextXAlignment = Enum.TextXAlignment.Left; scaleLbl.Parent = scaleRow
	local function setActorScale(newS)
		if not currentRig then return end
		newS = math.clamp(math.floor(newS * 10 + 0.5) / 10, 0.3, 4.0)
		actors[activeActorIdx].scale = newS
		pcall(function() currentRig:ScaleTo(newS) end)
		scaleLbl.Text = string.format("ขนาดตัว: %.1fx", newS)
	end
	makeButton("หด -", scaleRow, Color3.fromRGB(70, 75, 90), UDim2.new(0.22, -3, 1, 0)).MouseButton1Click:Connect(function() setActorScale((actors[activeActorIdx].scale or 1) - 0.2) end)
	makeButton("1.0x", scaleRow, Color3.fromRGB(60, 115, 175), UDim2.new(0.22, -3, 1, 0)).MouseButton1Click:Connect(function() setActorScale(1.0) end)
	makeButton("ขยาย +", scaleRow, Color3.fromRGB(185, 110, 45), UDim2.new(0.22, -3, 1, 0)).MouseButton1Click:Connect(function() setActorScale((actors[activeActorIdx].scale or 1) + 0.2) end)

	local propRow = Instance.new("Frame")
	propRow.Size = UDim2.new(1, 0, 0, 22); propRow.BackgroundTransparency = 1; propRow.Parent = wardrobeFrame
	local prprl = Instance.new("UIListLayout", propRow); prprl.FillDirection = Enum.FillDirection.Horizontal; prprl.Padding = UDim.new(0, 4)

	local function attachPropToHand(isRight)
		if not currentRig then return end
		local sel = Selection:Get()[1]
		if not sel or sel == currentRig or sel:IsDescendantOf(currentRig) then
			statusLbl.Text = (currentLang == "EN") and "Select a Part/Weapon in Workspace first!" or "คลิกเลือก Part/ดาบ/ปืน ในแมพก่อนกดติดมือ!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 160, 90)
			return
		end
		local handName = isR15Rig(currentRig) and (isRight and "RightHand" or "LeftHand") or (isRight and "Right Arm" or "Left Arm")
		local hand = currentRig:FindFirstChild(handName)
		if not hand then return end
		local old = currentRig:FindFirstChild(isRight and "Prop_Right" or "Prop_Left")
		if old then old:Destroy() end
		local clone = sel:Clone()
		clone.Name = isRight and "Prop_Right" or "Prop_Left"
		local rootPart = clone:IsA("BasePart") and clone or (clone:IsA("Model") and (clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart", true)))
		if not rootPart then clone:Destroy(); return end
		for _, p in ipairs(clone:GetDescendants()) do
			if p:IsA("BasePart") then p.Anchored = false; p.CanCollide = false end
		end
		if clone:IsA("BasePart") then clone.Anchored = false; clone.CanCollide = false end
		clone.Parent = currentRig
		local offsetY = isR15Rig(currentRig) and -0.2 or -1.0
		rootPart.CFrame = hand.CFrame * CFrame.new(0, offsetY, -0.4) * CFrame.Angles(-math.pi/2, 0, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand; weld.Part1 = rootPart; weld.Parent = rootPart
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Attach Prop") end)
		statusLbl.Text = (currentLang == "EN") and "Prop attached!" or "ติดพร็อพใส่มือเรียบร้อย!"
		statusLbl.TextColor3 = Color3.fromRGB(115, 235, 155)
	end

	makeButton("🗡️ติดมือขวา", propRow, Color3.fromRGB(60, 125, 185), UDim2.new(0.36, -3, 1, 0)).MouseButton1Click:Connect(function() attachPropToHand(true) end)
	makeButton("🛡️ติดมือซ้าย", propRow, Color3.fromRGB(60, 125, 185), UDim2.new(0.36, -3, 1, 0)).MouseButton1Click:Connect(function() attachPropToHand(false) end)
	makeButton("ถอดพร็อพ", propRow, Color3.fromRGB(135, 65, 70), UDim2.new(0.28, -2, 1, 0)).MouseButton1Click:Connect(function()
		if not currentRig then return end
		for _, n in ipairs({"Prop_Right", "Prop_Left"}) do
			local p = currentRig:FindFirstChild(n)
			if p then p:Destroy() end
		end
	end)
end

wardrobeToggleBtn.MouseButton1Click:Connect(function()
	wardrobeFrame.Visible = not wardrobeFrame.Visible
end)

-- Spatial Move Pad (ขยับพื้นที่อิสระต่อเฟรม: ซ้าย/ขวา/ขึ้น/ลง/หน้า/หลัง)
local movePadRow = Instance.new("Frame")
movePadRow.Size = UDim2.new(1, 0, 0, 24)
movePadRow.BackgroundTransparency = 1
movePadRow.LayoutOrder = 2
movePadRow.Parent = rootFrame
local mprl = Instance.new("UIListLayout")
mprl.FillDirection = Enum.FillDirection.Horizontal
mprl.Padding = UDim.new(0, 3)
mprl.Parent = movePadRow

local function nudgeSelectedFrame(dx, dy, dz)
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	pushUndo()
	local base = f.poses["RootJoint"] or CFrame.identity
	f.poses["RootJoint"] = CFrame.new(dx, dy, dz) * base
	if currentRig then applyPose(currentRig, f.poses) end
	if refreshJointEditor then refreshJointEditor() end
end

makeButton("⬅ซ้าย", movePadRow, Color3.fromRGB(52, 62, 78), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(-1, 0, 0) end)
makeButton("➡ขวา", movePadRow, Color3.fromRGB(52, 62, 78), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(1, 0, 0) end)
makeButton("⬆สูง", movePadRow, Color3.fromRGB(50, 115, 145), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(0, 0, 1) end)
makeButton("⬇ลง", movePadRow, Color3.fromRGB(50, 115, 145), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(0, 0, -1) end)
makeButton("🔼หน้า", movePadRow, Color3.fromRGB(70, 95, 115), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(0, -1, 0) end)
makeButton("🔽หลัง", movePadRow, Color3.fromRGB(70, 95, 115), UDim2.new(0.13, -2, 1, 0)).MouseButton1Click:Connect(function() nudgeSelectedFrame(0, 1, 0) end)
-- Global UI Refresh Forward Declarations (must be ABOVE switchActorSlot & 3D Pins!)
local refreshModUI
local refreshTimelineUI
local refreshJointEditor
local refreshScrubber
local refreshMatrixGrid
local refreshPoseCoach
local addOrBlendPose
local cascadePullBtn = makeButton("📂ดึงแฟ้ม", movePadRow, Color3.fromRGB(175, 110, 45), UDim2.new(0.22, -2, 1, 0))
cascadePullBtn.MouseButton1Click:Connect(function()
	if not currentRig or not currentRig.Parent then
		local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
		setRig(found or spawnActorRig(activeActorIdx))
	end
	pushUndo()
	-- File-drawer cascade: pull a primary X/angle wave -> all remaining axes & joints cascade out harmonically!
	local xSeed = math.random(-45, 45)
	local yWave = math.sin(math.rad(xSeed * 2)) * 35
	local zLift = math.max(-0.5, math.cos(math.rad(xSeed)) * 1.4)
	local p = {
		RootJoint = CFrame.new(xSeed * 0.02, -math.abs(xSeed) * 0.015, zLift) * deg(xSeed * 0.6, yWave * 0.3, xSeed * 0.9),
		Neck = deg(-xSeed * 0.35, -yWave * 0.25, -xSeed * 0.7),
		["Right Shoulder"] = deg(yWave * 0.8, xSeed * 0.4, 45 + xSeed * 1.8),
		["Left Shoulder"] = deg(-yWave * 0.7, -xSeed * 0.4, -30 - xSeed * 1.5),
		["Right Hip"] = deg(0, 0, xSeed * 1.1 + 15),
		["Left Hip"] = deg(0, 0, -xSeed * 0.9 - 10),
	}
	addOrBlendPose("Drawer_" .. math.abs(xSeed), p, 0.22, "Back", false)
end)

local function setRig(rig)
	if not rig or not rig:IsA("Model") then
		statusLbl.Text = (currentLang == "EN") and "⚠️ Select a valid R6/R15 Character Model" or "⚠️ โมเดลนี้ไม่ใช่ตัวละคร R6/R15 ที่สมบูรณ์"
		statusLbl.TextColor3 = Color3.fromRGB(255, 130, 110)
		return
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local motors = getRigMotors(rig)
	local mCount = 0
	if motors then for _ in pairs(motors) do mCount += 1 end end
	if not hum or not hrp or mCount == 0 then
		statusLbl.Text = (currentLang == "EN") and "⚠️ Rig missing Humanoid, RootPart, or Motor6D!" or "⚠️ โมเดลนี้ไม่ใช่ตัวละคร R6/R15 ที่สมบูรณ์ (ไม่มี Motor6D)"
		statusLbl.TextColor3 = Color3.fromRGB(255, 130, 110)
		return
	end
	currentRig = rig
	actors[activeActorIdx].rig = rig
	ensureRigMovable(rig)
	local rigTag = isR15Rig(rig) and "[R15]" or "[R6]"
	statusLbl.Text = string.format("#%d %s %s", activeActorIdx, rig.Name, rigTag)
	statusLbl.TextColor3 = Color3.fromRGB(110, 235, 145)
	refreshCastUI()
	if pinsEnabled then refreshBodyPins() end
end

local function switchActorSlot(idx)
	actors[activeActorIdx].rig = currentRig
	actors[activeActorIdx].timeline = timeline
	actors[activeActorIdx].modifier = activeModifier

	activeActorIdx = idx
	currentRig = actors[idx].rig
	timeline = actors[idx].timeline
	activeModifier = actors[idx].modifier
	selectedFrameIdx = #timeline > 0 and 1 or nil
	scaleLbl.Text = string.format("ขนาดตัว: %.1fx", actors[idx].scale or 1.0)

	if currentRig and currentRig.Parent then
		local rigTag = isR15Rig(currentRig) and "[R15]" or "[R6]"
		statusLbl.Text = string.format("#%d %s %s", idx, currentRig.Name, rigTag)
		statusLbl.TextColor3 = Color3.fromRGB(110, 235, 145)
		Selection:Set({currentRig})
	else
		statusLbl.Text = string.format("ช่อง #%d ว่าง (กด +เสกตัว หรือเลือก Rig)", idx)
		statusLbl.TextColor3 = Color3.fromRGB(255, 205, 100)
	end
	refreshCastUI()
	if refreshModUI then refreshModUI() end
	if refreshTimelineUI then refreshTimelineUI() end
	if refreshJointEditor then refreshJointEditor() end
	if refreshScrubber then refreshScrubber(0) end
	if pinsEnabled then refreshBodyPins() end
end

for i = 1, 9 do
	local cb = makeButton("#" .. tostring(i), castRow, Color3.fromRGB(36, 40, 48), UDim2.new(0, 34, 1, 0))
	castButtons[i] = cb
	cb.MouseButton1Click:Connect(function() switchActorSlot(i) end)
end
addActorPillBtn = makeButton("+ เพิ่มตัว", castRow, Color3.fromRGB(45, 145, 100), UDim2.new(0, 68, 1, 0))
addActorPillBtn.MouseButton1Click:Connect(function()
	if visibleActorsCount < 9 then
		visibleActorsCount += 1
		switchActorSlot(visibleActorsCount)
		local r = spawnActorRig(visibleActorsCount)
		setRig(r)
		Selection:Set({r})
	end
end)
refreshCastUI()

selectRigBtn.MouseButton1Click:Connect(function() setRig(Selection:Get()[1]) end)
spawnActorBtn.MouseButton1Click:Connect(function()
	local r = spawnActorRig(activeActorIdx)
	setRig(r)
	Selection:Set({r})
end)
resetRigBtn.MouseButton1Click:Connect(function() if currentRig then resetRig(currentRig) end end)

-- 1. Pose Cards + Quick Full / Upper / Lower Body Mixer (Always visible!)
local lblPoses = makeLabel("การ์ดท่า 72 ท่า (เลือก 'ทั้งตัว' เพื่อต่อเฟรม / 'ท่อนบน-ล่าง' เพื่อผสม):", rootFrame, 10)

local quickMixRow = Instance.new("Frame")
quickMixRow.Size = UDim2.new(1, 0, 0, 24)
quickMixRow.BackgroundTransparency = 1
quickMixRow.LayoutOrder = 3
quickMixRow.Parent = rootFrame
local qmrl = Instance.new("UIListLayout")
qmrl.FillDirection = Enum.FillDirection.Horizontal
qmrl.Padding = UDim.new(0, 4)
qmrl.Parent = quickMixRow

local qFullBtn = makeButton("ทั้งตัว", quickMixRow, Color3.fromRGB(50, 130, 210), UDim2.new(0.16, -3, 1, 0))
local qUpperBtn = makeButton("ท่อนบน", quickMixRow, Color3.fromRGB(45, 50, 62), UDim2.new(0.16, -3, 1, 0))
local qLowerBtn = makeButton("ท่อนล่าง", quickMixRow, Color3.fromRGB(45, 50, 62), UDim2.new(0.16, -3, 1, 0))
local puppetToggleBtn = makeButton("🧍หุ่น2D", quickMixRow, Color3.fromRGB(70, 95, 165), UDim2.new(0.18, -3, 1, 0))
pinsBtn = makeButton("📍หมุด3D", quickMixRow, Color3.fromRGB(45, 50, 62), UDim2.new(0.17, -3, 1, 0))
local followBtn = makeButton("🧲ตามตัว", quickMixRow, Color3.fromRGB(55, 145, 105), UDim2.new(0.17, -3, 1, 0))

pinsBtn.MouseButton1Click:Connect(function()
	pinsEnabled = not pinsEnabled
	pinsBtn.BackgroundColor3 = pinsEnabled and Color3.fromRGB(220, 175, 40) or Color3.fromRGB(45, 50, 62)
	refreshBodyPins()
end)

followBtn.MouseButton1Click:Connect(function()
	smartFollow = not smartFollow
	followBtn.BackgroundColor3 = smartFollow and Color3.fromRGB(55, 145, 105) or Color3.fromRGB(45, 50, 62)
end)

local quickMixMode = "Full"
local function updateQuickMixUI()
	qFullBtn.BackgroundColor3 = (quickMixMode == "Full") and Color3.fromRGB(50, 130, 210) or Color3.fromRGB(45, 50, 62)
	qUpperBtn.BackgroundColor3 = (quickMixMode == "Upper") and Color3.fromRGB(210, 120, 40) or Color3.fromRGB(45, 50, 62)
	qLowerBtn.BackgroundColor3 = (quickMixMode == "Lower") and Color3.fromRGB(50, 160, 115) or Color3.fromRGB(45, 50, 62)
end

qFullBtn.MouseButton1Click:Connect(function()
	quickMixMode = "Full"
	blendMode = false
	for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = true end
	updateQuickMixUI()
end)
qUpperBtn.MouseButton1Click:Connect(function()
	quickMixMode = "Upper"
	blendMode = true
	for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = (i.group == "Upper") end
	updateQuickMixUI()
end)
qLowerBtn.MouseButton1Click:Connect(function()
	quickMixMode = "Lower"
	blendMode = true
	for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = (i.group == "Lower") end
	updateQuickMixUI()
end)

local catRow = Instance.new("Frame")
catRow.Size = UDim2.new(1, 0, 0, 76)
catRow.BackgroundTransparency = 1
catRow.LayoutOrder = 4
catRow.Parent = rootFrame
local catLayout = Instance.new("UIGridLayout")
catLayout.CellSize = UDim2.new(0.32, -2, 0, 22)
catLayout.CellPadding = UDim2.new(0, 4, 0, 4)
catLayout.Parent = catRow

local presetGrid = Instance.new("Frame")
presetGrid.Size = UDim2.new(1, 0, 0, 88)
presetGrid.AutomaticSize = Enum.AutomaticSize.Y
presetGrid.BackgroundTransparency = 1
presetGrid.LayoutOrder = 5
presetGrid.Parent = rootFrame
local pgl = Instance.new("UIGridLayout")
pgl.CellSize = UDim2.new(0.24, -3, 0, 25)
pgl.CellPadding = UDim2.new(0, 4, 0, 4)
pgl.Parent = presetGrid

-- Math Modifiers Row (Visible in BOTH Easy & Pro!)
local lblMods = makeLabel("สูตรอาการคณิตศาสตร์ (แปะทับได้ทุกท่า!):", rootFrame, 14)
local modRow = Instance.new("Frame")
modRow.Size = UDim2.new(1, 0, 0, 26)
modRow.BackgroundTransparency = 1
modRow.LayoutOrder = 7
modRow.Parent = rootFrame
local mrl = Instance.new("UIListLayout")
mrl.FillDirection = Enum.FillDirection.Horizontal
mrl.Padding = UDim.new(0, 4)
mrl.Parent = modRow

local modButtons = {}
refreshModUI = function()
	for _, m in ipairs(MODIFIERS) do
		local isSel = (m.name == activeModifier)
		modButtons[m.name].BackgroundColor3 = isSel and m.color or Color3.fromRGB(38, 42, 52)
	end
end
for _, m in ipairs(MODIFIERS) do
	local mb = makeButton(m.label, modRow, Color3.fromRGB(38, 42, 52), UDim2.new(0.20, -3, 1, 0))
	modButtons[m.name] = mb
	mb.MouseButton1Click:Connect(function()
		activeModifier = m.name
		actors[activeActorIdx].modifier = activeModifier
		refreshModUI()
	end)
end
refreshModUI()

addOrBlendPose = function(name, poseTable, dur, mood, vfx)
	if not currentRig or not currentRig.Parent then
		local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
		setRig(found or spawnActorRig(activeActorIdx))
	end
	pushUndo()

	local newPoses
	local frameName = name
	if blendMode and selectedFrameIdx and timeline[selectedFrameIdx] then
		-- Copy the previous frame's untouched body half, and apply ONLY the active half (Upper or Lower) into a BRAND-NEW frame!
		newPoses = clonePose(timeline[selectedFrameIdx].poses)
		for _, info in ipairs(JOINT_INFO) do
			if jointMask[info.joint] then
				newPoses[info.joint] = poseTable[info.joint] or CFrame.identity
			end
		end
		local prefix = (quickMixMode == "Upper") and "Up:" or ((quickMixMode == "Lower") and "Low:" or "Mix:")
		frameName = prefix .. name
	else
		newPoses = clonePose(poseTable)
	end

	local newFrame = {
		name = frameName,
		baseName = name,
		duration = dur or 0.22,
		mood = mood or "Smooth",
		vfx = vfx or false,
		poses = newPoses,
		camCF = (autoCamRecord and Workspace.CurrentCamera) and Workspace.CurrentCamera.CFrame or nil,
		camFOV = (autoCamRecord and Workspace.CurrentCamera) and Workspace.CurrentCamera.FieldOfView or nil,
	}
	local insertPos = (selectedFrameIdx and selectedFrameIdx >= 1 and selectedFrameIdx <= #timeline) and (selectedFrameIdx + 1) or (#timeline + 1)
	table.insert(timeline, insertPos, newFrame)
	selectedFrameIdx = insertPos
	if currentRig then applyPose(currentRig, timeline[selectedFrameIdx].poses) end
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
end

randomComboBtn.MouseButton1Click:Connect(function()
	pushUndo()
	timeline = {}
	local keys = {}
	for k in pairs(PRESET_POSES) do table.insert(keys, k) end
	for i = 1, 4 do
		local pick = keys[math.random(1, #keys)]
		local mood = MOODS[math.random(1, 3)].name
		table.insert(timeline, {
			name = pick,
			duration = math.random(14, 28) / 100,
			mood = mood,
			vfx = (i == 3),
			poses = clonePose(PRESET_POSES[pick]),
		})
	end
	selectedFrameIdx = 1
	if currentRig then applyPose(currentRig, timeline[1].poses) end
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
end)

-- Live Search Bar across all 72 poses!
local poseSearchBox = Instance.new("TextBox")
poseSearchBox.Size = UDim2.new(1, 0, 0, 24)
poseSearchBox.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
poseSearchBox.PlaceholderText = "🔍 ค้นหาท่า 72 ท่า... (เช่น Punch, Sit, Jump, Dance, SaltBae)"
poseSearchBox.Text = ""
poseSearchBox.TextColor3 = Color3.new(1, 1, 1)
poseSearchBox.Font = Enum.Font.Gotham
poseSearchBox.TextSize = 11
poseSearchBox.ClearTextOnFocus = false
poseSearchBox.LayoutOrder = 12
poseSearchBox.Parent = rootFrame
Instance.new("UICorner", poseSearchBox).CornerRadius = UDim.new(0, 5)
addStroke(poseSearchBox, Color3.fromRGB(50, 62, 85), 1)

local catButtons = {}
local function refreshPresetGrid()
	for _, c in ipairs(presetGrid:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local query = (poseSearchBox.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local listToShow = {}
	if query ~= "" then
		for _, cat in ipairs(POSE_CATEGORIES) do
			for _, poseName in ipairs(cat.poses) do
				if poseName:lower():find(query, 1, true) or cat.label:lower():find(query, 1, true) or cat.name:lower():find(query, 1, true) then
					table.insert(listToShow, {name = poseName, cat = cat})
				end
			end
		end
	else
		local activeCat = POSE_CATEGORIES[1]
		for _, cat in ipairs(POSE_CATEGORIES) do
			local isSel = (cat.name == selectedCategory)
			if catButtons[cat.name] then
				catButtons[cat.name].BackgroundColor3 = isSel and cat.color or Color3.fromRGB(40, 44, 54)
			end
			if isSel then activeCat = cat end
		end
		for _, poseName in ipairs(activeCat.poses) do
			table.insert(listToShow, {name = poseName, cat = activeCat})
		end
	end

	for _, item in ipairs(listToShow) do
		local poseName = item.name
		local cat = item.cat
		local isAction = (poseName == "Punch" or poseName == "Kick" or poseName == "Slam" or poseName == "PowerUp" or poseName == "Parry")
		local isFunnySnap = (poseName == "Slip" or poseName == "JoJoPose" or poseName == "Dab" or poseName == "Panic")
		local b = makeButton(poseName, presetGrid, cat.color)
		-- Hover-to-Preview: hover mouse over any pose card -> Rig previews it live!
		b.MouseEnter:Connect(function()
			if currentRig and not isPlaying then
				applyPose(currentRig, PRESET_POSES[poseName])
			end
		end)
		b.MouseLeave:Connect(function()
			if currentRig and not isPlaying then
				local f = selectedFrameIdx and timeline[selectedFrameIdx]
				if f then applyPose(currentRig, f.poses) else resetRig(currentRig) end
			end
		end)
		b.MouseButton1Click:Connect(function()
			local mood = isAction and "Snap" or (isFunnySnap and "Back" or (cat.name == "Aerial" and "Back" or "Smooth"))
			local dur = isAction and 0.14 or (poseName == "Dead" and 0.35 or 0.24)
			addOrBlendPose(poseName, PRESET_POSES[poseName], dur, mood, isAction)
		end)
	end
end

poseSearchBox:GetPropertyChangedSignal("Text"):Connect(refreshPresetGrid)

for _, cat in ipairs(POSE_CATEGORIES) do
	local cb = makeButton(cat.label, catRow, Color3.fromRGB(40, 44, 54))
	catButtons[cat.name] = cb
	cb.MouseButton1Click:Connect(function()
		selectedCategory = cat.name
		refreshPresetGrid()
	end)
end
refreshPresetGrid()

-- 3. Timeline + Cut/Copy/Paste/Split + Horizontal/Vertical Matrix Grid + Undo
local tlHeader = Instance.new("Frame")
tlHeader.Size = UDim2.new(1, 0, 0, 22)
tlHeader.BackgroundTransparency = 1
tlHeader.LayoutOrder = 8
tlHeader.Parent = rootFrame

local tlTitle = makeLabel("3. ตารางคอมโบ & เครื่องมือตัดต่อ:", tlHeader, nil, 22)
tlTitle.Size = UDim2.new(0.74, 0, 1, 0)

local undoBtn = makeButton("↩ Undo", tlHeader, Color3.fromRGB(75, 82, 98), UDim2.new(0.26, 0, 1, 0))
undoBtn.Position = UDim2.new(0.74, 0, 0, 0)
undoBtn.MouseButton1Click:Connect(function()
	if #undoStack == 0 then return end
	timeline = table.remove(undoStack)
	selectedFrameIdx = #timeline > 0 and math.min(selectedFrameIdx or 1, #timeline) or nil
	if currentRig and selectedFrameIdx then applyPose(currentRig, timeline[selectedFrameIdx].poses) end
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
end)

-- Cut / Copy / Paste / Split / Matrix Grid Toggle Bar
local editToolsRow = Instance.new("Frame")
editToolsRow.Size = UDim2.new(1, 0, 0, 24)
editToolsRow.BackgroundTransparency = 1
editToolsRow.LayoutOrder = 8
editToolsRow.Parent = rootFrame
local etrl = Instance.new("UIListLayout", editToolsRow); etrl.FillDirection = Enum.FillDirection.Horizontal; etrl.Padding = UDim.new(0, 4)

local clipboardFrame = nil
local cutBtn = makeButton("✂ตัด", editToolsRow, Color3.fromRGB(165, 70, 70), UDim2.new(0.15, -3, 1, 0))
local copyBtn = makeButton("📋ก๊อป", editToolsRow, Color3.fromRGB(65, 110, 165), UDim2.new(0.15, -3, 1, 0))
local pasteBtn = makeButton("📌วาง", editToolsRow, Color3.fromRGB(55, 145, 105), UDim2.new(0.15, -3, 1, 0))
local splitBtn = makeButton("⚡แบ่ง", editToolsRow, Color3.fromRGB(185, 125, 45), UDim2.new(0.16, -3, 1, 0))
local matrixToggleBtn = makeButton("📊ตาราง", editToolsRow, Color3.fromRGB(115, 75, 175), UDim2.new(0.18, -3, 1, 0))
local coachToggleBtn = makeButton("🔍วิเคราะห์", editToolsRow, Color3.fromRGB(45, 155, 155), UDim2.new(0.21, -2, 1, 0))

-- Collapsible 6-Joint Coordinate Table (X,Y,Z + RX,RY,RZ) & Pro Pose Coach Analyzer
local coachPanel = Instance.new("Frame")
coachPanel.Size = UDim2.new(1, 0, 0, 232)
coachPanel.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
coachPanel.Visible = false
coachPanel.LayoutOrder = 8
coachPanel.Parent = rootFrame
Instance.new("UICorner", coachPanel).CornerRadius = UDim.new(0, 6)
addStroke(coachPanel, Color3.fromRGB(50, 165, 165), 1)
local cpPad = Instance.new("UIPadding", coachPanel); cpPad.PaddingTop = UDim.new(0, 6); cpPad.PaddingLeft = UDim.new(0, 6); cpPad.PaddingRight = UDim.new(0, 6)
local cpLay = Instance.new("UIListLayout", coachPanel); cpLay.Padding = UDim.new(0, 4)

local coachScoreLbl = Instance.new("TextLabel")
coachScoreLbl.Size = UDim2.new(1, 0, 0, 18)
coachScoreLbl.BackgroundTransparency = 1
coachScoreLbl.Text = "🔍 Pose Telemetry & Pro Coach (Score: --%)"
coachScoreLbl.TextColor3 = Color3.fromRGB(120, 235, 225)
coachScoreLbl.Font = Enum.Font.GothamBold
coachScoreLbl.TextSize = 11
coachScoreLbl.TextXAlignment = Enum.TextXAlignment.Left
coachScoreLbl.Parent = coachPanel

local telemetryBox = Instance.new("TextLabel")
telemetryBox.Size = UDim2.new(1, 0, 0, 96)
telemetryBox.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
telemetryBox.TextColor3 = Color3.fromRGB(185, 225, 255)
telemetryBox.Font = Enum.Font.Code
telemetryBox.TextSize = 10
telemetryBox.TextXAlignment = Enum.TextXAlignment.Left
telemetryBox.TextYAlignment = Enum.TextYAlignment.Top
telemetryBox.Text = "Joint | Pos(X,Y,Z) | Rot(RX,RY,RZ)"
telemetryBox.Parent = coachPanel
Instance.new("UICorner", telemetryBox).CornerRadius = UDim.new(0, 4)
local tbp = Instance.new("UIPadding", telemetryBox); tbp.PaddingTop = UDim.new(0, 4); tbp.PaddingLeft = UDim.new(0, 5)

local coachAdviceLbl = Instance.new("TextLabel")
coachAdviceLbl.Size = UDim2.new(1, 0, 0, 72)
coachAdviceLbl.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
coachAdviceLbl.TextColor3 = Color3.fromRGB(255, 215, 130)
coachAdviceLbl.Font = Enum.Font.Gotham
coachAdviceLbl.TextSize = 10
coachAdviceLbl.TextWrapped = true
coachAdviceLbl.TextXAlignment = Enum.TextXAlignment.Left
coachAdviceLbl.TextYAlignment = Enum.TextYAlignment.Top
coachAdviceLbl.Text = "เลือกเฟรมเพื่อวิเคราะห์จุดที่ขาด..."
coachAdviceLbl.Parent = coachPanel
Instance.new("UICorner", coachAdviceLbl).CornerRadius = UDim.new(0, 4)
local cap = Instance.new("UIPadding", coachAdviceLbl); cap.PaddingTop = UDim.new(0, 4); cap.PaddingLeft = UDim.new(0, 5); cap.PaddingRight = UDim.new(0, 5)

local autoPolishBtn = makeButton("✨ แก้ออโต้ให้ดูโปร (Auto-Polish Pose)", coachPanel, Color3.fromRGB(50, 155, 120), UDim2.new(1, 0, 0, 24))

refreshPoseCoach = function()
	if not coachPanel.Visible then return end
	local isEN = (currentLang == "EN")
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then
		coachScoreLbl.Text = isEN and "🔍 Select a frame to analyze" or "🔍 เลือกเฟรมก่อนเพื่อวิเคราะห์พิกัด"
		telemetryBox.Text = "Joint |  X    Y    Z  |  RX   RY   RZ"
		coachAdviceLbl.Text = isEN and "No frame selected." or "ยังไม่ได้เลือกเฟรม"
		return
	end

	-- Build full 6-joint X,Y,Z + RX,RY,RZ table
	local lines = {"Joint |  X    Y    Z  |  RX   RY   RZ"}
	local degs = {}
	for _, info in ipairs(JOINT_INFO) do
		local cf = f.poses[info.joint] or CFrame.identity
		local p = cf.Position
		local rx, ry, rz = cf:ToEulerAnglesXYZ()
		local dx, dy, dz = math.floor(math.deg(rx) + 0.5), math.floor(math.deg(ry) + 0.5), math.floor(math.deg(rz) + 0.5)
		degs[info.joint] = {x = p.X, y = p.Y, z = p.Z, rx = dx, ry = dy, rz = dz}
		table.insert(lines, string.format("%-5s |%4.1f %4.1f %4.1f |%4d %4d %4d", info.short, p.X, p.Y, p.Z, dx, dy, dz))
	end
	telemetryBox.Text = table.concat(lines, "\n")

	-- Pro Animation Rubric Analysis (what is missing!)
	local score = 100
	local tips = {}
	local rt = degs["RootJoint"]
	local nk = degs["Neck"]
	local ra = degs["Right Shoulder"]
	local la = degs["Left Shoulder"]
	local rl = degs["Right Hip"]
	local ll = degs["Left Hip"]

	if math.abs(rt.rx) < 5 and math.abs(rt.rz) < 5 and math.abs(rt.z) < 0.05 then
		score -= 25
		table.insert(tips, isEN
			and "• Stiff Torso: Add Root lean (RX ±12°) or waist twist (RZ ±20°) for weight."
			or "• ลำตัวแข็งทื่อ: ลองบิดเอว (Root RZ ±20°) หรือโน้มตัว (RX ±12°) ให้ท่ามีน้ำหนัก")
	end
	if math.abs(nk.rx) < 4 and math.abs(nk.rz) < 4 then
		score -= 15
		table.insert(tips, isEN
			and "• Frozen Head: Counter-rotate Neck opposite torso for natural focus."
			or "• หัวแข็งไม่ขยับ: ลองหันคอ (Neck) สวนกับลำตัวนิดหน่อยจะดูมีชีวิตขึ้น")
	end
	if math.abs(ra.rz) < 12 and math.abs(la.rz) < 12 and math.abs(ra.rx) < 12 then
		score -= 20
		table.insert(tips, isEN
			and "• Flat Arms: Raise active arm (RZ) & pull opposite arm back for balance."
			or "• แขนยังไม่ชัด: ยกแขนหลักและดึงแขนอีกข้างไปด้านหลังเพื่อถ่วงสมดุล")
	end
	if math.abs(rl.rz) < 8 and math.abs(ll.rz) < 8 then
		score -= 20
		table.insert(tips, isEN
			and "• Stiff Legs: Step legs apart (RLeg/LLeg RZ) or crouch Root Z -0.2."
			or "• ขายืนตรงทื่อ: ก้าวขาแยกหน้า-หลัง หรือย่อตัว (Root Z -0.2) ให้ฐานมั่นคง")
	end
	if #timeline >= 2 then
		local sameDur = true
		for i = 2, #timeline do
			if math.abs(timeline[i].duration - timeline[1].duration) > 0.02 then sameDur = false; break end
		end
		if sameDur then
			score -= 10
			table.insert(tips, isEN
				and "• Flat Timing: Vary ms (e.g. 260ms windup -> 110ms impact) for anime snap!"
				or "• จังหวะเวลาเท่ากันหมด: ปรับช้า-เร็ว (เช่น ง้าง 260ms -> กระแทก 110ms) จะมันส์ขึ้น!")
		end
	end

	score = math.max(10, score)
	coachScoreLbl.Text = string.format(isEN and "🔍 Pro Pose Score: %d%% (Ethical — No Store ID Ripping)" or "🔍 คะแนนความสมบูรณ์ท่า: %d%% (เทียบมาตรฐานโปร)", score)
	coachScoreLbl.TextColor3 = score >= 80 and Color3.fromRGB(115, 240, 155) or (score >= 55 and Color3.fromRGB(255, 210, 95) or Color3.fromRGB(255, 125, 115))
	if #tips == 0 then
		coachAdviceLbl.Text = isEN
			and "✅ Pro-Level Pose! Great torso twist, head focus, balance, and dynamic stance."
			or "✅ ท่านี้สมบูรณ์ระดับโปร! มีครบทั้งการบิดลำตัว หันหัว ถ่วงสมดุลแขน และฐานขาที่มั่นคง"
	else
		coachAdviceLbl.Text = table.concat(tips, "\n")
	end
end

coachToggleBtn.MouseButton1Click:Connect(function()
	coachPanel.Visible = not coachPanel.Visible
	coachToggleBtn.BackgroundColor3 = coachPanel.Visible and Color3.fromRGB(210, 130, 40) or Color3.fromRGB(45, 155, 155)
	refreshPoseCoach()
end)

autoPolishBtn.MouseButton1Click:Connect(function()
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	pushUndo()
	local rt = f.poses["RootJoint"] or CFrame.identity
	local rx, ry, rz = rt:ToEulerAnglesXYZ()
	if math.abs(math.deg(rx)) < 5 and math.abs(math.deg(rz)) < 5 then
		f.poses["RootJoint"] = rt * CFrame.new(0, 0, -0.18) * deg(12, 0, -22)
	end
	local nk = f.poses["Neck"] or CFrame.identity
	local nrx, _, nrz = nk:ToEulerAnglesXYZ()
	if math.abs(math.deg(nrx)) < 4 and math.abs(math.deg(nrz)) < 4 then
		f.poses["Neck"] = nk * deg(-10, 0, 20)
	end
	local rl = f.poses["Right Hip"] or CFrame.identity
	local _, _, rlrz = rl:ToEulerAnglesXYZ()
	if math.abs(math.deg(rlrz)) < 8 then
		f.poses["Right Hip"] = rl * deg(0, 0, 22)
		f.poses["Left Hip"] = (f.poses["Left Hip"] or CFrame.identity) * deg(0, 0, 18)
	end
	if currentRig then applyPose(currentRig, f.poses) end
	refreshJointEditor()
	refreshMatrixGrid()
	refreshPoseCoach()
end)

-- Collapsible Horizontal x Vertical Matrix Grid (6 Joints Rows x Frames Columns)
local matrixScroll = Instance.new("ScrollingFrame")
matrixScroll.Size = UDim2.new(1, 0, 0, 142)
matrixScroll.CanvasSize = UDim2.new(0, 360, 0, 142)
matrixScroll.BackgroundColor3 = Color3.fromRGB(16, 18, 25)
matrixScroll.BorderSizePixel = 0
matrixScroll.ScrollBarThickness = 5
matrixScroll.Visible = false
matrixScroll.LayoutOrder = 8
matrixScroll.Parent = rootFrame
Instance.new("UICorner", matrixScroll).CornerRadius = UDim.new(0, 6)

refreshMatrixGrid = function()
	if not matrixScroll.Visible then return end
	for _, c in ipairs(matrixScroll:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local colW = 34
	local labelW = 48
	local rowH = 19
	matrixScroll.CanvasSize = UDim2.new(0, labelW + math.max(1, #timeline) * colW + 10, 0, 7 * rowH + 8)

	-- Column headers (#1, #2, ...)
	for fIdx = 1, #timeline do
		local ch = Instance.new("TextLabel")
		ch.Size = UDim2.new(0, colW - 2, 0, rowH - 2)
		ch.Position = UDim2.new(0, labelW + (fIdx - 1) * colW, 0, 2)
		ch.BackgroundColor3 = (fIdx == selectedFrameIdx) and Color3.fromRGB(60, 120, 200) or Color3.fromRGB(32, 36, 46)
		ch.Text = "#" .. fIdx
		ch.TextColor3 = Color3.new(1, 1, 1)
		ch.Font = Enum.Font.GothamBold
		ch.TextSize = 9
		ch.Parent = matrixScroll
		Instance.new("UICorner", ch).CornerRadius = UDim.new(0, 3)
	end

	-- 6 Joint Rows x Frame Columns
	for jIdx, info in ipairs(JOINT_INFO) do
		local yPos = jIdx * rowH + 2
		local rl = Instance.new("TextLabel")
		rl.Size = UDim2.new(0, labelW - 4, 0, rowH - 2)
		rl.Position = UDim2.new(0, 2, 0, yPos)
		rl.BackgroundColor3 = (info.joint == selectedJointName) and Color3.fromRGB(190, 130, 35) or Color3.fromRGB(36, 40, 52)
		rl.Text = info.short
		rl.TextColor3 = Color3.new(1, 1, 1)
		rl.Font = Enum.Font.GothamBold
		rl.TextSize = 9
		rl.Parent = matrixScroll
		Instance.new("UICorner", rl).CornerRadius = UDim.new(0, 3)

		for fIdx, f in ipairs(timeline) do
			local cf = f.poses[info.joint] or CFrame.identity
			local isMoved = (cf.Position.Magnitude > 0.01) or (math.abs(cf.LookVector.Z + 1) > 0.02) or (math.abs(cf.UpVector.Y - 1) > 0.02)
			local isFocus = (fIdx == selectedFrameIdx and info.joint == selectedJointName)
			local cell = Instance.new("TextButton")
			cell.Size = UDim2.new(0, colW - 2, 0, rowH - 2)
			cell.Position = UDim2.new(0, labelW + (fIdx - 1) * colW, 0, yPos)
			cell.BackgroundColor3 = isFocus and Color3.fromRGB(240, 200, 45)
				or (isMoved and Color3.fromRGB(55, 145, 110) or Color3.fromRGB(28, 31, 40))
			cell.Text = isMoved and "●" or "·"
			cell.TextColor3 = isFocus and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
			cell.Font = Enum.Font.GothamBold
			cell.TextSize = 10
			cell.Parent = matrixScroll
			Instance.new("UICorner", cell).CornerRadius = UDim.new(0, 3)
			cell.MouseButton1Click:Connect(function()
				selectedFrameIdx = fIdx
				selectedJointName = info.joint
				if currentRig then applyPose(currentRig, f.poses) end
				refreshTimelineUI()
				refreshJointEditor()
				refreshMatrixGrid()
			end)
		end
	end
end

matrixToggleBtn.MouseButton1Click:Connect(function()
	matrixScroll.Visible = not matrixScroll.Visible
	matrixToggleBtn.BackgroundColor3 = matrixScroll.Visible and Color3.fromRGB(210, 120, 40) or Color3.fromRGB(115, 75, 175)
	refreshMatrixGrid()
end)

cutBtn.MouseButton1Click:Connect(function()
	if not selectedFrameIdx or not timeline[selectedFrameIdx] then return end
	pushUndo()
	local f = timeline[selectedFrameIdx]
	clipboardFrame = {name = f.name, duration = f.duration, mood = f.mood, vfx = f.vfx, poses = clonePose(f.poses)}
	table.remove(timeline, selectedFrameIdx)
	selectedFrameIdx = #timeline > 0 and math.min(selectedFrameIdx, #timeline) or nil
	refreshTimelineUI(); refreshJointEditor(); refreshScrubber(0); refreshMatrixGrid()
end)

copyBtn.MouseButton1Click:Connect(function()
	if not selectedFrameIdx or not timeline[selectedFrameIdx] then return end
	local f = timeline[selectedFrameIdx]
	clipboardFrame = {name = f.name, duration = f.duration, mood = f.mood, vfx = f.vfx, poses = clonePose(f.poses)}
	statusLbl.Text = "ก๊อปเฟรม #" .. selectedFrameIdx .. " แล้ว!"
end)

pasteBtn.MouseButton1Click:Connect(function()
	if not clipboardFrame then return end
	addOrBlendPose(clipboardFrame.name, clipboardFrame.poses, clipboardFrame.duration, clipboardFrame.mood, clipboardFrame.vfx)
	refreshMatrixGrid()
end)

splitBtn.MouseButton1Click:Connect(function()
	if not selectedFrameIdx or not timeline[selectedFrameIdx] then return end
	pushUndo()
	local f = timeline[selectedFrameIdx]
	local half = math.max(0.05, math.floor((f.duration / 2) * 1000 + 0.5) / 1000)
	f.duration = half
	table.insert(timeline, selectedFrameIdx + 1, {name = f.name .. "_B", duration = half, mood = f.mood, vfx = false, poses = clonePose(f.poses)})
	refreshTimelineUI(); refreshScrubber(0); refreshMatrixGrid()
end)

local timelineBox = Instance.new("ScrollingFrame")
timelineBox.Size = UDim2.new(1, 0, 0, 155)
timelineBox.BackgroundColor3 = Color3.fromRGB(15, 17, 22)
timelineBox.BorderSizePixel = 0
timelineBox.ScrollBarThickness = 5
timelineBox.LayoutOrder = 9
timelineBox.Parent = rootFrame
local tlc = Instance.new("UICorner")
tlc.CornerRadius = UDim.new(0, 6)
tlc.Parent = timelineBox
local tll = Instance.new("UIListLayout")
tll.Padding = UDim.new(0, 4)
tll.Parent = timelineBox

-- Visual Multi-Block Timeline Track (Seconds | Milliseconds | 60fps Frame Counter + Playhead!)
local scrubFrame = Instance.new("Frame")
scrubFrame.Size = UDim2.new(1, 0, 0, 56)
scrubFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
scrubFrame.ClipsDescendants = true
scrubFrame.LayoutOrder = 10
scrubFrame.Parent = rootFrame
local sfc = Instance.new("UICorner")
sfc.CornerRadius = UDim.new(0, 6)
sfc.Parent = scrubFrame

local scrubLbl = Instance.new("TextLabel")
scrubLbl.Size = UDim2.new(1, -8, 0, 18)
scrubLbl.Position = UDim2.new(0, 4, 0, 2)
scrubLbl.BackgroundTransparency = 1
scrubLbl.Text = "0.000s | 0ms | F0 (60fps)  /  Total: 0ms"
scrubLbl.TextColor3 = Color3.fromRGB(160, 220, 255)
scrubLbl.Font = Enum.Font.Code
scrubLbl.TextSize = 11
scrubLbl.TextXAlignment = Enum.TextXAlignment.Left
scrubLbl.ZIndex = 4
scrubLbl.Parent = scrubFrame

local trackBlocksHolder = Instance.new("Frame")
trackBlocksHolder.Size = UDim2.new(1, -8, 0, 28)
trackBlocksHolder.Position = UDim2.new(0, 4, 0, 22)
trackBlocksHolder.BackgroundColor3 = Color3.fromRGB(26, 29, 38)
trackBlocksHolder.BorderSizePixel = 0
trackBlocksHolder.ZIndex = 2
trackBlocksHolder.Parent = scrubFrame
local tbhc = Instance.new("UICorner")
tbhc.CornerRadius = UDim.new(0, 4)
tbhc.Parent = trackBlocksHolder

local playhead = Instance.new("Frame")
playhead.Size = UDim2.new(0, 2, 1, -20)
playhead.Position = UDim2.new(0, 4, 0, 20)
playhead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
playhead.BorderSizePixel = 0
playhead.ZIndex = 5
playhead.Parent = scrubFrame

-- Fine Millisecond Adjust Row for Selected Frame (-50ms / -10ms / +10ms / +50ms)
local msRow = Instance.new("Frame")
msRow.Size = UDim2.new(1, 0, 0, 22)
msRow.BackgroundTransparency = 1
msRow.LayoutOrder = 10
msRow.Parent = rootFrame
local msrl = Instance.new("UIListLayout")
msrl.FillDirection = Enum.FillDirection.Horizontal
msrl.Padding = UDim.new(0, 4)
msrl.Parent = msRow

local msInfoLbl = Instance.new("TextLabel")
msInfoLbl.Size = UDim2.new(0.36, -3, 1, 0)
msInfoLbl.BackgroundTransparency = 1
msInfoLbl.Text = "ปรับละเอียด (ms):"
msInfoLbl.TextColor3 = Color3.fromRGB(185, 195, 215)
msInfoLbl.Font = Enum.Font.GothamSemibold
msInfoLbl.TextSize = 10
msInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
msInfoLbl.Parent = msRow

local function adjustSelectedMs(deltaMs)
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	f.duration = math.clamp(math.floor((f.duration + deltaMs / 1000) * 1000 + 0.5) / 1000, 0.01, 3.0)
	refreshTimelineUI()
	refreshScrubber(0)
end

local bM50 = makeButton("-50ms", msRow, Color3.fromRGB(58, 62, 74), UDim2.new(0.16, -3, 1, 0))
local bM10 = makeButton("-10ms", msRow, Color3.fromRGB(58, 62, 74), UDim2.new(0.16, -3, 1, 0))
local bP10 = makeButton("+10ms", msRow, Color3.fromRGB(58, 62, 74), UDim2.new(0.16, -3, 1, 0))
local bP50 = makeButton("+50ms", msRow, Color3.fromRGB(58, 62, 74), UDim2.new(0.16, -3, 1, 0))
bM50.MouseButton1Click:Connect(function() adjustSelectedMs(-50) end)
bM10.MouseButton1Click:Connect(function() adjustSelectedMs(-10) end)
bP10.MouseButton1Click:Connect(function() adjustSelectedMs(10) end)
bP50.MouseButton1Click:Connect(function() adjustSelectedMs(50) end)

local function rebuildTrackBlocks()
	for _, c in ipairs(trackBlocksHolder:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local total = getTotalDuration()
	if total <= 0 or #timeline == 0 then return end
	local acc = 0
	for idx, f in ipairs(timeline) do
		local dur = math.max(0.01, f.duration)
		local moodInfo = MOOD_BY_NAME[f.mood] or MOODS[1]
		local blk = Instance.new("Frame")
		blk.Size = UDim2.new(dur / total, -2, 1, -4)
		blk.Position = UDim2.new(acc / total, 1, 0, 2)
		blk.BackgroundColor3 = moodInfo.color
		blk.BackgroundTransparency = (idx == selectedFrameIdx) and 0 or 0.35
		blk.BorderSizePixel = 0
		blk.ZIndex = 3
		blk.Parent = trackBlocksHolder
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 3)
		bc.Parent = blk

		local blbl = Instance.new("TextLabel")
		blbl.Size = UDim2.fromScale(1, 1)
		blbl.BackgroundTransparency = 1
		blbl.Text = string.format("%dms%s", math.floor(dur * 1000 + 0.5), f.vfx and "⚡" or "")
		blbl.TextColor3 = Color3.new(1, 1, 1)
		blbl.Font = Enum.Font.GothamBold
		blbl.TextSize = 9
		blbl.TextTruncate = Enum.TextTruncate.AtEnd
		blk.ClipsDescendants = true
		blbl.ZIndex = 4
		blbl.Parent = blk

		acc += dur
	end
end

local scrubDragging = false
refreshScrubber = function(ratio, skipRebuild)
	local total = getTotalDuration()
	ratio = math.clamp(ratio or 0, 0, 1)
	local curT = ratio * total
	local curMs = math.floor(curT * 1000 + 0.5)
	local totalMs = math.floor(total * 1000 + 0.5)
	local curFrame60 = math.floor(curT * 60 + 0.5)
	playhead.Position = UDim2.new(ratio, 4 - math.floor(ratio * 8), 0, 20)
	scrubLbl.Text = string.format("%.3fs | %dms | F%d (60fps)  /  รวม %dms", curT, curMs, curFrame60, totalMs)
	if not skipRebuild then
		rebuildTrackBlocks()
	end
end

local function updateScrubFromX(absX)
	if #timeline == 0 or isPlaying then return end
	local rel = math.clamp((absX - trackBlocksHolder.AbsolutePosition.X) / math.max(1, trackBlocksHolder.AbsoluteSize.X), 0, 1)
	refreshScrubber(rel, true)
	local total = getTotalDuration()
	if currentRig then
		applyPose(currentRig, sampleTimelineAt(rel * total))
	end
	applyCameraTrackAt(timeline, rel * total)
end

scrubFrame.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 then
		scrubDragging = true
		updateScrubFromX(inp.Position.X)
	end
end)
scrubFrame.InputChanged:Connect(function(inp)
	if scrubDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
		updateScrubFromX(inp.Position.X)
	end
end)
scrubFrame.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 then scrubDragging = false end
end)

refreshTimelineUI = function()
	actors[activeActorIdx].timeline = timeline
	refreshCastUI()
	if refreshMatrixGrid then refreshMatrixGrid() end
	if refreshPoseCoach then refreshPoseCoach() end
	for _, c in ipairs(timelineBox:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end
	-- Guided Empty State (Onboarding without needing a manual!)
	if #timeline == 0 then
		local emptyHint = Instance.new("TextLabel")
		emptyHint.Size = UDim2.new(1, -12, 0, 56)
		emptyHint.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
		emptyHint.Text = (currentLang == "EN")
			and "👆 Hover any Pose Card to preview, click to build your first combo!"
			or "👆 ชี้เมาส์บนการ์ดท่าเพื่อดูตัวอย่าง แล้วคลิกเพื่อต่อคอมโบแรก!"
		emptyHint.TextColor3 = Color3.fromRGB(150, 200, 255)
		emptyHint.Font = Enum.Font.GothamSemibold
		emptyHint.TextSize = 11
		emptyHint.TextWrapped = true
		emptyHint.Parent = timelineBox
		Instance.new("UICorner", emptyHint).CornerRadius = UDim.new(0, 6)
		timelineBox.CanvasSize = UDim2.new(0, 0, 0, 64)
		if playBtn then playBtn.BackgroundColor3 = Color3.fromRGB(45, 140, 85) end
		return
	end
	if playBtn and not isPlaying then
		playBtn.BackgroundColor3 = (#timeline >= 2) and Color3.fromRGB(40, 195, 105) or Color3.fromRGB(45, 155, 90)
	end
	for idx, f in ipairs(timeline) do
		local isSel = (idx == selectedFrameIdx)
		local moodInfo = MOOD_BY_NAME[f.mood] or MOODS[1]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 28)
		row.BackgroundColor3 = isSel and Color3.fromRGB(52, 68, 98) or Color3.fromRGB(32, 36, 46)
		row.Parent = timelineBox
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 5)
		rc.Parent = row
		-- Color-coded left accent stripe for instant visual scanning!
		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 4, 1, -4)
		stripe.Position = UDim2.new(0, 2, 0, 2)
		stripe.BackgroundColor3 = moodInfo.color
		stripe.BorderSizePixel = 0
		stripe.Parent = row
		Instance.new("UICorner", stripe).CornerRadius = UDim.new(0, 2)

		local selBtn = Instance.new("TextButton")
		selBtn.Size = UDim2.new(0.28, 0, 1, 0)
		selBtn.BackgroundTransparency = 1
		selBtn.Text = string.format(" #%d %s", idx, f.name)
		selBtn.TextColor3 = Color3.new(1, 1, 1)
		selBtn.Font = isSel and Enum.Font.GothamBold or Enum.Font.Gotham
		selBtn.TextSize = 10
		selBtn.TextXAlignment = Enum.TextXAlignment.Left
		selBtn.TextTruncate = Enum.TextTruncate.AtEnd
		selBtn.Parent = row
		selBtn.MouseButton1Click:Connect(function()
			selectedFrameIdx = idx
			if currentRig then applyPose(currentRig, f.poses) end
			refreshTimelineUI()
			refreshJointEditor()
			refreshScrubber(0)
		end)

		local moodInfo = MOOD_BY_NAME[f.mood] or MOODS[1]
		local moodBtn = makeButton(moodInfo.label, row, moodInfo.color, UDim2.new(0.16, 0, 0, 20))
		moodBtn.Position = UDim2.new(0.29, 0, 0.5, -10)
		moodBtn.MouseButton1Click:Connect(function()
			pushUndo()
			f.mood = MOODS[(moodInfo.index % #MOODS) + 1].name
			refreshTimelineUI()
			refreshScrubber(0)
		end)

		local durLbl = Instance.new("TextLabel")
		durLbl.Size = UDim2.new(0.14, 0, 1, 0)
		durLbl.Position = UDim2.new(0.46, 0, 0, 0)
		durLbl.BackgroundTransparency = 1
		durLbl.Text = string.format("%dms", math.floor(f.duration * 1000 + 0.5))
		durLbl.TextColor3 = Color3.fromRGB(200, 220, 245)
		durLbl.Font = Enum.Font.Code
		durLbl.TextSize = 10
		durLbl.Parent = row

		local upBtn = makeButton("▲", row, Color3.fromRGB(58, 62, 74), UDim2.new(0.07, 0, 0, 20))
		upBtn.Position = UDim2.new(0.61, 0, 0.5, -10)
		upBtn.MouseButton1Click:Connect(function()
			if idx > 1 then
				pushUndo()
				timeline[idx], timeline[idx - 1] = timeline[idx - 1], timeline[idx]
				selectedFrameIdx = idx - 1
				refreshTimelineUI()
				refreshScrubber(0)
			end
		end)

		local dnBtn = makeButton("▼", row, Color3.fromRGB(58, 62, 74), UDim2.new(0.07, 0, 0, 20))
		dnBtn.Position = UDim2.new(0.69, 0, 0.5, -10)
		dnBtn.MouseButton1Click:Connect(function()
			if idx < #timeline then
				pushUndo()
				timeline[idx], timeline[idx + 1] = timeline[idx + 1], timeline[idx]
				selectedFrameIdx = idx + 1
				refreshTimelineUI()
				refreshScrubber(0)
			end
		end)

		-- Cycle VFX target: off -> R (แขนขวา) -> L (แขนซ้าย) -> T (ลำตัว) -> ALL (ทั้งตัว)
		local vfxMode = (f.vfx == true and "ALL") or (type(f.vfx) == "string" and f.vfx) or false
		local vfxText = vfxMode and ("⚡" .. vfxMode) or "off"
		local vfxCol = (vfxMode == "R" and Color3.fromRGB(225, 115, 35))
			or (vfxMode == "L" and Color3.fromRGB(55, 145, 225))
			or (vfxMode == "T" and Color3.fromRGB(165, 85, 210))
			or (vfxMode == "ALL" and Color3.fromRGB(215, 165, 35))
			or Color3.fromRGB(55, 59, 69)
		local vfxBtn = makeButton(vfxText, row, vfxCol, UDim2.new(0.11, 0, 0, 20))
		vfxBtn.Position = UDim2.new(0.77, 0, 0.5, -10)
		vfxBtn.TextSize = 9
		vfxBtn.MouseButton1Click:Connect(function()
			local cycle = {[false] = "R", R = "L", L = "T", T = "ALL", ALL = false}
			f.vfx = cycle[vfxMode] or false
			refreshTimelineUI()
			refreshScrubber(0)
		end)

		local delBtn = makeButton("X", row, Color3.fromRGB(175, 55, 55), UDim2.new(0.09, 0, 0, 20))
		delBtn.Position = UDim2.new(0.89, 0, 0.5, -10)
		delBtn.MouseButton1Click:Connect(function()
			pushUndo()
			table.remove(timeline, idx)
			if selectedFrameIdx and selectedFrameIdx > #timeline then
				selectedFrameIdx = #timeline > 0 and #timeline or nil
			end
			refreshTimelineUI()
			refreshJointEditor()
			refreshScrubber(0)
		end)
	end
	timelineBox.CanvasSize = UDim2.new(0, 0, 0, #timeline * 32 + 8)
end

-- 4. Playback & Bake Export
local playRow = Instance.new("Frame")
playRow.Size = UDim2.new(1, 0, 0, 32)
playRow.BackgroundTransparency = 1
playRow.LayoutOrder = 11
playRow.Parent = rootFrame
local prl = Instance.new("UIListLayout")
prl.FillDirection = Enum.FillDirection.Horizontal
prl.Padding = UDim.new(0, 5)
prl.Parent = playRow

playBtn = makeButton("▶ Play", playRow, Color3.fromRGB(45, 170, 95), UDim2.new(0.28, -3, 1, 0))
local playAllBtn = makeButton("🎬 ALL(1-9)", playRow, Color3.fromRGB(215, 115, 35), UDim2.new(0.30, -3, 1, 0))
local loopBtn = makeButton("Loop:OFF", playRow, Color3.fromRGB(62, 68, 82), UDim2.new(0.22, -3, 1, 0))
local clearBtn = makeButton("ล้าง", playRow, Color3.fromRGB(165, 60, 60), UDim2.new(0.20, -3, 1, 0))

playAllBtn.MouseButton1Click:Connect(function()
	if isPlaying then
		isPlaying = false
		playBtn.Text = "▶ Play"
		playAllBtn.Text = "🎬 ALL(1-9)"
		return
	end
	actors[activeActorIdx].rig = currentRig
	actors[activeActorIdx].timeline = timeline
	actors[activeActorIdx].modifier = activeModifier

	local activeList = {}
	for i = 1, 9 do
		local a = actors[i]
		if a.rig and a.rig.Parent and #a.timeline > 0 then
			table.insert(activeList, a)
		end
	end
	if #activeList == 0 then
		statusLbl.Text = "ยังไม่มี Actor ที่มีท่าเลย! กด +เสกตัว แล้วเลือกท่า"
		statusLbl.TextColor3 = Color3.fromRGB(255, 140, 100)
		return
	end

	isPlaying = true
	playAllBtn.Text = "■ Stop ALL"
	local remaining = #activeList
	for _, a in ipairs(activeList) do
		task.spawn(function()
			repeat
				local total = 0
				local vfxTimes = {}
				for _, step in ipairs(a.timeline) do
					total += math.max(0.01, step.duration)
					if step.vfx then table.insert(vfxTimes, total) end
				end
				local t = 0
				local nextVfx = 1
				while t < total and isPlaying do
					local dt = RunService.Heartbeat:Wait()
					t += dt
					applyPose(a.rig, sampleAnyTimelineAt(a.timeline, a.modifier, t))
					if a == actors[activeActorIdx] then applyCameraTrackAt(a.timeline, t) end
					if vfxTimes[nextVfx] and t >= vfxTimes[nextVfx] then
						triggerRigVFX(a.rig)
						nextVfx += 1
					end
				end
			until not loopPlayback or not isPlaying
			remaining -= 1
			if remaining <= 0 then
				isPlaying = false
				playAllBtn.Text = "🎬 ALL(1-9)"
			end
		end)
	end
end)

loopBtn.MouseButton1Click:Connect(function()
	loopPlayback = not loopPlayback
	loopBtn.Text = loopPlayback and "Loop: ON" or "Loop: OFF"
	loopBtn.BackgroundColor3 = loopPlayback and Color3.fromRGB(60, 130, 210) or Color3.fromRGB(62, 68, 82)
end)

clearBtn.MouseButton1Click:Connect(function()
	pushUndo()
	isPlaying = false
	timeline = {}
	selectedFrameIdx = nil
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
	if currentRig then resetRig(currentRig) end
end)

playBtn.MouseButton1Click:Connect(function()
	if isPlaying then
		isPlaying = false
		playBtn.Text = "▶ Play"
		return
	end
	if not currentRig or not currentRig.Parent then
		local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
		setRig(found or spawnActorRig(activeActorIdx))
	end
	if #timeline == 0 then
		statusLbl.Text = (currentLang == "EN") and "Add at least 1 pose first!" or "กรุณากดเลือกท่าอย่างน้อย 1 ท่าก่อน!"
		statusLbl.TextColor3 = Color3.fromRGB(255, 160, 90)
		return
	end
	isPlaying = true
	playBtn.Text = "■ Stop"
	task.spawn(function()
		repeat
			local total = getTotalDuration()
			local t = 0
			local nextVfxIdx = 1
			local vfxTimes = {}
			local acc = 0
			for _, step in ipairs(timeline) do
				acc += math.max(0.05, step.duration)
				if step.vfx then table.insert(vfxTimes, {t = acc, target = step.vfx}) end
			end
			while t < total and isPlaying do
				local dt = RunService.Heartbeat:Wait()
				t += dt
				applyPose(currentRig, sampleTimelineAt(t))
				applyCameraTrackAt(timeline, t)
				refreshScrubber(t / math.max(0.01, total), true)
				if vfxTimes[nextVfxIdx] and t >= vfxTimes[nextVfxIdx].t then
					triggerRigVFX(currentRig, vfxTimes[nextVfxIdx].target)
					nextVfxIdx += 1
				end
			end
		until not loopPlayback or not isPlaying
		isPlaying = false
		playBtn.Text = "▶ Play"
	end)
end)

-- 5. Safe Share Code (Pure JSON numbers — 100% Virus-Free & AI-Compatible!)
local lblShare = makeLabel("แชร์ท่า/คอมโบ (Safe Code ปลอดสคริปต์ 100%):", rootFrame, 24, 18, Color3.fromRGB(135, 230, 175))

local shareBox = Instance.new("TextBox")
shareBox.Size = UDim2.new(1, 0, 0, 48)
shareBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
shareBox.PlaceholderText = "วาง Safe Share Code ที่นี่ (กด Enter หรือกด 'นำเข้าจาก Code')..."
shareBox.Text = ""
shareBox.TextColor3 = Color3.fromRGB(180, 240, 195)
shareBox.Font = Enum.Font.Code
shareBox.TextSize = 10
shareBox.MultiLine = true
shareBox.TextWrapped = true
shareBox.ClipsDescendants = true
shareBox.TextXAlignment = Enum.TextXAlignment.Left
shareBox.TextYAlignment = Enum.TextYAlignment.Top
shareBox.ClearTextOnFocus = false
shareBox.LayoutOrder = 13
shareBox.Parent = rootFrame
local shc = Instance.new("UICorner")
shc.CornerRadius = UDim.new(0, 5)
shc.Parent = shareBox
addStroke(shareBox, Color3.fromRGB(55, 115, 95), 1)

local shareRow = Instance.new("Frame")
shareRow.Size = UDim2.new(1, 0, 0, 26)
shareRow.BackgroundTransparency = 1
shareRow.LayoutOrder = 14
shareRow.Parent = rootFrame
local shrl = Instance.new("UIListLayout")
shrl.FillDirection = Enum.FillDirection.Horizontal
shrl.Padding = UDim.new(0, 5)
shrl.Parent = shareRow

local genCodeBtn = makeButton("สร้าง Share Code", shareRow, Color3.fromRGB(50, 145, 115), UDim2.new(0.42, -3, 1, 0))
local loadCodeBtn = makeButton("นำเข้าจาก Code", shareRow, Color3.fromRGB(65, 120, 205), UDim2.new(0.42, -3, 1, 0))
local clearCodeBtn = makeButton("ล้าง", shareRow, Color3.fromRGB(85, 60, 65), UDim2.new(0.16, -2, 1, 0))

clearCodeBtn.MouseButton1Click:Connect(function()
	shareBox.Text = ""
end)

genCodeBtn.MouseButton1Click:Connect(function()
	if #timeline == 0 then
		statusLbl.Text = (currentLang == "EN") and "Add poses to timeline first!" or "กดเลือกท่าลง Timeline ก่อนสร้าง Code!"
		statusLbl.TextColor3 = Color3.fromRGB(255, 150, 90)
		return
	end
	local payload = {v = 3, mod = activeModifier, frames = {}}
	for _, f in ipairs(timeline) do
		local p = {}
		for _, info in ipairs(JOINT_INFO) do
			p[info.short] = cfToArray(f.poses[info.joint] or CFrame.identity)
		end
		table.insert(payload.frames, {n = f.name, d = f.duration, m = f.mood, v = f.vfx, p = p})
	end
	local jsonStr = HttpService:JSONEncode(payload)
	shareBox.Text = jsonStr
	print("[Craftsman Share Code] " .. jsonStr)
	task.defer(function()
		shareBox:CaptureFocus()
		shareBox.SelectionStart = 1
		shareBox.CursorPosition = #jsonStr + 1
	end)
	statusLbl.Text = (currentLang == "EN") and "Code Ready! Press Ctrl+C (also printed in Output)" or "สร้าง Code แล้ว! กด Ctrl+C (หรือก๊อปใน Output ได้เลย)"
	statusLbl.TextColor3 = Color3.fromRGB(120, 235, 160)
end)

loadCodeBtn.MouseButton1Click:Connect(function()
	local raw = shareBox.Text or ""
	-- Clean markdown backticks, prefix, or whitespace automatically!
	local startIdx = raw:find("{")
	local endIdx = raw:match(".*()}")
	if startIdx and endIdx and endIdx > startIdx then
		raw = raw:sub(startIdx, endIdx)
	end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if not ok or type(decoded) ~= "table" then
		statusLbl.Text = (currentLang == "EN") and "Invalid Code! Paste JSON starting with {" or "Code ไม่ถูกต้อง! ต้องวางข้อความที่ขึ้นต้นด้วย {"
		statusLbl.TextColor3 = Color3.fromRGB(255, 120, 120)
		return
	end
	-- Auto-detect Unified Skill Bundle (craftsman_bundle) OR Standalone Animation JSON!
	local isBundle = (decoded.format == "craftsman_bundle" or type(decoded.animation) == "table")
	local animData = isBundle and decoded.animation or decoded
	if type(animData) ~= "table" or type(animData.frames) ~= "table" then
		statusLbl.Text = (currentLang == "EN") and "Invalid Code! Missing animation frames." or "Code ไม่ถูกต้อง! ไม่พบข้อมูลท่าทาง (frames)"
		statusLbl.TextColor3 = Color3.fromRGB(255, 120, 120)
		return
	end
	if not currentRig or not currentRig.Parent then
		local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
		setRig(found or spawnActorRig(activeActorIdx))
	end
	pushUndo()
	timeline = {}
	local shortToJoint = {}
	for _, info in ipairs(JOINT_INFO) do shortToJoint[info.short] = info.joint end
	for _, rf in ipairs(animData.frames) do
		if type(rf) == "table" and type(rf.p) == "table" then
			local poses = {}
			for short, arr in pairs(rf.p) do
				local jName = shortToJoint[short]
				if jName then poses[jName] = arrayToCF(arr) end
			end
			local vfxVal = (rf.v == true and "ALL") or (type(rf.v) == "string" and rf.v) or false
			if vfxVal == "Right" then vfxVal = "R" elseif vfxVal == "Left" then vfxVal = "L" elseif vfxVal == "Torso" then vfxVal = "T" end
			table.insert(timeline, {
				name = tostring(rf.n or "Frame"):sub(1, 18),
				duration = math.clamp(tonumber(rf.d) or 0.22, 0.01, 3.0),
				mood = MOOD_BY_NAME[rf.m] and rf.m or "Smooth",
				vfx = vfxVal,
				poses = poses,
			})
			if #timeline >= 30 then break end
		end
	end
	if type(animData.mod) == "string" then
		activeModifier = animData.mod
		refreshModUI()
	end
	-- Auto-attach VFX slots if Unified Skill Bundle!
	local attachedLimbs = {}
	if isBundle and type(decoded.vfx) == "table" and currentRig then
		local vfxMap = decoded.vfx
		if type(vfxMap.layers) == "table" then
			vfxMap = {Slot_Right = {limb = "Right", scale = tonumber(vfxMap.scale) or 1.0, layers = vfxMap.layers}}
		end
		local slotCount = 0
		for sName, sData in pairs(vfxMap) do
			if slotCount < 6 and type(sData) == "table" and type(sData.layers) == "table" then
				local limbUsed = UnifiedVFXPlayer.attachSlotToRig(currentRig, sName, sData)
				if limbUsed then
					table.insert(attachedLimbs, limbUsed)
					slotCount += 1
				end
			end
		end
	end
	selectedFrameIdx = #timeline > 0 and 1 or nil
	if currentRig and selectedFrameIdx then applyPose(currentRig, timeline[1].poses) end
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
	if #attachedLimbs > 0 then
		local limbList = table.concat(attachedLimbs, ", ")
		statusLbl.Text = (currentLang == "EN")
			and string.format("✅ Loaded: %d Frames + %d VFX (%s)", #timeline, #attachedLimbs, limbList)
			or string.format("✅ โหลดสำเร็จ: ท่าทาง %d เฟรม + VFX %d จุด (%s)", #timeline, #attachedLimbs, limbList)
	else
		statusLbl.Text = string.format((currentLang == "EN") and "Imported %d frames! Hit ▶ Play" or "นำเข้าสำเร็จ %d เฟรม! กด ▶ Play ได้เลย", #timeline)
	end
	statusLbl.TextColor3 = Color3.fromRGB(120, 235, 160)
end)

-- Export Button (Bakes 30 FPS automatically if Math Modifier is active!)
local exportBtn = makeButton("Export KeyframeSequence (อบสูตร 30 FPS อัตโนมัติ)", rootFrame, Color3.fromRGB(220, 140, 35), UDim2.new(1, 0, 0, 32))
exportBtn.LayoutOrder = 15
exportBtn.MouseButton1Click:Connect(function()
	if #timeline == 0 then return end
	local folder = Workspace:FindFirstChild("ExportedAnimations") or Instance.new("Folder")
	folder.Name = "ExportedAnimations"
	folder.Parent = Workspace

	local exportR15 = isR15Rig(currentRig)
	local kfs = Instance.new("KeyframeSequence")
	kfs.Name = (exportR15 and "R15_CraftAnim_" or "R6_CraftAnim_") .. tostring(math.random(100, 999))
	kfs.Loop = loopPlayback
	kfs.Priority = Enum.AnimationPriority.Action

	local function buildKeyframe(timePos, name, poseTable, pStyle, pDir, hasVfx)
		local kf = Instance.new("Keyframe")
		kf.Name = name
		kf.Time = timePos
		if hasVfx then
			local mk = Instance.new("KeyframeMarker")
			mk.Name = "TriggerVFX"
			mk.Value = name
			mk.Parent = kf
		end
		local rootPose = Instance.new("Pose")
		rootPose.Name = "HumanoidRootPart"
		rootPose.CFrame = CFrame.identity
		rootPose.Parent = kf

		if exportR15 then
			local lower = Instance.new("Pose")
			lower.Name = "LowerTorso"
			lower.CFrame = r6OffsetToR15("RootJoint", poseTable["RootJoint"] or CFrame.identity)
			lower.EasingStyle = pStyle; lower.EasingDirection = pDir; lower.Parent = rootPose

			local upper = Instance.new("Pose")
			upper.Name = "UpperTorso"
			upper.CFrame = CFrame.identity
			upper.EasingStyle = pStyle; upper.EasingDirection = pDir; upper.Parent = lower

			local r15UpperMap = {
				{name = "Head", joint = "Neck"},
				{name = "RightUpperArm", joint = "Right Shoulder"},
				{name = "LeftUpperArm", joint = "Left Shoulder"},
			}
			for _, m in ipairs(r15UpperMap) do
				local p = Instance.new("Pose")
				p.Name = m.name
				p.CFrame = r6OffsetToR15(m.joint, poseTable[m.joint] or CFrame.identity)
				p.EasingStyle = pStyle; p.EasingDirection = pDir; p.Parent = upper
			end
			local r15LowerMap = {
				{name = "RightUpperLeg", joint = "Right Hip"},
				{name = "LeftUpperLeg", joint = "Left Hip"},
			}
			for _, m in ipairs(r15LowerMap) do
				local p = Instance.new("Pose")
				p.Name = m.name
				p.CFrame = r6OffsetToR15(m.joint, poseTable[m.joint] or CFrame.identity)
				p.EasingStyle = pStyle; p.EasingDirection = pDir; p.Parent = lower
			end
		else
			local torsoPose = Instance.new("Pose")
			torsoPose.Name = "Torso"
			torsoPose.CFrame = poseTable["RootJoint"] or CFrame.identity
			torsoPose.EasingStyle = pStyle
			torsoPose.EasingDirection = pDir
			torsoPose.Parent = rootPose

			for _, info in ipairs(JOINT_INFO) do
				if info.joint ~= "RootJoint" then
					local p = Instance.new("Pose")
					p.Name = info.part
					p.CFrame = poseTable[info.joint] or CFrame.identity
					p.EasingStyle = pStyle
					p.EasingDirection = pDir
					p.Parent = torsoPose
				end
			end
		end
		kf.Parent = kfs
	end

	if activeModifier ~= "None" then
		-- Bake at 30 FPS so Shock / Breathe / Spin work identically in-game!
		local total = getTotalDuration()
		local stepDt = 1 / 30
		local t = 0
		local idx = 1
		while t <= total + 0.001 do
			buildKeyframe(t, "Baked_" .. idx, sampleTimelineAt(t), Enum.PoseEasingStyle.Linear, Enum.PoseEasingDirection.Out, false)
			t += stepDt
			idx += 1
		end
	else
		local t = 0
		for _, step in ipairs(timeline) do
			local moodInfo = MOOD_BY_NAME[step.mood] or MOODS[1]
			buildKeyframe(t, step.name, step.poses, moodInfo.poseStyle, moodInfo.poseDir, step.vfx)
			t += step.duration
		end
	end

	kfs.Parent = folder
	Selection:Set({kfs})
	pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Export Animation") end)
	statusLbl.Text = (currentLang == "EN")
		and ("Exported " .. kfs.Name .. "! Right-click -> Save to Roblox")
		or ("Export สำเร็จ: " .. kfs.Name .. " (คลิกขวา -> Save to Roblox)")
	statusLbl.TextColor3 = Color3.fromRGB(115, 235, 150)
end)

-- ================= UNIFIED SKILL BUNDLE ACTIONS (JSON + Workspace + Starter Script) =================
local bundleActionRow = Instance.new("Frame")
do
	bundleActionRow.Size = UDim2.new(1, 0, 0, 30)
	bundleActionRow.BackgroundTransparency = 1
	bundleActionRow.LayoutOrder = 23
	bundleActionRow.Visible = false
	bundleActionRow.Parent = rootFrame
	local brl = Instance.new("UIListLayout", bundleActionRow)
	brl.FillDirection = Enum.FillDirection.Horizontal
	brl.Padding = UDim.new(0, 4)

	local expBundleJsonBtn = makeButton("📦 Export Skill JSON", bundleActionRow, Color3.fromRGB(135, 80, 195), UDim2.new(0.49, -2, 1, 0))
	local expSkillWsBtn = makeButton("📤 Export Skill+Script", bundleActionRow, Color3.fromRGB(45, 155, 115), UDim2.new(0.51, -2, 1, 0))

	expBundleJsonBtn.MouseButton1Click:Connect(function()
		if #timeline == 0 then
			statusLbl.Text = (currentLang == "EN") and "Add poses to timeline first!" or "กดเลือกท่าลง Timeline ก่อนนะครับ!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 150, 90)
			return
		end
		local framesOut = {}
		for _, f in ipairs(timeline) do
			local p = {}
			for _, info in ipairs(JOINT_INFO) do p[info.short] = cfToArray(f.poses[info.joint] or CFrame.identity) end
			table.insert(framesOut, {n = f.name, d = f.duration, m = f.mood, v = f.vfx, p = p})
		end
		local vfxSlots, vfxCount = UnifiedVFXPlayer.collectRigVFXSlots(currentRig)
		local bundle = {
			format = "craftsman_bundle",
			v = 1,
			name = "CraftsmanSkill_" .. tostring(math.random(10, 99)),
			animation = {mod = activeModifier, frames = framesOut},
			vfx = vfxSlots,
		}
		local jsonStr = HttpService:JSONEncode(bundle)
		shareBox.Text = jsonStr
		print("[Craftsman Unified Skill Bundle]\n" .. jsonStr)
		task.defer(function()
			shareBox:CaptureFocus()
			shareBox.SelectionStart = 1
			shareBox.CursorPosition = #jsonStr + 1
		end)
		statusLbl.Text = (currentLang == "EN")
			and string.format("📦 Bundle JSON Ready! (%d Frames + %d VFX Slots)", #framesOut, vfxCount)
			or string.format("📦 สร้าง Skill Bundle แล้ว! (%d เฟรม + %d VFX) กด Ctrl+C ได้เลย", #framesOut, vfxCount)
		statusLbl.TextColor3 = Color3.fromRGB(185, 145, 255)
	end)

	expSkillWsBtn.MouseButton1Click:Connect(function()
		if #timeline == 0 then
			statusLbl.Text = (currentLang == "EN") and "Add poses to timeline first!" or "กดเลือกท่าลง Timeline ก่อน Export!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 150, 90)
			return
		end
		local skillsRoot = Workspace:FindFirstChild("ExportedSkills") or Instance.new("Folder")
		skillsRoot.Name = "ExportedSkills"
		skillsRoot.Parent = Workspace

		local skillFolder = Instance.new("Folder")
		skillFolder.Name = "CraftsmanSkill_" .. tostring(math.random(100, 999))
		skillFolder.Parent = skillsRoot

		-- 1. Build KeyframeSequence inside skillFolder
		local exportR15 = isR15Rig(currentRig)
		local kfs = Instance.new("KeyframeSequence")
		kfs.Name = exportR15 and "SkillAnimation_R15" or "SkillAnimation_R6"
		kfs.Loop = false
		kfs.Priority = Enum.AnimationPriority.Action
		local t = 0
		for _, step in ipairs(timeline) do
			local moodInfo = MOOD_BY_NAME[step.mood] or MOODS[1]
			local kf = Instance.new("Keyframe"); kf.Name = step.name; kf.Time = t
			if step.vfx then
				local mk = Instance.new("KeyframeMarker"); mk.Name = "TriggerVFX"; mk.Value = tostring(step.vfx); mk.Parent = kf
			end
			local rootPose = Instance.new("Pose"); rootPose.Name = "HumanoidRootPart"; rootPose.CFrame = CFrame.identity; rootPose.Parent = kf
			if exportR15 then
				local lower = Instance.new("Pose"); lower.Name = "LowerTorso"; lower.CFrame = r6OffsetToR15("RootJoint", step.poses["RootJoint"] or CFrame.identity); lower.EasingStyle = moodInfo.poseStyle; lower.EasingDirection = moodInfo.poseDir; lower.Parent = rootPose
				local upper = Instance.new("Pose"); upper.Name = "UpperTorso"; upper.CFrame = CFrame.identity; upper.EasingStyle = moodInfo.poseStyle; upper.EasingDirection = moodInfo.poseDir; upper.Parent = lower
				for _, m in ipairs({{n="Head",j="Neck"},{n="RightUpperArm",j="Right Shoulder"},{n="LeftUpperArm",j="Left Shoulder"}}) do
					local p = Instance.new("Pose"); p.Name = m.n; p.CFrame = r6OffsetToR15(m.j, step.poses[m.j] or CFrame.identity); p.EasingStyle = moodInfo.poseStyle; p.EasingDirection = moodInfo.poseDir; p.Parent = upper
				end
				for _, m in ipairs({{n="RightUpperLeg",j="Right Hip"},{n="LeftUpperLeg",j="Left Hip"}}) do
					local p = Instance.new("Pose"); p.Name = m.n; p.CFrame = r6OffsetToR15(m.j, step.poses[m.j] or CFrame.identity); p.EasingStyle = moodInfo.poseStyle; p.EasingDirection = moodInfo.poseDir; p.Parent = lower
				end
			else
				local torso = Instance.new("Pose"); torso.Name = "Torso"; torso.CFrame = step.poses["RootJoint"] or CFrame.identity; torso.EasingStyle = moodInfo.poseStyle; torso.EasingDirection = moodInfo.poseDir; torso.Parent = rootPose
				for _, info in ipairs(JOINT_INFO) do
					if info.joint ~= "RootJoint" then
						local p = Instance.new("Pose"); p.Name = info.part; p.CFrame = step.poses[info.joint] or CFrame.identity; p.EasingStyle = moodInfo.poseStyle; p.EasingDirection = moodInfo.poseDir; p.Parent = torso
					end
				end
			end
			kf.Parent = kfs
			t += step.duration
		end
		kfs.Parent = skillFolder

		-- 2. Clone attached VFX_Impact slots from active rig into VFX_Slots folder
		local vfxFolder = Instance.new("Folder"); vfxFolder.Name = "VFX_Slots"; vfxFolder.Parent = skillFolder
		local copiedVfx = 0
		if currentRig then
			for _, partName in ipairs({"Right Arm", "RightHand", "Left Arm", "LeftHand", "Torso", "UpperTorso"}) do
				local p = currentRig:FindFirstChild(partName)
				local att = p and p:FindFirstChild("VFX_Impact")
				if att then
					local slotHolder = Instance.new("Part")
					slotHolder.Name = "VFX_" .. partName:gsub(" ", "")
					slotHolder.Size = Vector3.new(1, 1, 1); slotHolder.Anchored = true; slotHolder.CanCollide = false; slotHolder.Transparency = 1
					slotHolder.Parent = vfxFolder
					local attClone = att:Clone()
					attClone.Parent = slotHolder
					copiedVfx += 1
				end
			end
		end

		-- 3. Add Disabled Starter Script (Safe, copy-paste guide for beginners!)
		local starter = Instance.new("Script")
		starter.Name = "README_PlaySkill_Example"
		starter.Disabled = true
		starter.Source = [[-- Craftsman Suite: Runtime Skill Starter Script (Disabled by default)
-- วิธีใช้ในเกมจริง:
-- 1. คลิกขวาที่ SkillAnimation -> Save to Roblox เพื่อรับ Animation ID
-- 2. นำ Animation ID มาใส่แทน "rbxassetid://YOUR_ANIM_ID" ด้านล่าง
-- 3. ย้ายโค้ดนี้ไปใส่ใน LocalScript หรือ ServerScript ตอนผู้เล่นกดใช้สกิล!

local ANIMATION_ID = "rbxassetid://YOUR_ANIM_ID"

local function playCraftsmanSkill(character)
	local hum = character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return end

	local anim = Instance.new("Animation")
	anim.AnimationId = ANIMATION_ID
	local track = animator:LoadAnimation(anim)

	-- ยิง VFX อัตโนมัติตรงจังหวะ KeyframeMarker "TriggerVFX"
	track:GetMarkerReachedSignal("TriggerVFX"):Connect(function(limbTarget)
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				local cnt = tonumber(d:GetAttribute("EmitCount")) or 25
				local delayMs = tonumber(d:GetAttribute("DelayMs")) or 0
				if delayMs > 0 then
					task.delay(delayMs / 1000, function() if d and d.Parent then d:Emit(cnt) end end)
				else
					d:Emit(cnt)
				end
			end
		end
	end)

	track:Play()
end
]]
		starter.Parent = skillFolder

		Selection:Set({skillFolder})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Export Skill Bundle") end)
		statusLbl.Text = (currentLang == "EN")
			and string.format("📤 Exported %s (%d VFX + Starter Script)!", skillFolder.Name, copiedVfx)
			or string.format("📤 Export สกิล %s สำเร็จ! (%d VFX + สคริปต์ตัวอย่าง)", skillFolder.Name, copiedVfx)
		statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
	end)
end

-- ================= PRO MODE CONTAINER =================
local proContainer = Instance.new("Frame")
local savePoseBtn
local refreshCustomPosesUI
do
proContainer.Size = UDim2.new(1, 0, 0, 10)
proContainer.AutomaticSize = Enum.AutomaticSize.Y
proContainer.BackgroundTransparency = 1
proContainer.Visible = false
proContainer.LayoutOrder = 16
proContainer.Parent = rootFrame
local pcl = Instance.new("UIListLayout")
pcl.Padding = UDim.new(0, 7)
pcl.SortOrder = Enum.SortOrder.LayoutOrder
pcl.Parent = proContainer

-- Pro 1: 6-Joint Mask (Upper / Lower Body Mix!)
makeLabel("PRO 1: ผสมท่อนบน/ท่อนล่าง (6-Joint Mask):", proContainer, 1, 18, Color3.fromRGB(255, 195, 110))

local maskModeRow = Instance.new("Frame")
maskModeRow.Size = UDim2.new(1, 0, 0, 24)
maskModeRow.BackgroundTransparency = 1
maskModeRow.LayoutOrder = 2
maskModeRow.Parent = proContainer
local mmrl = Instance.new("UIListLayout")
mmrl.FillDirection = Enum.FillDirection.Horizontal
mmrl.Padding = UDim.new(0, 4)
mmrl.Parent = maskModeRow

local blendToggleBtn = makeButton("โหมดผสมทับเฟรม: OFF", maskModeRow, Color3.fromRGB(60, 64, 78), UDim2.new(0.46, -2, 1, 0))
local maskAllBtn = makeButton("All", maskModeRow, Color3.fromRGB(55, 100, 150), UDim2.new(0.16, -2, 1, 0))
local maskUpBtn = makeButton("ท่อนบน", maskModeRow, Color3.fromRGB(150, 95, 55), UDim2.new(0.19, -2, 1, 0))
local maskLowBtn = makeButton("ท่อนล่าง", maskModeRow, Color3.fromRGB(65, 130, 100), UDim2.new(0.19, -2, 1, 0))

local maskGrid = Instance.new("Frame")
maskGrid.Size = UDim2.new(1, 0, 0, 50)
maskGrid.BackgroundTransparency = 1
maskGrid.LayoutOrder = 3
maskGrid.Parent = proContainer
local mgl = Instance.new("UIGridLayout")
mgl.CellSize = UDim2.new(0.32, -2, 0, 22)
mgl.CellPadding = UDim2.new(0, 4, 0, 4)
mgl.Parent = maskGrid

local maskButtons = {}
local function refreshMaskUI()
	blendToggleBtn.Text = blendMode and "โหมดผสมทับเฟรม: ON" or "โหมดผสมทับเฟรม: OFF"
	blendToggleBtn.BackgroundColor3 = blendMode and Color3.fromRGB(210, 125, 40) or Color3.fromRGB(60, 64, 78)
	for _, info in ipairs(JOINT_INFO) do
		local on = jointMask[info.joint]
		maskButtons[info.joint].BackgroundColor3 = on and Color3.fromRGB(55, 145, 105) or Color3.fromRGB(45, 48, 58)
	end
end

blendToggleBtn.MouseButton1Click:Connect(function() blendMode = not blendMode; refreshMaskUI() end)
maskAllBtn.MouseButton1Click:Connect(function() for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = true end; refreshMaskUI() end)
maskUpBtn.MouseButton1Click:Connect(function() for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = (i.group == "Upper") end; blendMode = true; refreshMaskUI() end)
maskLowBtn.MouseButton1Click:Connect(function() for _, i in ipairs(JOINT_INFO) do jointMask[i.joint] = (i.group == "Lower") end; blendMode = true; refreshMaskUI() end)

for _, info in ipairs(JOINT_INFO) do
	local mb = makeButton("✓ " .. info.short, maskGrid, Color3.fromRGB(55, 145, 105))
	maskButtons[info.joint] = mb
	mb.MouseButton1Click:Connect(function()
		jointMask[info.joint] = not jointMask[info.joint]
		mb.Text = (jointMask[info.joint] and "✓ " or "✗ ") .. info.short
		refreshMaskUI()
	end)
end
refreshMaskUI()

-- Pro 2: 6-Joint Math Inspector
makeLabel("PRO 2: ตารางคณิตศาสตร์ 6 ข้อต่อ (Pos + Rot องศา):", proContainer, 4, 18, Color3.fromRGB(255, 195, 110))

local jointTabs = Instance.new("Frame")
jointTabs.Size = UDim2.new(1, 0, 0, 52)
jointTabs.BackgroundTransparency = 1
jointTabs.LayoutOrder = 5
jointTabs.Parent = proContainer
local jtl = Instance.new("UIGridLayout")
jtl.CellSize = UDim2.new(0.32, -2, 0, 23)
jtl.CellPadding = UDim2.new(0, 4, 0, 4)
jtl.Parent = jointTabs

local jointTabButtons = {}
for _, info in ipairs(JOINT_INFO) do
	local b = makeButton(info.label, jointTabs, Color3.fromRGB(48, 54, 68))
	jointTabButtons[info.joint] = b
	b.MouseButton1Click:Connect(function()
		selectedJointName = info.joint
		refreshJointEditor()
	end)
end

local mathBox = Instance.new("Frame")
mathBox.Size = UDim2.new(1, 0, 0, 70)
mathBox.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
mathBox.LayoutOrder = 6
mathBox.Parent = proContainer
local mbc = Instance.new("UICorner")
mbc.CornerRadius = UDim.new(0, 6)
mbc.Parent = mathBox

local fieldNames = {"X", "Y", "Z", "RX", "RY", "RZ"}
local fieldBoxes = {}
for i, fname in ipairs(fieldNames) do
	local col = (i - 1) % 3
	local rowIdx = math.floor((i - 1) / 3)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.10, 0, 0, 22)
	lbl.Position = UDim2.new(0.02 + col * 0.325, 0, 0, 8 + rowIdx * 30)
	lbl.BackgroundTransparency = 1
	lbl.Text = fname
	lbl.TextColor3 = Color3.fromRGB(180, 200, 230)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.Parent = mathBox

	local tb = Instance.new("TextBox")
	tb.Size = UDim2.new(0.20, 0, 0, 22)
	tb.Position = UDim2.new(0.12 + col * 0.325, 0, 0, 8 + rowIdx * 30)
	tb.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	tb.TextColor3 = Color3.new(1, 1, 1)
	tb.Font = Enum.Font.Code
	tb.TextSize = 11
	tb.Text = "0"
	tb.ClearTextOnFocus = false
	tb.Parent = mathBox
	local tbc = Instance.new("UICorner")
	tbc.CornerRadius = UDim.new(0, 4)
	tbc.Parent = tb
	fieldBoxes[fname] = tb
	tb.FocusLost:Connect(function()
		if not selectedFrameIdx or not timeline[selectedFrameIdx] then return end
		pushUndo()
		local x = tonumber(fieldBoxes.X.Text) or 0
		local y = tonumber(fieldBoxes.Y.Text) or 0
		local z = tonumber(fieldBoxes.Z.Text) or 0
		local rx = tonumber(fieldBoxes.RX.Text) or 0
		local ry = tonumber(fieldBoxes.RY.Text) or 0
		local rz = tonumber(fieldBoxes.RZ.Text) or 0
		local f = timeline[selectedFrameIdx]
		f.poses[selectedJointName] = CFrame.new(x, y, z) * deg(rx, ry, rz)
		-- Smart Follow: pulling one joint naturally pulls connected joints along!
		if smartFollow then
			if selectedJointName == "Right Shoulder" then
				f.poses["RootJoint"] = deg(rz * 0.12, 0, rz * 0.25)
				f.poses["Neck"] = deg(-rz * 0.08, 0, -rz * 0.20)
				f.poses["Left Shoulder"] = deg(0, 0, -rz * 0.30)
			elseif selectedJointName == "Left Shoulder" then
				f.poses["RootJoint"] = deg(-rz * 0.12, 0, rz * 0.25)
				f.poses["Neck"] = deg(rz * 0.08, 0, -rz * 0.20)
				f.poses["Right Shoulder"] = deg(0, 0, -rz * 0.30)
			elseif selectedJointName == "RootJoint" and z > 0.5 then
				f.poses["Right Hip"] = deg(0, 0, math.clamp(z * 12, 0, 55))
				f.poses["Left Hip"] = deg(0, 0, -math.clamp(z * 12, 0, 55))
			end
		end
		if currentRig then applyPose(currentRig, f.poses) end
		if pinsEnabled then refreshBodyPins() end
	end)
end

refreshJointEditor = function()
	for jName, btn in pairs(jointTabButtons) do
		btn.BackgroundColor3 = (jName == selectedJointName) and Color3.fromRGB(60, 130, 220) or Color3.fromRGB(48, 54, 68)
	end
	if pinsEnabled then refreshBodyPins() end
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then
		for _, fn in ipairs(fieldNames) do fieldBoxes[fn].Text = "0" end
		return
	end
	local cf = f.poses[selectedJointName] or CFrame.identity
	local pos = cf.Position
	local rx, ry, rz = cf:ToEulerAnglesXYZ()
	fieldBoxes.X.Text = string.format("%.2f", pos.X)
	fieldBoxes.Y.Text = string.format("%.2f", pos.Y)
	fieldBoxes.Z.Text = string.format("%.2f", pos.Z)
	fieldBoxes.RX.Text = string.format("%.0f", math.deg(rx))
	fieldBoxes.RY.Text = string.format("%.0f", math.deg(ry))
	fieldBoxes.RZ.Text = string.format("%.0f", math.deg(rz))
end

-- Pro 3: Save Custom Pose + My Collection + Import KeyframeSequence
local saveRow = Instance.new("Frame")
saveRow.Size = UDim2.new(1, 0, 0, 26)
saveRow.BackgroundTransparency = 1
saveRow.LayoutOrder = 7
saveRow.Parent = proContainer

local poseNameBox = Instance.new("TextBox")
poseNameBox.Size = UDim2.new(0.58, -4, 1, 0)
poseNameBox.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
poseNameBox.PlaceholderText = "ตั้งชื่อท่าเก็บเข้าคลัง..."
poseNameBox.Text = ""
poseNameBox.TextColor3 = Color3.new(1, 1, 1)
poseNameBox.Font = Enum.Font.Gotham
poseNameBox.TextSize = 11
poseNameBox.Parent = saveRow
local pnc = Instance.new("UICorner")
pnc.CornerRadius = UDim.new(0, 5)
pnc.Parent = poseNameBox

local customGrid = Instance.new("Frame")
customGrid.Size = UDim2.new(1, 0, 0, 26)
customGrid.AutomaticSize = Enum.AutomaticSize.Y
customGrid.BackgroundTransparency = 1
customGrid.LayoutOrder = 8
customGrid.Parent = proContainer
local cgl = Instance.new("UIGridLayout")
cgl.CellSize = UDim2.new(0.32, -3, 0, 24)
cgl.CellPadding = UDim2.new(0, 4, 0, 4)
cgl.Parent = customGrid

refreshCustomPosesUI = function()
	for _, c in ipairs(customGrid:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	local count = 0
	for name, pose in pairs(customPoses) do
		count += 1
		local b = makeButton("★ " .. name, customGrid, Color3.fromRGB(70, 95, 145))
		b.MouseButton1Click:Connect(function() addOrBlendPose(name, pose, 0.22, "Smooth", false) end)
	end
	if count == 0 then
		local b = makeButton("(คลังส่วนตัวว่าง)", customGrid, Color3.fromRGB(40, 44, 54))
		b.AutoButtonColor = false
	end
end

savePoseBtn = makeButton("★ Save ท่าถาวร", saveRow, Color3.fromRGB(80, 125, 205), UDim2.new(0.42, 0, 1, 0))
savePoseBtn.Position = UDim2.new(0.58, 0, 0, 0)
savePoseBtn.MouseButton1Click:Connect(function()
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	local name = poseNameBox.Text
	if name == "" then name = "Pose" .. tostring(math.random(10, 99)) end
	customPoses[name] = clonePose(f.poses)
	saveCustomPoses()
	poseNameBox.Text = ""
	refreshCustomPosesUI()
end)

local proToolsRow = Instance.new("Frame")
proToolsRow.Size = UDim2.new(1, 0, 0, 26)
proToolsRow.BackgroundTransparency = 1
proToolsRow.LayoutOrder = 9
proToolsRow.Parent = proContainer
local ptrl = Instance.new("UIListLayout")
ptrl.FillDirection = Enum.FillDirection.Horizontal
ptrl.Padding = UDim.new(0, 4)
ptrl.Parent = proToolsRow

local varyBtn = makeButton("สุ่ม ±12°", proToolsRow, Color3.fromRGB(130, 80, 195), UDim2.new(0.24, -3, 1, 0))
local mirrorBtn = makeButton("Mirror", proToolsRow, Color3.fromRGB(65, 140, 150), UDim2.new(0.22, -3, 1, 0))
local captureBtn = makeButton("ดูดจากหุ่น", proToolsRow, Color3.fromRGB(75, 90, 115), UDim2.new(0.24, -3, 1, 0))
local importKfsBtn = makeButton("Import KFS", proToolsRow, Color3.fromRGB(95, 80, 145), UDim2.new(0.30, -3, 1, 0))

varyBtn.MouseButton1Click:Connect(function()
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	pushUndo()
	for _, info in ipairs(JOINT_INFO) do
		if jointMask[info.joint] then
			local base = f.poses[info.joint] or CFrame.identity
			f.poses[info.joint] = base * deg(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
		end
	end
	if currentRig then applyPose(currentRig, f.poses) end
	refreshJointEditor()
end)

mirrorBtn.MouseButton1Click:Connect(function()
	local f = selectedFrameIdx and timeline[selectedFrameIdx]
	if not f then return end
	pushUndo()
	local rA, lA = f.poses["Right Shoulder"] or CFrame.identity, f.poses["Left Shoulder"] or CFrame.identity
	f.poses["Right Shoulder"], f.poses["Left Shoulder"] = lA:Inverse(), rA:Inverse()
	local rL, lL = f.poses["Right Hip"] or CFrame.identity, f.poses["Left Hip"] or CFrame.identity
	f.poses["Right Hip"], f.poses["Left Hip"] = lL:Inverse(), rL:Inverse()
	if currentRig then applyPose(currentRig, f.poses) end
	refreshJointEditor()
end)

captureBtn.MouseButton1Click:Connect(function()
	if not currentRig then return end
	local motors = getRigMotors(currentRig)
	local p = {}
	for _, info in ipairs(JOINT_INFO) do
		local m = motors[info.joint]
		if m then
			local baseC0 = m:GetAttribute("OrigC0") or m.C0
			p[info.joint] = baseC0:Inverse() * m.C0
		end
	end
	addOrBlendPose("Captured", p, 0.22, "Smooth", false)
end)

importKfsBtn.MouseButton1Click:Connect(function()
	local sel = Selection:Get()[1]
	if not sel or not sel:IsA("KeyframeSequence") then
		statusLbl.Text = "เลือก KeyframeSequence ใน Explorer ก่อน!"
		statusLbl.TextColor3 = Color3.fromRGB(255, 140, 100)
		return
	end
	pushUndo()
	local kfsList = sel:GetKeyframes()
	table.sort(kfsList, function(a, b) return a.Time < b.Time end)
	local partToJoint = {Torso = "RootJoint", Head = "Neck", ["Right Arm"] = "Right Shoulder", ["Left Arm"] = "Left Shoulder", ["Right Leg"] = "Right Hip", ["Left Leg"] = "Left Hip"}
	local prevT = 0
	for i, kf in ipairs(kfsList) do
		local p = {}
		for _, desc in ipairs(kf:GetDescendants()) do
			if desc:IsA("Pose") and partToJoint[desc.Name] then p[partToJoint[desc.Name]] = desc.CFrame end
		end
		local dur = (i == 1) and 0.15 or math.max(0.05, kf.Time - prevT)
		prevT = kf.Time
		table.insert(timeline, {name = kf.Name ~= "Keyframe" and kf.Name or ("KF" .. i), duration = dur, mood = "Smooth", vfx = kf:FindFirstChild("TriggerVFX") ~= nil, poses = p})
	end
	selectedFrameIdx = #timeline > 0 and 1 or nil
	refreshTimelineUI()
	refreshJointEditor()
	refreshScrubber(0)
	statusLbl.Text = "Import สำเร็จ " .. #kfsList .. " เฟรม!"
	statusLbl.TextColor3 = Color3.fromRGB(115, 235, 150)
end)
end

-- Easy / Pro Mode Toggle
modeBtn.MouseButton1Click:Connect(function()
	proMode = not proMode
	modeBtn.Text = proMode and "Pro" or "Easy"
	modeBtn.BackgroundColor3 = proMode and Color3.fromRGB(185, 105, 45) or Color3.fromRGB(45, 145, 110)
	if activeMainTab == "Poses" then msRow.Visible = proMode end
end)

-- Live Bilingual Switcher (TH <-> EN)
local CAT_EN = {
	Content = "Content", NPC = "NPC/Life", Combat = "Combat", Aerial = "Aerial",
	Funny = "Funny", Sports = "Sports", Jobs = "Jobs/Cook", Gym = "Gymnast", Dance = "Dance",
}
local CAT_TH = {
	Content = "คอนเทนต์", NPC = "NPC/ชีวิต", Combat = "รุก/รับ/ตาย", Aerial = "กระโดด/พุ่ง",
	Funny = "ฮา/เก๊ก", Sports = "กีฬา", Jobs = "ครัว/อาชีพ", Gym = "ยิมนาสติก", Dance = "ท่าเต้น",
}
local MOD_EN = {None = "Normal", Shock = "⚡Shock", Breathe = "🌊Float", Spin = "🌀Spin", Circle = "⭕Circle"}
local MOD_TH = {None = "ปกติ", Shock = "⚡ไฟช็อต", Breathe = "🌊หายใจ", Spin = "🌀ควง", Circle = "⭕วงกลม"}

local function applyLanguage(lang)
	currentLang = lang
	local isEN = (lang == "EN")
	langBtn.Text = isEN and "EN ✓" or "TH ✓"
	guideBtn.Text = isEN and "? Guide" or "? คู่มือ"
	guideText.Text = isEN and GUIDE_EN or GUIDE_TH
	selectRigBtn.Text = isEN and "Use Rig" or "ใช้Rig"
	spawnActorBtn.Text = isEN and "+Spawn" or "+เสกตัว"
	wardrobeToggleBtn.Text = isEN and "👗Outfit" or "👗แต่งตัว"
	cameraToggleBtn.Text = isEN and "🎥Cam" or "🎥กล้อง"
	randomComboBtn.Text = isEN and "🎲Rand" or "🎲สุ่ม"
	qFullBtn.Text = isEN and "Full" or "ทั้งตัว"
	qUpperBtn.Text = isEN and "Upper" or "ท่อนบน"
	qLowerBtn.Text = isEN and "Lower" or "ท่อนล่าง"
	pinsBtn.Text = isEN and "📍Pins" or "📍หมุด 3D"
	followBtn.Text = isEN and "🧲Follow" or "🧲ตามตัว"
	cutBtn.Text = isEN and "✂Cut" or "✂ตัด"
	copyBtn.Text = isEN and "📋Copy" or "📋ก๊อป"
	pasteBtn.Text = isEN and "📌Paste" or "📌วาง"
	splitBtn.Text = isEN and "⚡Split" or "⚡แบ่ง"
	matrixToggleBtn.Text = isEN and "📊Matrix" or "📊ตาราง"
	coachToggleBtn.Text = isEN and "🔍Coach" or "🔍วิเคราะห์"
	autoPolishBtn.Text = isEN and "✨ Auto-Polish Pose to Pro" or "✨ แก้ออโต้ให้ดูโปร (Auto-Polish Pose)"
	if refreshPoseCoach then refreshPoseCoach() end
	clearBtn.Text = isEN and "Clear" or "ล้าง"
	genCodeBtn.Text = isEN and "Generate Share Code" or "สร้าง Share Code"
	loadCodeBtn.Text = isEN and "Import from Code" or "นำเข้าจาก Code"
	exportBtn.Text = isEN and "Export KeyframeSequence (Auto 30 FPS Bake)" or "Export KeyframeSequence (อบสูตร 30 FPS อัตโนมัติ)"
	tlTitle.Text = isEN and "3. Timeline & Edit Tools:" or "3. ตารางคอมโบ & เครื่องมือตัดต่อ:"
	msInfoLbl.Text = isEN and "Fine Tune (ms):" or "ปรับละเอียด (ms):"
	savePoseBtn.Text = isEN and "★ Save Pose" or "★ Save ท่าถาวร"
	wearBtn.Text = isEN and "Wear" or "สวมชุด"
	barsBtn.Text = isEN and "🎬21:9" or "🎬แถบดำ"
	camABtn.Text = isEN and "Set Cam A" or "เซฟ Cam A"
	camBBtn.Text = isEN and "Set Cam B" or "เซฟ Cam B"
	panBtn.Text = isEN and "▶ Pan A→B" or "▶ แพน A→B"
	for name, btn in pairs(catButtons) do
		btn.Text = isEN and (CAT_EN[name] or name) or (CAT_TH[name] or name)
	end
	for name, btn in pairs(modButtons) do
		btn.Text = isEN and (MOD_EN[name] or name) or (MOD_TH[name] or name)
	end
end

langBtn.MouseButton1Click:Connect(function()
	applyLanguage(currentLang == "TH" and "EN" or "TH")
end)

-- Keyboard Shortcuts (when Plugin Widget is focused & not typing in a TextBox)
-- Also registers official Studio PluginActions (File -> Advanced -> Customize Shortcuts)
local function bindAction(id, title, desc, fn)
	pcall(function()
		local act = plugin:CreatePluginAction("Craftsman_" .. id, "Craftsman: " .. title, desc, "rbxassetid://4458901886", true)
		act.Triggered:Connect(fn)
	end)
end

local function doPlayToggle()
	playBtn.MouseButton1Click:Wait()
end

bindAction("ToggleWindow", "Toggle Studio Window", "Show/Hide Craftsman Director Studio", function()
	widget.Enabled = not widget.Enabled
end)
bindAction("PlayAll", "Play/Stop ALL Actors (1-9)", "Play all 9 actors simultaneously", function()
	for _, conn in ipairs(getconnections and {} or {}) do end
	-- trigger play all directly via shared state
	if isPlaying then
		isPlaying = false
		playBtn.Text = "▶ Play"
		playAllBtn.Text = "🎬 ALL(1-9)"
	else
		actors[activeActorIdx].rig = currentRig
		actors[activeActorIdx].timeline = timeline
		actors[activeActorIdx].modifier = activeModifier
		local activeList = {}
		for i = 1, 9 do
			local a = actors[i]
			if a.rig and a.rig.Parent and #a.timeline > 0 then table.insert(activeList, a) end
		end
		if #activeList == 0 then return end
		isPlaying = true
		playAllBtn.Text = "■ Stop ALL"
		local remaining = #activeList
		for _, a in ipairs(activeList) do
			task.spawn(function()
				repeat
					local total, vfxTimes = 0, {}
					for _, step in ipairs(a.timeline) do
						total += math.max(0.01, step.duration)
						if step.vfx then table.insert(vfxTimes, total) end
					end
					local t, nextVfx = 0, 1
					while t < total and isPlaying do
						t += RunService.Heartbeat:Wait()
						applyPose(a.rig, sampleAnyTimelineAt(a.timeline, a.modifier, t))
					if a == actors[activeActorIdx] then applyCameraTrackAt(a.timeline, t) end
						if vfxTimes[nextVfx] and t >= vfxTimes[nextVfx] then triggerRigVFX(a.rig); nextVfx += 1 end
					end
				until not loopPlayback or not isPlaying
				remaining -= 1
				if remaining <= 0 then isPlaying = false; playAllBtn.Text = "🎬 ALL(1-9)" end
			end)
		end
	end
end)
bindAction("ToggleCinema", "Toggle 21:9 Cinema Bars", "Toggle cinema letterbox bars", function()
	local on = toggleCinemaBars()
	barsBtn.BackgroundColor3 = on and Color3.fromRGB(215, 130, 35) or Color3.fromRGB(55, 60, 74)
end)
bindAction("TogglePins", "Toggle 3D Body Pins", "Show/Hide 3D joint pins", function()
	pinsEnabled = not pinsEnabled
	pinsBtn.BackgroundColor3 = pinsEnabled and Color3.fromRGB(220, 175, 40) or Color3.fromRGB(45, 50, 62)
	refreshBodyPins()
end)

local NUM_KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
}

rootFrame.InputBegan:Connect(function(inp, gp)
	if gp or UserInputService:GetFocusedTextBox() then return end
	if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local kc = inp.KeyCode
	local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)

	if NUM_KEYS[kc] and not ctrl then
		switchActorSlot(NUM_KEYS[kc])
	elseif kc == Enum.KeyCode.Space then
		if shift then
			-- Play/Stop ALL 1-9
			if isPlaying then
				isPlaying = false; playBtn.Text = "▶ Play"; playAllBtn.Text = "🎬 ALL(1-9)"
			else
				actors[activeActorIdx].rig = currentRig; actors[activeActorIdx].timeline = timeline; actors[activeActorIdx].modifier = activeModifier
				local activeList = {}
				for i = 1, 9 do local a = actors[i]; if a.rig and a.rig.Parent and #a.timeline > 0 then table.insert(activeList, a) end end
				if #activeList == 0 then return end
				isPlaying = true; playAllBtn.Text = "■ Stop ALL"
				local remaining = #activeList
				for _, a in ipairs(activeList) do
					task.spawn(function()
						repeat
							local total, vfxTimes = 0, {}
							for _, step in ipairs(a.timeline) do total += math.max(0.01, step.duration); if step.vfx then table.insert(vfxTimes, total) end end
							local t, nextVfx = 0, 1
							while t < total and isPlaying do
								t += RunService.Heartbeat:Wait()
								applyPose(a.rig, sampleAnyTimelineAt(a.timeline, a.modifier, t))
					if a == actors[activeActorIdx] then applyCameraTrackAt(a.timeline, t) end
								if vfxTimes[nextVfx] and t >= vfxTimes[nextVfx] then triggerRigVFX(a.rig); nextVfx += 1 end
							end
						until not loopPlayback or not isPlaying
						remaining -= 1
						if remaining <= 0 then isPlaying = false; playAllBtn.Text = "🎬 ALL(1-9)" end
					end)
				end
			end
		else
			-- Play/Stop Active Actor
			if isPlaying then
				isPlaying = false; playBtn.Text = "▶ Play"
			else
				if not currentRig or not currentRig.Parent then
					local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
					setRig(found or spawnActorRig(activeActorIdx))
				end
				if #timeline == 0 then return end
				isPlaying = true; playBtn.Text = "■ Stop"
				task.spawn(function()
					repeat
						local total, vfxTimes, acc = getTotalDuration(), {}, 0
						for _, step in ipairs(timeline) do acc += math.max(0.01, step.duration); if step.vfx then table.insert(vfxTimes, acc) end end
						local t, nextVfx = 0, 1
						while t < total and isPlaying do
							t += RunService.Heartbeat:Wait()
							applyPose(currentRig, sampleTimelineAt(t))
							refreshScrubber(t / math.max(0.01, total), true)
							if vfxTimes[nextVfx] and t >= vfxTimes[nextVfx] then triggerRigVFX(currentRig); nextVfx += 1 end
						end
					until not loopPlayback or not isPlaying
					isPlaying = false; playBtn.Text = "▶ Play"
				end)
			end
		end
	elseif ctrl and kc == Enum.KeyCode.Z then
		if #undoStack > 0 then
			timeline = table.remove(undoStack)
			selectedFrameIdx = #timeline > 0 and math.min(selectedFrameIdx or 1, #timeline) or nil
			if currentRig and selectedFrameIdx then applyPose(currentRig, timeline[selectedFrameIdx].poses) end
			refreshTimelineUI(); refreshJointEditor(); refreshScrubber(0)
		end
	elseif ctrl and kc == Enum.KeyCode.C then
		local f = selectedFrameIdx and timeline[selectedFrameIdx]
		if f then clipboardFrame = {name = f.name, duration = f.duration, mood = f.mood, vfx = f.vfx, poses = clonePose(f.poses)} end
	elseif ctrl and kc == Enum.KeyCode.X then
		local f = selectedFrameIdx and timeline[selectedFrameIdx]
		if f then
			pushUndo()
			clipboardFrame = {name = f.name, duration = f.duration, mood = f.mood, vfx = f.vfx, poses = clonePose(f.poses)}
			table.remove(timeline, selectedFrameIdx)
			selectedFrameIdx = #timeline > 0 and math.min(selectedFrameIdx, #timeline) or nil
			refreshTimelineUI(); refreshJointEditor(); refreshScrubber(0)
		end
	elseif ctrl and kc == Enum.KeyCode.V then
		if clipboardFrame then
			addOrBlendPose(clipboardFrame.name, clipboardFrame.poses, clipboardFrame.duration, clipboardFrame.mood, clipboardFrame.vfx)
		end
	elseif kc == Enum.KeyCode.Delete or kc == Enum.KeyCode.Backspace then
		if selectedFrameIdx and timeline[selectedFrameIdx] then
			pushUndo()
			table.remove(timeline, selectedFrameIdx)
			selectedFrameIdx = #timeline > 0 and math.min(selectedFrameIdx, #timeline) or nil
			refreshTimelineUI(); refreshJointEditor(); refreshScrubber(0)
		end
	elseif kc == Enum.KeyCode.Escape then
		if pinsEnabled then
			pinsEnabled = false
			pinsBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 62)
			clearBodyPins()
		end
	elseif kc == Enum.KeyCode.Left then nudgeSelectedFrame(-1, 0, 0)
	elseif kc == Enum.KeyCode.Right then nudgeSelectedFrame(1, 0, 0)
	elseif kc == Enum.KeyCode.Up then nudgeSelectedFrame(0, 0, 1)
	elseif kc == Enum.KeyCode.Down then nudgeSelectedFrame(0, 0, -1)
	end
end)

-- ================= v7.0 MASTER 4-TAB UX ROUTER =================
-- Pins Top Bar + Actor 1-9 + Play/ALL at the top, and separates all tools into 4 clean rooms!
brandLbl.Text = "🎬 CRAFTSMAN v8"
topBrandBar.LayoutOrder = 0
guidePanel.LayoutOrder = 1
headerRow.LayoutOrder = 2
castRow.LayoutOrder = 3
playRow.LayoutOrder = 4

local mainTabBar = Instance.new("Frame")
mainTabBar.Size = UDim2.new(1, 0, 0, 28)
mainTabBar.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
mainTabBar.LayoutOrder = 5
mainTabBar.Parent = rootFrame
Instance.new("UICorner", mainTabBar).CornerRadius = UDim.new(0, 6)
addStroke(mainTabBar, Color3.fromRGB(52, 62, 84), 1)
local mtbl = Instance.new("UIListLayout", mainTabBar)
mtbl.FillDirection = Enum.FillDirection.Horizontal
mtbl.Padding = UDim.new(0, 3)
local mtbp = Instance.new("UIPadding", mainTabBar)
mtbp.PaddingTop = UDim.new(0, 3); mtbp.PaddingBottom = UDim.new(0, 3); mtbp.PaddingLeft = UDim.new(0, 3); mtbp.PaddingRight = UDim.new(0, 3)

local MAIN_TABS = {
	{id = "Poses", th = "1.ท่าทาง", en = "1.Poses", color = Color3.fromRGB(50, 130, 210)},
	{id = "Cast", th = "2.ตัวละคร", en = "2.Cast", color = Color3.fromRGB(185, 85, 145)},
	{id = "Cam", th = "3.กล้อง/FX", en = "3.Cam/FX", color = Color3.fromRGB(45, 145, 175)},
	{id = "Pro", th = "4.โปร/แชร์", en = "4.Pro/Share", color = Color3.fromRGB(195, 120, 40)},
}
local activeMainTab = "Poses"
local mainTabBtns = {}

-- Clean LayoutOrders for all sections below mainTabBar
rigRow.LayoutOrder = 6
wardrobeFrame.LayoutOrder = 7
movePadRow.LayoutOrder = 8
camFrame.LayoutOrder = 9
lblPoses.LayoutOrder = 10
quickMixRow.LayoutOrder = 11
catRow.LayoutOrder = 12
presetGrid.LayoutOrder = 13
lblMods.LayoutOrder = 14
modRow.LayoutOrder = 15
tlHeader.LayoutOrder = 16
editToolsRow.LayoutOrder = 17
coachPanel.LayoutOrder = 18
matrixScroll.LayoutOrder = 19
timelineBox.LayoutOrder = 20
scrubFrame.LayoutOrder = 21
msRow.LayoutOrder = 22
lblShare.LayoutOrder = 24
shareBox.LayoutOrder = 25
shareRow.LayoutOrder = 26
exportBtn.LayoutOrder = 27
proContainer.LayoutOrder = 28

-- Save / Load Full 9-Actor Scene Project (Auto-persisted in plugin:SetSetting!)
local projectRow = Instance.new("Frame")
projectRow.Size = UDim2.new(1, 0, 0, 26)
projectRow.BackgroundTransparency = 1
projectRow.LayoutOrder = 23
projectRow.Parent = rootFrame
local prjrl = Instance.new("UIListLayout", projectRow); prjrl.FillDirection = Enum.FillDirection.Horizontal; prjrl.Padding = UDim.new(0, 5)

local saveProjBtn = makeButton("💾 เซฟโปรเจกต์ทั้งฉาก (1-9)", projectRow, Color3.fromRGB(48, 135, 195), UDim2.new(0.54, -3, 1, 0))
local loadProjBtn = makeButton("📂 โหลดฉากที่เซฟไว้", projectRow, Color3.fromRGB(70, 145, 110), UDim2.new(0.46, -2, 1, 0))

saveProjBtn.MouseButton1Click:Connect(function()
	actors[activeActorIdx].rig = currentRig
	actors[activeActorIdx].timeline = timeline
	actors[activeActorIdx].modifier = activeModifier
	local saved = {actors = {}}
	for i = 1, 9 do
		local a = actors[i]
		local framesOut = {}
		for _, f in ipairs(a.timeline) do
			local p = {}
			for _, info in ipairs(JOINT_INFO) do p[info.short] = cfToArray(f.poses[info.joint] or CFrame.identity) end
			table.insert(framesOut, {n = f.name, d = f.duration, m = f.mood, v = f.vfx, p = p})
		end
		saved.actors[tostring(i)] = {mod = a.modifier, scale = a.scale or 1, frames = framesOut}
	end
	pcall(function() plugin:SetSetting("Craftsman_SceneProject_v8", HttpService:JSONEncode(saved)) end)
	statusLbl.Text = (currentLang == "EN") and "Saved full 9-Actor Scene Project!" or "เซฟโปรเจกต์ทั้งฉาก (1-9 ตัว) เรียบร้อยแล้ว!"
	statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
end)

loadProjBtn.MouseButton1Click:Connect(function()
	local ok, data = pcall(function() return plugin:GetSetting("Craftsman_SceneProject_v8") end)
	if not ok or type(data) ~= "string" then
		statusLbl.Text = (currentLang == "EN") and "No saved scene project yet!" or "ยังไม่มีโปรเจกต์ฉากที่เซฟไว้!"
		statusLbl.TextColor3 = Color3.fromRGB(255, 150, 95)
		return
	end
	local ok2, decoded = pcall(function() return HttpService:JSONDecode(data) end)
	if not ok2 or type(decoded) ~= "table" or type(decoded.actors) ~= "table" then return end
	local shortToJoint = {}
	for _, info in ipairs(JOINT_INFO) do shortToJoint[info.short] = info.joint end
	local loadedCount = 0
	for i = 1, 9 do
		local sa = decoded.actors[tostring(i)]
		if sa and type(sa.frames) == "table" and #sa.frames > 0 then
			loadedCount += 1
			visibleActorsCount = math.max(visibleActorsCount, i)
			local tl = {}
			for _, rf in ipairs(sa.frames) do
				local poses = {}
				for short, arr in pairs(rf.p or {}) do
					if shortToJoint[short] then poses[shortToJoint[short]] = arrayToCF(arr) end
				end
				table.insert(tl, {name = rf.n or "Frame", baseName = rf.n or "Frame", duration = rf.d or 0.22, mood = rf.m or "Smooth", vfx = rf.v == true, poses = poses})
			end
			actors[i].timeline = tl
			actors[i].modifier = sa.mod or "None"
			actors[i].scale = sa.scale or 1
			if not actors[i].rig or not actors[i].rig.Parent then
				actors[i].rig = spawnActorRig(i)
			end
			pcall(function() actors[i].rig:ScaleTo(actors[i].scale) end)
		end
	end
	switchActorSlot(1)
	statusLbl.Text = string.format((currentLang == "EN") and "Loaded Scene (%d actors)!" or "โหลดโปรเจกต์ฉากสำเร็จ (%d ตัว)!", loadedCount)
	statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
end)

local function switchMainTab(tabId)
	activeMainTab = tabId
	for _, t in ipairs(MAIN_TABS) do
		local isSel = (t.id == tabId)
		mainTabBtns[t.id].BackgroundColor3 = isSel and t.color or Color3.fromRGB(34, 38, 48)
	end
	local isPoses = (tabId == "Poses")
	local isCast = (tabId == "Cast")
	local isCam = (tabId == "Cam")
	local isPro = (tabId == "Pro")

	-- Room 1: Poses & Timeline (Clean Easy Mode hides msRow!)
	lblPoses.Visible = isPoses
	quickMixRow.Visible = isPoses or isCam
	poseSearchBox.Visible = isPoses
	catRow.Visible = isPoses
	presetGrid.Visible = isPoses
	tlHeader.Visible = isPoses
	editToolsRow.Visible = isPoses
	timelineBox.Visible = isPoses
	scrubFrame.Visible = isPoses
	msRow.Visible = isPoses and proMode
	if not isPoses and not isPro then
		matrixScroll.Visible = false
	end

	-- Room 2: Cast, Wardrobe, Props & Spatial Move
	rigRow.Visible = isCast
	wardrobeFrame.Visible = isCast
	movePadRow.Visible = isCast

	-- Room 3: Camera Studio & Math FX
	camFrame.Visible = isCam
	lblMods.Visible = isCam
	modRow.Visible = isCam

	-- Room 4: Save Project, Pro Tools, Coach, Matrix, Share Code & Export
	projectRow.Visible = isPro
	lblShare.Visible = isPro
	shareBox.Visible = isPro
	shareRow.Visible = isPro
	exportBtn.Visible = isPro
	proContainer.Visible = isPro
	if isPro then
		coachPanel.Visible = true
		refreshPoseCoach()
	elseif not isPoses then
		coachPanel.Visible = false
	end
end

for _, t in ipairs(MAIN_TABS) do
	local tb = makeButton(t.th, mainTabBar, Color3.fromRGB(34, 38, 48), UDim2.new(0.25, -2, 1, 0))
	mainTabBtns[t.id] = tb
	tb.MouseButton1Click:Connect(function() switchMainTab(t.id) end)
end

-- Update language switcher to also translate the 4 main tabs!
local origLangConn = langBtn.MouseButton1Click:Connect(function()
	local isEN = (currentLang == "EN")
	for _, t in ipairs(MAIN_TABS) do
		mainTabBtns[t.id].Text = isEN and t.en or t.th
	end
end)

local rigManageRow = Instance.new("Frame")
local scannedRigsFrame = Instance.new("Frame")
do
	rigManageRow.Size = UDim2.new(1, 0, 0, 26)
	rigManageRow.BackgroundTransparency = 1
	rigManageRow.LayoutOrder = 6
	rigManageRow.Parent = rootFrame
	local rmrl = Instance.new("UIListLayout", rigManageRow); rmrl.FillDirection = Enum.FillDirection.Horizontal; rmrl.Padding = UDim.new(0, 4)

	local scanRigsBtn = makeButton("🔎 สแกนหุ่นในแมพ (เชื่อมทันที)", rigManageRow, Color3.fromRGB(50, 145, 185), UDim2.new(0.66, -3, 1, 0))
	local delActorBtn = makeButton("🗑️ ลบตัวนี้", rigManageRow, Color3.fromRGB(175, 55, 60), UDim2.new(0.34, -2, 1, 0))

	scannedRigsFrame.Size = UDim2.new(1, 0, 0, 28)
	scannedRigsFrame.AutomaticSize = Enum.AutomaticSize.Y
	scannedRigsFrame.BackgroundTransparency = 1
	scannedRigsFrame.Visible = false
	scannedRigsFrame.LayoutOrder = 6
	scannedRigsFrame.Parent = rootFrame
	local srgl = Instance.new("UIGridLayout", scannedRigsFrame)
	srgl.CellSize = UDim2.new(0.49, -2, 0, 24)
	srgl.CellPadding = UDim2.new(0, 4, 0, 4)

	scanRigsBtn.MouseButton1Click:Connect(function()
		for _, c in ipairs(scannedRigsFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		local foundCount = 0
		for _, m in ipairs(Workspace:GetDescendants()) do
			if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart") then
				foundCount += 1
				local tag = isR15Rig(m) and "[R15] " or "[R6] "
				local rb = makeButton(tag .. m.Name, scannedRigsFrame, Color3.fromRGB(52, 85, 130))
				rb.MouseButton1Click:Connect(function()
					setRig(m)
					Selection:Set({m})
					scannedRigsFrame.Visible = false
				end)
				if foundCount >= 12 then break end
			end
		end
		scannedRigsFrame.Visible = (foundCount > 0)
		if foundCount == 0 then
			statusLbl.Text = (currentLang == "EN") and "No R6/R15 Rigs found in Workspace!" or "ไม่พบหุ่น R6/R15 ในแมพ (กด +เสกตัว ได้เลย)"
			statusLbl.TextColor3 = Color3.fromRGB(255, 160, 95)
		else
			statusLbl.Text = string.format((currentLang == "EN") and "Found %d Rigs! Click one to connect" or "พบหุ่น %d ตัว! คลิกชื่อเพื่อเชื่อมทันที", foundCount)
			statusLbl.TextColor3 = Color3.fromRGB(115, 235, 160)
		end
	end)

	delActorBtn.MouseButton1Click:Connect(function()
		if currentRig and currentRig.Parent then
			pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Delete Actor") end)
			currentRig:Destroy()
		end
		currentRig = nil
		actors[activeActorIdx].rig = nil
		timeline = {}
		actors[activeActorIdx].timeline = timeline
		selectedFrameIdx = nil
		clearBodyPins()
		pinsEnabled = false
		refreshCastUI()
		if refreshTimelineUI then refreshTimelineUI() end
		if refreshScrubber then refreshScrubber(0) end
		statusLbl.Text = (currentLang == "EN") and ("Deleted Actor #" .. activeActorIdx) or ("ลบนักแสดงช่อง #" .. activeActorIdx .. " แล้ว!")
		statusLbl.TextColor3 = Color3.fromRGB(255, 150, 120)
	end)
end

-- Visual 2D Body Puppet + Safe Anatomical Randomizer
local puppetFrame = Instance.new("Frame")
do
	puppetFrame.Size = UDim2.new(1, 0, 0, 168)
	puppetFrame.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
	puppetFrame.LayoutOrder = 11
	puppetFrame.Visible = false
	puppetFrame.Parent = rootFrame
	Instance.new("UICorner", puppetFrame).CornerRadius = UDim.new(0, 6)
	addStroke(puppetFrame, Color3.fromRGB(65, 130, 210), 1)
	local pfp = Instance.new("UIPadding", puppetFrame); pfp.PaddingTop = UDim.new(0, 6); pfp.PaddingLeft = UDim.new(0, 6); pfp.PaddingRight = UDim.new(0, 6)

	local puppetTitle = Instance.new("TextLabel")
	puppetTitle.Size = UDim2.new(1, 0, 0, 16)
	puppetTitle.BackgroundTransparency = 1
	puppetTitle.Text = "🧍 หุ่น 2D จิ้มขยับง่ายๆ + สุ่มท่าล็อกไม่ทะลุตัว (ไม่ต้องใช้เมาส์ 3D!)"
	puppetTitle.TextColor3 = Color3.fromRGB(145, 210, 255)
	puppetTitle.Font = Enum.Font.GothamBold
	puppetTitle.TextSize = 10
	puppetTitle.TextXAlignment = Enum.TextXAlignment.Left
	puppetTitle.Parent = puppetFrame

	local bodyMap = Instance.new("Frame")
	bodyMap.Size = UDim2.new(0.46, -4, 0, 114)
	bodyMap.Position = UDim2.new(0, 0, 0, 20)
	bodyMap.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	bodyMap.Parent = puppetFrame
	Instance.new("UICorner", bodyMap).CornerRadius = UDim.new(0, 5)

	local puppetPartBtns = {}
	local puppetLayout = {
		{joint = "Neck", txt = "หัว", pos = UDim2.new(0.32, 0, 0.04, 0), sz = UDim2.new(0.36, 0, 0.22, 0)},
		{joint = "RootJoint", txt = "ลำตัว", pos = UDim2.new(0.30, 0, 0.30, 0), sz = UDim2.new(0.40, 0, 0.30, 0)},
		{joint = "Right Shoulder", txt = "แขนขวา", pos = UDim2.new(0.02, 0, 0.30, 0), sz = UDim2.new(0.26, 0, 0.30, 0)},
		{joint = "Left Shoulder", txt = "แขนซ้าย", pos = UDim2.new(0.72, 0, 0.30, 0), sz = UDim2.new(0.26, 0, 0.30, 0)},
		{joint = "Right Hip", txt = "ขาขวา", pos = UDim2.new(0.16, 0, 0.65, 0), sz = UDim2.new(0.32, 0, 0.30, 0)},
		{joint = "Left Hip", txt = "ขาซ้าย", pos = UDim2.new(0.52, 0, 0.65, 0), sz = UDim2.new(0.32, 0, 0.30, 0)},
	}

	local function refreshPuppetHighlight()
		for j, b in pairs(puppetPartBtns) do
			b.BackgroundColor3 = (j == selectedJointName) and Color3.fromRGB(235, 175, 40) or Color3.fromRGB(48, 56, 74)
			b.TextColor3 = (j == selectedJointName) and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
		end
	end

	for _, pl in ipairs(puppetLayout) do
		local pb = makeButton(pl.txt, bodyMap, Color3.fromRGB(48, 56, 74), pl.sz)
		pb.Position = pl.pos
		pb.TextSize = 9
		puppetPartBtns[pl.joint] = pb
		pb.MouseButton1Click:Connect(function()
			selectedJointName = pl.joint
			refreshPuppetHighlight()
			if refreshJointEditor then refreshJointEditor() end
		end)
	end
	refreshPuppetHighlight()

	local JOINT_LIMITS = {
		RootJoint = {rx = {-35, 45}, ry = {-25, 25}, rz = {-55, 55}},
		Neck = {rx = {-35, 35}, ry = {-25, 25}, rz = {-50, 50}},
		["Right Shoulder"] = {rx = {0, 85}, ry = {-35, 45}, rz = {-45, 155}},
		["Left Shoulder"] = {rx = {0, 85}, ry = {-45, 35}, rz = {-155, 45}},
		["Right Hip"] = {rx = {-45, 10}, ry = {-20, 20}, rz = {-45, 105}},
		["Left Hip"] = {rx = {-45, 10}, ry = {-20, 20}, rz = {-105, 45}},
	}

	local draftPuppetPose = clonePose(PRESET_POSES.Idle)

	local function nudgePuppetJoint(dRX, dRY, dRZ)
		if not currentRig or not currentRig.Parent then
			local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
			setRig(found or spawnActorRig(activeActorIdx))
		end
		local cf = draftPuppetPose[selectedJointName] or CFrame.identity
		local p = cf.Position
		local rx, ry, rz = cf:ToEulerAnglesXYZ()
		local lim = JOINT_LIMITS[selectedJointName] or {rx = {-90, 90}, ry = {-90, 90}, rz = {-90, 90}}
		local nrx = math.clamp(math.deg(rx) + dRX, lim.rx[1], lim.rx[2])
		local nry = math.clamp(math.deg(ry) + dRY, lim.ry[1], lim.ry[2])
		local nrz = math.clamp(math.deg(rz) + dRZ, lim.rz[1], lim.rz[2])
		draftPuppetPose[selectedJointName] = CFrame.new(p) * deg(nrx, nry, nrz)
		if currentRig then applyPose(currentRig, draftPuppetPose) end
	end

	local ctrlBox = Instance.new("Frame")
	ctrlBox.Size = UDim2.new(0.54, 0, 0, 114)
	ctrlBox.Position = UDim2.new(0.46, 0, 0, 20)
	ctrlBox.BackgroundTransparency = 1
	ctrlBox.Parent = puppetFrame
	local cbl = Instance.new("UIGridLayout", ctrlBox)
	cbl.CellSize = UDim2.new(0.49, -2, 0, 25)
	cbl.CellPadding = UDim2.new(0, 4, 0, 4)

	makeButton("⬆ ยก/งอ +20°", ctrlBox, Color3.fromRGB(52, 125, 195)).MouseButton1Click:Connect(function() nudgePuppetJoint(0, 0, 20) end)
	makeButton("⬇ ลด/งอ -20°", ctrlBox, Color3.fromRGB(52, 125, 195)).MouseButton1Click:Connect(function() nudgePuppetJoint(0, 0, -20) end)
	makeButton("◀ กาง/บิด +15°", ctrlBox, Color3.fromRGB(65, 135, 130)).MouseButton1Click:Connect(function() nudgePuppetJoint(15, 0, 0) end)
	makeButton("▶ หุบ/บิด -15°", ctrlBox, Color3.fromRGB(65, 135, 130)).MouseButton1Click:Connect(function() nudgePuppetJoint(-15, 0, 0) end)
	makeButton("↻ หมุน +15°", ctrlBox, Color3.fromRGB(115, 85, 175)).MouseButton1Click:Connect(function() nudgePuppetJoint(0, 15, 0) end)
	makeButton("↺ หมุน -15°", ctrlBox, Color3.fromRGB(115, 85, 175)).MouseButton1Click:Connect(function() nudgePuppetJoint(0, -15, 0) end)
	makeButton("🎲 สุ่มไม่ทะลุตัว", ctrlBox, Color3.fromRGB(175, 95, 185)).MouseButton1Click:Connect(function()
		if not currentRig or not currentRig.Parent then
			local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
			setRig(found or spawnActorRig(activeActorIdx))
		end
		for _, info in ipairs(JOINT_INFO) do
			local lim = JOINT_LIMITS[info.joint]
			local rx = math.random(lim.rx[1], lim.rx[2])
			local ry = math.random(lim.ry[1], lim.ry[2])
			local rz = math.random(lim.rz[1], lim.rz[2])
			local zOff = (info.joint == "RootJoint") and (math.random(-3, 5) / 10) or 0
			draftPuppetPose[info.joint] = CFrame.new(0, 0, zOff) * deg(rx, ry, rz)
		end
		if currentRig then applyPose(currentRig, draftPuppetPose) end
	end)
	makeButton("Reset หุ่น", ctrlBox, Color3.fromRGB(130, 62, 65)).MouseButton1Click:Connect(function()
		draftPuppetPose = clonePose(PRESET_POSES.Idle)
		if currentRig then applyPose(currentRig, draftPuppetPose) end
	end)

	local sendPuppetBtn = makeButton("➕ ส่งท่านี้ขึ้น Timeline ทันที (ไม่ชอบกด ↩ Undo)", puppetFrame, Color3.fromRGB(45, 165, 100), UDim2.new(1, 0, 0, 24))
	sendPuppetBtn.Position = UDim2.new(0, 0, 1, -28)
	sendPuppetBtn.MouseButton1Click:Connect(function()
		local oldBlend = blendMode
		blendMode = false
		addOrBlendPose("Puppet", draftPuppetPose, 0.22, "Smooth", false)
		blendMode = oldBlend
	end)
end

-- Unlimited Permanent Combo Library (Save multi-frame combos by name & reuse/chain forever!)
local comboLibFrame = Instance.new("Frame")
do
	comboLibFrame.Size = UDim2.new(1, 0, 0, 82)
	comboLibFrame.AutomaticSize = Enum.AutomaticSize.Y
	comboLibFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	comboLibFrame.LayoutOrder = 23
	comboLibFrame.Visible = false
	comboLibFrame.Parent = rootFrame
	Instance.new("UICorner", comboLibFrame).CornerRadius = UDim.new(0, 6)
	addStroke(comboLibFrame, Color3.fromRGB(70, 155, 130), 1)
	local clp = Instance.new("UIPadding", comboLibFrame); clp.PaddingTop = UDim.new(0, 6); clp.PaddingBottom = UDim.new(0, 6); clp.PaddingLeft = UDim.new(0, 6); clp.PaddingRight = UDim.new(0, 6)
	local cll = Instance.new("UIListLayout", comboLibFrame); cll.Padding = UDim.new(0, 5)

	local clTitle = Instance.new("TextLabel")
	clTitle.Size = UDim2.new(1, 0, 0, 16); clTitle.BackgroundTransparency = 1
	clTitle.Text = "📚 คลังคอมโบส่วนตัว (เซฟเก็บไว้หลายชุด & กดต่อยอดได้เลย!):"
	clTitle.TextColor3 = Color3.fromRGB(130, 235, 190); clTitle.Font = Enum.Font.GothamBold; clTitle.TextSize = 10; clTitle.TextXAlignment = Enum.TextXAlignment.Left
	clTitle.Parent = comboLibFrame

	local clInputRow = Instance.new("Frame")
	clInputRow.Size = UDim2.new(1, 0, 0, 24); clInputRow.BackgroundTransparency = 1; clInputRow.Parent = comboLibFrame
	local clNameBox = Instance.new("TextBox")
	clNameBox.Size = UDim2.new(0.56, -4, 1, 0); clNameBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	clNameBox.PlaceholderText = "ตั้งชื่อคอมโบ (เช่น DashSlash)..."; clNameBox.Text = ""; clNameBox.TextColor3 = Color3.new(1, 1, 1); clNameBox.Font = Enum.Font.Gotham; clNameBox.TextSize = 10; clNameBox.Parent = clInputRow
	Instance.new("UICorner", clNameBox).CornerRadius = UDim.new(0, 4)

	local saveComboBtn = makeButton("💾 Save คอมโบนี้", clInputRow, Color3.fromRGB(45, 155, 115), UDim2.new(0.44, 0, 1, 0))
	saveComboBtn.Position = UDim2.new(0.56, 0, 0, 0)

	local clGrid = Instance.new("Frame")
	clGrid.Size = UDim2.new(1, 0, 0, 26); clGrid.AutomaticSize = Enum.AutomaticSize.Y; clGrid.BackgroundTransparency = 1; clGrid.Parent = comboLibFrame
	local clgl = Instance.new("UIGridLayout", clGrid); clgl.CellSize = UDim2.new(0.49, -2, 0, 24); clgl.CellPadding = UDim2.new(0, 4, 0, 4)

	local savedCombos = {}
	local function loadSavedCombos()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_ComboLibrary_v1") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then savedCombos = dec end
		end
	end
	local function persistSavedCombos()
		pcall(function() plugin:SetSetting("Craftsman_ComboLibrary_v1", HttpService:JSONEncode(savedCombos)) end)
	end

	local function refreshComboLibUI()
		for _, c in ipairs(clGrid:GetChildren()) do
			if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end
		end
		local count = 0
		for cName, cData in pairs(savedCombos) do
			count += 1
			local cell = Instance.new("Frame")
			cell.BackgroundTransparency = 1
			cell.Parent = clGrid

			local loadB = makeButton(string.format("🎬 %s (%dF)", cName, #(cData.frames or {})), cell, Color3.fromRGB(55, 95, 145), UDim2.new(0.80, -2, 1, 0))
			loadB.TextTruncate = Enum.TextTruncate.AtEnd
			loadB.MouseButton1Click:Connect(function()
				if not currentRig or not currentRig.Parent then
					local found = Workspace:FindFirstChild("R6_TestRig") or Workspace:FindFirstChild("Actor_" .. activeActorIdx)
					setRig(found or spawnActorRig(activeActorIdx))
				end
				pushUndo()
				local shortToJoint = {}
				for _, info in ipairs(JOINT_INFO) do shortToJoint[info.short] = info.joint end
				for _, rf in ipairs(cData.frames or {}) do
					local poses = {}
					for short, arr in pairs(rf.p or {}) do
						if shortToJoint[short] then poses[shortToJoint[short]] = arrayToCF(arr) end
					end
					table.insert(timeline, {
						name = tostring(rf.n or "Frame"):sub(1, 18),
						baseName = tostring(rf.n or "Frame"):sub(1, 18),
						duration = math.clamp(tonumber(rf.d) or 0.22, 0.01, 3.0),
						mood = MOOD_BY_NAME[rf.m] and rf.m or "Smooth",
						vfx = (rf.v == true and "ALL") or (type(rf.v) == "string" and rf.v) or false,
						poses = poses,
					})
				end
				if type(cData.mod) == "string" and cData.mod ~= "None" then
					activeModifier = cData.mod
					refreshModUI()
				end
				selectedFrameIdx = #timeline
				if currentRig and selectedFrameIdx and timeline[selectedFrameIdx] then
					applyPose(currentRig, timeline[selectedFrameIdx].poses)
				end
				refreshTimelineUI(); refreshJointEditor(); refreshScrubber(0)
				statusLbl.Text = "ต่อคอมโบ '" .. cName .. "' ลง Timeline แล้ว!"
				statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
			end)

			local delB = makeButton("X", cell, Color3.fromRGB(165, 55, 55), UDim2.new(0.20, 0, 1, 0))
			delB.Position = UDim2.new(0.80, 0, 0, 0)
			delB.MouseButton1Click:Connect(function()
				savedCombos[cName] = nil
				persistSavedCombos()
				refreshComboLibUI()
			end)
		end
		if count == 0 then
			local emptyB = makeButton("(ยังไม่มีคอมโบที่เซฟ)", clGrid, Color3.fromRGB(38, 42, 52))
			emptyB.AutoButtonColor = false
		end
	end

	saveComboBtn.MouseButton1Click:Connect(function()
		if #timeline == 0 then
			statusLbl.Text = "ยังไม่มีเฟรมใน Timeline ให้เซฟ!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 150, 95)
			return
		end
		local cName = clNameBox.Text
		if cName == "" then cName = "Combo_" .. tostring(math.random(10, 99)) end
		local framesOut = {}
		for _, f in ipairs(timeline) do
			local p = {}
			for _, info in ipairs(JOINT_INFO) do p[info.short] = cfToArray(f.poses[info.joint] or CFrame.identity) end
			table.insert(framesOut, {n = f.name, d = f.duration, m = f.mood, v = f.vfx, p = p})
		end
		savedCombos[cName] = {mod = activeModifier, frames = framesOut}
		persistSavedCombos()
		clNameBox.Text = ""
		refreshComboLibUI()
		statusLbl.Text = "เซฟคอมโบ '" .. cName .. "' เข้าคลังถาวรแล้ว!"
		statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
	end)

	loadSavedCombos()
	refreshComboLibUI()
end

-- Prominent Hero Export Button + 2-Line Upload Guide at Top of Tab 4!
brandLbl.Text = "🎬 CRAFTSMAN v1.0"
exportBtn.Size = UDim2.new(1, 0, 0, 38)
exportBtn.BackgroundColor3 = Color3.fromRGB(230, 145, 30)
exportBtn.TextSize = 12
exportBtn.LayoutOrder = 22

local exportTipLbl = Instance.new("TextLabel")
exportTipLbl.Size = UDim2.new(1, 0, 0, 26)
exportTipLbl.BackgroundTransparency = 1
exportTipLbl.Text = "📤 Export แล้ว -> คลิกขวาใน Workspace.ExportedAnimations -> Save to Roblox เพื่อรับ Animation ID!"
exportTipLbl.TextColor3 = Color3.fromRGB(215, 225, 240)
exportTipLbl.Font = Enum.Font.Gotham
exportTipLbl.TextSize = 10
exportTipLbl.TextWrapped = true
exportTipLbl.TextXAlignment = Enum.TextXAlignment.Left
exportTipLbl.LayoutOrder = 22
exportTipLbl.Visible = false
exportTipLbl.Parent = rootFrame

local function syncEasyProButtons()
	matrixToggleBtn.Visible = proMode
	coachToggleBtn.Visible = proMode
	if activeMainTab == "Poses" then msRow.Visible = proMode end
end

modeBtn.MouseButton1Click:Connect(syncEasyProButtons)

puppetFrame.LayoutOrder = 11
local puppetOpen = false
puppetToggleBtn.MouseButton1Click:Connect(function()
	puppetOpen = not puppetOpen
	puppetFrame.Visible = puppetOpen
	puppetToggleBtn.BackgroundColor3 = puppetOpen and Color3.fromRGB(210, 125, 40) or Color3.fromRGB(70, 95, 165)
end)

local origSwitch = switchMainTab
switchMainTab = function(tabId)
	origSwitch(tabId)
	exportTipLbl.Visible = (tabId == "Pro")
	bundleActionRow.Visible = (tabId == "Pro")
	comboLibFrame.Visible = (tabId == "Pro")
	rigManageRow.Visible = (tabId == "Cast")
	if tabId ~= "Cast" then scannedRigsFrame.Visible = false end
	puppetFrame.Visible = (tabId == "Poses" and puppetOpen)
	syncEasyProButtons()
end

langBtn.MouseButton1Click:Connect(function()
	local isEN = (currentLang == "EN")
	puppetToggleBtn.Text = isEN and "🧍2D Rig" or "🧍หุ่น2D"
	exportTipLbl.Text = isEN
		and "📤 After Export -> Right-click in Workspace.ExportedAnimations -> Save to Roblox to get your Animation ID!"
		or "📤 Export แล้ว -> คลิกขวาใน Workspace.ExportedAnimations -> Save to Roblox เพื่อรับ Animation ID!"
end)

applyLanguage("TH")
switchMainTab("Poses")
syncEasyProButtons()
refreshCustomPosesUI()
refreshJointEditor()
refreshScrubber(0)
