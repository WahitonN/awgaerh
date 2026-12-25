if getgenv().DMArenaClient_Unload then
    pcall(getgenv().DMArenaClient_Unload)
end

pcall(function()
    if not getconnections or not hookfunction then return end

    local RunService = game:GetService("RunService")
    local LogService = game:GetService("LogService")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer

    local function isNight(fn)
        if type(fn) ~= "function" or not islclosure(fn) then return false end
        local ok, src = pcall(debug.info, fn, "s")
        return ok and type(src) == "string" and src:find("Night", 1, true) ~= nil
    end

    for _, c in ipairs(getconnections(RunService.Heartbeat)) do
        local fn = c.Function
        if isNight(fn) then
            local ok, line = pcall(debug.info, fn, "l")
            if ok and line == 1381 then
                pcall(hookfunction, fn, function() end)
            end
        end
    end

    for _, c in ipairs(getconnections(LogService.MessageOut)) do
        local fn = c.Function
        if isNight(fn) then
            local ok, ups = pcall(debug.getupvalues, fn)
            if ok and type(ups) == "table" then
                for _, u in pairs(ups) do
                    if isNight(u) then
                        local okl, ul = pcall(debug.info, u, "l")
                        if okl and ul == 1762 then
                            pcall(hookfunction, u, function() return false end)
                        end
                    end
                end
            end
            pcall(hookfunction, fn, function() end)
        end
    end

    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    if pg then
        for _, c in ipairs(getconnections(pg.DescendantAdded)) do
            local fn = c.Function
            if isNight(fn) then
                pcall(hookfunction, fn, function() end)
            end
        end
    end
end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local LoaderGui, LoaderCard, LoaderStroke, LoaderTitle, LoaderStage, LoaderStep, LoaderBarBg, LoaderBarFill, LoaderScale
pcall(function()
    local parent = (gethui and gethui()) or CoreGui
    LoaderGui = Instance.new("ScreenGui")
    LoaderGui.Name = "DM_Loader"
    LoaderGui.IgnoreGuiInset = true
    LoaderGui.ResetOnSpawn = false
    LoaderGui.DisplayOrder = 999999
    LoaderGui.Parent = parent

    LoaderCard = Instance.new("Frame")
    LoaderCard.AnchorPoint = Vector2.new(0.5, 0.5)
    LoaderCard.Position = UDim2.fromScale(0.5, 0.5)
    LoaderCard.Size = UDim2.fromOffset(310, 96)
    LoaderCard.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    LoaderCard.BackgroundTransparency = 1
    LoaderCard.BorderSizePixel = 0
    LoaderCard.Parent = LoaderGui

    LoaderScale = Instance.new("UIScale")
    LoaderScale.Scale = 0.96
    LoaderScale.Parent = LoaderCard

    local grad = Instance.new("UIGradient")
    grad.Rotation = 90
    grad.Color = ColorSequence.new(Color3.fromRGB(22, 22, 28), Color3.fromRGB(13, 13, 17))
    grad.Parent = LoaderCard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = LoaderCard

    LoaderStroke = Instance.new("UIStroke")
    LoaderStroke.Color = Color3.fromRGB(48, 48, 58)
    LoaderStroke.Thickness = 1
    LoaderStroke.Transparency = 1
    LoaderStroke.Parent = LoaderCard

    LoaderTitle = Instance.new("TextLabel")
    LoaderTitle.BackgroundTransparency = 1
    LoaderTitle.Position = UDim2.fromOffset(18, 16)
    LoaderTitle.Size = UDim2.new(1, -80, 0, 20)
    LoaderTitle.Font = Enum.Font.GothamBold
    LoaderTitle.Text = "DM Arena"
    LoaderTitle.TextColor3 = Color3.fromRGB(244, 244, 246)
    LoaderTitle.TextTransparency = 1
    LoaderTitle.TextSize = 15
    LoaderTitle.TextXAlignment = Enum.TextXAlignment.Left
    LoaderTitle.Parent = LoaderCard

    LoaderStep = Instance.new("TextLabel")
    LoaderStep.BackgroundTransparency = 1
    LoaderStep.Position = UDim2.fromOffset(18, 17)
    LoaderStep.Size = UDim2.new(1, -36, 0, 18)
    LoaderStep.Font = Enum.Font.Code
    LoaderStep.Text = "0/4"
    LoaderStep.TextColor3 = Color3.fromRGB(125, 125, 140)
    LoaderStep.TextTransparency = 1
    LoaderStep.TextSize = 12
    LoaderStep.TextXAlignment = Enum.TextXAlignment.Right
    LoaderStep.Parent = LoaderCard

    LoaderStage = Instance.new("TextLabel")
    LoaderStage.BackgroundTransparency = 1
    LoaderStage.Position = UDim2.fromOffset(18, 42)
    LoaderStage.Size = UDim2.new(1, -36, 0, 16)
    LoaderStage.Font = Enum.Font.Gotham
    LoaderStage.Text = "Starting"
    LoaderStage.TextColor3 = Color3.fromRGB(155, 155, 170)
    LoaderStage.TextTransparency = 1
    LoaderStage.TextSize = 12
    LoaderStage.TextXAlignment = Enum.TextXAlignment.Left
    LoaderStage.Parent = LoaderCard

    LoaderBarBg = Instance.new("Frame")
    LoaderBarBg.AnchorPoint = Vector2.new(0, 1)
    LoaderBarBg.Position = UDim2.new(0, 18, 1, -18)
    LoaderBarBg.Size = UDim2.new(1, -36, 0, 4)
    LoaderBarBg.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    LoaderBarBg.BackgroundTransparency = 1
    LoaderBarBg.BorderSizePixel = 0
    LoaderBarBg.ClipsDescendants = true
    LoaderBarBg.Parent = LoaderCard

    local barBgCorner = Instance.new("UICorner")
    barBgCorner.CornerRadius = UDim.new(1, 0)
    barBgCorner.Parent = LoaderBarBg

    LoaderBarFill = Instance.new("Frame")
    LoaderBarFill.Size = UDim2.fromScale(0, 1)
    LoaderBarFill.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
    LoaderBarFill.BackgroundTransparency = 1
    LoaderBarFill.BorderSizePixel = 0
    LoaderBarFill.Parent = LoaderBarBg

    local barFillCorner = Instance.new("UICorner")
    barFillCorner.CornerRadius = UDim.new(1, 0)
    barFillCorner.Parent = LoaderBarFill

    local ti = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TweenService:Create(LoaderCard, ti, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(LoaderStroke, ti, { Transparency = 0 }):Play()
    TweenService:Create(LoaderTitle, ti, { TextTransparency = 0 }):Play()
    TweenService:Create(LoaderStep, ti, { TextTransparency = 0 }):Play()
    TweenService:Create(LoaderStage, ti, { TextTransparency = 0 }):Play()
    TweenService:Create(LoaderBarBg, ti, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(LoaderBarFill, ti, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(LoaderScale, ti, { Scale = 1 }):Play()
end)

local function SetLoaderStage(text, step, total, pct)
    pcall(function()
        if LoaderStage then LoaderStage.Text = text end
        if LoaderStep then LoaderStep.Text = tostring(step) .. "/" .. tostring(total) end
        if LoaderBarFill then
            TweenService:Create(LoaderBarFill, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(math.clamp(pct, 0, 1), 1),
            }):Play()
        end
    end)
    task.wait(0.15)
end

local function CloseLoader()
    pcall(function()
        local ti = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if LoaderCard then TweenService:Create(LoaderCard, ti, { BackgroundTransparency = 1 }):Play() end
        if LoaderStroke then TweenService:Create(LoaderStroke, ti, { Transparency = 1 }):Play() end
        if LoaderTitle then TweenService:Create(LoaderTitle, ti, { TextTransparency = 1 }):Play() end
        if LoaderStep then TweenService:Create(LoaderStep, ti, { TextTransparency = 1 }):Play() end
        if LoaderStage then TweenService:Create(LoaderStage, ti, { TextTransparency = 1 }):Play() end
        if LoaderBarBg then TweenService:Create(LoaderBarBg, ti, { BackgroundTransparency = 1 }):Play() end
        if LoaderBarFill then TweenService:Create(LoaderBarFill, ti, { BackgroundTransparency = 1 }):Play() end
        if LoaderScale then TweenService:Create(LoaderScale, ti, { Scale = 0.96 }):Play() end
    end)
    task.wait(0.33)
    pcall(function()
        if LoaderGui then LoaderGui:Destroy() end
    end)
end

SetLoaderStage("Bypassing client checks", 1, 4, 0.25)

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
    CurrentTool = nil,
    CurrentToolModule = nil,
    Connections = {},
    ESPObjects = {},
    Friends = {},
    VisCache = {},
    TeamCache = {},
    Hooks = {},
    OrigLighting = {
        GlobalShadows = Lighting.GlobalShadows,
        EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
        EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
    },
    OrigPostFX = {},
    OrigAtmosphere = {},
    OrigParticles = {},
    OrigPartShadows = {},
    OrigAccTrans = {},
    OrigBodyTrans = {},
    OrigPlayerLights = {},
    OrigBillboards = {},
    OrigHighlights = {},
    OrigClientScripts = {},
    DisabledRbxSoundConns = {},
    LastAvatarCullTime = 0,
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
    Optimize = {
        StopClientFX = false,
        MuteRbxSounds = false,
        CullFarPlayers = false,
        StripPlayerFX = false,
        HideNameTags = false,
        HideGroupGlow = false,
        DisableShadows = false,
        DisablePostFX = false,
        ReduceReflections = false,
        ThrottleESPRays = true,
    },
}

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

local function IsPostFX(inst)
    return inst:IsA("BloomEffect")
        or inst:IsA("BlurEffect")
        or inst:IsA("DepthOfFieldEffect")
        or inst:IsA("SunRaysEffect")
end

local function IsParticleObj(inst)
    return inst:IsA("ParticleEmitter")
        or inst:IsA("Trail")
        or inst:IsA("Beam")
        or inst:IsA("Fire")
        or inst:IsA("Smoke")
        or inst:IsA("Sparkles")
end

local function ApplyClientFX(disabled)
    pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        if not ps then return end
        local client = ps:FindFirstChild("Client")
        local gameplay = ps:FindFirstChild("Gameplay")
        local targets = {}
        if client then
            local world = client:FindFirstChild("World")
            local char = client:FindFirstChild("Character")
            local combat = client:FindFirstChild("Combat")
            local iface = client:FindFirstChild("Interface")
            if world then
                table.insert(targets, world:FindFirstChild("FoliageWind"))
                table.insert(targets, world:FindFirstChild("LeaderboardPodiumEffects"))
                table.insert(targets, world:FindFirstChild("StreetLights"))
            end
            if char then
                table.insert(targets, char:FindFirstChild("FootstepsClient"))
            end
            if combat then
                table.insert(targets, combat:FindFirstChild("DamageNumbersClient"))
                table.insert(targets, combat:FindFirstChild("KillEffectsClient"))
            end
            if iface then
                table.insert(targets, iface:FindFirstChild("HolographicEntrances"))
            end
        end
        if gameplay then
            table.insert(targets, gameplay:FindFirstChild("DiscoClient"))
        end
        for _, scr in ipairs(targets) do
            if scr and scr:IsA("LocalScript") then
                if State.OrigClientScripts[scr] == nil then
                    State.OrigClientScripts[scr] = scr.Disabled
                end
                scr.Disabled = disabled and true or State.OrigClientScripts[scr]
            end
        end
    end)
end

local function ApplyMuteRbxSounds(muted)
    if not getconnections then return end
    pcall(function()
        if muted then
            for _, c in ipairs(getconnections(RunService.Stepped)) do
                if c.Function and tostring(debug.info(c.Function, "s")):find("RbxCharacterSounds") then
                    pcall(function()
                        c:Disable()
                        table.insert(State.DisabledRbxSoundConns, c)
                    end)
                end
            end
        else
            for _, c in ipairs(State.DisabledRbxSoundConns) do
                pcall(function() c:Enable() end)
            end
            table.clear(State.DisabledRbxSoundConns)
        end
    end)
end

local function ApplyGroupGlow(hidden)
    pcall(function()
        local gh = Workspace:FindFirstChild("GroupHighlights")
        if gh then
            for _, inst in ipairs(gh:GetChildren()) do
                if inst:IsA("Highlight") then
                    if hidden then
                        if State.OrigHighlights[inst] == nil then
                            State.OrigHighlights[inst] = inst.Enabled
                        end
                        inst.Enabled = false
                    elseif State.OrigHighlights[inst] ~= nil then
                        inst.Enabled = State.OrigHighlights[inst]
                    end
                end
            end
        end
    end)
end

local function ApplyNameTags(hidden)
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local pnt = pg and pg:FindFirstChild("PlayerNameTags")
        if pnt then
            for _, inst in ipairs(pnt:GetDescendants()) do
                if inst:IsA("BillboardGui") then
                    if hidden then
                        if State.OrigBillboards[inst] == nil then
                            State.OrigBillboards[inst] = inst.Enabled
                        end
                        inst.Enabled = false
                    elseif State.OrigBillboards[inst] ~= nil then
                        inst.Enabled = State.OrigBillboards[inst]
                    end
                end
            end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                for _, inst in ipairs(p.Character:GetDescendants()) do
                    if inst:IsA("BillboardGui") then
                        if hidden then
                            if State.OrigBillboards[inst] == nil then
                                State.OrigBillboards[inst] = inst.Enabled
                            end
                            inst.Enabled = false
                        elseif State.OrigBillboards[inst] ~= nil then
                            inst.Enabled = State.OrigBillboards[inst]
                        end
                    end
                end
            end
        end
    end)
