-- Craftsman UI Studio v1.0 (6th Standalone Plugin in Craftsman Suite)
-- Pure JSON Game UI Builder (HUD, Boss Bar, Shop, Inventory, Quest) -> Live into StarterGui!

local Selection = game:GetService("Selection")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local toolbar = plugin:CreateToolbar("Craftsman UI")
local toggleBtn = toolbar:CreateButton(
	"Craftsman_UI",
	"เปิด/ปิด Craftsman UI Studio v1.0 (เสกหน้าต่าง HUD / ร้านค้า / หลอดเลือดบอสด้วย Pure JSON + AI)",
	"rbxassetid://6031280882"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Right,
	false, false, 390, 640, 320, 420
)
local widget = plugin:CreateDockWidgetPluginGui("Craftsman_UI_Studio_v1", widgetInfo)
widget.Title = "Craftsman UI Studio v1.0"

toggleBtn.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)

-- ================= 1. UIState =================
local UIState = {
	lang = "TH",
	lastGui = nil,
}

-- ================= 2. 5 Pro Game UI Presets =================
local UI_PRESETS = {
	{
		id = "AnimeHUD", th = "❤️ แถบเลือด+สกิล (Anime HUD)", en = "❤️ Anime Combat HUD", col = Color3.fromRGB(215, 75, 75),
		data = {
			format = "craftsman_ui", v = 1, name = "Craftsman_AnimeHUD",
			elements = {
				{t="Frame", n="StatusPanel", pos={0.02,0,0.82,0}, sz={0,260,0,76}, bg={20,24,34}, tr=0.1, r=10, st={80,100,140,1.5}, children={
					{t="TextLabel", n="Lvl", pos={0,10,0,6}, sz={0,120,0,18}, bg={0,0,0}, tr=1, txt="LV. 99 CRAFTSMAN", tc={255,215,100}, ts=12},
					{t="Frame", n="HPBack", pos={0,10,0,28}, sz={1,-20,0,16}, bg={45,20,25}, r=6, children={
						{t="Frame", n="HPFill", pos={0,0,0,0}, sz={0.82,0,1,0}, bg={235,65,75}, r=6},
						{t="TextLabel", n="HPTxt", pos={0,0,0,0}, sz={1,0,1,0}, tr=1, txt="8,200 / 10,000 HP", tc={255,255,255}, ts=11},
					}},
					{t="Frame", n="MPBack", pos={0,10,0,50}, sz={1,-20,0,14}, bg={20,30,50}, r=6, children={
						{t="Frame", n="MPFill", pos={0,0,0,0}, sz={0.68,0,1,0}, bg={60,165,255}, r=6},
					}},
				}},
				{t="Frame", n="SkillBar", pos={0.5,-150,0.86,0}, sz={0,300,0,64}, bg={18,22,30}, tr=0.15, r=10, st={220,145,50,1.5}, children={
					{t="TextButton", n="SkillZ", pos={0,10,0,8}, sz={0,62,0,48}, bg={215,90,35}, r=8, txt="[Z]\nFlame", tc={255,255,255}, ts=12},
					{t="TextButton", n="SkillX", pos={0,82,0,8}, sz={0,62,0,48}, bg={50,135,220}, r=8, txt="[X]\nThunder", tc={255,255,255}, ts=12},
					{t="TextButton", n="SkillC", pos={0,154,0,8}, sz={0,62,0,48}, bg={140,65,210}, r=8, txt="[C]\nVoid", tc={255,255,255}, ts=12},
					{t="TextButton", n="SkillV", pos={0,226,0,8}, sz={0,62,0,48}, bg={230,155,30}, r=8, txt="[V]\nMETEOR", tc={255,255,255}, ts=12},
				}},
			},
		},
	},
	{
		id = "BossBar", th = "👹 หลอดเลือดบอส (Boss HP Bar)", en = "👹 Boss Health Bar", col = Color3.fromRGB(165, 45, 75),
		data = {
			format = "craftsman_ui", v = 1, name = "Craftsman_BossBar",
			elements = {
				{t="Frame", n="BossPanel", pos={0.5,-220,0.03,0}, sz={0,440,0,58}, bg={22,16,24}, tr=0.1, r=10, st={235,75,75,2}, children={
					{t="TextLabel", n="BossName", pos={0,0,0,4}, sz={1,0,0,22}, tr=1, txt="🔥 SOLAR ECLIPSE OVERLORD 🔥", tc={255,210,110}, ts=15},
					{t="Frame", n="BarBG", pos={0,14,0,30}, sz={1,-28,0,18}, bg={50,18,22}, r=7, children={
						{t="Frame", n="BarFill", pos={0,0,0,0}, sz={0.75,0,1,0}, bg={230,50,55}, r=7},
						{t="TextLabel", n="BarTxt", pos={0,0,0,0}, sz={1,0,1,0}, tr=1, txt="750,000 / 1,000,000", tc={255,255,255}, ts=11},
					}},
				}},
			},
		},
	},
	{
		id = "ShopModal", th = "🛒 เมนูร้านค้า (Shop UI)", en = "🛒 Shop Menu", col = Color3.fromRGB(215, 145, 35),
		data = {
			format = "craftsman_ui", v = 1, name = "Craftsman_ShopUI",
			elements = {
				{t="Frame", n="ShopWindow", pos={0.5,-210,0.5,-145}, sz={0,420,0,290}, bg={20,24,34}, tr=0.05, r=12, st={235,175,65,2}, children={
					{t="TextLabel", n="Title", pos={0,16,0,10}, sz={0,260,0,28}, tr=1, txt="⚔️ WEAPON SHOP   |   💰 12,500", tc={255,220,110}, ts=15},
					{t="TextButton", n="CloseBtn", pos={1,-40,0,10}, sz={0,28,0,28}, bg={185,55,55}, r=7, txt="X", tc={255,255,255}, ts=14},
					{t="Frame", n="Card1", pos={0,16,0,54}, sz={0,122,0,215}, bg={30,36,50}, r=8, st={220,110,40,1.5}, children={
						{t="TextLabel", n="Name", pos={0,6,0,12}, sz={1,-12,0,34}, tr=1, txt="Solar Katana\n🔥 Mythic", tc={255,195,90}, ts=13},
						{t="TextButton", n="Buy", pos={0,10,1,-42}, sz={1,-20,0,32}, bg={45,175,95}, r=6, txt="BUY 2,500", tc={255,255,255}, ts=12},
					}},
					{t="Frame", n="Card2", pos={0,149,0,54}, sz={0,122,0,215}, bg={30,36,50}, r=8, st={140,85,220,1.5}, children={
						{t="TextLabel", n="Name", pos={0,6,0,12}, sz={1,-12,0,34}, tr=1, txt="Arcane Staff\n🟣 Epic", tc={210,155,255}, ts=13},
						{t="TextButton", n="Buy", pos={0,10,1,-42}, sz={1,-20,0,32}, bg={45,175,95}, r=6, txt="BUY 1,800", tc={255,255,255}, ts=12},
					}},
					{t="Frame", n="Card3", pos={0,282,0,54}, sz={0,122,0,215}, bg={30,36,50}, r=8, st={70,175,230,1.5}, children={
						{t="TextLabel", n="Name", pos={0,6,0,12}, sz={1,-12,0,34}, tr=1, txt="Frost Blade\n❄️ Rare", tc={150,230,255}, ts=13},
						{t="TextButton", n="Buy", pos={0,10,1,-42}, sz={1,-20,0,32}, bg={45,175,95}, r=6, txt="BUY 950", tc={255,255,255}, ts=12},
					}},
				}},
			},
		},
	},
	{
		id = "QuestCard", th = "📜 การ์ดเควสต์ (Quest Tracker)", en = "📜 Quest Tracker", col = Color3.fromRGB(55, 145, 205),
		data = {
			format = "craftsman_ui", v = 1, name = "Craftsman_QuestUI",
			elements = {
				{t="Frame", n="QuestBox", pos={1,-245,0.22,0}, sz={0,230,0,98}, bg={20,25,36}, tr=0.12, r=10, st={85,175,245,1.5}, children={
					{t="TextLabel", n="Hdr", pos={0,10,0,8}, sz={1,-20,0,20}, tr=1, txt="📜 ACTIVE QUEST", tc={135,220,255}, ts=12},
					{t="TextLabel", n="Desc", pos={0,10,0,30}, sz={1,-20,0,28}, tr=1, txt="Defeat Volcano Bandits (7/10)", tc={235,240,248}, ts=12},
					{t="Frame", n="ProgBG", pos={0,10,0,66}, sz={1,-20,0,16}, bg={35,45,62}, r=6, children={
						{t="Frame", n="ProgFill", pos={0,0,0,0}, sz={0.7,0,1,0}, bg={65,195,125}, r=6},
					}},
				}},
			},
		},
	},
}

