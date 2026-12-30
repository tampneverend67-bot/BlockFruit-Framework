-- ============================================================
-- BLOCK FRUIT CLIENT FRAMEWORK
-- Target: Delta Executor (Android, UNC 8)
-- ============================================================

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

local httpRequest = (syn and syn.request) or (http and http.request) or request

-- ============================================================
-- CONFIG  (edit these — they are the knobs, not the logic)
-- ============================================================
local CONFIG = {
    ESP = {
        enabled      = true,
        players      = true,
        fruits       = true,
        chests       = true,
        fruitNames   = {"Fruit", "Blox Fruit", "Devil Fruit"},   -- name patterns
        chestNames   = {"Chest", "Treasure", "Gift Box"},
        refreshHz    = 4,
    },
    AIMBOT = {
        enabled      = false,
        keybind      = Enum.KeyCode.E,
        fov          = 200,
        smoothness   = 0.35,    -- 0 = snap, 1 = no move
        targetPart   = "Head",
        teamCheck    = false,   -- Blox Fruits has no teams; leave false
    },
    COLLECT = {
        enabled      = true,
        radius       = 400,
        interval     = 0.8,
    },
    SERVERHOP = {
        webhook      = "",      -- paste Discord webhook URL
        placeId      = game.PlaceId,
        minPlayers   = 1,
        maxPlayers   = 12,
    },
    ANTIAFK = { enabled = true },
    FARM = {
        enabled      = false,
        -- filled from RemoteProbe dump; schema below
        remotes      = {},
    },
}

-- ============================================================
-- HTTP helper
-- ============================================================
local function postWebhook(url, payload)
    if not httpRequest or url == "" then return end
    pcall(function()
        httpRequest({
            Url = url,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode(payload),
        })
    end)
end

-- ============================================================
-- UI SHELL  (tabbed, draggable, minimal)
-- ============================================================
local function buildUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "BFramework"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 420, 0, 320)
    main.Position = UDim2.new(0, 20, 0, 60)
    main.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = gui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 28)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
    title.Text = "  Block Fruit Framework"
    title.TextColor3 = Color3.fromRGB(230, 230, 235)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.BorderSizePixel = 0
    title.Parent = main

    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(0, 90, 1, -28)
    tabBar.Position = UDim2.new(0, 0, 0, 28)
    tabBar.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    tabBar.BorderSizePixel = 0
    tabBar.Parent = main

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -90, 1, -28)
    content.Position = UDim2.new(0, 90, 0, 28)
    content.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
    content.BorderSizePixel = 0
    content.Parent = main

    local tabList = Instance.new("UIListLayout")
    tabList.Padding = UDim.new(0, 4)
    tabList.Parent = tabBar

    local pages = {}
    local function addTab(name)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -8, 0, 30)
        btn.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(220, 220, 225)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 13
        btn.BorderSizePixel = 0
        btn.Parent = tabBar

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -8, 1, -8)
        page.Position = UDim2.new(0, 4, 0, 4)
        page.BackgroundTransparency = 1
        page.ScrollBarThickness = 4
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.Parent = content

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 4)
        layout.Parent = page

        pages[name] = page
        btn.MouseButton1Click:Connect(function()
            for _, p in pairs(pages) do p.Visible = false end
            page.Visible = true
        end)
        return page
    end

    local function addToggle(page, label, initial, callback)
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 26)
        row.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
        row.Text = "  " .. label .. (initial and "  [ON]" or "  [OFF]")
        row.TextColor3 = initial and Color3.fromRGB(120, 220, 150) or Color3.fromRGB(180, 180, 190)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.Font = Enum.Font.Gotham
        row.TextSize = 12
        row.BorderSizePixel = 0
        row.Parent = page
        local state = initial
        row.MouseButton1Click:Connect(function()
            state = not state
            row.Text = "  " .. label .. (state and "  [ON]" or "  [OFF]")
            row.TextColor3 = state and Color3.fromRGB(120, 220, 150) or Color3.fromRGB(180, 180, 190)
            callback(state)
        end)
    end

    addTab("Visuals")
    addTab("Combat")
    addTab("Farm")
    addTab("Misc")
    return addTab, addToggle, pages
end

local addTab, addToggle, pages = buildUI()

-- ============================================================
-- ESP MODULE
-- ============================================================
local ESP = {highlights = {}}

local function ensureHighlight(inst, color)
    local h = ESP.highlights[inst]
    if h then return h end
    h = Instance.new("Highlight")
    h.FillColor = color
    h.FillTransparency = 0.65
    h.OutlineColor = color
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = inst
    ESP.highlights[inst] = h
    return h
