-- Craftsman World Studio v1.0 (5th Standalone Plugin in Craftsman Suite)
-- Pure JSON Atmosphere, Lighting & Environment Generator (Zero scripts/viruses, AI-Ready!)

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("Craftsman World")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_World",
	"เปิด/ปิด Craftsman World Studio v1.0 (เสกบรรยากาศ แสง ท้องฟ้า และฉากด้วย Pure JSON + AI)",
	"rbxassetid://6034509993"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 390, 640, 320, 420
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_World_Studio_v1", widgetInfo)
widget.Title = "Craftsman World Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. WorldState =================
local WorldState = {
	lang = "TH",
	activeTab = "Presets",
	currentData = nil,
}

-- ================= 2. 6 Complete Atmosphere & Environment Presets =================
local WORLD_PRESETS = {
	{
		id = "SakuraSunset", th = "🌸 ซากุระยามเย็น (Sakura Sunset)", en = "🌸 Sakura Sunset", col = Color3.fromRGB(220, 105, 145),
		data = {
			format = "craftsman_world", v = 1, name = "SakuraSunset",
			lighting = {time = 17.7, bright = 2.4, amb = {135, 95, 115}, outAmb = {175, 125, 130}, atmo = {dens = 0.32, col = {255, 185, 175}, haze = 1.8, glare = 0.4}, bloom = 0.7},
			env = {arena = true, arenaRad = 42, floorCol = {95, 145, 85}, floorMat = "Grass", trees = 14, treeStyle = "Sakura", rocks = 8},
		},
	},
	{
		id = "CyberNight", th = "🌌 ไซเบอร์พังก์กลางคืน (Cyber Night)", en = "🌌 Cyber Night", col = Color3.fromRGB(115, 60, 210),
		data = {
			format = "craftsman_world", v = 1, name = "CyberNight",
			lighting = {time = 0.5, bright = 1.2, amb = {45, 35, 85}, outAmb = {60, 45, 110}, atmo = {dens = 0.42, col = {95, 45, 175}, haze = 2.4, glare = 0.2}, bloom = 1.2},
			env = {arena = true, arenaRad = 46, floorCol = {32, 34, 48}, floorMat = "Metal", trees = 10, treeStyle = "Crystal", rocks = 6},
		},
	},
	{
		id = "VolcanoBoss", th = "🌋 ลานบอสภูเขาไฟ (Volcano Arena)", en = "🌋 Volcano Arena", col = Color3.fromRGB(215, 75, 30),
		data = {
			format = "craftsman_world", v = 1, name = "VolcanoBoss",
			lighting = {time = 19.2, bright = 1.6, amb = {115, 45, 30}, outAmb = {140, 60, 35}, atmo = {dens = 0.48, col = {210, 75, 30}, haze = 3.0, glare = 0.5}, bloom = 1.0},
			env = {arena = true, arenaRad = 44, floorCol = {48, 38, 38}, floorMat = "CrackedLava", trees = 0, treeStyle = "Dead", rocks = 16},
		},
	},
	{
		id = "FrozenTundra", th = "❄️ ทุ่งน้ำแข็ง (Frozen Tundra)", en = "❄️ Frozen Tundra", col = Color3.fromRGB(55, 155, 205),
		data = {
			format = "craftsman_world", v = 1, name = "FrozenTundra",
			lighting = {time = 11.0, bright = 2.6, amb = {120, 155, 185}, outAmb = {160, 195, 225}, atmo = {dens = 0.38, col = {190, 230, 255}, haze = 2.2, glare = 0.3}, bloom = 0.6},
			env = {arena = true, arenaRad = 44, floorCol = {220, 238, 250}, floorMat = "Snow", trees = 12, treeStyle = "Pine", rocks = 10},
		},
	},
	{
		id = "AnimeMeadow", th = "☀️ ทุ่งหญ้าอนิเมะ (Anime Meadow)", en = "☀️ Anime Meadow", col = Color3.fromRGB(55, 165, 95),
		data = {
			format = "craftsman_world", v = 1, name = "AnimeMeadow",
			lighting = {time = 14.2, bright = 2.8, amb = {115, 140, 120}, outAmb = {155, 185, 165}, atmo = {dens = 0.22, col = {165, 215, 255}, haze = 1.0, glare = 0.2}, bloom = 0.45},
			env = {arena = true, arenaRad = 46, floorCol = {90, 165, 80}, floorMat = "Grass", trees = 14, treeStyle = "Pine", rocks = 8},
		},
	},
	{
		id = "HauntedFog", th = "👻 ป่าหมอกอาถรรพ์ (Haunted Fog)", en = "👻 Haunted Fog", col = Color3.fromRGB(65, 95, 90),
		data = {
			format = "craftsman_world", v = 1, name = "HauntedFog",
			lighting = {time = 22.0, bright = 0.9, amb = {45, 65, 60}, outAmb = {55, 80, 72}, atmo = {dens = 0.58, col = {85, 125, 110}, haze = 4.2, glare = 0.0}, bloom = 0.5},
			env = {arena = true, arenaRad = 42, floorCol = {48, 56, 52}, floorMat = "Slate", trees = 12, treeStyle = "Dead", rocks = 12},
		},
	},
}

