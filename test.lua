local genv = (typeof(getgenv) == "function" and getgenv()) or _G or shared or {}

local report = { patched = {}, present = {}, executor = "unknown" }
local function mark(name, how) report.patched[name] = how end
local function note(name) report.present[name] = true end

local function g(name)
	local v = genv[name]
	if v ~= nil then return v end
	local ok, val = pcall(function() return (typeof(getfenv) == "function" and getfenv(0) or {})[name] end)
	if ok then return val end
	return nil
end
local function define(name, fn) genv[name] = fn end

local _cachedHost
local function resolveGuiHost()
	if _cachedHost then return _cachedHost end
	local RunService = game:GetService("RunService")
	local Players = game:GetService("Players")
	local function coreGui()
		local ok, cg = pcall(function() return game:GetService("CoreGui") end)
		if not (ok and cg) then return nil end
		if typeof(cloneref) == "function" then
			local cok, ref = pcall(cloneref, cg)
			if cok and ref then return ref end
		end
		return cg
	end
	local function playerGui()
		local lp = Players.LocalPlayer
		if not lp then return nil end
		return lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
	end
	local function verify(host)
		if not host then return false end
		local probe = Instance.new("ScreenGui")
		local ok = pcall(function() probe.Parent = host end)
		local stuck = ok and probe.Parent == host
		probe:Destroy()
		return stuck
	end
	if RunService:IsStudio() then
		_cachedHost = playerGui(); return _cachedHost
	end
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then _cachedHost = h; return h end
	end
	local cg = coreGui()
	if verify(cg) then _cachedHost = cg; return cg end
	local pg = playerGui()
	if verify(pg) then _cachedHost = pg; return pg end
	_cachedHost = pg or cg
	return _cachedHost
end

pcall(function()
	local id = (typeof(identifyexecutor) == "function" and identifyexecutor())
		or (typeof(getexecutorname) == "function" and getexecutorname())
	if type(id) == "string" then report.executor = id
	elseif type(id) == "table" and id[1] then report.executor = tostring(id[1]) end
end)

do
	local req = (syn and syn.request) or (http and http.request)
		or g("http_request") or g("request")
	if req then
		note("request")
		if not g("request") then define("request", req); mark("request", "aliased") end
		if not g("http_request") then define("http_request", req); mark("http_request", "aliased") end
	else
		mark("request", "unavailable (HttpGet fallback only)")
	end
end