-- ================= 3. UIEngine =================
local UIEngine = {}
do
	local function toCol(c, def)
		if type(c) == "table" then return Color3.fromRGB(c[1] or 255, c[2] or 255, c[3] or 255) end
		return def or Color3.fromRGB(30, 34, 44)
	end
	local function toUDim2(a, def)
		if type(a) == "table" then return UDim2.new(tonumber(a[1]) or 0, tonumber(a[2]) or 0, tonumber(a[3]) or 0, tonumber(a[4]) or 0) end
		return def or UDim2.new(0, 100, 0, 40)
	end

	local ALLOWED = {Frame = true, TextLabel = true, TextButton = true, ImageLabel = true, ScrollingFrame = true}

	local function buildNode(spec, parent, countRef)
		if type(spec) ~= "table" or countRef.n >= 80 then return end
		local cls = ALLOWED[spec.t] and spec.t or "Frame"
		countRef.n += 1
		local obj = Instance.new(cls)
		obj.Name = tostring(spec.n or cls)
		obj.Position = toUDim2(spec.pos, UDim2.new(0, 0, 0, 0))
		obj.Size = toUDim2(spec.sz, UDim2.new(0, 120, 0, 40))
		obj.BackgroundColor3 = toCol(spec.bg)
		obj.BackgroundTransparency = math.clamp(tonumber(spec.tr) or 0, 0, 1)
		obj.BorderSizePixel = 0
		if cls == "TextLabel" or cls == "TextButton" then
			obj.Text = tostring(spec.txt or "")
			obj.TextColor3 = toCol(spec.tc, Color3.new(1, 1, 1))
			obj.Font = Enum.Font.GothamBold
			obj.TextSize = math.clamp(tonumber(spec.ts) or 14, 8, 48)
			obj.TextWrapped = true
		end
		if tonumber(spec.r) and tonumber(spec.r) > 0 then
			local cr = Instance.new("UICorner", obj)
			cr.CornerRadius = UDim.new(0, math.floor(tonumber(spec.r)))
		end
		if type(spec.st) == "table" then
			local sk = Instance.new("UIStroke", obj)
			sk.Color = toCol(spec.st)
			sk.Thickness = tonumber(spec.st[4]) or 1.5
		end
		obj.Parent = parent
		if type(spec.children) == "table" then
			for _, ch in ipairs(spec.children) do buildNode(ch, obj, countRef) end
		end
	end

	UIEngine.buildFromData = function(data)
		if type(data) ~= "table" or type(data.elements) ~= "table" then return false, "JSON ไม่มี elements!" end
		local guiName = tostring(data.name or "CraftsmanUI"):gsub("[^%w_]", "")
		local old = StarterGui:FindFirstChild(guiName)
		if old then old:Destroy() end
		local sg = Instance.new("ScreenGui")
		sg.Name = guiName
		sg.ResetOnSpawn = false
		local countRef = {n = 0}
		for _, el in ipairs(data.elements) do buildNode(el, sg, countRef) end
		sg.Parent = StarterGui
		UIState.lastGui = sg
		Selection:Set({sg})
		pcall(function() ChangeHistoryService:SetWaypoint("Craftsman Spawn UI") end)
		return true, string.format("%s (%d elements)", sg.Name, countRef.n)
	end

	UIEngine.decodeAndBuild = function(raw)
		local s = (raw or "")
		local a, b = s:find("{"), s:match(".*()}")
		if a and b and b > a then s = s:sub(a, b) end
		local ok, dec = pcall(function() return HttpService:JSONDecode(s) end)
		if not ok or type(dec) ~= "table" then return false, "JSON ไม่ถูกต้อง!" end
		return UIEngine.buildFromData(dec)
	end

	local function serializeGuiNode(obj, countRef)
		if countRef.n >= 60 or not ALLOWED[obj.ClassName] then return nil end
		countRef.n += 1
		local e = {
			t = obj.ClassName, n = obj.Name,
			pos = {math.floor(obj.Position.X.Scale*100)/100, obj.Position.X.Offset, math.floor(obj.Position.Y.Scale*100)/100, obj.Position.Y.Offset},
			sz  = {math.floor(obj.Size.X.Scale*100)/100, obj.Size.X.Offset, math.floor(obj.Size.Y.Scale*100)/100, obj.Size.Y.Offset},
			bg  = {math.floor(obj.BackgroundColor3.R*255), math.floor(obj.BackgroundColor3.G*255), math.floor(obj.BackgroundColor3.B*255)},
			tr  = math.floor(obj.BackgroundTransparency*100)/100,
		}
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			e.txt = obj.Text; e.ts = obj.TextSize
			e.tc = {math.floor(obj.TextColor3.R*255), math.floor(obj.TextColor3.G*255), math.floor(obj.TextColor3.B*255)}
		end
		local cr = obj:FindFirstChildOfClass("UICorner"); if cr then e.r = cr.CornerRadius.Offset end
		local sk = obj:FindFirstChildOfClass("UIStroke"); if sk then e.st = {math.floor(sk.Color.R*255), math.floor(sk.Color.G*255), math.floor(sk.Color.B*255), sk.Thickness} end
		local kids = {}
		for _, ch in ipairs(obj:GetChildren()) do
			local ser = serializeGuiNode(ch, countRef)
			if ser then table.insert(kids, ser) end
		end
		if #kids > 0 then e.children = kids end
		return e
	end

	UIEngine.extractSelectedToJSON = function()
		local sel = Selection:Get()[1]
		if not sel then return false, "คลิกเลือก ScreenGui หรือ Frame ใน StarterGui ก่อน!" end
		local countRef = {n = 0}
		local elements = {}
		if sel:IsA("ScreenGui") then
			for _, ch in ipairs(sel:GetChildren()) do
				local ser = serializeGuiNode(ch, countRef)
				if ser then table.insert(elements, ser) end
			end
		else
			local ser = serializeGuiNode(sel, countRef)
			if ser then table.insert(elements, ser) end
		end
		if #elements == 0 then return false, "ไม่พบ UI Element ที่รองรับ!" end
		return true, HttpService:JSONEncode({format = "craftsman_ui", v = 1, name = sel.Name, elements = elements}), countRef.n
	end
