--!strict
-- SkillClient: handles Z/X/C skill keys (and clicking HUD buttons), E to cycle skill pages,
-- plays the player's own R15 skill animation preserving plugin Priority + cast sound, and updates the HUD.

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer

local SkillConfig = require(ReplicatedStorage:WaitForChild("SkillConfig"))
local CraftsmanVFXRenderer = require(ReplicatedStorage:WaitForChild("CraftsmanVFXRenderer"))
local remotes = ReplicatedStorage:WaitForChild("SkillRemotes")
local CastSkillRemote = remotes:WaitForChild("CastSkill")
local CastResultRemote = remotes:WaitForChild("CastResult")
local PlaySkillVFXRemote = remotes:WaitForChild("PlaySkillVFX") :: RemoteEvent

local skillFolders = workspace:FindFirstChild("ExportedSkills_R15")

-- Register KeyframeSequences locally so the player's own R15 animations play with original Priority
local animationCache: {[string]: {anim: Animation, priority: Enum.AnimationPriority}} = {}
local function getClientAnimation(skillId: string): (Animation?, Enum.AnimationPriority?)
	local cached = animationCache[skillId]
	if cached then
		return cached.anim, cached.priority
	end
	if not skillFolders then
		skillFolders = workspace:FindFirstChild("ExportedSkills_R15")
	end
	if not skillFolders then return nil, nil end
	local folder = skillFolders:FindFirstChild(skillId)
	if not folder then return nil, nil end
	local keyframeSequence = folder:FindFirstChild("SkillAnimation_R15")
	if not keyframeSequence or not keyframeSequence:IsA("KeyframeSequence") then return nil, nil end
	local ok, result = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(keyframeSequence)
	end)
	if not ok or typeof(result) ~= "string" then return nil, nil end
	local animation = Instance.new("Animation")
	animation.AnimationId = result
	local entry = {anim = animation, priority = keyframeSequence.Priority}
	animationCache[skillId] = entry
	return entry.anim, entry.priority
end

local function playCastSound()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local sound = Instance.new("Sound")
		sound.SoundId = SkillConfig.Sounds.Cast
		sound.Volume = 0.7
		sound.Parent = root
		sound:Play()
		Debris:AddItem(sound, 3)
	end
end