end

local function SetCharacterFXHidden(char, hideFX, hideBody)
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            if hideFX or hideBody then
                if State.OrigPartShadows[inst] == nil then
                    State.OrigPartShadows[inst] = inst.CastShadow
                end
                inst.CastShadow = false
            elseif State.OrigPartShadows[inst] ~= nil then
                inst.CastShadow = State.OrigPartShadows[inst]
            end

            if inst:FindFirstAncestorOfClass("Accessory") then
                if hideFX or hideBody then
                    if State.OrigAccTrans[inst] == nil then
                        State.OrigAccTrans[inst] = inst.LocalTransparencyModifier
                    end
                    inst.LocalTransparencyModifier = 1
                elseif State.OrigAccTrans[inst] ~= nil then
                    inst.LocalTransparencyModifier = State.OrigAccTrans[inst]
                end
            else
                if hideBody then
                    if State.OrigBodyTrans[inst] == nil then
                        State.OrigBodyTrans[inst] = inst.LocalTransparencyModifier
                    end
                    inst.LocalTransparencyModifier = 1
                elseif State.OrigBodyTrans[inst] ~= nil then
                    inst.LocalTransparencyModifier = State.OrigBodyTrans[inst]
                end
            end
        elseif inst:IsA("Light") then
            if hideFX or hideBody then
                if State.OrigPlayerLights[inst] == nil then
                    State.OrigPlayerLights[inst] = inst.Enabled
                end
                inst.Enabled = false
            elseif State.OrigPlayerLights[inst] ~= nil then
                inst.Enabled = State.OrigPlayerLights[inst]
            end
        elseif IsParticleObj(inst) then
            if hideFX or hideBody then
                if State.OrigParticles[inst] == nil then
                    State.OrigParticles[inst] = inst.Enabled
                end
                inst.Enabled = false
            elseif State.OrigParticles[inst] ~= nil then
                inst.Enabled = State.OrigParticles[inst]
            end
        end
    end
