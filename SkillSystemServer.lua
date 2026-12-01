--!strict
-- SkillSystemServer: validates player skill casts, applies real damage,
-- knockback, exported VFX_Slots + TriggerVFX timing, SFX_JSON, Locomotion/AnchorDir,
-- XSheetJSON timeline playback, and Boss AI.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local SkillConfig = require(ReplicatedStorage:WaitForChild("SkillConfig"))
local remotes = ReplicatedStorage:WaitForChild("SkillRemotes")
local CastSkillRemote = remotes:WaitForChild("CastSkill")
local CastResultRemote = remotes:WaitForChild("CastResult")
local PlaySkillVFXRemote = remotes:FindFirstChild("PlaySkillVFX")
if not PlaySkillVFXRemote then
	local re = Instance.new("RemoteEvent")
	re.Name = "PlaySkillVFX"
	re.Parent = remotes
	PlaySkillVFXRemote = re
end

local skillFolders = workspace:FindFirstChild("ExportedSkills_R15")

-- Animation registry: turns local KeyframeSequences into playable Animations
-- (temporary Studio IDs - publish animations as assets for live games)
local animationCache: {[string]: {anim: Animation, priority: Enum.AnimationPriority}} = {}
local function getServerAnimation(skillId: string): (Animation?, Enum.AnimationPriority?)
	local cached = animationCache[skillId]
	if cached then
		return cached.anim, cached.priority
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

-- Client renders authentic CraftsmanVFX_JSON 3D VFX + SFX_JSON locally (< 0.2 KB/cast!)
local function broadcastSkillVFX(character: Model, skillId: string)
	if PlaySkillVFXRemote and PlaySkillVFXRemote:IsA("RemoteEvent") then
		PlaySkillVFXRemote:FireAllClients(character, skillId)
	end
end

-- Locomotion lock for skills exported with Locomotion = "Lock"
local function applyLocomotionLock(humanoid: Humanoid, duration: number)
	local origWalk = humanoid.WalkSpeed
	local origJump = humanoid.JumpPower
	if origWalk <= 0 then return end
	humanoid.WalkSpeed = 2
	humanoid.JumpPower = 0
	task.delay(math.clamp(duration, 0.2, 2.5), function()
		if humanoid and humanoid.Parent and humanoid.Health > 0 then
			humanoid.WalkSpeed = origWalk
			humanoid.JumpPower = origJump
		end
	end)
end

local function findHumanoidTargets(casterChar: Model, bossIsCaster: boolean)
	local targets = {}
	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model ~= casterChar then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local isPlayerChar = Players:GetPlayerFromCharacter(model) ~= nil
				-- boss skills hit players; player skills hit the boss / dummies / NPCs
				if bossIsCaster == isPlayerChar then
					table.insert(targets, {model = model, humanoid = humanoid})
				end
			end
		end
	end
	return targets
end

local function executeSkillHit(casterChar: Model, skill: SkillConfig.SkillEntry, bossIsCaster: boolean, dmgScale: number?)
	local rootPart = casterChar:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") then return end

	-- Respect AnchorDir from plugin metadata: Front projects hitbox forward
	local origin = rootPart.Position
	if skill.anchorDir == "Front" then
		origin = rootPart.Position + rootPart.CFrame.LookVector * math.min(skill.radius * 0.35, 10)
	end

	local baseDmg = bossIsCaster and (skill.bossDmg or 30) or skill.dmg
	local damage = math.max(1, math.floor(baseDmg * (dmgScale or 1)))
	local knockbackScale = bossIsCaster and 0.5 or 1

	for _, target in ipairs(findHumanoidTargets(casterChar, bossIsCaster)) do
		local targetRoot = target.model:FindFirstChild("HumanoidRootPart")
		local pivotOk, pivot = pcall(function() return target.model:GetPivot() end)
		local targetPos = (targetRoot and targetRoot:IsA("BasePart") and targetRoot.Position) or (pivotOk and pivot.Position)
		if targetPos then
			local delta = targetPos - origin
			local flat = Vector3.new(delta.X, 0, delta.Z)
			if flat.Magnitude < 1 then
				flat = rootPart.CFrame.LookVector
			end
			local distance = delta.Magnitude
			if distance <= skill.radius + 3 then
				target.humanoid:TakeDamage(damage)
				local direction = (skill.kb < 0) and -flat.Unit or flat.Unit
				local speed = math.clamp(math.abs(skill.kb) * 0.55 * knockbackScale, 10, 90)
				if targetRoot and targetRoot:IsA("BasePart") then
					targetRoot.AssemblyLinearVelocity = direction * speed + Vector3.new(0, 22, 0)
				end
			end
		end
	end
