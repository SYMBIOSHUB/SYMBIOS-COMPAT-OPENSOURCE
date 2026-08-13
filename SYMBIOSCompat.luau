--[[ =========================================================================
     SYMBIOS · Compatibility Checker  (standalone)
     Tests the executor functions SYMBIOS Hub relies on and shows, in a small
     console-style GUI, which functions exist and which features will work.
     Run on any executor:  loadstring(game:HttpGet("<raw url>"))()
     ========================================================================= ]]

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
if not game:IsLoaded() then game.Loaded:Wait() end
if not Players.LocalPlayer then repeat task.wait() until Players.LocalPlayer end
repeat task.wait() until workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y > 100
local LocalPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

--========================================================================
-- theme + tiny builder
--========================================================================
local C = {
    ground = Color3.fromHex("0a0a0b"), panel = Color3.fromHex("0f0f11"), raise = Color3.fromHex("17171a"),
    ink = Color3.fromHex("f2f2ef"), ink2 = Color3.fromHex("c7c7c2"), label = Color3.fromHex("9a9aa0"),
    dim = Color3.fromHex("74747a"), dim2 = Color3.fromHex("4c4c54"),
    line = Color3.fromHex("242429"), line2 = Color3.fromHex("38383f"),
    ok = Color3.fromHex("7bd88f"), no = Color3.fromHex("e0564e"),
}
local RM = "rbxasset://fonts/families/RobotoMono.json"
local W  = { reg = Enum.FontWeight.Medium, med = Enum.FontWeight.SemiBold, semi = Enum.FontWeight.Bold, bold = Enum.FontWeight.Heavy }
local function mono(w) return Font.new(RM, w or W.med) end
local function new(cls, props, kids)
    local o = Instance.new(cls); for k, v in pairs(props or {}) do o[k] = v end
    for _, c in ipairs(kids or {}) do c.Parent = o end; return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r or 2) }) end
local function stroke(col, th) return new("UIStroke", { Color = col, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function pad(t, r, b, l) return new("UIPadding", { PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b), PaddingLeft = UDim.new(0, l) }) end
local function vlist(g) return new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, g or 0), SortOrder = Enum.SortOrder.LayoutOrder }) end
local function track(s) return (s:gsub(".", "%0 ")):gsub(" $", "") end

--========================================================================
-- run the checks
--========================================================================
local function isfn(v) return type(v) == "function" end
local hasReq = (syn and isfn(syn.request)) or isfn(http_request) or (fluxus and isfn(fluxus.request)) or isfn(request)
local hasAsset = isfn(getcustomasset) or isfn(getsynasset)
local hasFiles = isfn(writefile) and isfn(readfile) and isfn(isfile)
local hasConn = isfn(getconnections)

local exName = "Unknown executor"
pcall(function() exName = (identifyexecutor and select(1, identifyexecutor())) or (getexecutorname and getexecutorname()) or exName end)

local fns = {
    { "getgenv",             isfn(getgenv),               "core · hub tasks" },
    { "game:HttpGet",        isfn(game.HttpGet),          "loader + image fetch" },
    { "gethui",              isfn(gethui),                "UI parent (CoreGui fallback)" },
    { "writefile / readfile",hasFiles,                    "save config + tower" },
    { "fireproximityprompt", isfn(fireproximityprompt),   "Auto Roll" },
    { "getconnections",      hasConn,                     "Auto Trait" },
    { "firesignal",          isfn(firesignal),            "Auto Stop Wave" },
    { "getcustomasset",      hasAsset,                    "logo / custom icons" },
    { "http request",        hasReq,                      "Discord webhook" },
}
local feats = {
    { "Auto Roll",          isfn(fireproximityprompt) },
    { "Auto Trait",         hasConn },
    { "Auto Stop Wave",     isfn(firesignal) or hasConn },
    { "Auto Farm Tower",    hasFiles },
    { "Auto Potion",        true },
    { "Auto Upgrade",       true },
    { "Auto Claim Quest",   true },
    { "Auto Spin Wheel",    true },
    { "Save Config",        hasFiles },
    { "Custom Logo / Icons",hasAsset },
    { "Discord Webhook",    hasReq },
}
local core = isfn(fireproximityprompt) and hasConn and isfn(firesignal)
local okCount = 0; for _, f in ipairs(feats) do if f[2] then okCount += 1 end end
local verdict = core and "FULLY SUPPORTED" or "PARTIAL SUPPORT"

--========================================================================
-- GUI
--========================================================================
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
if not parentGui then parentGui = LocalPlayer:WaitForChild("PlayerGui") end
if parentGui:FindFirstChild("SYMBIOS_COMPAT") then parentGui.SYMBIOS_COMPAT:Destroy() end
local screen = new("ScreenGui", { Name = "SYMBIOS_COMPAT", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 99999, Parent = parentGui })