end

local function ApplyStripPlayerFXAll()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            SetCharacterFXHidden(p.Character, Config.Optimize.StripPlayerFX, false)
        end
    end
end

local function RestoreAvatarFX()
    for part, orig in pairs(State.OrigAccTrans) do
        if part.Parent then
            part.LocalTransparencyModifier = orig
        end
    end
    table.clear(State.OrigAccTrans)

    for part, orig in pairs(State.OrigBodyTrans) do
        if part.Parent then
            part.LocalTransparencyModifier = orig
        end
    end
    table.clear(State.OrigBodyTrans)

    for part, orig in pairs(State.OrigPartShadows) do
        if part.Parent then
            part.CastShadow = orig
        end
    end
    table.clear(State.OrigPartShadows)

    for l, orig in pairs(State.OrigPlayerLights) do
        if l.Parent then
            l.Enabled = orig
        end
    end
    table.clear(State.OrigPlayerLights)

    for pe, orig in pairs(State.OrigParticles) do
        if pe.Parent then
            pe.Enabled = orig
        end
    end
    table.clear(State.OrigParticles)
end

local function StepAvatarCull(camPos)
    local now = os.clock()
    if (now - State.LastAvatarCullTime) < 0.25 then return end
    State.LastAvatarCullTime = now

    local maxSq = 160 * 160
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            if root then
                local d = root.Position - camPos
                local isFar = (d.X * d.X + d.Y * d.Y + d.Z * d.Z) > maxSq
                SetCharacterFXHidden(p.Character, Config.Optimize.StripPlayerFX, Config.Optimize.CullFarPlayers and isFar)
            end
        end
    end
