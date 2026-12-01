--!strict
-- SkillConfig: auto-loads R15 skills exported by Craftsman Skill Studio v4 (R15 Edition)
-- Reads folders, Attributes, KeyframeMarkers (TriggerVFX), and XSheetJSON directly from
-- Workspace.ExportedSkills_R15 so any newly exported JSON skill works automatically!

local HttpService = game:GetService("HttpService")

local SkillConfig = {}

SkillConfig.MaxMP = 100
SkillConfig.MPRegen = 5 -- MP per second
SkillConfig.PlayerMaxHP = 200
SkillConfig.BossMaxHP = 5000

SkillConfig.Sounds = {
	Cast = "rbxassetid://93989620006639",       -- magic spell cast
	Slash = "rbxassetid://7118966167",          -- sword slash (small radius hits)
	Explosion = "rbxassetid://138533090376585", -- explosion (big radius hits)
}

-- Broken sound IDs hardcoded in older plugin exports -> map to working fallbacks
SkillConfig.SoundFallbacks = {
	["rbxassetid://9114221580"] = SkillConfig.Sounds.Explosion,
	["rbxassetid://9114221735"] = SkillConfig.Sounds.Slash,
}

local PALETTE = {
	Color3.fromRGB(0, 170, 255),
	Color3.fromRGB(255, 200, 0),
	Color3.fromRGB(255, 0, 200),
	Color3.fromRGB(0, 255, 120),
	Color3.fromRGB(255, 120, 0),
	Color3.fromRGB(170, 0, 255),
}

export type TriggerEvent = {
	time: number,
	target: string, -- "L", "R", "T", "LL", "RL", "ALL"
}

export type SkillEntry = {
	id: string,
	name: string,
	kind: string, -- "R15" | "XSheet"
	dmg: number,
	radius: number,
	kb: number,
	mp: number,
	cd: number,
	windup: number,
	duration: number,
	lifecycle: string,
	locomotion: string,
	boneMask: string,
	anchorDir: string,
	triggers: {TriggerEvent},
	hitSound: string,
	color: Color3,
	bossDmg: number?,
}

local function makeDisplayName(folderName: string, kind: string): string
	if kind == "XSheet" then
		local short = folderName:gsub("_XSheet_%d+$", ""):gsub("^XSheet_", "")
		short = short:gsub("_", " ")
		if #short > 18 then
			short = string.sub(short, 1, 18)
		end
		return "XS: " .. short
	end
	if string.find(folderName, "DUALARM") then
		return "Twin Strike"
	elseif string.find(folderName, "HANDL") then
		return "Left Palm"
	elseif string.find(folderName, "HANDR") then
		return "Right Palm"
	elseif string.find(folderName, "LEGL") then
		return "Left Kick"
	elseif string.find(folderName, "LEGR") then
		return "Right Kick"
	elseif string.find(folderName, "TORSO") then
		return "Spin Burst"
	end
	local clean = folderName:gsub("^HyperKnob_R15_", ""):gsub("^HyperKnob_R6_", ""):gsub("_%d+$", "")
	if #clean > 16 then
		clean = string.sub(clean, 1, 16)
	end
	return clean
end

local function extractTriggersAndDuration(folder: Instance): ({TriggerEvent}, number, number)
	local triggers: {TriggerEvent} = {}
	local duration = 1.0
	local firstImpact: number? = nil

	local ks = folder:FindFirstChild("SkillAnimation_R15")
	if ks and ks:IsA("KeyframeSequence") then
		local maxTime = 0
		for _, kf in ipairs(ks:GetKeyframes()) do
			if kf.Time > maxTime then
				maxTime = kf.Time
			end
			for _, marker in ipairs(kf:GetMarkers()) do
				if marker.Name == "TriggerVFX" and marker.Value ~= "" and marker.Value ~= "false" then
					table.insert(triggers, {
						time = kf.Time,
						target = marker.Value,
					})
					-- Ignore t=0 pre-glow when choosing main combat impact time
					if kf.Time > 0.05 and (not firstImpact or kf.Time < firstImpact) then
						firstImpact = kf.Time
					end
				end
			end
		end
		if maxTime > 0 then
			duration = maxTime
		end
		table.sort(triggers, function(a, b)
			return a.time < b.time
		end)
	end

	local windup = firstImpact or math.min(0.4, duration * 0.45)
	return triggers, windup, duration
end

