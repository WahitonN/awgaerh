if getgenv().DMArenaClient_Unload then
    pcall(getgenv().DMArenaClient_Unload)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function SafeWaitForChild(parent, name, timeout)
    if not parent then return nil end
    local ok, res = pcall(function()
        return parent:WaitForChild(name, timeout or 5)
    end)
    return ok and res or nil
end

local function SafeRequire(inst)
    if not inst then return nil end
    local ok, mod = pcall(require, inst)
    return ok and mod or nil
end

local State = {
    Unloaded = false,
    MenuOpen = true,
    ActiveTab = 1,
    CurrentTool = nil,
    CurrentToolModule = nil,
    Connections = {},
    ESPObjects = {},
    Friends = {},
    MenuDrawings = {},
    Hooks = {},
    DraggingMenu = false,
    DragOffset = Vector2.new(0, 0),
    DraggingSlider = nil,
    MenuPos = Vector2.new(60, 120),
    MenuSize = Vector2.new(310, 355),
}

local Config = {
    Aim = {
        Enabled = true,
        TeamCheck = true,
        FriendCheck = true,
        VisibleCheck = true,
        ForceFieldCheck = true,
        FOV = 160,
        ShowFOV = true,
        FOVColor = Color3.fromRGB(255, 255, 255),
        FOVThickness = 1.5,
        FOVTransparency = 0.8,
        TargetPart = "Head",
        MaxDistance = 1500,
        Prediction = true,
    },
    ESP = {
        Enabled = true,
        TeamCheck = true,
        HighlightFriends = true,
        VisibleCheck = true,
        MaxDistance = 1500,
        Box = true,
        Skeleton = true,
        Name = true,
        Health = true,
        Distance = true,
        Weapon = true,
        VisibleColor = Color3.fromRGB(90, 255, 130),
        HiddenColor = Color3.fromRGB(255, 85, 85),
        FriendColor = Color3.fromRGB(0, 255, 100),
        BoxThickness = 1.5,
        SkeletonThickness = 1.2,
        Transparency = 1,
    },
}

local TARGET_PARTS = { "Head", "UpperTorso", "HumanoidRootPart", "Nearest", "Random" }
local CONFIG_FOLDER = "DMArenaClient"
local CONFIG_FILE = CONFIG_FOLDER .. "/config.json"

local function AddConnection(signal, fn)
    local conn = signal:Connect(function(...)
        if State.Unloaded then return end
        pcall(fn, ...)
    end)
    table.insert(State.Connections, conn)
    return conn
end

AddConnection(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    Camera = Workspace.CurrentCamera
end)

local function CheckFriend(player)
    if not player or player == LocalPlayer then return end
    local uid = player.UserId
    if not uid or uid <= 0 then return end
    task.spawn(function()
        if State.Unloaded then return end
        local ok, isFriend = pcall(function()
            return LocalPlayer:IsFriendsWith(uid)
        end)
        if ok and not State.Unloaded then
            State.Friends[uid] = (isFriend == true)
        end
    end)
end

local function IsFriend(player)
    return player ~= nil and State.Friends[player.UserId] == true
end

for _, p in ipairs(Players:GetPlayers()) do
    CheckFriend(p)
end
AddConnection(Players.PlayerAdded, CheckFriend)
AddConnection(Players.PlayerRemoving, function(p)
    if p and p.UserId then
        State.Friends[p.UserId] = nil
    end
end)

local function SaveConfig()
    if not writefile then return end
    if makefolder and isfolder and not isfolder(CONFIG_FOLDER) then
        makefolder(CONFIG_FOLDER)
    end
    local serializable = {
        Aim = {
            Enabled = Config.Aim.Enabled,
            TeamCheck = Config.Aim.TeamCheck,
            FriendCheck = Config.Aim.FriendCheck,
            VisibleCheck = Config.Aim.VisibleCheck,
            ForceFieldCheck = Config.Aim.ForceFieldCheck,
            FOV = Config.Aim.FOV,
            ShowFOV = Config.Aim.ShowFOV,
            FOVThickness = Config.Aim.FOVThickness,
            FOVTransparency = Config.Aim.FOVTransparency,
            TargetPart = Config.Aim.TargetPart,
            MaxDistance = Config.Aim.MaxDistance,
            Prediction = Config.Aim.Prediction,
        },
        ESP = {
            Enabled = Config.ESP.Enabled,
            TeamCheck = Config.ESP.TeamCheck,
            HighlightFriends = Config.ESP.HighlightFriends,
            VisibleCheck = Config.ESP.VisibleCheck,
            MaxDistance = Config.ESP.MaxDistance,
            Box = Config.ESP.Box,
            Skeleton = Config.ESP.Skeleton,
            Name = Config.ESP.Name,
            Health = Config.ESP.Health,
            Distance = Config.ESP.Distance,
            Weapon = Config.ESP.Weapon,
            BoxThickness = Config.ESP.BoxThickness,
            SkeletonThickness = Config.ESP.SkeletonThickness,
            Transparency = Config.ESP.Transparency,
        },
    }
    pcall(writefile, CONFIG_FILE, HttpService:JSONEncode(serializable))