end

local function ApplyShadows(enabled)
    pcall(function()
        Lighting.GlobalShadows = enabled and false or State.OrigLighting.GlobalShadows
    end)
end

local function ApplyPostFX(enabled)
    pcall(function()
        for _, container in ipairs({ Lighting, Camera }) do
            if container then
                for _, child in ipairs(container:GetDescendants()) do
                    if IsPostFX(child) then
                        if enabled then
                            if State.OrigPostFX[child] == nil then
                                State.OrigPostFX[child] = child.Enabled
                            end
                            child.Enabled = false
                        elseif State.OrigPostFX[child] ~= nil then
                            child.Enabled = State.OrigPostFX[child]
                        end
                    elseif child:IsA("Atmosphere") then
                        if enabled then
                            if not State.OrigAtmosphere[child] then
                                State.OrigAtmosphere[child] = {
                                    Density = child.Density,
                                    Glare = child.Glare,
                                    Haze = child.Haze,
                                }
                            end
                            child.Density = 0
                            child.Glare = 0
                            child.Haze = 0
                        elseif State.OrigAtmosphere[child] then
                            local o = State.OrigAtmosphere[child]
                            child.Density = o.Density
                            child.Glare = o.Glare
                            child.Haze = o.Haze
                        end
                    end
                end
            end
        end
    end)