-- ================= 3. WorldEngine =================
local WorldEngine = {}
do
	local function toCol(c, def)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 200, c[2] or 200, c[3] or 200) end
		return def or Color3.fromRGB(180, 180, 180)
	end

	local MATS = {
		Grass = Enum.Material.Grass, Sand = Enum.Material.Sand, Snow = Enum.Material.Snow,
		Slate = Enum.Material.Slate, Metal = Enum.Material.Metal, CrackedLava = Enum.Material.CrackedLava,
		Marble = Enum.Material.Marble, SmoothPlastic = Enum.Material.SmoothPlastic,
	}

	WorldEngine.clearWorldProps = function()
		local f = Workspace:FindFirstChild("CraftsmanWorld")
		if f then f:Destroy() end
	end

	WorldEngine.resetLighting = function()
		Lighting.ClockTime = 14
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.fromRGB(100, 100, 100)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
		local at = Lighting:FindFirstChild("_CraftsmanAtmo"); if at then at:Destroy() end
		local bl = Lighting:FindFirstChild("_CraftsmanBloom"); if bl then bl:Destroy() end
	end

	local function spawnTree(style, pos, parent)
		local m = Instance.new("Model"); m.Name = style .. "Tree"
		local function p(n, shape, sz, cf, col, mat)
			local pt = Instance.new("Part"); pt.Name = n; pt.Shape = shape; pt.Size = sz; pt.CFrame = cf
			pt.Color = col; pt.Material = mat; pt.Anchored = true; pt.TopSurface = Enum.SurfaceType.Smooth; pt.BottomSurface = Enum.SurfaceType.Smooth
			pt.Parent = m; return pt
		end
		if style == "Crystal" then
			local crystal = p("Crystal", Enum.PartType.Block, Vector3.new(2.2, 11 + math.random(0, 6), 2.2), CFrame.new(pos + Vector3.new(0, 5.5, 0)) * CFrame.Angles(math.rad(math.random(-12, 12)), math.rad(math.random(0, 180)), math.rad(math.random(-12, 12))), Color3.fromRGB(130, 95, 255), Enum.Material.Neon)
			local pl = Instance.new("PointLight", crystal); pl.Color = crystal.Color; pl.Range = 18; pl.Brightness = 2
		elseif style == "Dead" then
			p("Trunk", Enum.PartType.Cylinder, Vector3.new(10, 1.5, 1.5), CFrame.new(pos + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 0, math.rad(82)), Color3.fromRGB(58, 52, 48), Enum.Material.Wood)
			p("Branch", Enum.PartType.Cylinder, Vector3.new(5, 0.7, 0.7), CFrame.new(pos + Vector3.new(1.8, 7.5, 0)) * CFrame.Angles(0, 0, math.rad(40)), Color3.fromRGB(58, 52, 48), Enum.Material.Wood)
		else
			p("Trunk", Enum.PartType.Cylinder, Vector3.new(9, 1.8, 1.8), CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(95, 65, 45), Enum.Material.Wood)
			local leafCol = (style == "Sakura") and Color3.fromRGB(255, 165, 205) or Color3.fromRGB(55, 135, 70)
			p("Crown1", Enum.PartType.Ball, Vector3.new(8.5, 5.5, 8.5), CFrame.new(pos + Vector3.new(0, 10, 0)), leafCol, Enum.Material.SmoothPlastic)
			p("Crown2", Enum.PartType.Ball, Vector3.new(6.0, 4.5, 6.0), CFrame.new(pos + Vector3.new(3.2, 8.5, 1.5)), leafCol, Enum.Material.SmoothPlastic)
		end
		m.Parent = parent
	end

	WorldEngine.applyWorld = function(data)
		if type(data) ~= "table" then return false, "Invalid World JSON!" end
		-- 1. Apply Lighting & Atmosphere
		if type(data.lighting) == "table" then
			local l = data.lighting
			if tonumber(l.time) then Lighting.ClockTime = math.clamp(tonumber(l.time), 0, 24) end
			if tonumber(l.bright) then Lighting.Brightness = math.clamp(tonumber(l.bright), 0, 8) end
			if l.amb then Lighting.Ambient = toCol(l.amb) end
			if l.outAmb then Lighting.OutdoorAmbient = toCol(l.outAmb) end
			if type(l.atmo) == "table" then
				local at = Lighting:FindFirstChild("_CraftsmanAtmo") or Instance.new("Atmosphere")
				at.Name = "_CraftsmanAtmo"
				at.Density = math.clamp(tonumber(l.atmo.dens) or 0.3, 0, 1)
				at.Color = toCol(l.atmo.col, Color3.fromRGB(190, 210, 230))
				at.Decay = toCol(l.atmo.col, Color3.fromRGB(150, 170, 190))
				at.Haze = math.clamp(tonumber(l.atmo.haze) or 1.5, 0, 10)
				at.Glare = math.clamp(tonumber(l.atmo.glare) or 0.2, 0, 10)
				at.Parent = Lighting
			end
			if tonumber(l.bloom) then
				local bl = Lighting:FindFirstChild("_CraftsmanBloom") or Instance.new("BloomEffect")
				bl.Name = "_CraftsmanBloom"
				bl.Intensity = math.clamp(tonumber(l.bloom), 0, 3)
				bl.Size = 24; bl.Threshold = 1.2
				bl.Parent = Lighting
			end
		end

		-- 2. Build Environment Arena & Props
		if type(data.env) == "table" then
			WorldEngine.clearWorldProps()
			local folder = Instance.new("Folder"); folder.Name = "CraftsmanWorld"; folder.Parent = Workspace
			local e = data.env
			local rad = math.clamp(tonumber(e.arenaRad) or 44, 16, 120)
			if e.arena ~= false then
				local disc = Instance.new("Part")
				disc.Name = "ArenaFloor"; disc.Shape = Enum.PartType.Cylinder
				disc.Size = Vector3.new(1.0, rad * 2, rad * 2)
				disc.CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90))
				disc.Color = toCol(e.floorCol, Color3.fromRGB(95, 150, 85))
				disc.Material = MATS[e.floorMat or "Grass"] or Enum.Material.Grass
				disc.Anchored = true; disc.TopSurface = Enum.SurfaceType.Smooth; disc.Parent = folder
			end
			local tCnt = math.clamp(math.floor(tonumber(e.trees) or 0), 0, 30)
			for i = 1, tCnt do
				local ang = (i / tCnt) * math.pi * 2 + (math.random() - 0.5) * 0.25
				local r = rad * (0.72 + math.random() * 0.22)
				spawnTree(tostring(e.treeStyle or "Pine"), Vector3.new(math.cos(ang) * r, 0.5, math.sin(ang) * r), folder)
			end
			local rCnt = math.clamp(math.floor(tonumber(e.rocks) or 0), 0, 30)
			for i = 1, rCnt do
				local ang = (i / rCnt) * math.pi * 2 + math.random() * 0.5
				local r = rad * (0.62 + math.random() * 0.30)
				local rock = Instance.new("Part"); rock.Name = "WorldRock"; rock.Material = Enum.Material.Slate
				rock.Color = Color3.fromRGB(85, 88, 95)
				rock.Size = Vector3.new(3 + math.random() * 4, 2.5 + math.random() * 4, 3 + math.random() * 4)
				rock.CFrame = CFrame.new(math.cos(ang) * r, 1.5, math.sin(ang) * r) * CFrame.Angles(math.random(), math.random() * 3, math.random())
				rock.Anchored = true; rock.Parent = folder
			end
		end

		WorldState.currentData = data
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Apply World") end)
		return true, tostring(data.name or "CustomWorld")
	end

	WorldEngine.decodeAndApply = function(raw)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then return false, "JSON ไม่ถูกต้อง!" end
		return WorldEngine.applyWorld(dec)
	end

	WorldEngine.extractLightingJSON = function()
		local c = Lighting.Ambient; local oc = Lighting.OutdoorAmbient
		local at = Lighting:FindFirstChildOfClass("Atmosphere")
		local bl = Lighting:FindFirstChildOfClass("BloomEffect")
		local payload = {
			format = "craftsman_world", v = 1, name = "ExtractedWorld",
			lighting = {
				time = math.floor(Lighting.ClockTime * 10) / 10,
				bright = math.floor(Lighting.Brightness * 10) / 10,
				amb = {math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255)},
				outAmb = {math.floor(oc.R*255), math.floor(oc.G*255), math.floor(oc.B*255)},
				atmo = at and {dens = math.floor(at.Density*100)/100, col = {math.floor(at.Color.R*255), math.floor(at.Color.G*255), math.floor(at.Color.B*255)}, haze = math.floor(at.Haze*10)/10, glare = math.floor(at.Glare*10)/10} or nil,
				bloom = bl and math.floor(bl.Intensity*10)/10 or 0.5,
			},
			env = {arena = true, arenaRad = 42, floorCol = {95, 145, 85}, floorMat = "Grass", trees = 10, treeStyle = "Pine", rocks = 6},
		}
		return HttpService:JSONEncode(payload)
	end