end

local function clearHighlight(inst)
    local h = ESP.highlights[inst]
    if h then h:Destroy(); ESP.highlights[inst] = nil end
end

local function scanByName(patterns)
    local found = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            for _, pat in ipairs(patterns) do
                if obj.Name:find(pat, 1, true) then
                    found[obj] = true
                    break
                end
            end
        end
    end
    return found
end

local function updateESP()
    if not CONFIG.ESP.enabled then
        for inst in pairs(ESP.highlights) do
            clearHighlight(inst)
        end
        return
    end

    local seen = {}

    if CONFIG.ESP.players then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                seen[plr.Character] = true
                ensureHighlight(plr.Character, Color3.fromRGB(255, 60, 60))
            end
        end
    end

    if CONFIG.ESP.fruits then
        for obj in pairs(scanByName(CONFIG.ESP.fruitNames)) do
            seen[obj] = true
            ensureHighlight(obj, Color3.fromRGB(255, 200, 60))
        end
    end

    if CONFIG.ESP.chests then
        for obj in pairs(scanByName(CONFIG.ESP.chestNames)) do
            seen[obj] = true
            ensureHighlight(obj, Color3.fromRGB(80, 180, 255))
        end
    end

    -- prune
    for inst in pairs(ESP.highlights) do
        if not seen[inst] then
            clearHighlight(inst)
        end
    end
end

-- ============================================================
-- AIMBOT MODULE
-- ============================================================
local AIM = {target = nil}

local function getNearestPlayerInFOV()
    local center = Camera.ViewportSize / 2
    local best, bestDist = nil, math.huge
    local fov = CONFIG.AIMBOT.fov

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local part = plr.Character:FindFirstChild(CONFIG.AIMBOT.targetPart)
                or plr.Character:FindFirstChild("HumanoidRootPart")
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist < fov and dist < bestDist then
                        bestDist = dist
                        best = part
                    end
                end
            end
        end
    end
    return best
end

local function aimStep(dt)
    if not CONFIG.AIMBOT.enabled then return end
    local target = getNearestPlayerInFOV()
    AIM.target = target
    if target then
        local desired = CFrame.new(Camera.CFrame.Position, target.Position)
        Camera.CFrame = Camera.CFrame:Lerp(desired, 1 - CONFIG.AIMBOT.smoothness)
    end
end

-- ============================================================
-- AUTO COLLECT (heuristic teleport to fruit/chest)
-- ============================================================
local function collectStep()
    if not CONFIG.COLLECT.enabled then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local best, bestDist = nil, CONFIG.COLLECT.radius
    for obj in pairs(scanByName(CONFIG.ESP.fruitNames)) do
        local pos = obj:IsA("BasePart") and obj.Position or (obj.PrimaryPart and obj.PrimaryPart.Position)
        if pos then
            local d = (pos - root.Position).Magnitude
            if d < bestDist then bestDist = d; best = pos end
        end
    end

    if best then
        root.CFrame = CFrame.new(best + Vector3.new(0, 3, 0))
    end
end

-- ============================================================
-- ANTI-AFK
-- ============================================================
local function antiAFK()
    if not CONFIG.ANTIAFK.enabled then return end
    LocalPlayer.Idled:Connect(function()
        local vim = game:GetService("VirtualUser")
        vim:CaptureController()
        vim:ClickButton2(Vector2.new())
    end)
end

-- ============================================================
-- SERVER HOP + WEBHOOK
-- ============================================================
local function serverHop()
    if not httpRequest then return end
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(CONFIG.SERVERHOP.placeId)
    local ok, resp = pcall(function()
        return httpRequest({Url = url, Method = "GET"})
    end)
    if not ok or not resp or not resp.Body then return end
    local data = HttpService:JSONDecode(resp.Body)
    for _, srv in ipairs(data.data or {}) do
        if srv.playing < CONFIG.SERVERHOP.maxPlayers then
            postWebhook(CONFIG.SERVERHOP.webhook, {
                username = "Hound",
                content = ("Hopping to server %s (%d players)"):format(srv.id, srv.playing),
            })
            pcall(function()
                TeleportService:TeleportToPlaceInstance(CONFIG.SERVERHOP.placeId, srv.id, LocalPlayer)
            end)
            return
        end
    end
end