end

local function ApplyReflections(enabled)
    pcall(function()
        if enabled then
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
        else
            Lighting.EnvironmentDiffuseScale = State.OrigLighting.EnvironmentDiffuseScale
            Lighting.EnvironmentSpecularScale = State.OrigLighting.EnvironmentSpecularScale
        end
    end)
end

local function ApplyAllOptimizations()
    ApplyClientFX(Config.Optimize.StopClientFX)
    ApplyMuteRbxSounds(Config.Optimize.MuteRbxSounds)
    ApplyStripPlayerFXAll()
    ApplyNameTags(Config.Optimize.HideNameTags)
    ApplyGroupGlow(Config.Optimize.HideGroupGlow)
    ApplyShadows(Config.Optimize.DisableShadows)
    ApplyPostFX(Config.Optimize.DisablePostFX)
    ApplyReflections(Config.Optimize.ReduceReflections)
end

task.spawn(function()
    local pg = SafeWaitForChild(LocalPlayer, "PlayerGui", 5)
    local pnt = SafeWaitForChild(pg, "PlayerNameTags", 5)
    if pnt then
        AddConnection(pnt.DescendantAdded, function(inst)
            if Config.Optimize.HideNameTags and inst:IsA("BillboardGui") then
                if State.OrigBillboards[inst] == nil then
                    State.OrigBillboards[inst] = inst.Enabled
                end
                inst.Enabled = false
            end
        end)
    end
end)

SetLoaderStage("Loading settings & friends", 2, 4, 0.5)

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
    State.VisCache[p] = nil
    State.TeamCache[p] = nil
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
        Optimize = {
            StopClientFX = Config.Optimize.StopClientFX,
            MuteRbxSounds = Config.Optimize.MuteRbxSounds,
            CullFarPlayers = Config.Optimize.CullFarPlayers,
            StripPlayerFX = Config.Optimize.StripPlayerFX,
            HideNameTags = Config.Optimize.HideNameTags,
            HideGroupGlow = Config.Optimize.HideGroupGlow,
            DisableShadows = Config.Optimize.DisableShadows,
            DisablePostFX = Config.Optimize.DisablePostFX,
            ReduceReflections = Config.Optimize.ReduceReflections,
            ThrottleESPRays = Config.Optimize.ThrottleESPRays,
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
    ApplyAllOptimizations()
end

LoadConfig()

SetLoaderStage("Fetching interface", 3, 4, 0.75)

local okUI, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)

if not okUI or not WindUI then
    CloseLoader()
    return
end

SetLoaderStage("Binding combat modules", 4, 4, 1)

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

local function HasForceField(char)
    return char:FindFirstChildOfClass("ForceField") ~= nil
end

local function IsTeammateCached(player)
    if player == LocalPlayer then return true end
    local now = os.clock()
    local cached = State.TeamCache[player]
    if cached and (now - cached.t) < 0.5 then
        return cached.v
    end
    local res = false
    if Workspace:GetAttribute("FriendlyFireEnabled") == false then
        if TeamKill and type(TeamKill.IsTeammate) == "function" then
            local ok, r = pcall(TeamKill.IsTeammate, LocalPlayer, player)
            if ok then res = r end
        else
            local p1Team = LocalPlayer.Team
            local p2Team = player.Team
            res = p1Team ~= nil and p1Team == p2Team and p1Team.Name ~= "Players"
        end
    end
    State.TeamCache[player] = { t = now, v = res }
    return res
end