end

-- ================= 4. WorldUI =================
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
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(70, 195, 130))
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.60, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "🌍 CRAFTSMAN WORLD v1.0"; brand.TextColor3 = Color3.fromRGB(130, 245, 180); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.18, -2, 0, 22)); langBtn.Position = UDim2.new(0.61, 0, 0.5, -11)
	local resetBtn = regT(mkBtn("♻️รีเซ็ต", topBar, Color3.fromRGB(150, 58, 58), UDim2.new(0.19, -4, 0, 22)), "♻️รีเซ็ต", "♻️Reset"); resetBtn.Position = UDim2.new(0.80, 2, 0.5, -11)

	local statusLbl = mkLbl("คลิกเลือกบรรยากาศเพื่อเปลี่ยนทั้งแมพทันที! 🌍", root, 18, Color3.fromRGB(255, 210, 110)); statusLbl.LayoutOrder = 1

	regT(mkLbl("🌄 ฉากและบรรยากาศสำเร็จรูป (1 คลิกเปลี่ยนทั้งโลก!):", root, 18, Color3.fromRGB(165, 235, 195)), "🌄 ฉากและบรรยากาศสำเร็จรูป (1 คลิกเปลี่ยนทั้งโลก!):", "🌄 Instant World & Atmosphere Presets:").LayoutOrder = 2
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 96); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.LayoutOrder = 3; grid.Parent = root
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 34); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, wp in ipairs(WORLD_PRESETS) do
		local b = regT(mkBtn(wp.th, grid, wp.col), wp.th, wp.en); b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = WorldEngine.applyWorld(wp.data)
			statusLbl.Text = ok and ("✅ เปลี่ยนโลกเป็น: " .. msg) or msg
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
		end)
	end

	regT(mkLbl("🤖 Pure World JSON (สั่ง AI เปลี่ยนแสง/หมอก/ลานประลอง):", root, 18, Color3.fromRGB(205, 175, 255)), "🤖 Pure World JSON (สั่ง AI เปลี่ยนแสง/หมอก/ลานประลอง):", "🤖 Pure World JSON (AI Lighting & Arena):").LayoutOrder = 4
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 86); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง World JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.LayoutOrder = 5; jsonBox.Parent = root
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 115, 95))

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 28); jRow.BackgroundTransparency = 1; jRow.LayoutOrder = 6; jRow.Parent = root
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	local applyBtn = regT(mkBtn("📥 ใช้ World JSON", jRow, Color3.fromRGB(50, 165, 105), UDim2.new(0.48, -2, 1, 0)), "📥 ใช้ World JSON", "📥 Apply JSON")
	local extractBtn = regT(mkBtn("📋 ดูดแสงปัจจุบัน", jRow, Color3.fromRGB(55, 125, 210), UDim2.new(0.36, -2, 1, 0)), "📋 ดูดแสงปัจจุบัน", "📋 Extract")
	local clrBtn = regT(mkBtn("ล้าง", jRow, Color3.fromRGB(95, 55, 60), UDim2.new(0.16, -2, 1, 0)), "ล้าง", "Clr")

	local aiBtn = regT(mkBtn("🤖 สร้าง AI World Prompt", root, Color3.fromRGB(140, 80, 205), UDim2.new(1, 0, 0, 30)), "🤖 สร้าง AI World Prompt", "🤖 Generate AI World Prompt"); aiBtn.LayoutOrder = 7

	applyBtn.MouseButton1Click:Connect(function()
		local ok, msg = WorldEngine.decodeAndApply(jsonBox.Text)
		statusLbl.Text = ok and ("✅ Applied: " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
	end)
	extractBtn.MouseButton1Click:Connect(function()
		local res = WorldEngine.extractLightingJSON()
		jsonBox.Text = res; print("[Craftsman World JSON]\n" .. res)
		statusLbl.Text = (WorldState.lang == "EN") and "Extracted current Lighting to JSON!" or "ดูดค่าแสงปัจจุบันเป็น JSON แล้ว!"
		statusLbl.TextColor3 = Color3.fromRGB(140, 235, 180)
	end)
	clrBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)
	aiBtn.MouseButton1Click:Connect(function()
		local p = [=[Generate ONLY a valid JSON for Craftsman World Studio (no markdown):
{"format":"craftsman_world","v":1,"name":"WorldName","lighting":{"time":17.5,"bright":2.2,"amb":[120,90,110],"outAmb":[160,120,130],"atmo":{"dens":0.35,"col":[255,180,160],"haze":2.0,"glare":0.3},"bloom":0.8},"env":{"arena":true,"arenaRad":44,"floorCol":[90,145,85],"floorMat":"Grass","trees":12,"treeStyle":"Sakura","rocks":8}}
Rules: floorMat = Grass,Sand,Snow,Slate,Metal,CrackedLava,Marble. treeStyle = Sakura,Pine,Dead,Crystal.
Theme: [DESCRIBE YOUR WORLD/BIOME HERE]]=]
		jsonBox.Text = p; print("[Craftsman AI World Prompt]\n" .. p)
		statusLbl.Text = (WorldState.lang == "EN") and "🤖 AI World Prompt ready!" or "🤖 สร้าง AI World Prompt แล้ว! ก๊อปส่งให้ AI ได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(205, 165, 255)
	end)
	resetBtn.MouseButton1Click:Connect(function()
		WorldEngine.clearWorldProps(); WorldEngine.resetLighting()
		statusLbl.Text = "♻️ Reset World & Lighting OK!"; statusLbl.TextColor3 = Color3.fromRGB(255, 195, 110)
	end)
	langBtn.MouseButton1Click:Connect(function()
		WorldState.lang = (WorldState.lang == "TH") and "EN" or "TH"
		local en = (WorldState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		jsonBox.PlaceholderText = en and "Paste World JSON here..." or "วาง World JSON ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
	end)
end