local WW = 420
local Win = new("Frame", { Parent = screen, BackgroundColor3 = C.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(WW, 0), AutomaticSize = Enum.AutomaticSize.Y }, { corner(3), stroke(C.line2, 1) })
local uiScale = new("UIScale", { Parent = Win })
local function fit() uiScale.Scale = math.min(1, (camera.ViewportSize.X - 24) / WW, (camera.ViewportSize.Y - 20) / math.max(560, Win.AbsoluteSize.Y / math.max(uiScale.Scale, 0.05))) end
fit(); camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
Win:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
-- corner brackets
for _, a in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
    local ax, ay = a[1], a[2]
    local b = new("Frame", { Parent = Win, BackgroundTransparency = 1, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, ax == 0 and -1 or 1, ay, ay == 0 and -1 or 1), Size = UDim2.fromOffset(13, 13) })
    new("Frame", { Parent = b, BackgroundColor3 = C.ink, BorderSizePixel = 0, Size = UDim2.fromOffset(13, 2), AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay) })
    new("Frame", { Parent = b, BackgroundColor3 = C.ink, BorderSizePixel = 0, Size = UDim2.fromOffset(2, 13), AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay) })
end

local body = new("Frame", { Parent = Win, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0) }, { pad(18, 20, 18, 20), vlist(10) })

-- header
local hdr = new("Frame", { Parent = body, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1 })
new("TextLabel", { Parent = hdr, BackgroundTransparency = 1, FontFace = mono(W.bold), Text = track("SYMBIOS"), TextSize = 18, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
new("TextLabel", { Parent = hdr, BackgroundTransparency = 1, FontFace = mono(W.med), Text = "COMPATIBILITY", TextSize = 10, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 14) })
new("TextLabel", { Parent = body, BackgroundTransparency = 1, FontFace = mono(W.med), Text = "> " .. tostring(exName), TextSize = 12, TextColor3 = C.label, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = 2 })

-- verdict banner
local vb = new("Frame", { Parent = body, BackgroundColor3 = C.ground, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3 }, { corner(2), stroke(core and C.ok or C.no, 1), pad(0, 12, 0, 12) })
new("TextLabel", { Parent = vb, BackgroundTransparency = 1, FontFace = mono(W.bold), Text = verdict, TextSize = 13, TextColor3 = core and C.ok or C.no, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -60, 1, 0) })
new("TextLabel", { Parent = vb, BackgroundTransparency = 1, FontFace = mono(W.semi), Text = okCount .. "/" .. #feats, TextSize = 13, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 50, 1, 0) })

-- row helpers
local function statusRow(parent, label, ok, note, order, okTxt, noTxt)
    local r = new("Frame", { Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, note and 30 or 22), LayoutOrder = order })
    new("Frame", { Parent = r, BackgroundColor3 = C.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, 0) })
    new("TextLabel", { Parent = r, BackgroundTransparency = 1, FontFace = mono(W.med), Text = label, TextSize = 12, TextColor3 = C.ink2, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 0, 0, note and 4 or 0), Size = UDim2.new(1, -90, 0, note and 15 or 22) })
    if note then new("TextLabel", { Parent = r, BackgroundTransparency = 1, FontFace = mono(W.med), Text = note, TextSize = 10, TextColor3 = C.dim2, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 0, 0, 18), Size = UDim2.new(1, -90, 0, 12) }) end
    new("TextLabel", { Parent = r, BackgroundTransparency = 1, FontFace = mono(W.semi), Text = ok and okTxt or noTxt, TextSize = 12, TextColor3 = ok and C.ok or C.no, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 86, 1, 0) })
end
local function section(title, order)
    local s = new("Frame", { Parent = body, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order }, { vlist(0) })
    new("TextLabel", { Parent = s, BackgroundTransparency = 1, FontFace = mono(W.semi), Text = title, TextSize = 11, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 0 })
    return s
end

local secF = section("EXECUTOR FUNCTIONS", 4)
for i, f in ipairs(fns) do statusRow(secF, f[1], f[2], f[3], i, "OK", "MISSING") end

local secX = section("FEATURES", 5)
for i, f in ipairs(feats) do statusRow(secX, f[1], f[2], nil, i, "WORKS", "NO") end

-- close
local close = new("TextButton", { Parent = body, AutoButtonColor = false, FontFace = mono(W.semi), Text = "CLOSE", TextSize = 12, TextColor3 = C.ink, BackgroundColor3 = C.raise, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 9 }, { corner(2), stroke(C.line2, 1) })
close.MouseButton1Click:Connect(function() screen:Destroy() end)

-- drag by header
do
    local dragging, ds, sp
    hdr.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true; ds = i.Position; sp = Win.Position end end)
    UIS.InputChanged:Connect(function(i) if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - ds; Win.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end end)
end

-- also print a text report to console
print(("[SYMBIOS COMPAT] %s — %s (%d/%d features)"):format(tostring(exName), verdict, okCount, #feats))
for _, f in ipairs(fns) do print(("  %s %s"):format(f[2] and "[OK]  " or "[MISS]", f[1])) end