end

-- Play an exported craftsman_xsheet folder (XSheetJSON timeline)
local function executeXSheetSkill(casterChar: Model, skill: SkillConfig.SkillEntry, bossIsCaster: boolean)
	if not skillFolders then return end
	local folder = skillFolders:FindFirstChild(skill.id)
	if not folder then return end
	local jsonVal = folder:FindFirstChild("XSheetJSON")
	if not jsonVal or not jsonVal:IsA("StringValue") then return end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(jsonVal.Value)
	end)
	if not ok or typeof(data) ~= "table" or typeof(data.timeline) ~= "table" then return end

	local hitCount = 0
	for _, ev in ipairs(data.timeline) do
		if typeof(ev) == "table" and typeof(ev.vfx) == "table" and (tonumber(ev.vfx[1]) or 0) > 0 then
			hitCount += 1
		end
	end
	local perHitScale = 1 / math.max(hitCount, 1)

	for _, ev in ipairs(data.timeline) do
		if typeof(ev) == "table" and typeof(ev.t) == "number" then
			local hasVfx = typeof(ev.vfx) == "table" and (tonumber(ev.vfx[1]) or 0) > 0
			if hasVfx then
				task.delay(ev.t, function()
					local hum = casterChar and casterChar:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then
						executeSkillHit(casterChar, skill, bossIsCaster, perHitScale)
					end
				end)
			end
		end
	end
end

-- ===== Player skill casting =====
local cooldowns: {[Player]: {[string]: number}} = {}

CastSkillRemote.OnServerEvent:Connect(function(player: Player, skillId: unknown)
	if typeof(skillId) ~= "string" then return end
	local skill = SkillConfig.ByID[skillId]
	if not skill then
		SkillConfig.Reload()
		skill = SkillConfig.ByID[skillId]
	end
	if not skill then return end

	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	-- cooldown check
	local playerCooldowns = cooldowns[player]
	if not playerCooldowns then
		playerCooldowns = {}
		cooldowns[player] = playerCooldowns
	end
	local lastUse = playerCooldowns[skillId]
	if lastUse and os.clock() - lastUse < skill.cd then return end

	-- MP check
	local mp = player:GetAttribute("MP")
	if typeof(mp) ~= "number" or mp < skill.mp then return end

	playerCooldowns[skillId] = os.clock()
	player:SetAttribute("MP", mp - skill.mp)
	CastResultRemote:FireClient(player, true, skillId)

	if skill.locomotion == "Lock" then
		applyLocomotionLock(humanoid, math.min(skill.windup + 0.35, skill.duration))
	end

	broadcastSkillVFX(character, skillId)

	if skill.kind == "XSheet" then
		executeXSheetSkill(character, skill, false)
	else
		task.delay(skill.windup, function()
			local currentChar = player.Character
			local currentHumanoid = currentChar and currentChar:FindFirstChildOfClass("Humanoid")
			if currentChar and currentHumanoid and currentHumanoid.Health > 0 then
				executeSkillHit(currentChar, skill, false, 1)
			end
		end)
	end
end)

-- ===== Player setup: HP / MP =====
local function setupPlayer(player: Player)
	player:SetAttribute("MaxMP", SkillConfig.MaxMP)
	player:SetAttribute("MP", SkillConfig.MaxMP)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.MaxHealth = SkillConfig.PlayerMaxHP
			humanoid.Health = SkillConfig.PlayerMaxHP
		end
	end)
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	cooldowns[player] = nil
end)

