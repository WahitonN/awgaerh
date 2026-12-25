if getgenv().DMArenaClient_Unload then
    pcall(getgenv().DMArenaClient_Unload)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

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
    VisCache = {},
    TeamCache = {},
    MenuDrawings = {},
    Hooks = {},
    DraggingMenu = false,
    DragOffset = Vector2.new(0, 0),
    DraggingSlider = nil,
    MenuPos = Vector2.new(60, 120),
    MenuSize = Vector2.new(310, 355),
    OrigLighting = {
        GlobalShadows = Lighting.GlobalShadows,
        EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
        EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
    },
    OrigPostFX = {},
    OrigAtmosphere = {},
    OrigClouds = {},
    OrigParticles = {},
    OrigLightShadows = {},
    OrigPartShadows = {},
    OrigMeshLOD = {},
    OrigAccTrans = {},
    OrigPlayerLights = {},
    OrigBillboards = {},
    OrigHighlights = {},
    OrigFoliageDisabled = nil,
    TrackedLights = {},
    TrackedDecals = {},
    LastCullTime = 0,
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
        CullFarAvatars = false,
        StripPlayerFX = false,
        HideNameTags = false,
        HideGroupGlow = false,
        StopFoliageWind = false,
        CullLights = false,
        CullDecals = false,
        PerfMeshLOD = false,
        DisableShadows = false,
        DisablePostFX = false,
        ReduceReflections = false,
        ThrottleESPRays = true,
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

local function ApplyFoliageWind(disabled)
    pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        local client = ps and ps:FindFirstChild("Client")
        local world = client and client:FindFirstChild("World")
        local fw = world and world:FindFirstChild("FoliageWind")
        if fw and fw:IsA("LocalScript") then
            if State.OrigFoliageDisabled == nil then
                State.OrigFoliageDisabled = fw.Disabled
            end
            fw.Disabled = disabled and true or State.OrigFoliageDisabled
        end
    end)
end

local function ApplyGroupGlow(hidden)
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
end

local function ApplyNameTags(hidden)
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
end

local function SetCharacterFXHidden(char, hidden)
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            if hidden then
                if State.OrigPartShadows[inst] == nil then
                    State.OrigPartShadows[inst] = inst.CastShadow
                end
                inst.CastShadow = false
                if inst:FindFirstAncestorOfClass("Accessory") then
                    if State.OrigAccTrans[inst] == nil then
                        State.OrigAccTrans[inst] = inst.LocalTransparencyModifier
                    end
                    inst.LocalTransparencyModifier = 1
                end
            else
                if State.OrigPartShadows[inst] ~= nil then
                    inst.CastShadow = State.OrigPartShadows[inst]
                end
                if State.OrigAccTrans[inst] ~= nil then
                    inst.LocalTransparencyModifier = State.OrigAccTrans[inst]
                end
            end
        elseif inst:IsA("Light") then
            if hidden then
                if State.OrigPlayerLights[inst] == nil then
                    State.OrigPlayerLights[inst] = inst.Enabled
                end
                inst.Enabled = false
            elseif State.OrigPlayerLights[inst] ~= nil then
                inst.Enabled = State.OrigPlayerLights[inst]
            end
        elseif IsParticleObj(inst) then
            if hidden then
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
            SetCharacterFXHidden(p.Character, Config.Optimize.StripPlayerFX)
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

    local maxSq = 100 * 100
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            if root then
                local d = root.Position - camPos
                local isFar = (d.X * d.X + d.Y * d.Y + d.Z * d.Z) > maxSq
                SetCharacterFXHidden(p.Character, Config.Optimize.StripPlayerFX or (Config.Optimize.CullFarAvatars and isFar))
            end
        end
    end
end

local function ApplyShadows(enabled)
    pcall(function()
        Lighting.GlobalShadows = enabled and false or State.OrigLighting.GlobalShadows
    end)
    task.spawn(function()
        local count = 0
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if State.Unloaded then return end
            if inst:IsA("Light") then
                if enabled then
                    if State.OrigLightShadows[inst] == nil then
                        State.OrigLightShadows[inst] = inst.Shadows
                    end
                    inst.Shadows = false
                elseif State.OrigLightShadows[inst] ~= nil then
                    inst.Shadows = State.OrigLightShadows[inst]
                end
            elseif inst:IsA("BasePart") then
                if enabled then
                    if State.OrigPartShadows[inst] == nil then
                        State.OrigPartShadows[inst] = inst.CastShadow
                    end
                    inst.CastShadow = false
                elseif State.OrigPartShadows[inst] ~= nil then
                    inst.CastShadow = State.OrigPartShadows[inst]
                end
            end
            count += 1
            if count % 1200 == 0 then
                task.wait()
            end
        end
    end)
end