end

-- ================= 4. UIStudio Interface =================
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
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 6); stroke(topBar, Color3.fromRGB(235, 120, 175))
	local brand = Instance.new("TextLabel"); brand.Size = UDim2.new(0.60, 0, 1, 0); brand.Position = UDim2.new(0, 8, 0, 0); brand.BackgroundTransparency = 1
	brand.Text = "🖥️ CRAFTSMAN UI v1.0"; brand.TextColor3 = Color3.fromRGB(255, 175, 215); brand.Font = Enum.Font.GothamBlack; brand.TextSize = 12; brand.TextXAlignment = Enum.TextXAlignment.Left; brand.Parent = topBar
	local langBtn = mkBtn("TH ✓", topBar, Color3.fromRGB(55, 68, 95), UDim2.new(0.18, -2, 0, 22)); langBtn.Position = UDim2.new(0.61, 0, 0.5, -11)
	local delBtn = regT(mkBtn("🗑️ลบ", topBar, Color3.fromRGB(150, 58, 58), UDim2.new(0.19, -4, 0, 22)), "🗑️ลบ", "🗑️Del"); delBtn.Position = UDim2.new(0.80, 2, 0.5, -11)

	local statusLbl = mkLbl("คลิกเสกหน้าต่าง UI ลง StarterGui เห็นบนจอทันที! 🖥️", root, 18, Color3.fromRGB(255, 210, 110)); statusLbl.LayoutOrder = 1

	regT(mkLbl("🎨 หน้าต่าง UI เกมสำเร็จรูป (1 คลิกขึ้นจอทันที!):", root, 18, Color3.fromRGB(255, 195, 225)), "🎨 หน้าต่าง UI เกมสำเร็จรูป (1 คลิกขึ้นจอทันที!):", "🎨 Ready-to-Use Game UI Presets:").LayoutOrder = 2
	local grid = Instance.new("Frame"); grid.Size = UDim2.new(1, 0, 0, 72); grid.AutomaticSize = Enum.AutomaticSize.Y; grid.BackgroundTransparency = 1; grid.LayoutOrder = 3; grid.Parent = root
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0.49, -2, 0, 34); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, up in ipairs(UI_PRESETS) do
		local b = regT(mkBtn(up.th, grid, up.col), up.th, up.en); b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			local ok, msg = UIEngine.buildFromData(up.data)
			statusLbl.Text = ok and ("✅ เสกลง StarterGui: " .. msg) or msg
			statusLbl.TextColor3 = Color3.fromRGB(115, 240, 155)
		end)
	end

	regT(mkLbl("🤖 Pure UI JSON (สั่ง AI ออกแบบ HUD / ร้านค้า / เมนู):", root, 18, Color3.fromRGB(165, 225, 255)), "🤖 Pure UI JSON (สั่ง AI ออกแบบ HUD / ร้านค้า / เมนู):", "🤖 Pure UI JSON (AI-Ready Game UI):").LayoutOrder = 4
	local jsonBox = Instance.new("TextBox")
	jsonBox.Size = UDim2.new(1, 0, 0, 90); jsonBox.BackgroundColor3 = Color3.fromRGB(14, 16, 22); jsonBox.TextColor3 = Color3.fromRGB(185, 240, 205)
	jsonBox.PlaceholderText = "วาง UI JSON ที่นี่..."; jsonBox.Text = ""; jsonBox.Font = Enum.Font.Code; jsonBox.TextSize = 10
	jsonBox.MultiLine = true; jsonBox.TextWrapped = true; jsonBox.ClipsDescendants = true; jsonBox.ClearTextOnFocus = false; jsonBox.LayoutOrder = 5; jsonBox.Parent = root
	Instance.new("UICorner", jsonBox).CornerRadius = UDim.new(0, 6); stroke(jsonBox, Color3.fromRGB(55, 115, 95))

	local jRow = Instance.new("Frame"); jRow.Size = UDim2.new(1, 0, 0, 28); jRow.BackgroundTransparency = 1; jRow.LayoutOrder = 6; jRow.Parent = root
	local jrl = Instance.new("UIListLayout", jRow); jrl.FillDirection = Enum.FillDirection.Horizontal; jrl.Padding = UDim.new(0, 4)
	local spawnBtn = regT(mkBtn("📥 เสก UI ลงจอ", jRow, Color3.fromRGB(50, 165, 105), UDim2.new(0.48, -2, 1, 0)), "📥 เสก UI ลงจอ", "📥 Spawn UI")
	local extBtn = regT(mkBtn("📋 ดูด UI เป็น JSON", jRow, Color3.fromRGB(55, 125, 210), UDim2.new(0.36, -2, 1, 0)), "📋 ดูด UI เป็น JSON", "📋 Extract")
	local clrBtn = regT(mkBtn("ล้าง", jRow, Color3.fromRGB(95, 55, 60), UDim2.new(0.16, -2, 1, 0)), "ล้าง", "Clr")

	local aiBtn = regT(mkBtn("🤖 สร้าง AI UI Prompt", root, Color3.fromRGB(140, 80, 205), UDim2.new(1, 0, 0, 30)), "🤖 สร้าง AI UI Prompt", "🤖 Generate AI UI Prompt"); aiBtn.LayoutOrder = 7

	spawnBtn.MouseButton1Click:Connect(function()
		local ok, msg = UIEngine.decodeAndBuild(jsonBox.Text)
		statusLbl.Text = ok and ("✅ Spawned: " .. msg) or msg
		statusLbl.TextColor3 = ok and Color3.fromRGB(115, 240, 155) or Color3.fromRGB(255, 125, 115)
	end)
	extBtn.MouseButton1Click:Connect(function()
		local ok, res, cnt = UIEngine.extractSelectedToJSON()
		if ok then
			jsonBox.Text = res; print("[Craftsman UI JSON]\n" .. res)
			statusLbl.Text = (UIState.lang == "EN") and ("Extracted " .. tostring(cnt) .. " UI elements!") or ("ดูด UI " .. tostring(cnt) .. " ชิ้นเป็น JSON แล้ว!")
			statusLbl.TextColor3 = Color3.fromRGB(140, 235, 180)
		else
			statusLbl.Text = tostring(res); statusLbl.TextColor3 = Color3.fromRGB(255, 125, 115)
		end
	end)
	clrBtn.MouseButton1Click:Connect(function() jsonBox.Text = "" end)
	aiBtn.MouseButton1Click:Connect(function()
		local p = [=[Generate ONLY a valid JSON for Craftsman UI Studio (no markdown):
{"format":"craftsman_ui","v":1,"name":"MyGameUI","elements":[{"t":"Frame","n":"Panel","pos":[0.5,-150,0.5,-100],"sz":[0,300,0,200],"bg":[22,26,38],"tr":0.1,"r":10,"st":[90,150,240,1.5],"children":[{"t":"TextLabel","n":"Title","pos":[0,10,0,10],"sz":[1,-20,0,28],"tr":1,"txt":"MY MENU","tc":[255,220,100],"ts":16}]}]}
Rules: t = Frame,TextLabel,TextButton,ScrollingFrame. pos/sz = [xScale,xOffset,yScale,yOffset]. bg/tc = [R,G,B]. tr = 0-1. r = corner radius. st = [R,G,B,thickness].
UI Idea: [DESCRIBE YOUR GAME UI HERE]]=]
		jsonBox.Text = p; print("[Craftsman AI UI Prompt]\n" .. p)
		statusLbl.Text = (UIState.lang == "EN") and "🤖 AI UI Prompt ready!" or "🤖 สร้าง AI UI Prompt แล้ว! ก๊อปส่งให้ AI ได้เลย"
		statusLbl.TextColor3 = Color3.fromRGB(205, 165, 255)
	end)
	delBtn.MouseButton1Click:Connect(function()
		if UIState.lastGui and UIState.lastGui.Parent then
			UIState.lastGui:Destroy(); UIState.lastGui = nil
			statusLbl.Text = (UIState.lang == "EN") and "Deleted last UI!" or "ลบหน้าต่าง UI ล่าสุดแล้ว!"
			statusLbl.TextColor3 = Color3.fromRGB(255, 175, 110)
		end
	end)
	langBtn.MouseButton1Click:Connect(function()
		UIState.lang = (UIState.lang == "TH") and "EN" or "TH"
		local en = (UIState.lang == "EN")
		langBtn.Text = en and "EN ✓" or "TH ✓"
		jsonBox.PlaceholderText = en and "Paste UI JSON here..." or "วาง UI JSON ที่นี่..."
		for _, it in ipairs(i18n) do it.o.Text = en and it.en or it.th end
	end)
end