-- ===== Skill pages: Z/X/C hold 3 skills, E cycles to the next page =====
local pageCount = math.max(1, math.ceil(#SkillConfig.Skills / 3))
local page = 1
local cooldowns: {[string]: number} = {} -- skillId -> os.clock() expiry

local playerGui = player:WaitForChild("PlayerGui")
local hud = playerGui:WaitForChild("UI_ProAnimeHUD")
local skillDock = hud:WaitForChild("SkillDock")
local buttons = {
	[Enum.KeyCode.Z] = skillDock:WaitForChild("BtnZ") :: TextButton,
	[Enum.KeyCode.X] = skillDock:WaitForChild("BtnX") :: TextButton,
	[Enum.KeyCode.C] = skillDock:WaitForChild("BtnC") :: TextButton,
}
local slotKeys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C}

local function skillsOnPage(pageIndex: number)
	local skills = {}
	local offset = (pageIndex - 1) * 3
	for i = 1, 3 do
		local skill = SkillConfig.Skills[offset + i]
		if skill then table.insert(skills, skill) end
	end
	return skills
end

local function refreshSkillButtons()
	local skills = skillsOnPage(page)
	for i, keyCode in ipairs(slotKeys) do
		local button = buttons[keyCode]
		local keyName = keyCode.Name
		local skill = skills[i]
		if skill then
			button.Text = keyName .. "\n" .. skill.name
			button.TextScaled = true
		else
			button.Text = keyName
			button.TextScaled = true
		end
	end
end

local function castSkill(skill: SkillConfig.SkillEntry?)
	if not skill then return end
	local now = os.clock()
	local expiry = cooldowns[skill.id]
	if expiry and now < expiry then return end
	local mp = player:GetAttribute("MP")
	if typeof(mp) ~= "number" or mp < skill.mp then return end
	-- optimistic local cooldown; the server re-validates
	cooldowns[skill.id] = now + skill.cd
	CastSkillRemote:FireServer(skill.id)
end

-- Support clicking HUD buttons directly
for slotIndex, keyCode in ipairs(slotKeys) do
	local button = buttons[keyCode]
	button.MouseButton1Click:Connect(function()
		local skills = skillsOnPage(page)
		castSkill(skills[slotIndex])
	end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	local keyCode = input.KeyCode
	if keyCode == Enum.KeyCode.E then
		page = (page % pageCount) + 1
		refreshSkillButtons()
	elseif buttons[keyCode] then
		local skills = skillsOnPage(page)
		local slotIndex = table.find(slotKeys, keyCode)
		if slotIndex then
			castSkill(skills[slotIndex])
		end
	end
end)

-- Server accepted the cast: play R15 animation (preserving plugin Priority) + cast sound
CastResultRemote.OnClientEvent:Connect(function(success: boolean, skillId: string)
	if not success then return end
	local skill = SkillConfig.ByID[skillId]
	if not skill then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return end

	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		warn("[SkillClient] Character RigType is not R15 (" .. tostring(humanoid.RigType) .. ") - R15 animations require an R15 avatar.")
	end

	if skill.kind ~= "XSheet" then
		local animation, animPriority = getClientAnimation(skillId)
		if animation then
			local animator = humanoid:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = humanoid
			end
			pcall(function()
				local track = animator:LoadAnimation(animation)
				track.Priority = animPriority or Enum.AnimationPriority.Action
				track:Play()
			end)
		end
	end
	playCastSound()
end)

-- Render authentic CraftsmanVFX_JSON 3D Anime VFX on every cast (player + boss)
PlaySkillVFXRemote.OnClientEvent:Connect(function(casterChar: Instance, skillId: string)
	if casterChar and casterChar:IsA("Model") and typeof(skillId) == "string" then
		CraftsmanVFXRenderer.PlaySkill(casterChar, skillId, casterChar == player.Character)
	end
end)

-- ===== HUD updates: HP / MP / cooldowns / boss bar =====
local statusCard = hud:WaitForChild("StatusCard")
local hpFill = statusCard:WaitForChild("HPBg"):WaitForChild("HPFill")
local hpTxt = statusCard:WaitForChild("HPBg"):WaitForChild("HPTxt")
local mpFill = statusCard:WaitForChild("MPBg"):WaitForChild("MPFill")
local mpTxt = statusCard:WaitForChild("MPBg"):WaitForChild("MPTxt")
local bossBar = hud:WaitForChild("BossBar")
local bossName = bossBar:WaitForChild("BossName")
local bossHPFill = bossBar:WaitForChild("BossHPBg"):WaitForChild("BossHP")

bossName.Text = "HYPER KNOB BOSS"

refreshSkillButtons()

local function getHumanoid(): Humanoid?
	local character = player.Character
	if not character then return nil end
	return character:FindFirstChildOfClass("Humanoid")
end

local function findBossHumanoid(): Humanoid?
	local boss = workspace:FindFirstChild("BossDummy_R15")
	if not boss then return nil end
	return boss:FindFirstChildOfClass("Humanoid")
end

local function formatNumber(value: number): string
	return string.format("%d", math.max(0, math.floor(value + 0.5)))
end

task.spawn(function()
	while true do
		task.wait(0.1)
		-- player HP
		local humanoid = getHumanoid()
		if humanoid then
			local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
			hpFill.Size = UDim2.new(ratio, 0, 1, 0)
			hpTxt.Text = "HP " .. formatNumber(humanoid.Health) .. "/" .. formatNumber(humanoid.MaxHealth)
		end
		-- player MP
		local mp = player:GetAttribute("MP")
		local maxMP = player:GetAttribute("MaxMP") or SkillConfig.MaxMP
		if typeof(mp) == "number" then
			local ratio = math.clamp(mp / math.max(maxMP, 1), 0, 1)
			mpFill.Size = UDim2.new(ratio, 0, 1, 0)
			mpTxt.Text = "MP " .. formatNumber(mp) .. "/" .. formatNumber(maxMP)
		end
		-- skill cooldowns on buttons
		local skills = skillsOnPage(page)
		local now = os.clock()
		for i, keyCode in ipairs(slotKeys) do
			local skill = skills[i]
			local button = buttons[keyCode]
			if skill then
				local remaining = (cooldowns[skill.id] or 0) - now
				if remaining > 0 then
					button.Text = string.format("%.1fs", remaining)
					button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
				else
					button.Text = keyCode.Name .. "\n" .. skill.name
					button.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
				end
			else
				button.Text = keyCode.Name
				button.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
			end
		end
		-- boss HP bar
		local bossHumanoid = findBossHumanoid()
		if bossHumanoid then
			local ratio = math.clamp(bossHumanoid.Health / math.max(bossHumanoid.MaxHealth, 1), 0, 1)
			bossHPFill.Size = UDim2.new(ratio, 0, 1, 0)
		end
	end
end)

print("[SkillClient] ready - " .. tostring(#SkillConfig.Skills) .. " skills loaded (" .. tostring(pageCount) .. " pages) | Z/X/C cast, E cycles pages")