local function buildSkillFromFolder(folder: Instance, index: number, nameCounts: {[string]: number}): SkillEntry?
	local formatAttr = folder:GetAttribute("Format")
	local hasAnim = folder:FindFirstChild("SkillAnimation_R15") ~= nil
	local xsheetVal = folder:FindFirstChild("XSheetJSON")

	local kind: string
	if formatAttr == "craftsman_xsheet" or (not hasAnim and xsheetVal and xsheetVal:IsA("StringValue")) then
		kind = "XSheet"
	elseif hasAnim then
		kind = "R15"
	else
		return nil
	end

	local dmg = tonumber(folder:GetAttribute("CombatDamage")) or (kind == "XSheet" and 120 or 80)
	local radius = tonumber(folder:GetAttribute("CombatRadius")) or (kind == "XSheet" and 32 or 26)
	local kb = tonumber(folder:GetAttribute("CombatKnockback")) or 85
	local lifecycle = tostring(folder:GetAttribute("Lifecycle") or "Instant")
	local locomotion = tostring(folder:GetAttribute("Locomotion") or "FreeWalk")
	local boneMask = tostring(folder:GetAttribute("BoneMask") or "FullBody")
	local anchorDir = tostring(folder:GetAttribute("AnchorDir") or "Front")

	local triggers: {TriggerEvent} = {}
	local windup = 0.4
	local duration = 1.2

	if kind == "R15" then
		triggers, windup, duration = extractTriggersAndDuration(folder)
	elseif xsheetVal and xsheetVal:IsA("StringValue") then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(xsheetVal.Value)
		end)
		if ok and typeof(decoded) == "table" and typeof(decoded.timeline) == "table" then
			local maxT = 0
			for _, ev in ipairs(decoded.timeline) do
				if typeof(ev) == "table" and typeof(ev.t) == "number" then
					if ev.t > maxT then
						maxT = ev.t
					end
					if typeof(ev.vfx) == "table" and (tonumber(ev.vfx[1]) or 0) > 0 then
						table.insert(triggers, {time = ev.t, target = "ALL"})
					end
				end
			end
			duration = math.max(maxT + 0.3, 1.0)
			windup = (#triggers > 0) and triggers[1].time or 0.3
		end
	end

	local mp, cd
	if dmg < 100 then
		mp, cd = 15, 4
	elseif dmg < 150 then
		mp, cd = 25, 6
	elseif dmg < 200 then
		mp, cd = 35, 8
	else
		mp, cd = 45, 10
	end

	local baseName = makeDisplayName(folder.Name, kind)
	nameCounts[baseName] = (nameCounts[baseName] or 0) + 1
	local displayName = (kind == "XSheet") and baseName or (baseName .. " #" .. tostring(nameCounts[baseName]))

	return {
		id = folder.Name,
		name = displayName,
		kind = kind,
		dmg = dmg,
		radius = radius,
		kb = kb,
		mp = mp,
		cd = cd,
		windup = windup,
		duration = duration,
		lifecycle = lifecycle,
		locomotion = locomotion,
		boneMask = boneMask,
		anchorDir = anchorDir,
		triggers = triggers,
		hitSound = (radius < 30) and SkillConfig.Sounds.Slash or SkillConfig.Sounds.Explosion,
		color = PALETTE[((index - 1) % #PALETTE) + 1],
	}
end

SkillConfig.Skills = {} :: {SkillEntry}
SkillConfig.ByID = {} :: {[string]: SkillEntry}
SkillConfig.BossSkills = {} :: {SkillEntry}

function SkillConfig.Reload()
	table.clear(SkillConfig.Skills)
	table.clear(SkillConfig.ByID)
	table.clear(SkillConfig.BossSkills)

	local root = workspace:FindFirstChild("ExportedSkills_R15")
	if not root then
		return
	end

	local folders = root:GetChildren()
	table.sort(folders, function(a, b)
		local dmgA = tonumber(a:GetAttribute("CombatDamage")) or 9999
		local dmgB = tonumber(b:GetAttribute("CombatDamage")) or 9999
		if dmgA ~= dmgB then
			return dmgA < dmgB
		end
		return a.Name < b.Name
	end)

	local nameCounts: {[string]: number} = {}
	for i, folder in ipairs(folders) do
		local entry = buildSkillFromFolder(folder, i, nameCounts)
		if entry then
			table.insert(SkillConfig.Skills, entry)
			SkillConfig.ByID[entry.id] = entry
		end
	end

	-- Boss loadout: pick up to 5 R15 skills with scaled-down damage vs players
	for _, s in ipairs(SkillConfig.Skills) do
		if s.kind == "R15" and s.dmg >= 110 then
			local clone = table.clone(s)
			clone.bossDmg = math.clamp(math.floor(s.dmg * 0.25), 25, 50)
			table.insert(SkillConfig.BossSkills, clone)
			if #SkillConfig.BossSkills >= 6 then
				break
			end
		end
	end
	if #SkillConfig.BossSkills == 0 and #SkillConfig.Skills > 0 then
		for _, s in ipairs(SkillConfig.Skills) do
			if s.kind == "R15" then
				local clone = table.clone(s)
				clone.bossDmg = 30
				table.insert(SkillConfig.BossSkills, clone)
				if #SkillConfig.BossSkills >= 3 then
					break
				end
			end
		end
	end
end

SkillConfig.Reload()

return SkillConfig