-- MP regeneration
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local mp = player:GetAttribute("MP")
			if typeof(mp) == "number" then
				player:SetAttribute("MP", math.min(SkillConfig.MaxMP, mp + SkillConfig.MPRegen))
			end
		end
	end
end)

-- ===== Boss AI =====
local boss = workspace:FindFirstChild("BossDummy_R15")

local function getBossHumanoid(): Humanoid?
	if not boss then return nil end
	return boss:FindFirstChildOfClass("Humanoid")
end

local function nearestPlayerCharacter(): Model?
	local bossRoot = boss and boss:FindFirstChild("HumanoidRootPart")
	if not bossRoot or not bossRoot:IsA("BasePart") then return nil end
	local best: Model?, bestDistance = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
			local distance = (root.Position - bossRoot.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = character, distance
			end
		end
	end
	return best
end

if boss and boss:IsA("Model") then
	local bossHumanoid = getBossHumanoid()
	local bossRootInit = boss:FindFirstChild("HumanoidRootPart")
	local bossSpawnCFrame = (bossRootInit and bossRootInit:IsA("BasePart")) and bossRootInit.CFrame or CFrame.new(-32, 31, -37)
	if bossHumanoid then
		bossHumanoid.MaxHealth = SkillConfig.BossMaxHP
		bossHumanoid.Health = SkillConfig.BossMaxHP
		bossHumanoid.WalkSpeed = 18
		boss:SetAttribute("IsBoss", true)

		-- respawn the boss in place after death
		bossHumanoid.Died:Connect(function()
			task.wait(8)
			if boss and boss.Parent then
				local humanoid = getBossHumanoid()
				if humanoid then
					humanoid.MaxHealth = SkillConfig.BossMaxHP
					humanoid.Health = SkillConfig.BossMaxHP
					local root = boss:FindFirstChild("HumanoidRootPart")
					if root then
						boss:PivotTo(bossSpawnCFrame)
					end
				end
			end
		end)
	end

	-- chase loop
	task.spawn(function()
		while true do
			task.wait(0.25)
			local humanoid = getBossHumanoid()
			if humanoid and humanoid.Health > 0 then
				local target = nearestPlayerCharacter()
				local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
				local bossRoot = boss:FindFirstChild("HumanoidRootPart")
				if targetRoot and targetRoot:IsA("BasePart") and bossRoot and bossRoot:IsA("BasePart") then
					local distance = (targetRoot.Position - bossRoot.Position).Magnitude
					if distance > 7 then
						humanoid:MoveTo(targetRoot.Position)
					end
				end
			end
		end
	end)

	-- random skill loop
	task.spawn(function()
		while true do
			task.wait(math.random(35, 55) / 10)
			if #SkillConfig.BossSkills == 0 then continue end
			local humanoid = getBossHumanoid()
			local bossRoot = boss:FindFirstChild("HumanoidRootPart")
			if humanoid and bossRoot and bossRoot:IsA("BasePart") and humanoid.Health > 0 then
				local target = nearestPlayerCharacter()
				local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
				if targetRoot and targetRoot:IsA("BasePart") and (targetRoot.Position - bossRoot.Position).Magnitude <= 70 then
					local skill = SkillConfig.BossSkills[math.random(#SkillConfig.BossSkills)]
					local animation, animPriority = getServerAnimation(skill.id)
					if animation then
						local animator = humanoid:FindFirstChildOfClass("Animator")
						if not animator then
							animator = Instance.new("Animator")
							animator.Parent = humanoid
						end
						local ok = pcall(function()
							local track = animator:LoadAnimation(animation)
							track.Priority = animPriority or Enum.AnimationPriority.Action
							track:Play()
						end)
						if not ok then
							warn("[SkillServer] failed to play boss animation for " .. skill.id)
						end
					end
					broadcastSkillVFX(boss, skill.id)
					task.delay(skill.windup, function()
						local currentHumanoid = getBossHumanoid()
						if currentHumanoid and currentHumanoid.Health > 0 then
							executeSkillHit(boss, skill, true, 1)
						end
					end)
				end
			end
		end
	end)
end

print("[SkillSystemServer] ready - loaded " .. tostring(#SkillConfig.Skills) .. " R15 skills")
