-- Craftsman Model Studio v1.0 (4th Standalone Plugin in Craftsman Suite)
-- Data-Driven 3D Model Builder: 1 Model = 1 Pure JSON (Zero scripts/viruses, AI-Ready!)
-- Supports Weapons (Auto-Welded + 1-Click Tool), Buildings, Props, Arenas + Reverse Model-to-JSON!

local Selection = game:GetService("Selection")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Guaranteed Safe Toolbar (Unique name so never duplicates other Craftsman plugins!)
local toolbar = plugin:CreateToolbar("Craftsman Model")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_Model",
	"เปิด/ปิด Craftsman Model Studio v1.0 (เสกโมเดล 3D ด้วย Pure JSON + AI)",
	"rbxassetid://6031280882"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 390, 650, 320, 420
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_Model_Studio_v1", widgetInfo)
widget.Title = "Craftsman Model Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. ModelState =================
local ModelState = {
	lang = "TH",
	activeTab = "Presets",
	masterScale = 1.0,
	weldMode = false, -- false = Anchored Building/Prop, true = Welded Weapon
	lastModel = nil,
	currentData = nil,
	savedModels = {},
}

-- ================= 2. Material Map & 6 Built-in 3D Model Presets =================
local MAT_MAP = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Plastic       = Enum.Material.Plastic,
	Neon          = Enum.Material.Neon,
	Metal         = Enum.Material.Metal,
	Wood          = Enum.Material.Wood,
	WoodPlanks    = Enum.Material.WoodPlanks,
	Marble        = Enum.Material.Marble,
	Slate         = Enum.Material.Slate,
	Brick         = Enum.Material.Brick,
	Cobblestone   = Enum.Material.Cobblestone,
	Glass         = Enum.Material.Glass,
	Ice           = Enum.Material.Ice,
	Fabric        = Enum.Material.Fabric,
	Granite       = Enum.Material.Granite,
	CrackedLava   = Enum.Material.CrackedLava,
	Foil          = Enum.Material.Foil,
	Sand          = Enum.Material.Sand,
	Grass         = Enum.Material.Grass,
}