local function ApplyMeshLOD(enabled)
    task.spawn(function()
        local count = 0
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if State.Unloaded then return end
            if inst:IsA("MeshPart") then
                if enabled then
                    if State.OrigMeshLOD[inst] == nil then
                        State.OrigMeshLOD[inst] = inst.RenderFidelity
                    end
                    pcall(function()
                        inst.RenderFidelity = Enum.RenderFidelity.Performance
                    end)
                elseif State.OrigMeshLOD[inst] ~= nil then
                    pcall(function()
                        inst.RenderFidelity = State.OrigMeshLOD[inst]
                    end)
                end
            end
            count += 1
            if count % 800 == 0 then
                task.wait()
            end
        end
    end)
end

local function ApplyPostFX(enabled)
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
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("Clouds") then
            if enabled then
                if State.OrigClouds[inst] == nil then
                    State.OrigClouds[inst] = inst.Enabled
                end
                inst.Enabled = false
            elseif State.OrigClouds[inst] ~= nil then
                inst.Enabled = State.OrigClouds[inst]
            end
        end
    end
end

local function IndexCullTargets()
    task.spawn(function()
        local count = 0
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if State.Unloaded then return end
            if inst:IsA("Light") then
                if State.TrackedLights[inst] == nil then
                    State.TrackedLights[inst] = inst.Enabled
                end
            elseif inst:IsA("Decal") or inst:IsA("Texture") then
                if State.TrackedDecals[inst] == nil then
                    State.TrackedDecals[inst] = inst.Transparency
                end
            end
            count += 1
            if count % 1500 == 0 then
                task.wait()
            end
        end
    end)
end

local function RestoreCulledLights()
    for light, orig in pairs(State.TrackedLights) do
        if light.Parent then
            light.Enabled = orig
        else
            State.TrackedLights[light] = nil
        end
    end
end

local function RestoreCulledDecals()
    for decal, orig in pairs(State.TrackedDecals) do
        if decal.Parent then
            decal.Transparency = orig
        else
            State.TrackedDecals[decal] = nil
        end
    end
end