local function IsAlive(player)
    local char = player.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    return hum ~= nil and root ~= nil and hum.Health > 0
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

local function IsPlayerVisibleCached(player, origin, targetPart, targetChar)
    if not Config.Optimize.ThrottleESPRays then
        return IsPartVisible(origin, targetPart, targetChar)
    end
    local now = os.clock()
    local entry = State.VisCache[player]
    if entry and (now - entry.t) < 0.15 then
        return entry.v
    end
    local vis = IsPartVisible(origin, targetPart, targetChar)
    State.VisCache[player] = { t = now, v = vis }
    return vis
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
            if Config.Aim.TeamCheck and IsTeammateCached(player) then
                continue
            end
            local char = player.Character
            if Config.Aim.FriendCheck and IsFriend(player) then
                continue
            end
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

local function CreateDrawing(className, props)
    local obj = Drawing.new(className)
    for k, v in pairs(props) do
        obj[k] = v
    end
    return obj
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

local function CacheCharacterForESP(esp, char)
    esp.Char = char
    esp.Root = char:FindFirstChild("HumanoidRootPart")
    esp.Head = char:FindFirstChild("Head")
    esp.Hum = char:FindFirstChildOfClass("Humanoid")
    local isR15 = char:FindFirstChild("UpperTorso") ~= nil
    local boneMap = isR15 and R15_BONES or R6_BONES
    local cachedBones = {}
    for i = 1, #boneMap do
        local p1 = char:FindFirstChild(boneMap[i][1])
        local p2 = char:FindFirstChild(boneMap[i][2])
        if p1 and p2 then
            table.insert(cachedBones, { p1, p2 })
        end
    end
    esp.CachedBones = cachedBones
end

local function CreatePlayerESP(player)
    if player == LocalPlayer or State.ESPObjects[player] then return end
    local bones = {}
    for i = 1, 15 do
        bones[i] = CreateDrawing("Line", { Visible = false, Thickness = 1.2 })
    end
    local esp = {
        BoxOutline = CreateDrawing("Square", { Visible = false, Filled = false, Color = Color3.new(0, 0, 0), Thickness = 3 }),
        Box = CreateDrawing("Square", { Visible = false, Filled = false, Thickness = 1.5 }),
        HealthBg = CreateDrawing("Line", { Visible = false, Color = Color3.new(0, 0, 0), Thickness = 4 }),
        HealthBar = CreateDrawing("Line", { Visible = false, Thickness = 2 }),
        Name = CreateDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 13, Color = Color3.new(1, 1, 1) }),
        Info = CreateDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 12, Color = Color3.fromRGB(220, 220, 220) }),
        Bones = bones,
        IsShown = false,
        Char = nil,
        Root = nil,
        Head = nil,
        Hum = nil,
        CachedBones = {},
    }
    State.ESPObjects[player] = esp
    if player.Character then
        CacheCharacterForESP(esp, player.Character)
    end
    AddConnection(player.CharacterAdded, function(c)
        if Config.Optimize.StripPlayerFX then
            task.defer(SetCharacterFXHidden, c, true, false)
        end
        if Config.Optimize.HideNameTags then
            task.defer(ApplyNameTags, true)
        end
        task.defer(function()
            if c.Parent then
                CacheCharacterForESP(esp, c)
            end
        end)
    end)
end

local function HidePlayerESP(esp)
    if not esp.IsShown then return end
    esp.IsShown = false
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
    local showFov = Config.Aim.Enabled and Config.Aim.ShowFOV
    if showFov then
        FOVCircle.Position = mousePos
        FOVCircle.Radius = Config.Aim.FOV
        FOVCircle.Color = Config.Aim.FOVColor
        FOVCircle.Thickness = Config.Aim.FOVThickness
        FOVCircle.Transparency = Config.Aim.FOVTransparency
        FOVCircle.Visible = true
    elseif FOVCircle.Visible then
        FOVCircle.Visible = false
    end

    local camPos = Camera.CFrame.Position
    if Config.Optimize.CullFarPlayers then
        StepAvatarCull(camPos)
    end

    local espEnabled = Config.ESP.Enabled
    for player, esp in pairs(State.ESPObjects) do
        local char = player.Character
        if not espEnabled or not char then
            HidePlayerESP(esp)
            continue
        end

        if esp.Char ~= char or not esp.Root or not esp.Head or not esp.Hum then
            CacheCharacterForESP(esp, char)
        end

        local root = esp.Root
        local head = esp.Head
        local hum = esp.Hum
        if not root or not head or not hum or hum.Health <= 0 then
            HidePlayerESP(esp)
            continue
        end

        local friendPlayer = Config.ESP.HighlightFriends and IsFriend(player)
        if not friendPlayer and Config.ESP.TeamCheck and IsTeammateCached(player) then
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

        esp.IsShown = true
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
            local isVisible = not Config.ESP.VisibleCheck or IsPlayerVisibleCached(player, camPos, head, char)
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
            local cachedBones = esp.CachedBones
            for i = 1, #esp.Bones do
                local pair = cachedBones[i]
                local line = esp.Bones[i]
                if pair and pair[1].Parent and pair[2].Parent then
                    local v1, o1 = Camera:WorldToViewportPoint(pair[1].Position)
                    local v2, o2 = Camera:WorldToViewportPoint(pair[2].Position)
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