local MODEL_PRESETS = {
	{
		id = "SolarKatana",
		th = "⚔️ ดาบคาตานะเพลิง (Solar Katana)",
		en = "⚔️ Solar Katana",
		col = Color3.fromRGB(215, 95, 35),
		data = {
			format = "craftsman_model", v = 1, name = "SolarKatana", scale = 1.0, weld = true,
			parts = {
				{s="Block", p={0,0,0}, sz={0.22,1.3,0.28}, r={0,0,0}, c={32,32,42}, m="Fabric"},
				{s="Block", p={0,-0.7,0}, sz={0.28,0.16,0.34}, r={0,0,0}, c={235,180,55}, m="Metal"},
				{s="Cylinder", p={0,0.72,0}, sz={0.14,0.85,0.85}, r={0,0,90}, c={235,180,55}, m="Metal"},
				{s="Block", p={0,2.55,0}, sz={0.09,3.5,0.26}, r={0,0,0}, c={210,220,235}, m="Metal"},
				{s="Block", p={0,2.55,-0.12}, sz={0.11,3.45,0.08}, r={0,0,0}, c={255,140,35}, m="Neon", glow=10},
				{s="Wedge", p={0,4.65,0}, sz={0.09,0.7,0.26}, r={0,0,0}, c={255,185,55}, m="Neon"},
			},
		},
	},
	{
		id = "ArcaneStaff",
		th = "🪄 คทาเวทย์คริสตัล (Arcane Staff)",
		en = "🪄 Arcane Staff",
		col = Color3.fromRGB(130, 70, 210),
		data = {
			format = "craftsman_model", v = 1, name = "ArcaneStaff", scale = 1.0, weld = true,
			parts = {
				{s="Cylinder", p={0,0,0}, sz={5.6,0.28,0.28}, r={0,0,90}, c={95,60,38}, m="Wood"},
				{s="Cylinder", p={0,2.5,0}, sz={0.25,0.52,0.52}, r={0,0,90}, c={235,190,65}, m="Metal"},
				{s="Block", p={0,3.1,0.45}, sz={0.18,1.1,0.18}, r={22,0,0}, c={235,190,65}, m="Metal"},
				{s="Block", p={0,3.1,-0.45}, sz={0.18,1.1,0.18}, r={-22,0,0}, c={235,190,65}, m="Metal"},
				{s="Sphere", p={0,3.45,0}, sz={0.95,1.25,0.95}, r={0,0,0}, c={165,95,255}, m="Neon", glow=16},
				{s="Sphere", p={0,3.45,0}, sz={1.3,1.3,1.3}, r={0,0,0}, c={120,210,255}, m="Glass", tr=0.65},
			},
		},
	},
	{
		id = "ToriiGate",
		th = "⛩️ ซุ้มประตูโทริอิ (Torii Gate)",
		en = "⛩️ Torii Gate",
		col = Color3.fromRGB(205, 55, 50),
		data = {
			format = "craftsman_model", v = 1, name = "ToriiGate", scale = 1.0, weld = false,
			parts = {
				{s="Cylinder", p={-4.5,0.6,0}, sz={1.2,1.9,1.9}, r={0,0,90}, c={42,42,48}, m="Slate"},
				{s="Cylinder", p={4.5,0.6,0}, sz={1.2,1.9,1.9}, r={0,0,90}, c={42,42,48}, m="Slate"},
				{s="Cylinder", p={-4.5,6.5,0}, sz={11.5,1.25,1.25}, r={0,0,90}, c={195,42,35}, m="Wood"},
				{s="Cylinder", p={4.5,6.5,0}, sz={11.5,1.25,1.25}, r={0,0,90}, c={195,42,35}, m="Wood"},
				{s="Block", p={0,9.8,0}, sz={12.8,0.85,0.8}, r={0,0,0}, c={195,42,35}, m="Wood"},
				{s="Block", p={0,12.2,0}, sz={15.2,1.0,1.5}, r={0,0,0}, c={195,42,35}, m="Wood"},
				{s="Block", p={0,12.85,0}, sz={16.0,0.45,1.8}, r={0,0,0}, c={35,35,42}, m="Slate"},
				{s="Block", p={0,11.0,0}, sz={1.2,1.8,0.45}, r={0,0,0}, c={35,35,42}, m="Metal"},
				{s="Block", p={0,11.0,0.25}, sz={0.6,1.2,0.1}, r={0,0,0}, c={255,215,90}, m="Neon", glow=14},
			},
		},
	},
	{
		id = "MysticAltar",
		th = "🏛️ แท่นบูชาศิลา (Mystic Altar)",
		en = "🏛️ Mystic Altar",
		col = Color3.fromRGB(55, 145, 205),
		data = {
			format = "craftsman_model", v = 1, name = "MysticAltar", scale = 1.0, weld = false,
			parts = {
				{s="Cylinder", p={0,0.5,0}, sz={1.0,14,14}, r={0,0,90}, c={185,190,200}, m="Marble"},
				{s="Cylinder", p={0,1.3,0}, sz={0.8,10,10}, r={0,0,90}, c={205,210,220}, m="Marble"},
				{s="Cylinder", p={0,2.2,0}, sz={1.2,4.2,4.2}, r={0,0,90}, c={75,85,105}, m="Slate"},
				{s="Block", p={-4.8,4.2,-4.8}, sz={1.4,6.5,1.4}, r={0,0,0}, c={190,195,205}, m="Marble"},
				{s="Block", p={4.8,4.2,-4.8}, sz={1.4,6.5,1.4}, r={0,0,0}, c={190,195,205}, m="Marble"},
				{s="Block", p={-4.8,4.2,4.8}, sz={1.4,6.5,1.4}, r={0,0,0}, c={190,195,205}, m="Marble"},
				{s="Block", p={4.8,4.2,4.8}, sz={1.4,6.5,1.4}, r={0,0,0}, c={190,195,205}, m="Marble"},
				{s="Sphere", p={0,5.2,0}, sz={2.2,2.8,2.2}, r={0,0,0}, c={95,225,255}, m="Neon", glow=24},
				{s="Cylinder", p={0,2.85,0}, sz={0.18,5.2,5.2}, r={0,0,90}, c={95,225,255}, m="Neon"},
			},
		},
	},
	{
		id = "FantasySakura",
		th = "🌸 ต้นซากุระแฟนตาซี (Sakura Tree)",
		en = "🌸 Fantasy Sakura",
		col = Color3.fromRGB(220, 105, 155),
		data = {
			format = "craftsman_model", v = 1, name = "FantasySakura", scale = 1.0, weld = false,
			parts = {
				{s="Cylinder", p={0,4.0,0}, sz={8.2,1.8,1.8}, r={0,0,84}, c={92,62,48}, m="Wood"},
				{s="Cylinder", p={-1.8,7.2,0.5}, sz={4.5,1.0,1.0}, r={12,0,122}, c={92,62,48}, m="Wood"},
				{s="Cylinder", p={2.2,7.5,-0.5}, sz={4.5,1.0,1.0}, r={-10,0,52}, c={92,62,48}, m="Wood"},
				{s="Sphere", p={0,10.5,0}, sz={8.5,5.5,8.5}, r={0,0,0}, c={255,165,205}, m="SmoothPlastic"},
				{s="Sphere", p={-4.2,8.8,1.2}, sz={6.2,4.5,6.2}, r={0,0,0}, c={255,140,190}, m="SmoothPlastic"},
				{s="Sphere", p={4.4,9.2,-1.0}, sz={6.5,4.6,6.5}, r={0,0,0}, c={255,180,215}, m="SmoothPlastic"},
				{s="Sphere", p={0.5,9.5,3.8}, sz={5.5,4.0,5.5}, r={0,0,0}, c={255,155,200}, m="SmoothPlastic"},
				{s="Sphere", p={0,8.2,0}, sz={1.4,1.4,1.4}, r={0,0,0}, c={255,215,235}, m="Neon", glow=18},
			},
		},
	},
	{
		id = "Watchtower",
		th = "🏰 หอคอยป้อมปราการ (Watchtower)",
		en = "🏰 Watchtower",
		col = Color3.fromRGB(95, 115, 145),
		data = {
			format = "craftsman_model", v = 1, name = "Watchtower", scale = 1.0, weld = false,
			parts = {
				{s="Block", p={0,4.0,0}, sz={7.0,8.0,7.0}, r={0,0,0}, c={125,130,138}, m="Cobblestone"},
				{s="Block", p={0,8.4,0}, sz={8.8,0.8,8.8}, r={0,0,0}, c={115,80,52}, m="WoodPlanks"},
				{s="Block", p={-3.6,11.2,-3.6}, sz={0.8,5.2,0.8}, r={0,0,0}, c={100,68,45}, m="Wood"},
				{s="Block", p={3.6,11.2,-3.6}, sz={0.8,5.2,0.8}, r={0,0,0}, c={100,68,45}, m="Wood"},
				{s="Block", p={-3.6,11.2,3.6}, sz={0.8,5.2,0.8}, r={0,0,0}, c={100,68,45}, m="Wood"},
				{s="Block", p={3.6,11.2,3.6}, sz={0.8,5.2,0.8}, r={0,0,0}, c={100,68,45}, m="Wood"},
				{s="Block", p={0,14.1,0}, sz={9.6,0.9,9.6}, r={0,0,0}, c={75,85,115}, m="Slate"},
				{s="Block", p={0,15.0,0}, sz={6.5,1.0,6.5}, r={0,0,0}, c={65,75,105}, m="Slate"},
				{s="Sphere", p={0,11.5,0}, sz={1.2,1.2,1.2}, r={0,0,0}, c={255,190,75}, m="Neon", glow=22},
			},
		},
	},
}