local function StepDistanceCull(camPos)
    local now = os.clock()
    if (now - State.LastCullTime) < 0.35 then return end
    State.LastCullTime = now

    if Config.Optimize.CullLights then
        local maxSq = 120 * 120
        for light, orig in pairs(State.TrackedLights) do
            local p = light.Parent
            if p then
                local pos
                if p:IsA("BasePart") then
                    pos = p.Position
                elseif p:IsA("Attachment") then
                    pos = p.WorldPosition
                end
                if pos then
                    local d = pos - camPos
                    light.Enabled = orig and ((d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= maxSq)
                end
            else
                State.TrackedLights[light] = nil
            end
        end
    end

    if Config.Optimize.CullDecals then
        local maxSq = 120 * 120
        for decal, orig in pairs(State.TrackedDecals) do
            local p = decal.Parent
            if p and p:IsA("BasePart") then
                local d = p.Position - camPos
                decal.Transparency = ((d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= maxSq) and orig or 1
            elseif not p then
                State.TrackedDecals[decal] = nil
            end
        end
    end
end

local function ApplyAllOptimizations()
    ApplyStripPlayerFXAll()
    ApplyNameTags(Config.Optimize.HideNameTags)
    ApplyGroupGlow(Config.Optimize.HideGroupGlow)
    ApplyFoliageWind(Config.Optimize.StopFoliageWind)
    ApplyShadows(Config.Optimize.DisableShadows)
    ApplyMeshLOD(Config.Optimize.PerfMeshLOD)
    ApplyPostFX(Config.Optimize.DisablePostFX)
    ApplyReflections(Config.Optimize.ReduceReflections)
    if not Config.Optimize.CullLights then
        RestoreCulledLights()
    end
    if not Config.Optimize.CullDecals then
        RestoreCulledDecals()
    end
end

IndexCullTargets()

AddConnection(Workspace.DescendantAdded, function(inst)
    if inst:IsA("Light") then
        if State.TrackedLights[inst] == nil then
            State.TrackedLights[inst] = inst.Enabled
        end
        if Config.Optimize.DisableShadows then
            if State.OrigLightShadows[inst] == nil then
                State.OrigLightShadows[inst] = inst.Shadows
            end
            inst.Shadows = false
        end
    elseif inst:IsA("Decal") or inst:IsA("Texture") then
        if State.TrackedDecals[inst] == nil then
            State.TrackedDecals[inst] = inst.Transparency
        end
    elseif Config.Optimize.HideGroupGlow and inst:IsA("Highlight") and inst.Parent and inst.Parent.Name == "GroupHighlights" then
        if State.OrigHighlights[inst] == nil then
            State.OrigHighlights[inst] = inst.Enabled
        end
        inst.Enabled = false
    elseif Config.Optimize.ReduceReflections and inst:IsA("Clouds") then
        if State.OrigClouds[inst] == nil then
            State.OrigClouds[inst] = inst.Enabled
        end
        inst.Enabled = false
    elseif Config.Optimize.DisableShadows and inst:IsA("BasePart") then
        if State.OrigPartShadows[inst] == nil then
            State.OrigPartShadows[inst] = inst.CastShadow
        end
        inst.CastShadow = false
    elseif Config.Optimize.PerfMeshLOD and inst:IsA("MeshPart") then
        if State.OrigMeshLOD[inst] == nil then
            State.OrigMeshLOD[inst] = inst.RenderFidelity
        end
        pcall(function()
            inst.RenderFidelity = Enum.RenderFidelity.Performance
        end)
    end
end)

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
            CullFarAvatars = Config.Optimize.CullFarAvatars,
            StripPlayerFX = Config.Optimize.StripPlayerFX,
            HideNameTags = Config.Optimize.HideNameTags,
            HideGroupGlow = Config.Optimize.HideGroupGlow,
            StopFoliageWind = Config.Optimize.StopFoliageWind,
            CullLights = Config.Optimize.CullLights,
            CullDecals = Config.Optimize.CullDecals,
            PerfMeshLOD = Config.Optimize.PerfMeshLOD,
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

local function CreateDrawing(className, props)
    local obj = Drawing.new(className)
    for k, v in pairs(props) do
        obj[k] = v
    end
    return obj
end

local TAB_NAMES = { "Combat", "Visuals", "Optimize", "Config" }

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
        { kind = "toggle", label = "Strip Player FX", get = function() return Config.Optimize.StripPlayerFX end, set = function(v) Config.Optimize.StripPlayerFX = v; ApplyStripPlayerFXAll() end },
        { kind = "toggle", label = "Cull Far Avatars", get = function() return Config.Optimize.CullFarAvatars end, set = function(v) Config.Optimize.CullFarAvatars = v; if not v and not Config.Optimize.StripPlayerFX then RestoreAvatarFX() end end },
        { kind = "toggle", label = "Hide NameTags", get = function() return Config.Optimize.HideNameTags end, set = function(v) Config.Optimize.HideNameTags = v; ApplyNameTags(v) end },
        { kind = "toggle", label = "Hide GroupGlow", get = function() return Config.Optimize.HideGroupGlow end, set = function(v) Config.Optimize.HideGroupGlow = v; ApplyGroupGlow(v) end },
        { kind = "toggle", label = "Stop FoliageWind", get = function() return Config.Optimize.StopFoliageWind end, set = function(v) Config.Optimize.StopFoliageWind = v; ApplyFoliageWind(v) end },
        { kind = "toggle", label = "Cull Far Lights", get = function() return Config.Optimize.CullLights end, set = function(v) Config.Optimize.CullLights = v; if not v then RestoreCulledLights() end end },
        { kind = "toggle", label = "Cull Far Decals", get = function() return Config.Optimize.CullDecals end, set = function(v) Config.Optimize.CullDecals = v; if not v then RestoreCulledDecals() end end },
        { kind = "toggle", label = "Perf Mesh LOD", get = function() return Config.Optimize.PerfMeshLOD end, set = function(v) Config.Optimize.PerfMeshLOD = v; ApplyMeshLOD(v) end },
        { kind = "toggle", label = "Disable Shadows", get = function() return Config.Optimize.DisableShadows end, set = function(v) Config.Optimize.DisableShadows = v; ApplyShadows(v) end },
        { kind = "toggle", label = "Disable PostFX", get = function() return Config.Optimize.DisablePostFX end, set = function(v) Config.Optimize.DisablePostFX = v; ApplyPostFX(v) end },
        { kind = "toggle", label = "No Reflections", get = function() return Config.Optimize.ReduceReflections end, set = function(v) Config.Optimize.ReduceReflections = v; ApplyReflections(v) end },
        { kind = "button", label = "Apply Crowd Boost", action = function()
            Config.Optimize.StripPlayerFX = true
            Config.Optimize.CullFarAvatars = true
            Config.Optimize.HideNameTags = true
            Config.Optimize.HideGroupGlow = true
            Config.Optimize.StopFoliageWind = true
            Config.Optimize.CullLights = true
            Config.Optimize.CullDecals = true
            Config.Optimize.PerfMeshLOD = true
            Config.Optimize.DisableShadows = true
            Config.Optimize.DisablePostFX = true
            Config.Optimize.ReduceReflections = true
            ApplyAllOptimizations()
        end },
    },
    [4] = {
        { kind = "button", label = "Save Settings", action = SaveConfig },
        { kind = "button", label = "Load Settings", action = LoadConfig },
        { kind = "button", label = "Unload Script", action = function()
            if getgenv().DMArenaClient_Unload then
                getgenv().DMArenaClient_Unload()
            end
        end },
    },
}

local MAX_ROWS = 12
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
            task.defer(SetCharacterFXHidden, c, true)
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

    local camPos = Camera.CFrame.Position
    if Config.Optimize.CullLights or Config.Optimize.CullDecals then
        StepDistanceCull(camPos)
    end
    if Config.Optimize.CullFarAvatars then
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
    ApplyFoliageWind(false)
    RestoreCulledLights()
    RestoreCulledDecals()
    ApplyShadows(false)
    ApplyMeshLOD(false)
    ApplyPostFX(false)
    ApplyReflections(false)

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