do
	local hasReal = typeof(writefile) == "function"
		and typeof(readfile) == "function"
		and typeof(isfile) == "function"
		and typeof(isfolder) == "function"
		and typeof(makefolder) == "function"
	if hasReal then
		note("filesystem")
	else
		mark("filesystem", "in-memory stub (no persistence)")
		local files, folders = {}, { [""] = true }
		local function norm(p) return (tostring(p):gsub("\\", "/")) end
		local function parent(p) return (norm(p):gsub("/?[^/]*$", "")) end
		if typeof(isfolder) ~= "function" then
			define("isfolder", function(p) return folders[norm(p)] == true end)
		end
		if typeof(makefolder) ~= "function" then
			define("makefolder", function(p) folders[norm(p)] = true end)
		end
		if typeof(isfile) ~= "function" then
			define("isfile", function(p) return files[norm(p)] ~= nil end)
		end
		if typeof(writefile) ~= "function" then
			define("writefile", function(p, data)
				p = norm(p); folders[parent(p)] = true; files[p] = tostring(data)
			end)
		end
		if typeof(appendfile) ~= "function" then
			define("appendfile", function(p, data)
				p = norm(p); files[p] = (files[p] or "") .. tostring(data)
			end)
		end
		if typeof(readfile) ~= "function" then
			define("readfile", function(p)
				local d = files[norm(p)]
				if d == nil then error("file does not exist", 2) end
				return d
			end)
		end
		if typeof(delfile) ~= "function" then
			define("delfile", function(p) files[norm(p)] = nil end)
		end
		if typeof(listfiles) ~= "function" then
			define("listfiles", function(dir)
				dir = norm(dir)
				local out = {}
				for path in pairs(files) do
					if parent(path) == dir then out[#out + 1] = path end
				end
				for f in pairs(folders) do
					if f ~= dir and parent(f) == dir then out[#out + 1] = f end
				end
				return out
			end)
		end
	end
end

do
	local getcustom = (typeof(getcustomasset) == "function" and getcustomasset)
		or g("getsynasset")
		or (syn and syn.getcustomasset)
	if getcustom then
		note("getcustomasset")
		if typeof(getcustomasset) ~= "function" then
			define("getcustomasset", getcustom); mark("getcustomasset", "aliased")
		end
	else
		mark("getcustomasset", "unavailable (URL images will be blank)")
	end
end

do
	if typeof(gethui) == "function" then
		note("gethui")
	else
		define("gethui", function() return resolveGuiHost() end)
		mark("gethui", "shimmed (verified GUI host: CoreGui or PlayerGui)")
	end
end

do
	if typeof(fireproximityprompt) == "function" then
		note("fireproximityprompt")
	else
		local aliased = g("fireproximityprompt")
		if typeof(aliased) == "function" then
			define("fireproximityprompt", aliased); mark("fireproximityprompt", "aliased")
		else
			mark("fireproximityprompt", "unavailable (Auto Loot / Refill will not fire)")
		end
	end

	if typeof(firesignal) == "function" then
		note("firesignal")
	else
		local aliased = g("firesignal") or (syn and syn.firesignal)
		if typeof(aliased) == "function" then
			define("firesignal", aliased); mark("firesignal", "aliased")
		else
			mark("firesignal", "unavailable (button-click features use remote fallback)")
		end
	end
end

local patchedList = {}
for k, v in pairs(report.patched) do patchedList[#patchedList + 1] = k .. " = " .. v end
if #patchedList == 0 then
	warn("[SYMBIOS-COMPAT] executor '" .. report.executor .. "': no shims needed, fully supported.")
else
	warn("[SYMBIOS-COMPAT] executor '" .. report.executor .. "': applied "
		.. #patchedList .. " shim(s):\n  - " .. table.concat(patchedList, "\n  - "))
end

local uiOk, uiErr = pcall(function()
	local COL = {
		panel = Color3.fromRGB(15, 15, 15),
		raise = Color3.fromRGB(24, 24, 24),
		ink   = Color3.fromRGB(240, 240, 240),
		dim   = Color3.fromRGB(152, 152, 152),
		line  = Color3.fromRGB(36, 36, 36),
		ok    = Color3.fromRGB(120, 230, 150),
		warnc = Color3.fromRGB(235, 200, 120),
	}
	local FONT = Font.new("rbxasset://fonts/families/RobotoMono.json")
	local FONTB = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold)

	local host = resolveGuiHost()
	if not host then return end

	for _, c in ipairs(host:GetChildren()) do
		if c:IsA("ScreenGui") and c.Name == "SYMBIOS_COMPAT_STATUS" then c:Destroy() end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "SYMBIOS_COMPAT_STATUS"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2147483647
	gui.IgnoreGuiInset = true
	gui.Parent = host

	local function mk(class, props, parent)
		local i = Instance.new(class)
		for k, v in pairs(props) do i[k] = v end
		i.Parent = parent
		return i
	end

	local card = mk("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -160),
		Size = UDim2.fromOffset(360, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = COL.panel,
		BorderSizePixel = 0,
	}, gui)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, card)
	mk("UIStroke", { Color = COL.line, Thickness = 1 }, card)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
	}, card)
	local layout = mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, card)

	local ord = 0
	local function nextOrder() ord = ord + 1; return ord end

	local header = mk("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = nextOrder(),
	}, card)
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, 0),
		FontFace = FONTB, Text = "SYMBIOS  COMPAT", TextSize = 14,
		TextColor3 = COL.ink, TextXAlignment = Enum.TextXAlignment.Left,
	}, header)
	local closeBtn = mk("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(20, 20), BackgroundColor3 = COL.raise,
		FontFace = FONTB, Text = "x", TextSize = 14, TextColor3 = COL.dim,
		AutoButtonColor = true,
	}, header)
	mk("UICorner", { CornerRadius = UDim.new(0, 4) }, closeBtn)

	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16),
		FontFace = FONT, Text = "executor: " .. tostring(report.executor),
		TextSize = 12, TextColor3 = COL.dim, LayoutOrder = nextOrder(),
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)

	local summary = (#patchedList == 0)
		and "fully supported, no shims needed"
		or (#patchedList .. " shim(s) applied for this executor")
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16),
		FontFace = FONT, Text = summary, TextSize = 12,
		TextColor3 = (#patchedList == 0) and COL.ok or COL.warnc,
		LayoutOrder = nextOrder(), TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y,
	}, card)

	mk("Frame", {
		BackgroundColor3 = COL.line, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1), LayoutOrder = nextOrder(),
	}, card)

	local function row(dot, dotCol, text)
		local r = mk("Frame", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16),
			LayoutOrder = nextOrder(), AutomaticSize = Enum.AutomaticSize.Y,
		}, card)
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 16),
			FontFace = FONTB, Text = dot, TextSize = 12, TextColor3 = dotCol,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, r)
		mk("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -16, 0, 16), FontFace = FONT, Text = text,
			TextSize = 12, TextColor3 = COL.ink, TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y,
		}, r)
	end

	for k in pairs(report.present) do row(">", COL.ok, k .. " ok") end
	for k, v in pairs(report.patched) do row("+", COL.warnc, k .. ": " .. v) end

	card:TweenPosition(UDim2.new(0.5, 0, 0, 16), Enum.EasingDirection.Out,
		Enum.EasingStyle.Quad, 0.25, true)

	local dismissed = false
	local function dismiss()
		if dismissed then return end
		dismissed = true
		pcall(function()
			card:TweenPosition(UDim2.new(0.5, 0, 0, -180), Enum.EasingDirection.In,
				Enum.EasingStyle.Quad, 0.2, true)
		end)
		task.delay(0.25, function() gui:Destroy() end)
	end
	closeBtn.MouseButton1Click:Connect(dismiss)
	task.delay(8, dismiss)
end)
if not uiOk then
	warn("[SYMBIOS-COMPAT] status panel failed to draw: " .. tostring(uiErr))
end

genv.__SYMBIOS_COMPAT = report
return report