end

local function LoadConfig()
    if not readfile or not isfile or not isfile(CONFIG_FILE) then return end
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(readfile(CONFIG_FILE))
    end)
    if not ok or type(decoded) ~= "table" then return end
    for section, tbl in pairs(decoded) do
        if Config[section] and type(tbl) == "table" then
            for k, v in pairs(tbl) do
                if Config[section][k] ~= nil then
                    Config[section][k] = v
                end
            end
        end
    end
end

LoadConfig()

local function CreateDrawing(className, props)
    local obj = Drawing.new(className)
    for k, v in pairs(props) do
        obj[k] = v
    end
    return obj
end

local TAB_NAMES = { "Combat", "Visuals", "Config" }

local MenuItems = {
    [1] = {
        { kind = "toggle", label = "Assist Active", get = function() return Config.Aim.Enabled end, set = function(v) Config.Aim.Enabled = v end },
        { kind = "toggle", label = "Ignore Allies", get = function() return Config.Aim.TeamCheck end, set = function(v) Config.Aim.TeamCheck = v end },
        { kind = "toggle", label = "Ignore Friends", get = function() return Config.Aim.FriendCheck end, set = function(v) Config.Aim.FriendCheck = v end },
        { kind = "toggle", label = "Line of Sight", get = function() return Config.Aim.VisibleCheck end, set = function(v) Config.Aim.VisibleCheck = v end },
        { kind = "toggle", label = "Shield Check", get = function() return Config.Aim.ForceFieldCheck end, set = function(v) Config.Aim.ForceFieldCheck = v end },
        { kind = "toggle", label = "Lead Target", get = function() return Config.Aim.Prediction end, set = function(v) Config.Aim.Prediction = v end },
        { kind = "cycle", label = "Hitbox", get = function() return Config.Aim.TargetPart end, cycle = function()
            local idx = table.find(TARGET_PARTS, Config.Aim.TargetPart) or 1
            Config.Aim.TargetPart = TARGET_PARTS[(idx % #TARGET_PARTS) + 1]
        end },
        { kind = "slider", label = "Ring Radius", min = 20, max = 600, step = 5, get = function() return Config.Aim.FOV end, set = function(v) Config.Aim.FOV = v end },
        { kind = "toggle", label = "Draw Ring", get = function() return Config.Aim.ShowFOV end, set = function(v) Config.Aim.ShowFOV = v end },
        { kind = "slider", label = "Max Range", min = 100, max = 4200, step = 50, get = function() return Config.Aim.MaxDistance end, set = function(v) Config.Aim.MaxDistance = v end },
    },
    [2] = {
        { kind = "toggle", label = "Overlay Active", get = function() return Config.ESP.Enabled end, set = function(v) Config.ESP.Enabled = v end },
        { kind = "toggle", label = "Ignore Allies", get = function() return Config.ESP.TeamCheck end, set = function(v) Config.ESP.TeamCheck = v end },
        { kind = "toggle", label = "Friend Green", get = function() return Config.ESP.HighlightFriends end, set = function(v) Config.ESP.HighlightFriends = v end },
        { kind = "toggle", label = "Sight Color", get = function() return Config.ESP.VisibleCheck end, set = function(v) Config.ESP.VisibleCheck = v end },
        { kind = "toggle", label = "2D Frame", get = function() return Config.ESP.Box end, set = function(v) Config.ESP.Box = v end },
        { kind = "toggle", label = "Bones (R15/R6)", get = function() return Config.ESP.Skeleton end, set = function(v) Config.ESP.Skeleton = v end },
        { kind = "toggle", label = "Player Tag", get = function() return Config.ESP.Name end, set = function(v) Config.ESP.Name = v end },
        { kind = "toggle", label = "Vitality Bar", get = function() return Config.ESP.Health end, set = function(v) Config.ESP.Health = v end },
        { kind = "toggle", label = "Range Text", get = function() return Config.ESP.Distance end, set = function(v) Config.ESP.Distance = v end },
        { kind = "toggle", label = "Equipped Gear", get = function() return Config.ESP.Weapon end, set = function(v) Config.ESP.Weapon = v end },
        { kind = "slider", label = "Max Range", min = 100, max = 4200, step = 50, get = function() return Config.ESP.MaxDistance end, set = function(v) Config.ESP.MaxDistance = v end },
    },
    [3] = {
        { kind = "button", label = "Save Settings", action = SaveConfig },
        { kind = "button", label = "Load Settings", action = LoadConfig },
        { kind = "button", label = "Unload Script", action = function()
            if getgenv().DMArenaClient_Unload then
                getgenv().DMArenaClient_Unload()
            end
        end },
    },
}

local MAX_ROWS = 11
local MenuUI = {
    Bg = CreateDrawing("Square", { Filled = true, Color = Color3.fromRGB(18, 18, 22), Transparency = 0.92, Visible = false, ZIndex = 10 }),
    Border = CreateDrawing("Square", { Filled = false, Color = Color3.fromRGB(65, 65, 80), Thickness = 1.5, Visible = false, ZIndex = 11 }),
    Header = CreateDrawing("Square", { Filled = true, Color = Color3.fromRGB(28, 28, 36), Transparency = 1, Visible = false, ZIndex = 11 }),
    Title = CreateDrawing("Text", { Text = "DM Arena [Home]", Size = 15, Color = Color3.fromRGB(240, 240, 245), Outline = true, Visible = false, ZIndex = 12 }),
    Tabs = {},
    Rows = {},
}
table.insert(State.MenuDrawings, MenuUI.Bg)
table.insert(State.MenuDrawings, MenuUI.Border)
table.insert(State.MenuDrawings, MenuUI.Header)
table.insert(State.MenuDrawings, MenuUI.Title)

for i = 1, #TAB_NAMES do
    local tabBg = CreateDrawing("Square", { Filled = true, Transparency = 1, Visible = false, ZIndex = 11 })
    local tabTxt = CreateDrawing("Text", { Text = TAB_NAMES[i], Size = 13, Center = true, Outline = true, Visible = false, ZIndex = 12 })
    MenuUI.Tabs[i] = { Bg = tabBg, Text = tabTxt }
    table.insert(State.MenuDrawings, tabBg)
    table.insert(State.MenuDrawings, tabTxt)
end

for i = 1, MAX_ROWS do
    local rowBg = CreateDrawing("Square", { Filled = true, Color = Color3.fromRGB(26, 26, 32), Transparency = 0.9, Visible = false, ZIndex = 11 })
    local rowLabel = CreateDrawing("Text", { Size = 13, Color = Color3.fromRGB(225, 225, 232), Outline = true, Visible = false, ZIndex = 13 })
    local rowVal = CreateDrawing("Text", { Size = 13, Color = Color3.fromRGB(160, 220, 255), Outline = true, Visible = false, ZIndex = 13 })
    local sliderFill = CreateDrawing("Square", { Filled = true, Color = Color3.fromRGB(70, 140, 255), Transparency = 0.65, Visible = false, ZIndex = 12 })
    MenuUI.Rows[i] = { Bg = rowBg, Label = rowLabel, Value = rowVal, Fill = sliderFill }
    table.insert(State.MenuDrawings, rowBg)
    table.insert(State.MenuDrawings, rowLabel)
    table.insert(State.MenuDrawings, rowVal)
    table.insert(State.MenuDrawings, sliderFill)
end

local function PointInRect(pt, pos, size)
    return pt.X >= pos.X and pt.X <= pos.X + size.X and pt.Y >= pos.Y and pt.Y <= pos.Y + size.Y
end

local function RenderMenu()
    local show = State.MenuOpen and not State.Unloaded
    MenuUI.Bg.Visible = show
    MenuUI.Border.Visible = show
    MenuUI.Header.Visible = show
    MenuUI.Title.Visible = show

    if not show then
        for i = 1, #MenuUI.Tabs do
            MenuUI.Tabs[i].Bg.Visible = false
            MenuUI.Tabs[i].Text.Visible = false
        end
        for i = 1, MAX_ROWS do
            local r = MenuUI.Rows[i]
            r.Bg.Visible = false
            r.Label.Visible = false
            r.Value.Visible = false
            r.Fill.Visible = false
        end
        return
    end

    local pos = State.MenuPos
    local size = State.MenuSize
    local items = MenuItems[State.ActiveTab] or {}
    local totalH = 66 + (#items * 28) + 8
    size = Vector2.new(size.X, totalH)
    State.MenuSize = size

    MenuUI.Bg.Position = pos
    MenuUI.Bg.Size = size
    MenuUI.Border.Position = pos
    MenuUI.Border.Size = size
    MenuUI.Header.Position = pos
    MenuUI.Header.Size = Vector2.new(size.X, 28)
    MenuUI.Title.Position = pos + Vector2.new(10, 6)

    local tabW = (size.X - 16) / #TAB_NAMES
    for i = 1, #TAB_NAMES do
        local t = MenuUI.Tabs[i]
        local tPos = Vector2.new(pos.X + 8 + (i - 1) * tabW, pos.Y + 32)
        local tSize = Vector2.new(tabW - 4, 24)
        local active = (i == State.ActiveTab)
        t.Bg.Position = tPos
        t.Bg.Size = tSize
        t.Bg.Color = active and Color3.fromRGB(55, 110, 210) or Color3.fromRGB(32, 32, 40)
        t.Bg.Visible = true
        t.Text.Position = tPos + Vector2.new(tSize.X * 0.5, 5)
        t.Text.Color = active and Color3.new(1, 1, 1) or Color3.fromRGB(180, 180, 190)
        t.Text.Visible = true
    end

    for i = 1, MAX_ROWS do
        local r = MenuUI.Rows[i]
        local item = items[i]
        if not item then
            r.Bg.Visible = false
            r.Label.Visible = false
            r.Value.Visible = false
            r.Fill.Visible = false
        else
            local rPos = Vector2.new(pos.X + 10, pos.Y + 64 + (i - 1) * 28)
            local rSize = Vector2.new(size.X - 20, 24)
            r.Bg.Position = rPos
            r.Bg.Size = rSize
            r.Bg.Visible = true
            r.Label.Text = item.label
            r.Label.Position = rPos + Vector2.new(8, 5)
            r.Label.Visible = true

            if item.kind == "toggle" then
                local val = item.get()
                r.Fill.Visible = false
                r.Value.Text = val and "[ON]" or "[OFF]"
                r.Value.Color = val and Color3.fromRGB(90, 255, 130) or Color3.fromRGB(255, 95, 95)
                r.Value.Position = Vector2.new(rPos.X + rSize.X - 42, rPos.Y + 5)
                r.Value.Visible = true
            elseif item.kind == "cycle" then
                r.Fill.Visible = false
                r.Value.Text = tostring(item.get())
                r.Value.Color = Color3.fromRGB(160, 220, 255)
                r.Value.Position = Vector2.new(rPos.X + rSize.X - 115, rPos.Y + 5)
                r.Value.Visible = true
            elseif item.kind == "slider" then
                local val = item.get()
                local pct = math.clamp((val - item.min) / (item.max - item.min), 0, 1)
                r.Fill.Position = rPos
                r.Fill.Size = Vector2.new(rSize.X * pct, rSize.Y)
                r.Fill.Visible = true
                r.Value.Text = tostring(val)
                r.Value.Color = Color3.new(1, 1, 1)
                r.Value.Position = Vector2.new(rPos.X + rSize.X - 46, rPos.Y + 5)
                r.Value.Visible = true
            elseif item.kind == "button" then
                r.Fill.Visible = false
                r.Value.Text = "[RUN]"
                r.Value.Color = Color3.fromRGB(255, 210, 100)
                r.Value.Position = Vector2.new(rPos.X + rSize.X - 46, rPos.Y + 5)
                r.Value.Visible = true
            end
        end
    end
end

AddConnection(UserInputService.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.Home then
        State.MenuOpen = not State.MenuOpen
        return
    end
    if not State.MenuOpen or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end

    local m = UserInputService:GetMouseLocation()
    local pos = State.MenuPos
    local size = State.MenuSize

    if PointInRect(m, pos, Vector2.new(size.X, 28)) then
        State.DraggingMenu = true
        State.DragOffset = m - pos
        return
    end

    local tabW = (size.X - 16) / #TAB_NAMES
    for i = 1, #TAB_NAMES do
        local tPos = Vector2.new(pos.X + 8 + (i - 1) * tabW, pos.Y + 32)
        if PointInRect(m, tPos, Vector2.new(tabW - 4, 24)) then
            State.ActiveTab = i
            return
        end
    end

    local items = MenuItems[State.ActiveTab] or {}
    for i, item in ipairs(items) do
        local rPos = Vector2.new(pos.X + 10, pos.Y + 64 + (i - 1) * 28)
        local rSize = Vector2.new(size.X - 20, 24)
        if PointInRect(m, rPos, rSize) then
            if item.kind == "toggle" then
                item.set(not item.get())
            elseif item.kind == "cycle" then
                item.cycle()
            elseif item.kind == "button" then
                item.action()
            elseif item.kind == "slider" then
                State.DraggingSlider = { item = item, x = rPos.X, w = rSize.X }
                local pct = math.clamp((m.X - rPos.X) / rSize.X, 0, 1)
                local raw = item.min + pct * (item.max - item.min)
                local snapped = math.clamp(math.floor(raw / item.step + 0.5) * item.step, item.min, item.max)
                item.set(snapped)
            end
            return
        end
    end
end)

AddConnection(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        State.DraggingMenu = false
        State.DraggingSlider = nil
    end
end)

local AssetsFolder = SafeWaitForChild(ReplicatedStorage, "Assets", 5)
local GunSystemAssets = SafeWaitForChild(AssetsFolder, "GunSystemAssest", 5)
    or SafeWaitForChild(AssetsFolder, "GunSystemAssets", 5)
local GunModules = SafeWaitForChild(GunSystemAssets, "ModuleScript", 5)

local Configuration = SafeRequire(SafeWaitForChild(GunSystemAssets, "Configuration", 5)) or {}
local WeaponVariants = SafeRequire(SafeWaitForChild(GunSystemAssets, "WeaponVariants", 5))
local RaycastHandler = SafeRequire(SafeWaitForChild(GunModules, "RaycastHandler", 5))
local TeamKill = SafeRequire(SafeWaitForChild(GunModules, "TeamKill", 5))

local PlayerScripts = SafeWaitForChild(LocalPlayer, "PlayerScripts", 5)
local CharScripts = SafeWaitForChild(PlayerScripts, "Character", 5)
local GunClientLoader = SafeWaitForChild(CharScripts, "GunClientLoader", 5)
local CombatController = SafeRequire(SafeWaitForChild(GunClientLoader, "CombatController", 5))

local MAX_AIM_ANGLE_RAD = math.rad(Configuration.MaxAcceptedAimAngle or 70)
local SHOT_MAX_REWIND = Configuration.ShotMaxRewind or 0.5
local SHOT_INTERP_WINDOW = Configuration.ShotInterpolationWindow or 0.1
local ALLOW_FF_DAMAGE = Configuration.AllowDamagingWithForceField == true
local RAY_COLLISION_GROUP = Configuration.BulletRayCollisionGroup or "WeaponRay"

local SOFT_IGNORE_TAGS = {}
for _, tag in ipairs(Configuration.BulletSoftIgnoreTags or { "BulletSoftIgnore", "BulletIgnore" }) do
    SOFT_IGNORE_TAGS[tag] = true
end

local PENETRATABLE_NAMES = {}
for _, name in ipairs(Configuration.PenetratablePartNames or { "Penetratable", "SmokeVoxel" }) do
    PENETRATABLE_NAMES[name] = true
end

local function IsAlive(player)
    local char = player.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    return hum ~= nil and root ~= nil and hum.Health > 0
end

local function HasForceField(char)
    return char:FindFirstChildOfClass("ForceField") ~= nil
end

local function IsTeammate(player)
    if player == LocalPlayer then return true end
    if Workspace:GetAttribute("FriendlyFireEnabled") ~= false then
        return false
    end
    if TeamKill and type(TeamKill.IsTeammate) == "function" then
        local ok, res = pcall(TeamKill.IsTeammate, LocalPlayer, player)
        if ok then return res end
    end
    local p1Team = LocalPlayer.Team
    local p2Team = player.Team
    return p1Team ~= nil and p1Team == p2Team and p1Team.Name ~= "Players"
end

local function GetWeaponModule(tool)
    if not tool or not tool:IsA("Tool") then return nil end
    if not WeaponVariants or type(WeaponVariants.Module) ~= "function" then return nil end
    local ok, mod = pcall(WeaponVariants.Module, tool)
    if ok and type(mod) == "table" then
        return mod
    end
    return nil
end

local function RefreshEquippedWeapon()
    local char = LocalPlayer.Character
    if not char then
        State.CurrentTool = nil
        State.CurrentToolModule = nil
        return
    end
    local tool = char:FindFirstChildOfClass("Tool")
    State.CurrentTool = tool
    State.CurrentToolModule = GetWeaponModule(tool)
end

local function BindCharacterWeaponTracker(char)
    if not char then return end
    RefreshEquippedWeapon()
    AddConnection(char.ChildAdded, function(child)
        if child:IsA("Tool") then
            RefreshEquippedWeapon()
        end
    end)
    AddConnection(char.ChildRemoved, function(child)
        if child == State.CurrentTool then
            RefreshEquippedWeapon()
        end
    end)
end

local VisRayParams = RaycastParams.new()
VisRayParams.FilterType = Enum.RaycastFilterType.Exclude
VisRayParams.CollisionGroup = RAY_COLLISION_GROUP
VisRayParams.IgnoreWater = true

local function IsPartVisible(origin, targetPart, targetChar)
    local ignoreList = { LocalPlayer.Character, Camera }
    local currentOrigin = origin
    local direction = targetPart.Position - origin
    local maxDist = direction.Magnitude
    if maxDist < 0.01 then return true end
    local unitDir = direction / maxDist

    for _ = 1, 6 do
        VisRayParams.FilterDescendantsInstances = ignoreList
        local result = Workspace:Raycast(currentOrigin, unitDir * maxDist, VisRayParams)
        if not result then
            return true
        end
        local hit = result.Instance
        if hit:IsDescendantOf(targetChar) then
            return true
        end

        local shouldIgnore = false
        if hit:IsA("Accessory") or hit:FindFirstAncestorOfClass("Accessory") then
            shouldIgnore = true
        elseif PENETRATABLE_NAMES[hit.Name] then
            shouldIgnore = true
        elseif hit:GetAttribute("BulletSoftIgnore") or hit:GetAttribute("BulletIgnore") then
            shouldIgnore = true
        else
            for tag in pairs(SOFT_IGNORE_TAGS) do
                if hit:HasTag(tag) then
                    shouldIgnore = true
                    break
                end
            end
        end

        if shouldIgnore then
            table.insert(ignoreList, hit)
            local remaining = maxDist - (result.Position - currentOrigin).Magnitude
            if remaining <= 0.05 then return true end
            currentOrigin = result.Position + unitDir * 0.05
            maxDist = remaining - 0.05
        else
            return false
        end
    end
    return false
end

local R15_PARTS = { "Head", "UpperTorso", "HumanoidRootPart", "LowerTorso" }
local R6_PARTS = { "Head", "Torso", "HumanoidRootPart" }

local function ResolveTargetPart(char)
    local mode = Config.Aim.TargetPart
    if mode == "Random" then
        local pool = char:FindFirstChild("UpperTorso") and R15_PARTS or R6_PARTS
        local chosen = pool[math.random(1, #pool)]
        return char:FindFirstChild(chosen) or char:FindFirstChild("HumanoidRootPart")
    elseif mode == "Nearest" and Camera then
        local mousePos = UserInputService:GetMouseLocation()
        local bestPart, bestDist = nil, math.huge
        local pool = char:FindFirstChild("UpperTorso") and R15_PARTS or R6_PARTS
        for _, name in ipairs(pool) do
            local p = char:FindFirstChild(name)
            if p then
                local vp, onScreen = Camera:WorldToViewportPoint(p.Position)
                if onScreen and vp.Z > 0 then
                    local d = (Vector2.new(vp.X, vp.Y) - mousePos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = p
                    end
                end
            end
        end
        return bestPart or char:FindFirstChild("HumanoidRootPart")
    end
    return char:FindFirstChild(mode)
        or (mode == "UpperTorso" and char:FindFirstChild("Torso"))
        or char:FindFirstChild("HumanoidRootPart")
end

local function PredictPosition(targetPart, originPos, toolModule, isProjectile)
    if not Config.Aim.Prediction then
        return targetPart.Position
    end
    local vel = targetPart.AssemblyLinearVelocity
    if vel.Magnitude < 0.05 then
        return targetPart.Position
    end

    local ping = LocalPlayer:GetNetworkPing()
    if isProjectile then
        local speed = (toolModule and toolModule.BulletSpeed) or 150
        local dist = (targetPart.Position - originPos).Magnitude
        local travelTime = (dist / speed) + (ping * 0.5)
        return targetPart.Position + vel * travelTime
    else
        local rewindCompensation = math.clamp(ping + SHOT_INTERP_WINDOW * 0.5, 0, SHOT_MAX_REWIND)
        return targetPart.Position + vel * (rewindCompensation * 0.35)
    end
end

local function GetBestTarget(originPos, toolModule, isProjectile)
    if not Config.Aim.Enabled or not Camera then return nil, nil end
    if Config.Aim.ForceFieldCheck and not ALLOW_FF_DAMAGE and LocalPlayer.Character and HasForceField(LocalPlayer.Character) then
        return nil, nil
    end

    local mousePos = UserInputService:GetMouseLocation()
    local camLook = Camera.CFrame.LookVector
    local maxRange = math.min(Config.Aim.MaxDistance, (toolModule and toolModule.BulletRange) or Config.Aim.MaxDistance)

    local bestPlayer, bestPos, bestFovDist = nil, nil, Config.Aim.FOV

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and IsAlive(player) then
            if Config.Aim.TeamCheck and IsTeammate(player) then
                continue
            end
            if Config.Aim.FriendCheck and IsFriend(player) then
                continue
            end
            local char = player.Character
            if Config.Aim.ForceFieldCheck and not ALLOW_FF_DAMAGE and HasForceField(char) then
                continue
            end

            local part = ResolveTargetPart(char)
            if not part then continue end

            local dist = (part.Position - originPos).Magnitude
            if dist > maxRange then continue end

            local vp, onScreen = Camera:WorldToViewportPoint(part.Position)
            if not onScreen or vp.Z <= 0 then continue end

            local fovDist = (Vector2.new(vp.X, vp.Y) - mousePos).Magnitude
            if fovDist > bestFovDist then continue end

            local predicted = PredictPosition(part, originPos, toolModule, isProjectile)
            local dirToTarget = (predicted - originPos).Unit
            local angle = math.acos(math.clamp(camLook:Dot(dirToTarget), -1, 1))
            if angle > MAX_AIM_ANGLE_RAD then continue end

            if Config.Aim.VisibleCheck and not IsPartVisible(originPos, part, char) then
                continue
            end

            bestFovDist = fovDist
            bestPlayer = player
            bestPos = predicted
        end
    end

    return bestPlayer, bestPos
end

if hookfunction then
    if RaycastHandler and type(RaycastHandler.Cast) == "function" then
        local okCast, oldCast = pcall(hookfunction, RaycastHandler.Cast, function(muzzlePos, toolModule, ignoreList, a4, isLocalShot, a6, a7, a8, shotData, pelletIndex, ...)
            if not State.Unloaded and isLocalShot == true and type(shotData) == "table" and shotData.aimOrigin then
                local ok, _, predictedPos = pcall(GetBestTarget, shotData.aimOrigin, toolModule or State.CurrentToolModule, false)
                if ok and predictedPos then
                    shotData.direction = (predictedPos - shotData.aimOrigin).Unit
                end
            end
            return State.Hooks.Cast(muzzlePos, toolModule, ignoreList, a4, isLocalShot, a6, a7, a8, shotData, pelletIndex, ...)
        end)
        if okCast then
            State.Hooks.Cast = oldCast
        end
    end

    if CombatController and type(CombatController.Rocket) == "function" then
        local okRocket, oldRocket = pcall(hookfunction, CombatController.Rocket, function(self, tool, toolModule, originCF, goalPos, shotData, ...)
            if not State.Unloaded and originCF then
                local ok, _, predictedPos = pcall(GetBestTarget, originCF.Position, toolModule or State.CurrentToolModule, true)
                if ok and predictedPos then
                    goalPos = predictedPos
                end
            end
            return State.Hooks.Rocket(self, tool, toolModule, originCF, goalPos, shotData, ...)
        end)
        if okRocket then
            State.Hooks.Rocket = oldRocket
        end
    end
end

local FOVCircle = CreateDrawing("Circle", {
    Filled = false,
    Visible = false,
    Color = Config.Aim.FOVColor,
    Thickness = Config.Aim.FOVThickness,
    Transparency = Config.Aim.FOVTransparency,
    Radius = Config.Aim.FOV,
})

local R15_BONES = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
}

local function CreatePlayerESP(player)
    if player == LocalPlayer or State.ESPObjects[player] then return end
    local bones = {}
    for i = 1, 15 do
        bones[i] = CreateDrawing("Line", { Visible = false, Thickness = 1.2 })
    end
    State.ESPObjects[player] = {
        BoxOutline = CreateDrawing("Square", { Visible = false, Filled = false, Color = Color3.new(0, 0, 0), Thickness = 3 }),
        Box = CreateDrawing("Square", { Visible = false, Filled = false, Thickness = 1.5 }),
        HealthBg = CreateDrawing("Line", { Visible = false, Color = Color3.new(0, 0, 0), Thickness = 4 }),
        HealthBar = CreateDrawing("Line", { Visible = false, Thickness = 2 }),
        Name = CreateDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 13, Color = Color3.new(1, 1, 1) }),
        Info = CreateDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 12, Color = Color3.fromRGB(220, 220, 220) }),
        Bones = bones,
    }
end

local function HidePlayerESP(esp)
    esp.BoxOutline.Visible = false
    esp.Box.Visible = false
    esp.HealthBg.Visible = false
    esp.HealthBar.Visible = false
    esp.Name.Visible = false
    esp.Info.Visible = false
    for i = 1, #esp.Bones do
        esp.Bones[i].Visible = false
    end
end

local function RemovePlayerESP(player)
    local esp = State.ESPObjects[player]
    if not esp then return end
    esp.BoxOutline:Remove()
    esp.Box:Remove()
    esp.HealthBg:Remove()
    esp.HealthBar:Remove()
    esp.Name:Remove()
    esp.Info:Remove()
    for i = 1, #esp.Bones do
        esp.Bones[i]:Remove()
    end
    State.ESPObjects[player] = nil
end

for _, p in ipairs(Players:GetPlayers()) do
    CreatePlayerESP(p)
end
AddConnection(Players.PlayerAdded, CreatePlayerESP)
AddConnection(Players.PlayerRemoving, RemovePlayerESP)

AddConnection(RunService.RenderStepped, function()
    if State.Unloaded or not Camera then return end

    local mousePos = UserInputService:GetMouseLocation()

    if State.DraggingMenu then
        State.MenuPos = mousePos - State.DragOffset
    elseif State.DraggingSlider then
        local s = State.DraggingSlider
        local pct = math.clamp((mousePos.X - s.x) / s.w, 0, 1)
        local raw = s.item.min + pct * (s.item.max - s.item.min)
        local snapped = math.clamp(math.floor(raw / s.item.step + 0.5) * s.item.step, s.item.min, s.item.max)
        s.item.set(snapped)
    end
    RenderMenu()

    FOVCircle.Position = mousePos
    FOVCircle.Radius = Config.Aim.FOV
    FOVCircle.Color = Config.Aim.FOVColor
    FOVCircle.Thickness = Config.Aim.FOVThickness
    FOVCircle.Transparency = Config.Aim.FOVTransparency
    FOVCircle.Visible = Config.Aim.Enabled and Config.Aim.ShowFOV

    local espEnabled = Config.ESP.Enabled
    local camPos = Camera.CFrame.Position

    for player, esp in pairs(State.ESPObjects) do
        if not espEnabled or not IsAlive(player) then
            HidePlayerESP(esp)
            continue
        end

        local friendPlayer = Config.ESP.HighlightFriends and IsFriend(player)
        if not friendPlayer and Config.ESP.TeamCheck and IsTeammate(player) then
            HidePlayerESP(esp)
            continue
        end

        local char = player.Character
        local root = char:FindFirstChild("HumanoidRootPart")
        local head = char:FindFirstChild("Head")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not head or not hum then
            HidePlayerESP(esp)
            continue
        end

        local dist = (root.Position - camPos).Magnitude
        if dist > Config.ESP.MaxDistance then
            HidePlayerESP(esp)
            continue
        end

        local rootVP, onScreen = Camera:WorldToViewportPoint(root.Position)
        if not onScreen or rootVP.Z <= 0 then
            HidePlayerESP(esp)
            continue
        end

        local topVP = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
        local botVP = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.8, 0))
        local height = math.max(botVP.Y - topVP.Y, 6)
        local width = height * 0.58
        local x = rootVP.X - width * 0.5
        local y = topVP.Y

        local color
        if friendPlayer then
            color = Config.ESP.FriendColor
        else
            local isVisible = not Config.ESP.VisibleCheck or IsPartVisible(camPos, head, char)
            color = isVisible and Config.ESP.VisibleColor or Config.ESP.HiddenColor
        end
        local alpha = Config.ESP.Transparency

        if Config.ESP.Box then
            esp.BoxOutline.Position = Vector2.new(x, y)
            esp.BoxOutline.Size = Vector2.new(width, height)
            esp.BoxOutline.Transparency = alpha
            esp.BoxOutline.Visible = true

            esp.Box.Position = Vector2.new(x, y)
            esp.Box.Size = Vector2.new(width, height)
            esp.Box.Color = color
            esp.Box.Thickness = Config.ESP.BoxThickness
            esp.Box.Transparency = alpha
            esp.Box.Visible = true
        else
            esp.BoxOutline.Visible = false
            esp.Box.Visible = false
        end

        if Config.ESP.Health then
            local hpRatio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local barX = x - 5
            esp.HealthBg.From = Vector2.new(barX, y)
            esp.HealthBg.To = Vector2.new(barX, y + height)
            esp.HealthBg.Transparency = alpha
            esp.HealthBg.Visible = true

            esp.HealthBar.From = Vector2.new(barX, y + height)
            esp.HealthBar.To = Vector2.new(barX, y + height - (height * hpRatio))
            esp.HealthBar.Color = Color3.fromRGB(255 * (1 - hpRatio), 255 * hpRatio, 60)
            esp.HealthBar.Transparency = alpha
            esp.HealthBar.Visible = true
        else
            esp.HealthBg.Visible = false
            esp.HealthBar.Visible = false
        end

        if Config.ESP.Name then
            esp.Name.Text = player.DisplayName
            esp.Name.Color = friendPlayer and Config.ESP.FriendColor or Color3.new(1, 1, 1)
            esp.Name.Position = Vector2.new(rootVP.X, y - 15)
            esp.Name.Transparency = alpha
            esp.Name.Visible = true
        else
            esp.Name.Visible = false
        end

        if Config.ESP.Distance or Config.ESP.Weapon or Config.ESP.Health then
            local parts = {}
            if Config.ESP.Health then
                table.insert(parts, math.floor(hum.Health) .. "HP")
            end
            if Config.ESP.Distance then
                table.insert(parts, math.floor(dist) .. "m")
            end
            if Config.ESP.Weapon then
                local tool = char:FindFirstChildOfClass("Tool")
                if tool then
                    table.insert(parts, "[" .. tool.Name .. "]")
                end
            end
            esp.Info.Text = table.concat(parts, " | ")
            esp.Info.Color = friendPlayer and Config.ESP.FriendColor or Color3.fromRGB(220, 220, 220)
            esp.Info.Position = Vector2.new(rootVP.X, y + height + 3)
            esp.Info.Transparency = alpha
            esp.Info.Visible = #parts > 0
        else
            esp.Info.Visible = false
        end

        if Config.ESP.Skeleton then
            local boneMap = char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
            for i = 1, #esp.Bones do
                local pair = boneMap[i]
                local line = esp.Bones[i]
                if pair then
                    local p1 = char:FindFirstChild(pair[1])
                    local p2 = char:FindFirstChild(pair[2])
                    if p1 and p2 then
                        local v1, o1 = Camera:WorldToViewportPoint(p1.Position)
                        local v2, o2 = Camera:WorldToViewportPoint(p2.Position)
                        if o1 and o2 and v1.Z > 0 and v2.Z > 0 then
                            line.From = Vector2.new(v1.X, v1.Y)
                            line.To = Vector2.new(v2.X, v2.Y)
                            line.Color = color
                            line.Thickness = Config.ESP.SkeletonThickness
                            line.Transparency = alpha
                            line.Visible = true
                        else
                            line.Visible = false
                        end
                    else
                        line.Visible = false
                    end
                else
                    line.Visible = false
                end
            end
        else
            for i = 1, #esp.Bones do
                esp.Bones[i].Visible = false
            end
        end
    end
end)

if LocalPlayer.Character then
    BindCharacterWeaponTracker(LocalPlayer.Character)
end
AddConnection(LocalPlayer.CharacterAdded, BindCharacterWeaponTracker)

getgenv().DMArenaClient_Unload = function()
    if State.Unloaded then return end
    State.Unloaded = true

    for _, conn in ipairs(State.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(State.Connections)

    pcall(function() FOVCircle:Remove() end)

    for _, d in ipairs(State.MenuDrawings) do
        pcall(function() d:Remove() end)
    end
    table.clear(State.MenuDrawings)

    for player in pairs(State.ESPObjects) do
        RemovePlayerESP(player)
    end

    if hookfunction then
        if State.Hooks.Cast and RaycastHandler and RaycastHandler.Cast then
            pcall(hookfunction, RaycastHandler.Cast, State.Hooks.Cast)
        end
        if State.Hooks.Rocket and CombatController and CombatController.Rocket then
            pcall(hookfunction, CombatController.Rocket, State.Hooks.Rocket)
        end
    end

    getgenv().DMArenaClient_Unload = nil
end