CloseLoader()

local Window = WindUI:CreateWindow({
    Title = "DM Arena",
    Icon = "crosshair",
    Author = "Made by WahitonN",
    Folder = CONFIG_FOLDER,
    Size = UDim2.fromOffset(540, 420),
    Transparent = true,
    Theme = "Dark",
    ToggleKey = Enum.KeyCode.Home,
})

pcall(function() Window:SetToggleKey(Enum.KeyCode.Home) end)

local AimTab = Window:Tab({ Title = "Combat", Icon = "crosshair" })
local ESPTab = Window:Tab({ Title = "Visuals", Icon = "eye" })
local OptTab = Window:Tab({ Title = "Optimize", Icon = "zap" })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

AimTab:Toggle({ Title = "Assist Active", Value = Config.Aim.Enabled, Callback = function(v) Config.Aim.Enabled = v end })
AimTab:Toggle({ Title = "Team Check", Value = Config.Aim.TeamCheck, Callback = function(v) Config.Aim.TeamCheck = v end })
AimTab:Toggle({ Title = "Ignore Friends", Value = Config.Aim.FriendCheck, Callback = function(v) Config.Aim.FriendCheck = v end })
AimTab:Toggle({ Title = "Visible Check", Value = Config.Aim.VisibleCheck, Callback = function(v) Config.Aim.VisibleCheck = v end })
AimTab:Toggle({ Title = "ForceField Check", Value = Config.Aim.ForceFieldCheck, Callback = function(v) Config.Aim.ForceFieldCheck = v end })
AimTab:Toggle({ Title = "Prediction", Value = Config.Aim.Prediction, Callback = function(v) Config.Aim.Prediction = v end })
AimTab:Dropdown({
    Title = "Target Part",
    Values = { "Head", "UpperTorso", "HumanoidRootPart", "Nearest", "Random" },
    Value = Config.Aim.TargetPart,
    Callback = function(v) Config.Aim.TargetPart = v end,
})
AimTab:Slider({ Title = "FOV Radius", Step = 5, Value = { Min = 20, Max = 600, Default = Config.Aim.FOV }, Callback = function(v) Config.Aim.FOV = v end })
AimTab:Toggle({ Title = "Draw Ring", Value = Config.Aim.ShowFOV, Callback = function(v) Config.Aim.ShowFOV = v end })
AimTab:Slider({ Title = "Max Distance", Step = 50, Value = { Min = 100, Max = 4200, Default = Config.Aim.MaxDistance }, Callback = function(v) Config.Aim.MaxDistance = v end })

ESPTab:Toggle({ Title = "Overlay Active", Value = Config.ESP.Enabled, Callback = function(v) Config.ESP.Enabled = v end })
ESPTab:Toggle({ Title = "Team Check", Value = Config.ESP.TeamCheck, Callback = function(v) Config.ESP.TeamCheck = v end })
ESPTab:Toggle({ Title = "Friend Green", Value = Config.ESP.HighlightFriends, Callback = function(v) Config.ESP.HighlightFriends = v end })
ESPTab:Toggle({ Title = "Visible Check", Value = Config.ESP.VisibleCheck, Callback = function(v) Config.ESP.VisibleCheck = v end })
ESPTab:Toggle({ Title = "2D Box", Value = Config.ESP.Box, Callback = function(v) Config.ESP.Box = v end })
ESPTab:Toggle({ Title = "Skeleton (R15/R6)", Value = Config.ESP.Skeleton, Callback = function(v) Config.ESP.Skeleton = v end })
ESPTab:Toggle({ Title = "Name", Value = Config.ESP.Name, Callback = function(v) Config.ESP.Name = v end })
ESPTab:Toggle({ Title = "Health Bar & Text", Value = Config.ESP.Health, Callback = function(v) Config.ESP.Health = v end })
ESPTab:Toggle({ Title = "Distance", Value = Config.ESP.Distance, Callback = function(v) Config.ESP.Distance = v end })
ESPTab:Toggle({ Title = "Weapon", Value = Config.ESP.Weapon, Callback = function(v) Config.ESP.Weapon = v end })
ESPTab:Slider({ Title = "Max Distance", Step = 50, Value = { Min = 100, Max = 4200, Default = Config.ESP.MaxDistance }, Callback = function(v) Config.ESP.MaxDistance = v end })