-- ================= 3. ModelEngine (Pure JSON -> 3D Model + Reverse Model -> JSON + Tool Export) =================
local ModelEngine = {}
do
	local function toCol(c)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 200, c[2] or 200, c[3] or 200) end
		return Color3.fromRGB(200, 200, 200)
	end

	local function getCameraSpawnPos()
		local cam = Workspace.CurrentCamera
		if cam then
			local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lookFlat.Magnitude < 0.05 then lookFlat = Vector3.new(0, 0, -1) end
			local p = cam.CFrame.Position + lookFlat.Unit * 14
			return Vector3.new(p.X, math.max(1.0, p.Y - 3), p.Z)
		end
		return Vector3.new(0, 2, 0)
	end

	local function createPartFromSpec(spec, originCF, scale, anchored)
		local s = tostring(spec.s or "Block")
		local p
		if s == "Wedge" then
			p = Instance.new("WedgePart")
		elseif s == "CornerWedge" then
			p = Instance.new("CornerWedgePart")
		else
			p = Instance.new("Part")
			if s == "Cylinder" then
				p.Shape = Enum.PartType.Cylinder
			elseif s == "Sphere" or s == "Ball" then
				p.Shape = Enum.PartType.Ball
			else
				p.Shape = Enum.PartType.Block
			end
		end
		p.Name = tostring(spec.n or s)
		local sz = spec.sz or {1, 1, 1}
		p.Size = Vector3.new(
			math.clamp((tonumber(sz[1]) or 1) * scale, 0.05, 200),
			math.clamp((tonumber(sz[2]) or 1) * scale, 0.05, 200),
			math.clamp((tonumber(sz[3]) or 1) * scale, 0.05, 200)
		)
		local pos = spec.p or {0, 0, 0}
		local rot = spec.r or {0, 0, 0}
		local localCF = CFrame.new(
			(tonumber(pos[1]) or 0) * scale,
			(tonumber(pos[2]) or 0) * scale,
			(tonumber(pos[3]) or 0) * scale
		) * CFrame.Angles(
			math.rad(tonumber(rot[1]) or 0),
			math.rad(tonumber(rot[2]) or 0),
			math.rad(tonumber(rot[3]) or 0)
		)
		p.CFrame = originCF * localCF
		p.Color = toCol(spec.c)
		p.Material = MAT_MAP[spec.m or "SmoothPlastic"] or Enum.Material.SmoothPlastic
		p.Transparency = math.clamp(tonumber(spec.tr) or 0, 0, 1)
		p.Reflectance = math.clamp(tonumber(spec.ref) or 0, 0, 1)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = anchored
		p.CanCollide = not (p.Material == Enum.Material.Neon and p.Transparency > 0.4)
		if tonumber(spec.glow) and tonumber(spec.glow) > 0 then
			local pl = Instance.new("PointLight")
			pl.Color = p.Color
			pl.Range = math.clamp(tonumber(spec.glow) * scale, 4, 60)
			pl.Brightness = 2.5
			pl.Parent = p
		end
		return p
	end

	ModelEngine.buildFromData = function(data)
		if type(data) ~= "table" or type(data.parts) ~= "table" or #data.parts == 0 then
			return false, "JSON ไม่มีข้อมูล parts!"
		end
		local folder = Workspace:FindFirstChild("CraftsmanModels") or Instance.new("Folder")
		folder.Name = "CraftsmanModels"
		folder.Parent = Workspace

		local m = Instance.new("Model")
		m.Name = tostring(data.name or "CraftsmanModel"):gsub("[^%w_]", "") .. "_" .. tostring(math.random(10, 99))

		local scale = (tonumber(data.scale) or 1.0) * (ModelState.masterScale or 1.0)
		local useWeld = (data.weld == true) or ModelState.weldMode
		local originCF = CFrame.new(getCameraSpawnPos())

		local created = {}
		local limit = math.min(#data.parts, 120)
		for i = 1, limit do
			local spec = data.parts[i]
			if type(spec) == "table" then
				local pt = createPartFromSpec(spec, originCF, scale, not useWeld)
				if i == 1 then pt.Name = useWeld and "Handle" or pt.Name end
				pt.Parent = m
				table.insert(created, pt)
			end
		end
		if #created == 0 then m:Destroy(); return false, "สร้าง Part ไม่สำเร็จ!" end

		m.PrimaryPart = created[1]
		if useWeld then
			created[1].Anchored = true -- Keep anchored in Edit preview until converted to Tool!
			for i = 2, #created do
				local w = Instance.new("WeldConstraint")
				w.Part0 = created[1]
				w.Part1 = created[i]
				w.Parent = created[i]
			end
		end

		m.Parent = folder
		ModelState.lastModel = m
		ModelState.currentData = data
		Selection:Set({m})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Spawn Model") end)
		return true, string.format("%s (%d Parts)", m.Name, #created)
	end

	ModelEngine.decodeAndBuild = function(raw)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" or type(dec.parts) ~= "table" then
			return false, "JSON ไม่ถูกต้อง! ต้องมีคีย์ parts"
		end
		return ModelEngine.buildFromData(dec)
	end

	-- Reverse Converter: Select ANY Model in Workspace -> Export as Pure JSON for AI Remix!
	ModelEngine.extractSelectedToJSON = function()
		local sel = Selection:Get()[1]
		if not sel then return false, "คลิกเลือก Model ใน Workspace ก่อนนะครับ!" end
		local parts = {}
		if sel:IsA("BasePart") then
			table.insert(parts, sel)
		else
			for _, d in ipairs(sel:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(parts, d) end
				if #parts >= 120 then break end
			end
		end
		if #parts == 0 then return false, "ไม่พบ BasePart ในสิ่งที่เลือก!" end
		local origin = parts[1].CFrame
		local outParts = {}
		local function round2(n) return math.floor(n * 100 + 0.5) / 100 end
		for _, p in ipairs(parts) do
			local rel = origin:ToObjectSpace(p.CFrame)
			local rx, ry, rz = rel:ToEulerAnglesXYZ()
			local shape = "Block"
			if p:IsA("WedgePart") then shape = "Wedge"
			elseif p:IsA("CornerWedgePart") then shape = "CornerWedge"
			elseif p:IsA("Part") then
				if p.Shape == Enum.PartType.Cylinder then shape = "Cylinder"
				elseif p.Shape == Enum.PartType.Ball then shape = "Sphere" end
			end
			local pl = p:FindFirstChildOfClass("PointLight")
			local entry = {
				s = shape,
				p = {round2(rel.Position.X), round2(rel.Position.Y), round2(rel.Position.Z)},
				sz = {round2(p.Size.X), round2(p.Size.Y), round2(p.Size.Z)},
				r = {math.floor(math.deg(rx) + 0.5), math.floor(math.deg(ry) + 0.5), math.floor(math.deg(rz) + 0.5)},
				c = {math.floor(p.Color.R * 255), math.floor(p.Color.G * 255), math.floor(p.Color.B * 255)},
				m = p.Material.Name,
			}
			if p.Transparency > 0.01 then entry.tr = round2(p.Transparency) end
			if pl then entry.glow = math.floor(pl.Range) end
			table.insert(outParts, entry)
		end
		local payload = {format = "craftsman_model", v = 1, name = sel.Name, scale = 1.0, weld = false, parts = outParts}
		ModelState.currentData = payload
		return true, HttpService:JSONEncode(payload), #outParts
	end

	-- 1-Click Convert Selected/Last Model into an Equippable Roblox Tool!
	ModelEngine.convertToTool = function()
		local target = Selection:Get()[1]
		if not target or (not target:IsA("Model") and not target:IsA("BasePart")) then
			target = ModelState.lastModel
		end
		if not target or not target.Parent then return false, "เสกหรือคลิกเลือกโมเดลก่อนแปลงเป็น Tool!" end
		local tool = Instance.new("Tool")
		tool.Name = target.Name .. "_Tool"
		tool.RequiresHandle = true
		local handle = nil
		local parts = {}
		if target:IsA("BasePart") then
			table.insert(parts, target:Clone())
		else
			for _, d in ipairs(target:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(parts, d:Clone()) end
			end
		end
		if #parts == 0 then tool:Destroy(); return false, "ไม่มี Part ในโมเดล!" end
		handle = parts[1]; handle.Name = "Handle"; handle.Anchored = false; handle.CanCollide = false; handle.Parent = tool
		for i = 2, #parts do
			parts[i].Anchored = false; parts[i].CanCollide = false; parts[i].Parent = tool
			local w = Instance.new("WeldConstraint"); w.Part0 = handle; w.Part1 = parts[i]; w.Parent = parts[i]
		end
		tool.Parent = Workspace
		Selection:Set({tool})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Convert To Tool") end)
		return true, "สร้าง Tool: " .. tool.Name .. " (ถือใช้งานในเกมได้ทันที!)"
	end

	ModelEngine.loadLib = function()
		local ok, raw = pcall(function() return plugin:GetSetting("Craftsman_ModelLib_v1") end)
		if ok and type(raw) == "string" then
			local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
			if ok2 and type(dec) == "table" then ModelState.savedModels = dec end
		end
	end
	ModelEngine.saveLib = function()
		pcall(function() plugin:SetSetting("Craftsman_ModelLib_v1", HttpService:JSONEncode(ModelState.savedModels)) end)
	end
	ModelEngine.loadLib()
end

-- ================= 4. ModelUI (Clean 2-Tab Interface + Bilingual TH/EN) =================
do
	local i18n = {}
	local function regT(obj, th, en) table.insert(i18n, {o = obj, th = th, en = en}); return obj end
	local function stroke(p, col, thk) local s = Instance.new("UIStroke", p); s.Color = col or Color3.fromRGB(58, 66, 84); s.Thickness = thk or 1; return s end
	local function mkBtn(txt, par, col, sz)
		local b = Instance.new("TextButton"); b.Size = sz or UDim2.new(1, 0, 0, 28); b.BackgroundColor3 = col or Color3.fromRGB(55, 65, 85)
		b.Text = txt; b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.AutoButtonColor = true; b.TextTruncate = Enum.TextTruncate.AtEnd; b.Parent = par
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

	-- Top Brand Bar
	local topBar = Instance.new("Frame"); topBar.Size = UDim2.new(1, 0, 0, 30); topBar.BackgroundColor3 = Color3.fromRGB(26, 30, 42); topBar.LayoutOrder = 0; topBar.Parent = root
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(65, 165, 225), 1)
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.62, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "🏗️ CRAFTSMAN MODEL v1.0"; brand.TextColor3 = Color3.fromRGB(130, 220, 255); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.18, -2, 0, 22)); langBtn.Position = UDim2.new(0.62, 0, 0.5, -11)
	local delLastBtn = regT(mkBtn("🗑️ลบ", topBar, Color3.fromRGB(150, 58, 58), UDim2.new(0.18, -4, 0, 22)), "🗑️ลบ", "🗑️Del"); delLastBtn.Position = UDim2.new(0.81, 2, 0.5, -11)

	local statusLbl = mkLbl("พร้อมเสกโมเดล 3D! คลิกการ์ดหรือวาง JSON จาก AI ได้เลย 🏗️", root, 18, Color3.fromRGB(255, 210, 110)); statusLbl.LayoutOrder = 1

	-- Pinned Scale & Weld Mode Bar
	local ctrlBox = Instance.new("Frame"); ctrlBox.Size = UDim2.new(1, 0, 0, 58); ctrlBox.BackgroundColor3 = Color3.fromRGB(26, 30, 40); ctrlBox.LayoutOrder = 2; ctrlBox.Parent = root
	Instance.new("UICorner", ctrlBox).CornerRadius = UDim.new(0, 6); stroke(ctrlBox)
	local cbp = Instance.new("UIPadding", ctrlBox); cbp.PaddingTop = UDim.new(0, 5); cbp.PaddingLeft = UDim.new(0, 6); cbp.PaddingRight = UDim.new(0, 6)
	local cbl = Instance.new("UIListLayout", ctrlBox); cbl.Padding = UDim.new(0, 5)

	local scaleRow = Instance.new("Frame"); scaleRow.Size = UDim2.new(1, 0, 0, 22); scaleRow.BackgroundTransparency = 1; scaleRow.Parent = ctrlBox
	local srl = Instance.new("UIListLayout", scaleRow); srl.FillDirection = Enum.FillDirection.Horizontal; srl.Padding = UDim.new(0, 4)
	local scaleLbl = Instance.new("TextLabel"); scaleLbl.Size = UDim2.new(0.28, -3, 1, 0); scaleLbl.BackgroundTransparency = 1; scaleLbl.Text = "ขนาด: 1.0x"; scaleLbl.TextColor3 = Color3.fromRGB(215, 225, 240); scaleLbl.Font = Enum.Font.GothamBold; scaleLbl.TextSize = 10; scaleLbl.TextXAlignment = Enum.TextXAlignment.Left; scaleLbl.Parent = scaleRow
	for _, sc in ipairs({0.5, 1.0, 1.5, 2.0}) do
		mkBtn(tostring(sc) .. "x", scaleRow, Color3.fromRGB(52, 60, 78), UDim2.new(0.18, -3, 1, 0)).MouseButton1Click:Connect(function()
			ModelState.masterScale = sc
			scaleLbl.Text = string.format((ModelState.lang == "EN") and "Scale: %.1fx" or "ขนาด: %.1fx", sc)
		end)
	end

	local modeRow = Instance.new("Frame"); modeRow.Size = UDim2.new(1, 0, 0, 22); modeRow.BackgroundTransparency = 1; modeRow.Parent = ctrlBox
	local mrl = Instance.new("UIListLayout", modeRow); mrl.FillDirection = Enum.FillDirection.Horizontal; mrl.Padding = UDim.new(0, 4)
	local weldToggleBtn = mkBtn("โหมด: 🏗️ สิ่งปลูกสร้าง (Anchored)", modeRow, Color3.fromRGB(55, 85, 130), UDim2.new(0.62, -2, 1, 0)); weldToggleBtn.TextSize = 10
	local toToolBtn = regT(mkBtn("⚔️ แปลงเป็น Tool", modeRow, Color3.fromRGB(215, 125, 35), UDim2.new(0.38, -2, 1, 0)), "⚔️ แปลงเป็น Tool", "⚔️ Make Tool"); toToolBtn.TextSize = 10

	-- 2 Tabs
	local tabBar = Instance.new("Frame"); tabBar.Size = UDim2.new(1, 0, 0, 28); tabBar.BackgroundColor3 = Color3.fromRGB(24, 27, 36); tabBar.LayoutOrder = 3; tabBar.Parent = root
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 6); stroke(tabBar, Color3.fromRGB(52, 62, 84), 1)
	local tbl = Instance.new("UIListLayout", tabBar); tbl.FillDirection = Enum.FillDirection.Horizontal; tbl.Padding = UDim.new(0, 4)
	local tbp = Instance.new("UIPadding", tabBar); tbp.PaddingTop = UDim.new(0, 3); tbp.PaddingBottom = UDim.new(0, 3); tbp.PaddingLeft = UDim.new(0, 3); tbp.PaddingRight = UDim.new(0, 3)
	local tabPreBtn = regT(mkBtn("1.คลังโมเดลสำเร็จรูป", tabBar, Color3.fromRGB(55, 135, 210), UDim2.new(0.5, -2, 1, 0)), "1.คลังโมเดลสำเร็จรูป", "1.Model Presets")
	local tabJsonBtn = regT(mkBtn("2.AI JSON & ดูดโมเดล", tabBar, Color3.fromRGB(36, 40, 52), UDim2.new(0.5, -2, 1, 0)), "2.AI JSON & ดูดโมเดล", "2.AI JSON & Extract")

	local pagePre = Instance.new("Frame"); pagePre.Size = UDim2.new(1, 0, 0, 10); pagePre.AutomaticSize = Enum.AutomaticSize.Y; pagePre.BackgroundTransparency = 1; pagePre.LayoutOrder = 4; pagePre.Parent = root
	Instance.new("UIListLayout", pagePre).Padding = UDim.new(0, 6)
	local pageJson = Instance.new("Frame"); pageJson.Size = UDim2.new(1, 0, 0, 10); pageJson.AutomaticSize = Enum.AutomaticSize.Y; pageJson.BackgroundTransparency = 1; pageJson.Visible = false; pageJson.LayoutOrder = 4; pageJson.Parent = root
	Instance.new("UIListLayout", pageJson).Padding = UDim.new(0, 6)

	local function switchTab(id)
		ModelState.activeTab = id
		pagePre.Visible = (id == "Presets")
		pageJson.Visible = (id == "Json")
		tabPreBtn.BackgroundColor3 = (id == "Presets") and Color3.fromRGB(55, 135, 210) or Color3.fromRGB(36, 40, 52)
		tabJsonBtn.BackgroundColor3 = (id == "Json") and Color3.fromRGB(50, 155, 115) or Color3.fromRGB(36, 40, 52)
	end
	tabPreBtn.MouseButton1Click:Connect(function() switchTab("Presets") end)
	tabJsonBtn.MouseButton1Click:Connect(function() switchTab("Json") end)

	-- Tab 1: 6 Preset Model Cards
	regT(mkLbl("🏗️ โมเดล 3D สำเร็จรูป (คลิกเพื่อเสกหน้ากล้องทันที!):", pagePre, 18, Color3.fromRGB(255, 205, 110)), "🏗️ โมเดล 3D สำเร็จรูป (คลิกเพื่อเสกหน้ากล้องทันที!):", "🏗️ Ready-to-Spawn 3D Models (Click to Spawn!):")
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 90); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.Parent = pagePre
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 34); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, mp in ipairs(MODEL_PRESETS) do
		local b = regT(mkBtn(mp.th, grid, mp.col), mp.th, mp.en)
		b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = ModelEngine.buildFromData(mp.data)
			statusLbl.Text = ok and ("✅ เสกสำเร็จ: " .. msg) or msg
			statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
		end)
	end

	-- Personal Saved Models Library
	regT(mkLbl("📚 คลังโมเดลส่วนตัว (เซฟเก็บถาวร):", pagePre, 18, Color3.fromRGB(170, 215, 255)), "📚 คลังโมเดลส่วนตัว (เซฟเก็บถาวร):", "📚 Personal Saved Models:")
	local libRow = Instance.new("Frame"); libRow.Size = UDim2.new(1, 0, 0, 26); libRow.BackgroundTransparency = 1; libRow.Parent = pagePre
	local libBox = Instance.new("TextBox"); libBox.Size = UDim2.new(0.60, -4, 1, 0); libBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); libBox.PlaceholderText = "ตั้งชื่อโมเดล..."; libBox.Text = ""; libBox.TextColor3 = Color3.new(1, 1, 1); libBox.Font = Enum.Font.Gotham; libBox.TextSize = 10; libBox.Parent = libRow
	Instance.new("UICorner", libBox).CornerRadius = UDim.new(0, 5)
	local saveLibBtn = regT(mkBtn("💾 เซฟโมเดล", libRow, Color3.fromRGB(65, 120, 200), UDim2.new(0.40, 0, 1, 0)), "💾 เซฟโมเดล", "💾 Save Model"); saveLibBtn.Position = UDim2.new(0.60, 0, 0, 0)
	local libGrid = Instance.new("Frame"); libGrid.Size = UDim2.new(1, 0, 0, 26); libGrid.AutomaticSize = Enum.AutomaticSize.Y; libGrid.BackgroundTransparency = 1; libGrid.Parent = pagePre
	local lgl = Instance.new("UIGridLayout", libGrid); lgl.CellSize = UDim2.new(0.49, -2, 0, 26); lgl.CellPadding = UDim2.new(0, 4, 0, 4)

	local function refreshLibUI()
		for _, c in ipairs(libGrid:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
		local cnt = 0
		for name, rawJson in pairs(ModelState.savedModels) do
			cnt += 1
			local cell = Instance.new("Frame"); cell.BackgroundTransparency = 1; cell.Parent = libGrid
			local lb = mkBtn("🏗️ " .. name, cell, Color3.fromRGB(55, 88, 145), UDim2.new(0.78, -2, 1, 0)); lb.TextSize = 10
			lb.MouseButton1Click:Connect(function()
				local ok, msg = ModelEngine.decodeAndBuild(rawJson)
				statusLbl.Text = ok and ("✅ " .. msg) or msg
			end)
			local db = mkBtn("X", cell, Color3.fromRGB(165, 55, 55), UDim2.new(0.22, 0, 1, 0)); db.Position = UDim2.new(0.78, 0, 0, 0)
			db.MouseButton1Click:Connect(function() ModelState.savedModels[name] = nil; ModelEngine.saveLib(); refreshLibUI() end)
		end
		if cnt == 0 then mkBtn("(ยังไม่มีโมเดลที่เซฟ)", libGrid, Color3.fromRGB(36, 40, 52)).AutoButtonColor = false end
	end
	saveLibBtn.MouseButton1Click:Connect(function()
		if not ModelState.currentData then return end
		local n = libBox.Text; if n == "" then n = ModelState.currentData.name or ("Model_" .. tostring(math.random(10, 99))) end
		ModelState.savedModels[n] = HttpService:JSONEncode(ModelState.currentData)
		ModelEngine.saveLib(); libBox.Text = ""; refreshLibUI()
	end)

	-- Tab 2: AI JSON & Reverse Model Extractor
	regT(mkLbl("📦 Pure Model JSON (สั่ง AI สร้างดาบ/บ้าน/แมพ วางเสกได้เลย!):", pageJson, 18, Color3.fromRGB(145, 235, 185)), "📦 Pure Model JSON (สั่ง AI สร้างดาบ/บ้าน/แมพ วางเสกได้เลย!):", "📦 Pure Model JSON (Paste AI 3D Model JSON here!):")
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 100); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง Model JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.Parent = pageJson
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 115, 95), 1)

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 28); jRow.BackgroundTransparency = 1; jRow.Parent = pageJson
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	local spawnJsonBtn = regT(mkBtn("📥 เสกโมเดลจาก JSON", jRow, Color3.fromRGB(50, 165, 105), UDim2.new(0.54, -2, 1, 0)), "📥 เสกโมเดลจาก JSON", "📥 Spawn Model")
	local extractBtn = regT(mkBtn("📋 ดูดโมเดลเป็น JSON", jRow, Color3.fromRGB(55, 125, 210), UDim2.new(0.32, -2, 1, 0)), "📋 ดูดโมเดลเป็น JSON", "📋 Extract")
	local clrBtn = regT(mkBtn("ล้าง", jRow, Color3.fromRGB(95, 55, 60), UDim2.new(0.14, -2, 1, 0)), "ล้าง", "Clr")

	local aiPromptBtn = regT(mkBtn("🤖 สร้าง AI Model Prompt (สั่ง AI สร้างโมเดล 3D!)", pageJson, Color3.fromRGB(140, 80, 205), UDim2.new(1, 0, 0, 32)), "🤖 สร้าง AI Model Prompt (สั่ง AI สร้างโมเดล 3D!)", "🤖 Generate AI Model Prompt")

	spawnJsonBtn.MouseButton1Click:Connect(function()
		local ok, msg = ModelEngine.decodeAndBuild(jsonBox.Text)
		statusLbl.Text = ok and ("✅ เสกสำเร็จ: " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
	end)
	extractBtn.MouseButton1Click:Connect(function()
		local ok, res, cnt = ModelEngine.extractSelectedToJSON()
		if ok then
			jsonBox.Text = res
			print("[Craftsman Extracted Model JSON]\n" .. res)
			statusLbl.Text = (ModelState.lang == "EN") and ("Extracted " .. tostring(cnt) .. " parts to JSON!") or ("ดูดโมเดล " .. tostring(cnt) .. " ชิ้นเป็น JSON แล้ว! (ก๊อปส่ง AI แก้ต่อได้เลย)")
			statusLbl.TextColor3 = Color3.fromRGB(140, 235, 180)
		else
			statusLbl.Text = tostring(res); statusLbl.TextColor3 = Color3.fromRGB(255, 125, 115)
		end
	end)
	clrBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)

	aiPromptBtn.MouseButton1Click:Connect(function()
		local prompt = [=[Generate ONLY a valid JSON for Craftsman Model Studio (no markdown):
{"format":"craftsman_model","v":1,"name":"MyModel","scale":1.0,"weld":false,"parts":[{"s":"Block","p":[0,1,0],"sz":[2,2,2],"r":[0,0,0],"c":[200,180,120],"m":"Marble"},{"s":"Sphere","p":[0,3,0],"sz":[1.4,1.4,1.4],"r":[0,0,0],"c":[100,220,255],"m":"Neon","glow":16}]}
Rules: Max 80 parts. s = Block,Cylinder,Sphere,Wedge,CornerWedge. p = [x,y,z] offset, sz = [sx,sy,sz], r = [rxDeg,ryDeg,rzDeg], c = [R,G,B], m = SmoothPlastic,Neon,Metal,Wood,WoodPlanks,Marble,Slate,Brick,Cobblestone,Glass,Ice,Fabric,Granite,CrackedLava. Optional: tr (0-1), glow (light range). Set weld=true for weapons.
Model Idea: [DESCRIBE YOUR 3D MODEL HERE]]=]
		jsonBox.Text = prompt
		print("[Craftsman AI Model Prompt]\n" .. prompt)
		statusLbl.Text = (ModelState.lang == "EN") and "🤖 AI Model Prompt ready! Copy & send to AI" or "🤖 สร้าง AI Model Prompt แล้ว! ก๊อปส่งให้ AI ออกแบบโมเดลได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(205, 165, 255)
	end)

	-- Wire Top Controls
	weldToggleBtn.MouseButton1Click:Connect(function()
		ModelState.weldMode = not ModelState.weldMode
		local en = (ModelState.lang == "EN")
		weldToggleBtn.Text = ModelState.weldMode
			and (en and "Mode: ⚔️ Weapon (Welded)" or "โหมด: ⚔️ อาวุธ (Welded)")
			or (en and "Mode: 🏗️ Building (Anchored)" or "โหมด: 🏗️ สิ่งปลูกสร้าง (Anchored)")
		weldToggleBtn.BackgroundColor3 = ModelState.weldMode and Color3.fromRGB(195, 105, 35) or Color3.fromRGB(55, 85, 130)
	end)
	toToolBtn.MouseButton1Click:Connect(function()
		local ok, msg = ModelEngine.convertToTool()
		statusLbl.Text = ok and ("✅ " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
	end)
	delLastBtn.MouseButton1Click:Connect(function()
		if ModelState.lastModel and ModelState.lastModel.Parent then
			ModelState.lastModel:Destroy(); ModelState.lastModel = nil
			statusLbl.Text = (ModelState.lang == "EN") and "Deleted last spawned model!" or "ลบโมเดลล่าสุดออกแล้ว!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 175, 110)
		end
	end)

	langBtn.MouseButton1Click:Connect(function()
		ModelState.lang = (ModelState.lang == "TH") and "EN" or "TH"
		local en = (ModelState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		scaleLbl.Text = string.format(en and "Scale: %.1fx" or "ขนาด: %.1fx", ModelState.masterScale)
		weldToggleBtn.Text = ModelState.weldMode
			and (en and "Mode: ⚔️ Weapon (Welded)" or "โหมด: ⚔️ อาวุธ (Welded)")
			or (en and "Mode: 🏗️ Building (Anchored)" or "โหมด: 🏗️ สิ่งปลูกสร้าง (Anchored)")
		libBox.PlaceholderText = en and "Model name..." or "ตั้งชื่อโมเดล..."
		jsonBox.PlaceholderText = en and "Paste Model JSON here..." or "วาง Model JSON ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
	end)

	refreshLibUI()
end