-- ============================================================
-- REMOTE PROBE  (the derivation tool — run this first)
-- ============================================================
local function probeRemotes()
    local dump = {events = {}, functions = {}}
    local function walk(parent, prefix)
        for _, obj in ipairs(parent:GetChildren()) do
            local path = prefix .. obj.Name
            if obj:IsA("RemoteEvent") then
                table.insert(dump.events, path)
            elseif obj:IsA("RemoteFunction") then
                table.insert(dump.functions, path)
            elseif obj:IsA("Folder") or obj:IsA("WaitForChild") then
                walk(obj, path .. ".")
            end
        end
    end
    walk(ReplicatedStorage, "ReplicatedStorage.")
    print("[Hound] RemoteEvent dump:")
    for _, e in ipairs(dump.events) do print("  E  " .. e) end
    print("[Hound] RemoteFunction dump:")
    for _, f in ipairs(dump.functions) do print("  F  " .. f) end
    return dump
end

-- ============================================================
-- FARM SKELETON  (needs remote names from probeRemotes)
-- ============================================================
local function farmStep()
    if not CONFIG.FARM.enabled then return end
    -- CONFIG.FARM.remotes expected shape:
    -- {
    --   acceptQuest  = "ReplicatedStorage.Remotes.AcceptQuest",
    --   attack       = "ReplicatedStorage.Remotes.Combat.Attack",
    --   equipFruit   = "ReplicatedStorage.Remotes.EquipFruit",
    -- }
    -- Each key resolves to a RemoteEvent and is fired with the
    -- arguments documented in the game's own client call sites.
    -- Without those names filled, this loop intentionally does nothing.
    local accept = CONFIG.FARM.remotes.acceptQuest
    if accept then
        local path = accept:gsub("^ReplicatedStorage%.", "")
        local remote = ReplicatedStorage
        for part in path:gmatch("[^%.]+") do
            remote = remote:FindFirstChild(part) or remote
        end
        if remote and remote:IsA("RemoteEvent") then
            pcall(function() remote:FireServer() end)
        end
    end
end

-- ============================================================
-- UI WIRING
-- ============================================================
addToggle(pages["Visuals"], "ESP Enabled",       CONFIG.ESP.enabled,   function(v) CONFIG.ESP.enabled = v end)
addToggle(pages["Visuals"], "ESP Players",       CONFIG.ESP.players,   function(v) CONFIG.ESP.players = v end)
addToggle(pages["Visuals"], "ESP Fruits",        CONFIG.ESP.fruits,    function(v) CONFIG.ESP.fruits = v end)
addToggle(pages["Visuals"], "ESP Chests",        CONFIG.ESP.chests,    function(v) CONFIG.ESP.chests = v end)

addToggle(pages["Combat"],  "Aimbot Enabled",    CONFIG.AIMBOT.enabled,  function(v) CONFIG.AIMBOT.enabled = v end)
addToggle(pages["Combat"],  "Auto Collect",      CONFIG.COLLECT.enabled, function(v) CONFIG.COLLECT.enabled = v end)

addToggle(pages["Farm"],    "Farm Enabled",      CONFIG.FARM.enabled,  function(v) CONFIG.FARM.enabled = v end)

addToggle(pages["Misc"],    "Anti-AFK",          CONFIG.ANTIAFK.enabled, function(v) CONFIG.ANTIAFK.enabled = v end)

local hopBtn = Instance.new("TextButton")
hopBtn.Size = UDim2.new(1, 0, 0, 26)
hopBtn.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
hopBtn.Text = "  Server Hop"
hopBtn.TextColor3 = Color3.fromRGB(220, 220, 225)
hopBtn.TextXAlignment = Enum.TextXAlignment.Left
hopBtn.Font = Enum.Font.Gotham
hopBtn.TextSize = 12
hopBtn.BorderSizePixel = 0
hopBtn.Parent = pages["Misc"]
hopBtn.MouseButton1Click:Connect(serverHop)

local probeBtn = hopBtn:Clone()
probeBtn.Text = "  Probe Remotes (print to F9)"
probeBtn.Parent = pages["Misc"]
probeBtn.MouseButton1Click:Connect(probeRemotes)

-- ============================================================
-- LOOPS
-- ============================================================
task.spawn(function()
    while task.wait(1 / CONFIG.ESP.refreshHz) do
        pcall(updateESP)
    end
end)

task.spawn(function()
    while task.wait(CONFIG.COLLECT.interval) do
        pcall(collectStep)
    end
end)

task.spawn(function()
    while task.wait(0.5) do
        pcall(farmStep)
    end
end)

RunService.RenderStepped:Connect(function(dt)
    pcall(aimStep, dt)
end)

antiAFK()

print("[Hound] Framework up. Probe remotes, paste the dump, farm gets cut against it.")