OptTab:Toggle({ Title = "Stop Client FX", Value = Config.Optimize.StopClientFX, Callback = function(v) Config.Optimize.StopClientFX = v; ApplyClientFX(v) end })
OptTab:Toggle({ Title = "Mute RbxSounds", Value = Config.Optimize.MuteRbxSounds, Callback = function(v) Config.Optimize.MuteRbxSounds = v; ApplyMuteRbxSounds(v) end })
OptTab:Toggle({ Title = "Cull Far Players", Value = Config.Optimize.CullFarPlayers, Callback = function(v) Config.Optimize.CullFarPlayers = v; if not v and not Config.Optimize.StripPlayerFX then RestoreAvatarFX() end end })
OptTab:Toggle({ Title = "Strip Player FX", Value = Config.Optimize.StripPlayerFX, Callback = function(v) Config.Optimize.StripPlayerFX = v; ApplyStripPlayerFXAll() end })
OptTab:Toggle({ Title = "Hide NameTags", Value = Config.Optimize.HideNameTags, Callback = function(v) Config.Optimize.HideNameTags = v; ApplyNameTags(v) end })
OptTab:Toggle({ Title = "Hide GroupGlow", Value = Config.Optimize.HideGroupGlow, Callback = function(v) Config.Optimize.HideGroupGlow = v; ApplyGroupGlow(v) end })
OptTab:Toggle({ Title = "Disable Shadows", Value = Config.Optimize.DisableShadows, Callback = function(v) Config.Optimize.DisableShadows = v; ApplyShadows(v) end })
OptTab:Toggle({ Title = "Disable PostFX", Value = Config.Optimize.DisablePostFX, Callback = function(v) Config.Optimize.DisablePostFX = v; ApplyPostFX(v) end })
OptTab:Toggle({ Title = "No Reflections", Value = Config.Optimize.ReduceReflections, Callback = function(v) Config.Optimize.ReduceReflections = v; ApplyReflections(v) end })
OptTab:Toggle({ Title = "Cache Sight Rays", Value = Config.Optimize.ThrottleESPRays, Callback = function(v) Config.Optimize.ThrottleESPRays = v end })
OptTab:Button({
    Title = "Apply CPU Boost",
    Callback = function()
        Config.Optimize.StopClientFX = true
        Config.Optimize.MuteRbxSounds = true
        Config.Optimize.CullFarPlayers = true
        Config.Optimize.StripPlayerFX = true
        Config.Optimize.HideNameTags = true
        Config.Optimize.HideGroupGlow = true
        Config.Optimize.DisableShadows = true
        Config.Optimize.DisablePostFX = true
        Config.Optimize.ReduceReflections = true
        Config.Optimize.ThrottleESPRays = true
        ApplyAllOptimizations()
    end,
})

SettingsTab:Button({ Title = "Save Config", Callback = SaveConfig })
SettingsTab:Button({ Title = "Load Config", Callback = LoadConfig })
SettingsTab:Button({
    Title = "Unload Client",
    Callback = function()
        if getgenv().DMArenaClient_Unload then
            getgenv().DMArenaClient_Unload()
        end
    end,
})

pcall(function() Window:Open() end)

getgenv().DMArenaClient_Unload = function()
    if State.Unloaded then return end
    State.Unloaded = true

    for _, conn in ipairs(State.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(State.Connections)

    RestoreAvatarFX()
    ApplyNameTags(false)
    ApplyGroupGlow(false)
    ApplyClientFX(false)
    ApplyMuteRbxSounds(false)
    ApplyShadows(false)
    ApplyPostFX(false)
    ApplyReflections(false)

    pcall(function() FOVCircle:Remove() end)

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

    pcall(function() Window:Destroy() end)
    getgenv().DMArenaClient_Unload = nil
end
