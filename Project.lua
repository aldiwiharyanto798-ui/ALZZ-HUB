-- ============================================================
--  👵 PROJECT ALZZ HUB
--  Script khusus: Night with Grandma (Roblox)
--  Fitur:
--    TAB GRANDMA : ESP Grandma, ESP Player, ESP Key, ESP Custom,
--                  Teleport ke Key, Langkah Senyap (Crouch)
--    TAB MAIN    : WalkSpeed, Jump Power, Infinite Jump,
--                  Noclip, Fly + Analog, Fullbright
--    TAB TELE    : Teleport ke Player, Waypoint, Click TP
--    TAB MISC    : Anti-AFK, FPS Boost, FOV, Rejoin, Server Hop
--  Logo: rbxthumb dari Decal ID (terverifikasi muncul).
-- ============================================================

-- ===== SERVICES =====
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local Lighting          = game:GetService("Lighting")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local LocalPlayer       = Players.LocalPlayer
local Mouse             = LocalPlayer:GetMouse()

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

-- ============================================================
--  LOGO PROJECT ALZZ HUB (rbxthumb, metode terverifikasi)
-- ============================================================
local LOGO_DECAL_ID  = 83987779002234
local LOGO_FILE_NAME = "alzz_logo.png"
local LOGO_IMAGE = ""
pcall(function()
    if getcustomasset and ((not isfile) or isfile(LOGO_FILE_NAME)) then
        LOGO_IMAGE = getcustomasset(LOGO_FILE_NAME) or ""
    end
end)
if LOGO_IMAGE == "" then
    LOGO_IMAGE = "rbxthumb://type=Asset&id=" .. tostring(LOGO_DECAL_ID) .. "&w=420&h=420"
end

-- ============================================================
--  SAVE / LOAD SETTINGS
-- ============================================================
local SETTINGS_FILE = "ProjectALZZ_Settings.json"
local Settings = {
    WalkSpeed = 16, JumpPower = 50, FlySpeed = 50,
    CameraFOV = 70, SilentStep = false,
}
local saveSettings -- forward declaration

pcall(function()
    if isfile and readfile and isfile(SETTINGS_FILE) then
        local decoded = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        for k, v in pairs(decoded) do
            if Settings[k] ~= nil then Settings[k] = v end
        end
    end
end)

saveSettings = function()
    pcall(function()
        if not writefile then return end
        writefile(SETTINGS_FILE, HttpService:JSONEncode({
            WalkSpeed = WalkSpeed, JumpPower = Jump_Power,
            FlySpeed = Fly_Speed, CameraFOV = Camera_FOV,
            SilentStep = Settings.SilentStep,
        }))
    end)
end

-- ============================================================
--  STATE
-- ============================================================
local ESP_Grandma_On   = false
local ESP_Player_On    = false
local ESP_Key_On       = false
local ESP_Custom_On    = false
local ESP_Danger_On    = false -- peringatan Grandma dekat

local KEY_NAMES   = { "Key" }
local customNames = {}

local WalkSpeed       = tonumber(Settings.WalkSpeed) or 16
local Jump_Power      = tonumber(Settings.JumpPower) or 50
local Fly_Speed       = tonumber(Settings.FlySpeed) or 50
local Camera_FOV      = tonumber(Settings.CameraFOV) or 70
local InfJump_On      = false
local TPWalk_On       = false
local TPWalk_Distance = 1
local TPWalk_Last     = 0
local Noclip_On       = false
local Fly_On          = false
local FLY_VERTICAL    = 0
local SilentStep_On   = Settings.SilentStep == true

local ClickTP_On      = false
local AntiAFK_On      = false
local Fullbright_On   = false
local FPSBoost_On     = false
local SavedWayPoint   = nil

local Connections = {}
local function addConnection(c) table.insert(Connections, c) return c end

local function getCharacter() return LocalPlayer and LocalPlayer.Character end
local function getHumanoid()
    local ch = getCharacter()
    return ch and ch:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local ch = getCharacter()
    return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function isTeammate(p)
    return p.Team ~= nil and LocalPlayer.Team ~= nil and p.Team == LocalPlayer.Team
end

-- ============================================================
--  ESP MAKER UNIVERSAL (untuk NPC, Player, dan Objek)
-- ============================================================
local KEY_COLOR = Color3.fromRGB(255, 215, 0) -- kuning emas

local PALETTE = {
    Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 255, 0),
    Color3.fromRGB(0, 170, 255), Color3.fromRGB(255, 0, 170),
    Color3.fromRGB(0, 255, 255), Color3.fromRGB(255, 140, 0),
    Color3.fromRGB(170, 0, 255), Color3.fromRGB(255, 255, 255),
}

local ESP_Registry = {} -- [adornee] = {Highlight=..., Tag=..., Label=..., Source=...}

local function findTagPart(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj:FindFirstChild("HumanoidRootPart", true)
            or obj:FindFirstChild("Head", true)
            or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return obj:FindFirstAncestorOfClass("Model") and obj:FindFirstAncestorOfClass("Model"):FindFirstChildWhichIsA("BasePart", true) or nil
end

local function makeESP(obj, labelText, color, tagName)
    if not obj or not obj.Parent then return end
    local adornee = obj
    if not obj:IsA("BasePart") then
        local model = obj:IsA("Model") and obj or obj:FindFirstAncestorOfClass("Model")
        if model then adornee = model end
    end
    if ESP_Registry[adornee] then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = tagName .. "_HL"
    highlight.FillColor = color
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.45
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = adornee
    highlight.Parent = adornee

    local tagPart = findTagPart(adornee)
    local label = nil
    if tagPart then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = tagName .. "_Tag"
        billboard.Size = UDim2.new(0, 190, 0, 40)
        billboard.StudsOffset = Vector3.new(0, 2.5, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = tagPart
        billboard.Parent = tagPart

        label = Instance.new("TextLabel")
        label.Name = "Info"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = color
        label.TextStrokeTransparency = 0
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.Text = labelText
        label.Parent = billboard
    end

    ESP_Registry[adornee] = {
        Highlight = highlight,
        Tag = tagPart and tagPart:FindFirstChild(tagName .. "_Tag") or nil,
        Label = label,
        SourceObj = obj,
        BaseText = labelText,
    }

    addConnection(adornee.AncestryChanged:Connect(function(_, parent)
        if parent == nil then ESP_Registry[adornee] = nil end
    end))
end

local function removeESP(adornee)
    local entry = ESP_Registry[adornee]
    if not entry then return end
    pcall(function() if entry.Highlight then entry.Highlight:Destroy() end end)
    pcall(function() if entry.Tag then entry.Tag:Destroy() end end)
    ESP_Registry[adornee] = nil
end

local function removeESPWhere(predicate)
    local toRemove = {}
    for adornee, entry in pairs(ESP_Registry) do
        if predicate(adornee, entry) then table.insert(toRemove, adornee) end
    end
    for _, adornee in ipairs(toRemove) do removeESP(adornee) end
end

-- ============================================================
--  DETEKSI GRANDMA (NPC: Humanoid bukan milik player)
-- ============================================================
local function isPlayerCharacter(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end

local function findGrandmas()
    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Humanoid") and obj.Parent and obj.Parent:IsA("Model") then
            local model = obj.Parent
            if model ~= getCharacter() and not isPlayerCharacter(model) then
                local lower = string.lower(model.Name)
                if string.find(lower, "grandma", 1, true)
                    or string.find(lower, "granny", 1, true)
                    or string.find(lower, "nenek", 1, true) then
                    table.insert(list, model)
                end
            end
        end
    end
    -- Fallback: ambil semua NPC Humanoid bila nama tidak cocok
    if #list == 0 then
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Humanoid") and obj.Parent and obj.Parent:IsA("Model") then
                local model = obj.Parent
                if model ~= getCharacter() and not isPlayerCharacter(model)
                    and obj.Health > 0 then
                    table.insert(list, model)
                end
            end
        end
    end
    return list
end

local function findNearestGrandma()
    local myRoot = getRoot()
    if not myRoot then return nil, nil end
    local nearest, nearestDist = nil, math.huge
    for _, model in ipairs(findGrandmas()) do
        local part = findTagPart(model)
        if part then
            local d = (myRoot.Position - part.Position).Magnitude
            if d < nearestDist then
                nearest, nearestDist = model, d
            end
        end
    end
    return nearest, (nearest and nearestDist or nil)
end

local lastGrandmaDist = nil

-- ============================================================
--  ESP PLAYER & KEY & CUSTOM
-- ============================================================
local HL_GRANDMA = "ALZZ_Grandma"
local HL_PLAYER  = "ALZZ_Player"
local HL_KEY     = "ALZZ_Key"
local HL_CUSTOM  = "ALZZ_Custom"

local function applyPlayerESP(player)
    if player == LocalPlayer or not player.Character then return end
    makeESP(player.Character, player.DisplayName, Color3.fromRGB(0, 200, 255), HL_PLAYER)
end

local KEY_TARGET_LOCKED = false  -- true setelah Key pertama ditemukan/diambil
local LockedKeyObj = nil         -- instance Key yang dikunci (tidak diganti-ganti)

local function applyKeyESP()
    -- Mode pencarian terkunci: setelah satu Key ditemukan, ESP
    -- tidak menandai Key lain agar pemain tidak disuruh berpindah
    -- target dan tidak mengejar Key berikutnya terus-menerus.
    if KEY_TARGET_LOCKED and LockedKeyObj and LockedKeyObj.Parent then
        makeESP(LockedKeyObj, "Key", KEY_COLOR, HL_KEY)
        return
    end

    for _, name in ipairs(KEY_NAMES) do
        for _, obj in ipairs(workspace:GetDescendants()) do
            if string.lower(obj.Name) == string.lower(name) then
                local ch = getCharacter()
                if not (ch and obj:IsDescendantOf(ch)) then
                    makeESP(obj, name, KEY_COLOR, HL_KEY)
                    if not KEY_TARGET_LOCKED then
                        KEY_TARGET_LOCKED = true
                        LockedKeyObj = obj
                        print("[PROJECT ALZZ] Target Key dikunci ke satu Key. ESP tidak mencari Key lain.")
                        return
                    end
                end
            end
        end
    end
end

local function applyCustomESP()
    local idx = 0
    for _ in pairs(customNames) do idx = idx + 1 end
    if idx == 0 then return end
    local i = 0
    for lowerName in pairs(customNames) do
        i = i + 1
        local color = PALETTE[((i - 1) % #PALETTE) + 1]
        for _, obj in ipairs(workspace:GetDescendants()) do
            if string.lower(obj.Name) == lowerName then
                local ch = getCharacter()
                if not (ch and obj:IsDescendantOf(ch)) then
                    makeESP(obj, obj.Name, color, HL_CUSTOM)
                end
            end
        end
    end
end

local function refreshAllESP()
    if ESP_Grandma_On then
        for _, model in ipairs(findGrandmas()) do
            makeESP(model, "👵 GRANDMA", Color3.fromRGB(255, 0, 0), HL_GRANDMA)
        end
    end
    if ESP_Player_On then
        for _, p in ipairs(Players:GetPlayers()) do applyPlayerESP(p) end
    end
    if ESP_Key_On then applyKeyESP() end
    if ESP_Custom_On then applyCustomESP() end
end

-- Respawn pemain lain -> ESP ulang
addConnection(Players.PlayerAdded:Connect(function(player)
    addConnection(player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESP_Player_On then applyPlayerESP(player) end
    end))
end))
for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        addConnection(player.CharacterAdded:Connect(function()
            task.wait(0.5)
            if ESP_Player_On then applyPlayerESP(player) end
        end))
    end
end

-- Label jarak real-time + cleanup berkala
task.spawn(function()
    local tickCount = 0
    while true do
        task.wait(0.2)
        tickCount = tickCount + 1
        local myRoot = getRoot()

        if myRoot then
            for adornee, entry in pairs(ESP_Registry) do
                if entry.Label and entry.SourceObj and entry.SourceObj.Parent then
                    local part = findTagPart(entry.SourceObj)
                    if part then
                        local dist = math.floor((myRoot.Position - part.Position).Magnitude)
                        entry.Label.Text = entry.BaseText .. " [" .. dist .. "m]"
                    end
                end
            end
        end

        -- Hitung jarak Grandma terdekat untuk peringatan
        if ESP_Grandma_On or ESP_Danger_On then
            local _, dist = findNearestGrandma()
            lastGrandmaDist = dist
        else
            lastGrandmaDist = nil
        end

        -- Target Key yang terkunci hilang (diambil/pindah): buka kunci
        if KEY_TARGET_LOCKED and (not LockedKeyObj or not LockedKeyObj.Parent) then
            KEY_TARGET_LOCKED = false
            LockedKeyObj = nil
            print("[PROJECT ALZZ] Target Key hilang dari map. ESP siap mencari target berikutnya.")
        end

        -- Refresh & cleanup tiap ~1.4 detik
        if tickCount % 7 == 0 then
            if ESP_Grandma_On or ESP_Player_On or ESP_Key_On or ESP_Custom_On then
                -- hapus entri yang objeknya hilang
                local dead = {}
                for adornee, entry in pairs(ESP_Registry) do
                    if not entry.SourceObj or not entry.SourceObj.Parent then
                        table.insert(dead, adornee)
                    end
                end
                for _, adornee in ipairs(dead) do removeESP(adornee) end
                refreshAllESP()
                -- hapus ESP yang fiturnya dimatikan
                if not ESP_Grandma_On then
                    removeESPWhere(function(_, e) return e.Highlight and e.Highlight.Name == HL_GRANDMA .. "_HL" end)
                end
                if not ESP_Player_On then
                    removeESPWhere(function(_, e) return e.Highlight and e.Highlight.Name == HL_PLAYER .. "_HL" end)
                end
                if not ESP_Key_On then
                    removeESPWhere(function(_, e) return e.Highlight and e.Highlight.Name == HL_KEY .. "_HL" end)
                end
                if not ESP_Custom_On then
                    removeESPWhere(function(_, e) return e.Highlight and e.Highlight.Name == HL_CUSTOM .. "_HL" end)
                end
            end
        end
    end
end)

-- ============================================================
-- ============================================================
local function setNamesFromText(text, target)
    local names = {}
    if target then
        -- ganti isi target langsung
        for k in pairs(target) do target[k] = nil end
        for part in string.gmatch(text, "[^,]+") do
            local name = string.gsub(part, "^%s*(.-)%s*$", "%1")
            if name ~= "" then
                target[string.lower(name)] = name
                table.insert(names, name)
            end
        end
        return names
    end
    for part in string.gmatch(text, "[^,]+") do
        local name = string.gsub(part, "^%s*(.-)%s*$", "%1")
        if name ~= "" then table.insert(names, name) end
    end
    return names
end

-- ============================================================
--  TELEPORT KE KEY / ITEM TERDEKAT (generic dari daftar nama)
-- ============================================================
local function teleportToNearestNamed(names)
    local myRoot = getRoot()
    if not myRoot then return nil end

    local nameSet = {}
    for _, n in ipairs(names) do nameSet[string.lower(n)] = true end

    local best, bestDist, bestName = nil, math.huge, nil
    for _, obj in ipairs(workspace:GetDescendants()) do
        if nameSet[string.lower(obj.Name)] then
            local part = findTagPart(obj)
            if part then
                local ch = getCharacter()
                if not (ch and part:IsDescendantOf(ch)) then
                    local d = (myRoot.Position - part.Position).Magnitude
                    if d < bestDist then
                        best, bestDist, bestName = part, d, obj.Name
                    end
                end
            end
        end
    end

    if best then
        myRoot.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0))
        return bestName, math.floor(bestDist)
    end
    return nil
end

-- ============================================================
--  LANGKAH SENYAP (Silent Step / paksa crouch)
--  Keterangan: game horror biasanya mendeteksi noise dari
--  WalkSpeed / velocity. Mematikan RunService binding untuk
--  Sprint sulit dari luar, jadi fitur ini menurunkan
--  WalkSpeed ke kecepatan jongkok & mencegah lari.
-- ============================================================
local function applySilentStep()
    local humanoid = getHumanoid()
    if not humanoid then return end
    if SilentStep_On then
        humanoid.WalkSpeed = math.min(WalkSpeed, 8)
        -- coba set state crouch bila game menyediakan nilai
        local char = getCharacter()
        if char then
            local crouchVal = char:FindFirstChild("Crouching") or char:FindFirstChild("IsCrouching")
            if crouchVal and crouchVal:IsA("BoolValue") then
                crouchVal.Value = true
            end
        end
    else
        humanoid.WalkSpeed = WalkSpeed
    end
end

-- ============================================================
--  MOVEMENT
-- ============================================================
local function setWalkSpeed(v)
    WalkSpeed = math.clamp(v, 0, 500)
    local h = getHumanoid()
    if h then h.WalkSpeed = SilentStep_On and math.min(WalkSpeed, 8) or WalkSpeed end
    saveSettings()
end

local function setJumpPower(v)
    Jump_Power = math.clamp(v, 0, 1000)
    local h = getHumanoid()
    if h then
        h.UseJumpPower = true
        h.JumpPower = Jump_Power
    end
    saveSettings()
end

addConnection(UserInputService.JumpRequest:Connect(function()
    if not InfJump_On then return end
    local h = getHumanoid()
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

addConnection(RunService.Stepped:Connect(function()
    if not Noclip_On then return end
    local ch = getCharacter()
    if not ch then return end
    for _, part in ipairs(ch:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end))

-- TP WALK: saat pemain bergerak, karakter dipindahkan mengikuti
-- arah gerak sebesar TPWalk_Distance. Isi angka lalu klik Terapkan.
addConnection(RunService.Heartbeat:Connect(function()
    if not TPWalk_On then return end
    local humanoid = getHumanoid()
    local root = getRoot()
    if not humanoid or not root then return end
    if humanoid.MoveDirection.Magnitude <= 0.1 then return end

    local now = os.clock()
    if now - TPWalk_Last < 0.08 then return end
    TPWalk_Last = now

    root.CFrame = root.CFrame + (humanoid.MoveDirection * TPWalk_Distance)
end))

local function setNoclip(state)
    Noclip_On = state
    if not state then
        local ch = getCharacter()
        if ch then
            for _, part in ipairs(ch:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end
    end
end

-- FLY
local flyBV, flyBG, flyConn
local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local h = getHumanoid()
    if h then h.PlatformStand = false end
end

local function startFly()
    local root, humanoid = getRoot(), getHumanoid()
    if not root or not humanoid then return end
    stopFly()

    flyBV = Instance.new("BodyVelocity")
    flyBV.Name = "ALZZ_FlyVelocity"
    flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyBV.Velocity = Vector3.new(0, 0, 0)
    flyBV.Parent = root

    flyBG = Instance.new("BodyGyro")
    flyBG.Name = "ALZZ_FlyGyro"
    flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyBG.P = 9e4
    flyBG.CFrame = root.CFrame
    flyBG.Parent = root

    humanoid.PlatformStand = true

    flyConn = RunService.RenderStepped:Connect(function()
        if not Fly_On then return end
        local cam = workspace.CurrentCamera
        local hrp, hum = getRoot(), getHumanoid()
        if not cam or not hrp or not hum or not flyBV or not flyBG then return end

        local dir = Vector3.new(0, 0, 0)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) then
            dir = dir - Vector3.new(0, 1, 0)
        end
        if dir.Magnitude == 0 and hum.MoveDirection.Magnitude > 0 then
            dir = hum.MoveDirection
        end
        if FLY_VERTICAL ~= 0 then dir = dir + Vector3.new(0, FLY_VERTICAL, 0) end

        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * Fly_Speed or Vector3.new(0, 0, 0)
        flyBG.CFrame = cam.CFrame
    end)
    addConnection(flyConn)
end

local function setFly(state)
    Fly_On = state
    if state then startFly() else stopFly() end
end

-- ============================================================
--  MISC: Fullbright, FOV, FPS Boost, Anti-AFK
-- ============================================================
local LightingOriginal = {
    Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
}

local function setFullbright(state)
    Fullbright_On = state
    if state then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14.5
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    else
        Lighting.Brightness = LightingOriginal.Brightness
        Lighting.ClockTime = LightingOriginal.ClockTime
        Lighting.FogEnd = LightingOriginal.FogEnd
        Lighting.GlobalShadows = LightingOriginal.GlobalShadows
        Lighting.Ambient = LightingOriginal.Ambient
        Lighting.OutdoorAmbient = LightingOriginal.OutdoorAmbient
    end
end

local function setCameraFOV(v)
    Camera_FOV = math.clamp(v, 30, 120)
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = Camera_FOV end
    saveSettings()
end

local fpsDisabled = {}
local function setFPSBoost(state)
    FPSBoost_On = state
    pcall(function() settings().Rendering.QualityLevel = state and 1 or -1 end)
    if state then
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")
                or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                fpsDisabled[obj] = obj.Enabled
                obj.Enabled = false
            end
        end
    else
        for obj, enabled in pairs(fpsDisabled) do
            pcall(function() if obj and obj.Parent then obj.Enabled = enabled end end)
        end
        fpsDisabled = {}
    end
end

addConnection(LocalPlayer.Idled:Connect(function()
    if AntiAFK_On and VirtualUser then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end))

addConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    setWalkSpeed(WalkSpeed)
    setJumpPower(Jump_Power)
    setCameraFOV(Camera_FOV)
    applySilentStep()
    if Fly_On then startFly() end
    if ESP_Player_On or ESP_Grandma_On or ESP_Key_On or ESP_Custom_On then
        refreshAllESP()
    end
end))

-- ============================================================
--  GUI PROJECT ALZZ HUB
-- ============================================================
local guiParent
pcall(function() guiParent = gethui and gethui() or game:GetService("CoreGui") end)
if not guiParent then guiParent = LocalPlayer:WaitForChild("PlayerGui") end

local oldGui = guiParent:FindFirstChild("ProjectALZZGUI")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ProjectALZZGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = guiParent

-- Splash logo
if LOGO_IMAGE ~= "" then
    local splash = Instance.new("ImageLabel")
    splash.Size = UDim2.new(0, 130, 0, 130)
    splash.Position = UDim2.new(0.5, -65, 0.5, -65)
    splash.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    splash.Image = LOGO_IMAGE
    splash.ScaleType = Enum.ScaleType.Crop
    splash.ImageTransparency = 1
    splash.Parent = screenGui
    Instance.new("UICorner", splash).CornerRadius = UDim.new(1, 0)
    task.spawn(function()
        local TweenService = game:GetService("TweenService")
        local fadeIn = TweenService:Create(splash, TweenInfo.new(0.4), { ImageTransparency = 0 })
        fadeIn:Play() fadeIn.Completed:Wait()
        task.wait(1.1)
        local fadeOut = TweenService:Create(splash, TweenInfo.new(0.5), { ImageTransparency = 1 })
        fadeOut:Play() fadeOut.Completed:Wait()
        splash:Destroy()
    end)
end

-- ---------- Frame Utama ----------
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 340, 0, 470)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -235)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(255, 45, 85)
mainStroke.Thickness = 2
mainStroke.Parent = mainFrame

-- ---------- Title Bar ----------
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 44)
titleBar.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 12)

local titleFix = Instance.new("Frame")
titleFix.Size = UDim2.new(1, 0, 0, 14)
titleFix.Position = UDim2.new(0, 0, 1, -14)
titleFix.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
titleFix.BorderSizePixel = 0
titleFix.Parent = titleBar

local titleLogo = Instance.new("ImageLabel")
titleLogo.Size = UDim2.new(0, 32, 0, 32)
titleLogo.Position = UDim2.new(0, 8, 0.5, -16)
titleLogo.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
titleLogo.Image = LOGO_IMAGE
titleLogo.ScaleType = Enum.ScaleType.Crop
titleLogo.Visible = (LOGO_IMAGE ~= "")
titleLogo.Parent = titleBar
Instance.new("UICorner", titleLogo).CornerRadius = UDim.new(1, 0)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -140, 1, 0)
titleLabel.Position = UDim2.new(0, 48, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "👵 PROJECT ALZZ HUB"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 16
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar
if LOGO_IMAGE == "" then
    titleLabel.Position = UDim2.new(0, 12, 0, 0)
    titleLabel.Size = UDim2.new(1, -90, 1, 0)
end

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 36, 0, 32)
minimizeBtn.Position = UDim2.new(1, -82, 0.5, -16)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
minimizeBtn.Text = "—"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 16
minimizeBtn.Parent = titleBar
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 8)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 36, 0, 32)
closeBtn.Position = UDim2.new(1, -42, 0.5, -16)
closeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 80, 80)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.Parent = titleBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

-- ---------- Peringatan Grandma Dekat ----------
local alertLabel = Instance.new("TextLabel")
alertLabel.Size = UDim2.new(1, -24, 0, 34)
alertLabel.Position = UDim2.new(0, 12, 0, 50)
alertLabel.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
alertLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
alertLabel.Font = Enum.Font.GothamBlack
alertLabel.TextSize = 14
alertLabel.Visible = false
alertLabel.Parent = mainFrame
Instance.new("UICorner", alertLabel).CornerRadius = UDim.new(0, 8)

task.spawn(function()
    while screenGui and screenGui.Parent do
        local show = false
        if ESP_Danger_On and lastGrandmaDist and lastGrandmaDist <= 30 and (ESP_Grandma_On or ESP_Danger_On) then
            show = true
            alertLabel.Text = "⚠ GRANDMA DEKAT! " .. math.floor(lastGrandmaDist) .. "m — SEMBUNYI!"
        end
        alertLabel.Visible = show
        task.wait(0.3)
    end
end)

-- ---------- Helper GUI ----------
local function createToggle(parent, text, yPos, initialState, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 42)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.AutoButtonColor = true
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local state = initialState or false
    local function render()
        btn.Text = text .. (state and " : ON" or " : OFF")
        btn.BackgroundColor3 = state and Color3.fromRGB(40, 180, 60) or Color3.fromRGB(35, 35, 42)
    end
    render()
    btn.MouseButton1Click:Connect(function()
        state = not state
        render()
        callback(state)
    end)
    return btn
end

local function createStepper(parent, text, yPos, defaultValue, step, minValue, maxValue, callback)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 18)
    label.Position = UDim2.new(0, 0, 0, yPos)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size = UDim2.new(0, 48, 0, 32)
    minusBtn.Position = UDim2.new(0, 0, 0, yPos + 20)
    minusBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minusBtn.Font = Enum.Font.GothamBold
    minusBtn.TextSize = 17
    minusBtn.Parent = parent
    Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 8)

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -112, 0, 32)
    valueLabel.Position = UDim2.new(0, 56, 0, yPos + 20)
    valueLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextSize = 14
    valueLabel.Parent = parent
    Instance.new("UICorner", valueLabel).CornerRadius = UDim.new(0, 8)

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size = UDim2.new(0, 48, 0, 32)
    plusBtn.Position = UDim2.new(1, -48, 0, yPos + 20)
    plusBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 60)
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    plusBtn.Font = Enum.Font.GothamBold
    plusBtn.TextSize = 17
    plusBtn.Parent = parent
    Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 8)

    local value = math.clamp(defaultValue, minValue, maxValue)
    valueLabel.Text = tostring(value)
    minusBtn.MouseButton1Click:Connect(function()
        value = math.clamp(value - step, minValue, maxValue)
        valueLabel.Text = tostring(value)
        callback(value)
    end)
    plusBtn.MouseButton1Click:Connect(function()
        value = math.clamp(value + step, minValue, maxValue)
        valueLabel.Text = tostring(value)
        callback(value)
    end)
end

local function createButton(parent, text, yPos, color, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 42)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.BackgroundColor3 = color or Color3.fromRGB(35, 35, 42)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.AutoButtonColor = true
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

local function createPage(canvasHeight)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -24, 1, -154)
    page.Position = UDim2.new(0, 12, 0, 92)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = Color3.fromRGB(255, 45, 85)
    page.CanvasSize = UDim2.new(0, 0, 0, canvasHeight)
    page.Visible = false
    page.Parent = mainFrame
    return page
end

-- ---------- Tab ----------
local pages, tabButtons = {}, {}
local TAB_DEFS = {
    { Name = "Grandma", Label = "👵" },
    { Name = "Main",    Label = "Main" },
    { Name = "Tele",    Label = "Tele" },
    { Name = "Misc",    Label = "Misc" },
}
for i, def in ipairs(TAB_DEFS) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 76, 0, 34)
    btn.Position = UDim2.new(0, 12 + (i - 1) * 80, 0, 58 - 8)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
    btn.Text = def.Label
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = mainFrame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    tabButtons[def.Name] = btn
    btn.MouseButton1Click:Connect(function()
        for name, page in pairs(pages) do page.Visible = (name == def.Name) end
        for name, b in pairs(tabButtons) do
            b.BackgroundColor3 = (name == def.Name) and Color3.fromRGB(255, 45, 85) or Color3.fromRGB(35, 35, 42)
        end
    end)
end

-- ============================================================
--  TAB: GRANDMA
-- ============================================================
local grandmaPage = createPage(650)
pages["Grandma"] = grandmaPage

createToggle(grandmaPage, "👵 ESP Grandma", 0, false, function(state)
    ESP_Grandma_On = state
    if state then refreshAllESP() end
end)

createToggle(grandmaPage, "🚨 Peringatan Grandma Dekat", 50, false, function(state)
    ESP_Danger_On = state
    if state and not ESP_Grandma_On then
        -- tetap hitung jarak walau ESP Grandma mati
    end
end)

createToggle(grandmaPage, "👁 ESP Player", 100, false, function(state)
    ESP_Player_On = state
    if state then refreshAllESP() end
end)

createToggle(grandmaPage, "🔑 ESP Key", 150, false, function(state)
    ESP_Key_On = state
    if state then applyKeyESP() end
end)

local tpKeyStatus = Instance.new("TextLabel")
tpKeyStatus.Size = UDim2.new(1, 0, 0, 16)
tpKeyStatus.Position = UDim2.new(0, 0, 0, 200)
tpKeyStatus.BackgroundTransparency = 1
tpKeyStatus.TextColor3 = Color3.fromRGB(150, 150, 150)
tpKeyStatus.Font = Enum.Font.Gotham
tpKeyStatus.TextSize = 11
tpKeyStatus.TextXAlignment = Enum.TextXAlignment.Left
tpKeyStatus.Text = ""
tpKeyStatus.Parent = grandmaPage

createButton(grandmaPage, "🚀 Teleport ke Key Terdekat", 220, Color3.fromRGB(255, 45, 85), function()
    local name, dist = teleportToNearestNamed(KEY_NAMES)
    if name then
        tpKeyStatus.Text = "Teleport ke " .. name .. " (" .. dist .. "m)"
    else
        tpKeyStatus.Text = "Key tidak ditemukan di map."
    end
end)

-- ESP Custom: kolom nama bebas
local customLabel = Instance.new("TextLabel")
customLabel.Size = UDim2.new(1, 0, 0, 16)
customLabel.Position = UDim2.new(0, 0, 0, 272)
customLabel.BackgroundTransparency = 1
customLabel.Text = "ESP Custom — nama objek (koma):"
customLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
customLabel.Font = Enum.Font.GothamBold
customLabel.TextSize = 12
customLabel.TextXAlignment = Enum.TextXAlignment.Left
customLabel.Parent = grandmaPage

local customBox = Instance.new("TextBox")
customBox.Size = UDim2.new(1, 0, 0, 36)
customBox.Position = UDim2.new(0, 0, 0, 290)
customBox.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
customBox.Text = "Coin, Cookie, Egg"
customBox.PlaceholderText = "Contoh: Coin, Cookie, Egg"
customBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 140)
customBox.TextColor3 = Color3.fromRGB(255, 255, 255)
customBox.Font = Enum.Font.GothamBold
customBox.TextSize = 13
customBox.ClearTextOnFocus = false
customBox.Parent = grandmaPage
Instance.new("UICorner", customBox).CornerRadius = UDim.new(0, 8)

createToggle(grandmaPage, "🔍 ESP Custom", 336, false, function(state)
    ESP_Custom_On = state
    if state then
        setNamesFromText(customBox.Text, customNames)
        applyCustomESP()
    end
end)

createButton(grandmaPage, "🚀 Teleport ke Objek Custom Terdekat", 386, Color3.fromRGB(35, 35, 42), function()
    local names = {}
    for _, name in pairs(customNames) do table.insert(names, name) end
    if #names == 0 then
        setNamesFromText(customBox.Text, customNames)
        for _, name in pairs(customNames) do table.insert(names, name) end
    end
    if #names == 0 then
        tpKeyStatus.Text = "Isi dulu nama objek custom-nya."
        return
    end
    local name, dist = teleportToNearestNamed(names)
    tpKeyStatus.Text = name and ("Teleport ke " .. name .. " (" .. dist .. "m)")
        or "Objek custom tidak ditemukan."
end)

createToggle(grandmaPage, "🤫 Langkah Senyap (Sneak)", 436, SilentStep_On, function(state)
    SilentStep_On = state
    Settings.SilentStep = state
    saveSettings()
    applySilentStep()
end)

createToggle(grandmaPage, "🔒 Kunci Target Key Pertama", 486, true, function(state)
    KEY_TARGET_LOCKED = state
    if not state then
        LockedKeyObj = nil
        print("[PROJECT ALZZ] Kunci target Key dimatikan. ESP mencari semua Key lagi.")
    elseif ESP_Key_On then
        applyKeyESP()
    end
end)

createButton(grandmaPage, "⚠ Reset ESP (Bersihkan Semua)", 536, Color3.fromRGB(120, 60, 20), function()
    ESP_Grandma_On = false
    ESP_Player_On = false
    ESP_Key_On = false
    ESP_Custom_On = false
    LockedKeyObj = nil
    for adornee in pairs(ESP_Registry) do removeESP(adornee) end
end)

local grandmaNote = Instance.new("TextLabel")
grandmaNote.Size = UDim2.new(1, 0, 0, 40)
grandmaNote.Position = UDim2.new(0, 0, 0, 586)
grandmaNote.BackgroundTransparency = 1
grandmaNote.Text = "ESP Grandma mendeteksi NPC bernama Grandma/Granny.\nKalau map-mu nama NPC-nya beda, pakai ESP Custom."
grandmaNote.TextColor3 = Color3.fromRGB(150, 150, 150)
grandmaNote.Font = Enum.Font.Gotham
grandmaNote.TextSize = 11
grandmaNote.Parent = grandmaPage

-- ============================================================
--  TAB: MAIN
-- ============================================================
local mainPage = createPage(530)
pages["Main"] = mainPage

createToggle(mainPage, "🚶 TP Walk", 0, false, function(state)
    TPWalk_On = state
    print("[PROJECT ALZZ] TP Walk:", state and "ON" or "OFF")
end)

local tpWalkLabel = Instance.new("TextLabel")
tpWalkLabel.Size = UDim2.new(1, 0, 0, 18)
tpWalkLabel.Position = UDim2.new(0, 0, 0, 52)
tpWalkLabel.BackgroundTransparency = 1
tpWalkLabel.Text = "Jarak TP Walk (studs, contoh: 1)"
tpWalkLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
tpWalkLabel.Font = Enum.Font.GothamBold
tpWalkLabel.TextSize = 13
tpWalkLabel.TextXAlignment = Enum.TextXAlignment.Left
tpWalkLabel.Parent = mainPage

local tpWalkBox = Instance.new("TextBox")
tpWalkBox.Size = UDim2.new(0, 180, 0, 38)
tpWalkBox.Position = UDim2.new(0, 0, 0, 72)
tpWalkBox.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
tpWalkBox.Text = "1"
tpWalkBox.PlaceholderText = "Isi jarak, contoh 1"
tpWalkBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 140)
tpWalkBox.TextColor3 = Color3.fromRGB(255, 255, 255)
tpWalkBox.Font = Enum.Font.GothamBold
tpWalkBox.TextSize = 15
tpWalkBox.ClearTextOnFocus = false
tpWalkBox.Parent = mainPage
Instance.new("UICorner", tpWalkBox).CornerRadius = UDim.new(0, 8)

local tpWalkApply = Instance.new("TextButton")
tpWalkApply.Size = UDim2.new(1, -188, 0, 38)
tpWalkApply.Position = UDim2.new(0, 188, 0, 72)
tpWalkApply.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
tpWalkApply.Text = "Terapkan"
tpWalkApply.TextColor3 = Color3.fromRGB(255, 255, 255)
tpWalkApply.Font = Enum.Font.GothamBold
tpWalkApply.TextSize = 14
tpWalkApply.Parent = mainPage
Instance.new("UICorner", tpWalkApply).CornerRadius = UDim.new(0, 8)

local tpWalkStatus = Instance.new("TextLabel")
tpWalkStatus.Size = UDim2.new(1, 0, 0, 18)
tpWalkStatus.Position = UDim2.new(0, 0, 0, 116)
tpWalkStatus.BackgroundTransparency = 1
tpWalkStatus.Text = "TP Walk aktif: 1 studs"
tpWalkStatus.TextColor3 = Color3.fromRGB(150, 150, 150)
tpWalkStatus.Font = Enum.Font.Gotham
tpWalkStatus.TextSize = 12
tpWalkStatus.TextXAlignment = Enum.TextXAlignment.Left
tpWalkStatus.Parent = mainPage

tpWalkApply.MouseButton1Click:Connect(function()
    local value = tonumber(tpWalkBox.Text)
    if value then
        TPWalk_Distance = math.clamp(value, 0.1, 20)
        tpWalkBox.Text = tostring(TPWalk_Distance)
        tpWalkStatus.Text = "TP Walk aktif: " .. tostring(TPWalk_Distance) .. " studs"
        print("[PROJECT ALZZ] TP Walk diatur ke", TPWalk_Distance)
    else
        tpWalkStatus.Text = "Isi angka yang benar, contoh: 1"
    end
end)

createStepper(mainPage, "Jump Power", 146, Jump_Power, 5, 0, 1000, function(v) setJumpPower(v) end)

createToggle(mainPage, "♾ Infinite Jump", 206, false, function(state)
    InfJump_On = state
end)

createToggle(mainPage, "👻 Noclip", 256, false, function(state)
    setNoclip(state)
end)

createToggle(mainPage, "🕊 Fly", 306, false, function(state)
    setFly(state)
    if flyAnalog then flyAnalog.Visible = state end
    FLY_VERTICAL = 0
end)

createStepper(mainPage, "Fly Speed", 356, Fly_Speed, 10, 10, 500, function(v)
    Fly_Speed = v saveSettings()
end)

createToggle(mainPage, "🤫 Langkah Senyap", 416, SilentStep_On, function(state)
    SilentStep_On = state
    Settings.SilentStep = state
    saveSettings()
    applySilentStep()
end)

createButton(mainPage, "↺ Reset Movement", 466, Color3.fromRGB(120, 60, 20), function()
    setWalkSpeed(16)
    setJumpPower(50)
    Fly_Speed = 50
end)

-- ============================================================
--  TAB: TELEPORT
-- ============================================================
local telePage = createPage(320)
pages["Tele"] = telePage

local teleTitle = Instance.new("TextLabel")
teleTitle.Size = UDim2.new(1, 0, 0, 18)
teleTitle.BackgroundTransparency = 1
teleTitle.Text = "Pilih Player"
teleTitle.TextColor3 = Color3.fromRGB(220, 220, 220)
teleTitle.Font = Enum.Font.GothamBold
teleTitle.TextSize = 13
teleTitle.TextXAlignment = Enum.TextXAlignment.Left
teleTitle.Parent = telePage

local selectedPlayer, playerSelectLabel = nil, nil

local prevBtn = Instance.new("TextButton")
prevBtn.Size = UDim2.new(0, 48, 0, 32)
prevBtn.Position = UDim2.new(0, 0, 0, 20)
prevBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
prevBtn.Text = "<"
prevBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
prevBtn.Font = Enum.Font.GothamBold
prevBtn.TextSize = 17
prevBtn.Parent = telePage
Instance.new("UICorner", prevBtn).CornerRadius = UDim.new(0, 8)

playerSelectLabel = Instance.new("TextLabel")
playerSelectLabel.Size = UDim2.new(1, -112, 0, 32)
playerSelectLabel.Position = UDim2.new(0, 56, 0, 20)
playerSelectLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
playerSelectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
playerSelectLabel.Font = Enum.Font.GothamBold
playerSelectLabel.TextSize = 12
playerSelectLabel.TextTruncate = Enum.TextTruncate.AtEnd
playerSelectLabel.Parent = telePage
Instance.new("UICorner", playerSelectLabel).CornerRadius = UDim.new(0, 8)

local nextBtn = Instance.new("TextButton")
nextBtn.Size = UDim2.new(0, 48, 0, 32)
nextBtn.Position = UDim2.new(1, -48, 0, 20)
nextBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 60)
nextBtn.Text = ">"
nextBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
nextBtn.Font = Enum.Font.GothamBold
nextBtn.TextSize = 17
nextBtn.Parent = telePage
Instance.new("UICorner", nextBtn).CornerRadius = UDim.new(0, 8)

local function refreshPlayerSelector()
    if not playerSelectLabel then return end
    if selectedPlayer and selectedPlayer.Parent then
        playerSelectLabel.Text = selectedPlayer.DisplayName .. " (@" .. selectedPlayer.Name .. ")"
    else
        playerSelectLabel.Text = "-- Pilih Player --"
    end
end

local function cyclePlayer(dir)
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then table.insert(list, p) end
    end
    if #list == 0 then
        selectedPlayer = nil
        refreshPlayerSelector()
        return
    end
    local idx = 1
    for i, p in ipairs(list) do if p == selectedPlayer then idx = i break end end
    idx = idx + dir
    if idx > #list then idx = 1 end
    if idx < 1 then idx = #list end
    selectedPlayer = list[idx]
    refreshPlayerSelector()
end

prevBtn.MouseButton1Click:Connect(function() cyclePlayer(-1) end)
nextBtn.MouseButton1Click:Connect(function() cyclePlayer(1) end)
refreshPlayerSelector()

addConnection(Players.PlayerRemoving:Connect(function(p)
    if p == selectedPlayer then
        selectedPlayer = nil
        refreshPlayerSelector()
    end
end))

createButton(telePage, "📍 Teleport ke Player", 62, Color3.fromRGB(255, 45, 85), function()
    local root = getRoot()
    if not root then return end
    if not selectedPlayer or not selectedPlayer.Character then return end
    local targetRoot = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
    if targetRoot then
        root.CFrame = targetRoot.CFrame * CFrame.new(0, 3, 3)
    end
end)

createToggle(telePage, "🖱 Click TP (Ctrl + Klik)", 114, false, function(state)
    ClickTP_On = state
end)

createButton(telePage, "💾 Simpan Posisi (Waypoint)", 166, Color3.fromRGB(35, 35, 42), function()
    local root = getRoot()
    if root then SavedWayPoint = root.CFrame end
end)

createButton(telePage, "🚀 Pergi ke Waypoint", 218, Color3.fromRGB(35, 35, 42), function()
    local root = getRoot()
    if root and SavedWayPoint then root.CFrame = SavedWayPoint end
end)

createButton(telePage, "🔑 Teleport ke Key Terdekat", 270, Color3.fromRGB(35, 35, 42), function()
    teleportToNearestNamed(KEY_NAMES)
end)

addConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if not ClickTP_On then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        local root = getRoot()
        if root and Mouse.Hit then
            root.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
    end
end))

-- ============================================================
--  TAB: MISC
-- ============================================================
local miscPage = createPage(380)
pages["Misc"] = miscPage

createToggle(miscPage, "⏰ Anti-AFK", 0, false, function(state)
    AntiAFK_On = state
end)

createToggle(miscPage, "💡 Fullbright", 50, false, function(state)
    setFullbright(state)
end)

createToggle(miscPage, "⚡ FPS Boost", 100, false, function(state)
    setFPSBoost(state)
end)

createStepper(miscPage, "Camera FOV", 150, Camera_FOV, 2, 30, 120, function(v)
    setCameraFOV(v)
end)

createButton(miscPage, "🔄 Rejoin Server", 220, Color3.fromRGB(35, 35, 42), function()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)

createButton(miscPage, "🌐 Server Hop", 272, Color3.fromRGB(35, 35, 42), function()
    pcall(function()
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local data = HttpService:JSONDecode(game:HttpGet(url))
        for _, server in ipairs(data.data) do
            if server.id ~= game.JobId and server.playing < server.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                return
            end
        end
    end)
end)

-- Default tab
pages["Grandma"].Visible = true
tabButtons["Grandma"].BackgroundColor3 = Color3.fromRGB(255, 45, 85)

-- ---------- Footer ----------
local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -24, 0, 18)
footer.Position = UDim2.new(0, 12, 1, -24)
footer.BackgroundTransparency = 1
footer.Text = "PROJECT ALZZ HUB • Night with Grandma"
footer.TextColor3 = Color3.fromRGB(150, 150, 150)
footer.Font = Enum.Font.Gotham
footer.TextSize = 11
footer.Parent = mainFrame

-- ---------- Analog Fly ----------
flyAnalog = Instance.new("Frame")
flyAnalog.Size = UDim2.new(0, 64, 0, 130)
flyAnalog.Position = UDim2.new(1, -84, 1, -210)
flyAnalog.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
flyAnalog.BackgroundTransparency = 0.35
flyAnalog.Visible = false
flyAnalog.Active = true
flyAnalog.Parent = screenGui
Instance.new("UICorner", flyAnalog).CornerRadius = UDim.new(1, 0)

local analogStroke = Instance.new("UIStroke")
analogStroke.Color = Color3.fromRGB(255, 45, 85)
analogStroke.Thickness = 2
analogStroke.Parent = flyAnalog

local analogMid = Instance.new("Frame")
analogMid.Size = UDim2.new(1, -16, 0, 2)
analogMid.Position = UDim2.new(0, 8, 0.5, -1)
analogMid.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
analogMid.BackgroundTransparency = 0.5
analogMid.BorderSizePixel = 0
analogMid.Parent = flyAnalog

local function createAnalogLabel(text, yScale, yOffset)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 16)
    lbl.Position = UDim2.new(0, 0, yScale, yOffset)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.Parent = flyAnalog
end
createAnalogLabel("▲", 0, 4)
createAnalogLabel("▼", 1, -20)

local analogKnob = Instance.new("Frame")
analogKnob.Size = UDim2.new(0, 48, 0, 48)
analogKnob.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
analogKnob.BorderSizePixel = 0
analogKnob.Active = true
analogKnob.Parent = flyAnalog
Instance.new("UICorner", analogKnob).CornerRadius = UDim.new(1, 0)

local KNOB_CENTER_Y = (130 - 48) / 2
local KNOB_RANGE = 34

local function resetAnalog()
    FLY_VERTICAL = 0
    analogKnob.Position = UDim2.new(0.5, -24, 0, KNOB_CENTER_Y)
end
resetAnalog()

local analogDragging, analogInput = false, nil

local function updateAnalog(input)
    local topY = flyAnalog.AbsolutePosition.Y + 8
    local bottomY = flyAnalog.AbsolutePosition.Y + flyAnalog.AbsoluteSize.Y - 8 - 48
    local knobY = math.clamp(input.Position.Y - 24, topY, bottomY)
    local relativeY = knobY - flyAnalog.AbsolutePosition.Y
    analogKnob.Position = UDim2.new(0.5, -24, 0, relativeY)
    local offset = KNOB_CENTER_Y - relativeY
    FLY_VERTICAL = math.clamp(offset / KNOB_RANGE, -1, 1)
    if math.abs(FLY_VERTICAL) < 0.12 then FLY_VERTICAL = 0 end
end

local function onAnalogBegan(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        analogDragging = true
        analogInput = input
        updateAnalog(input)
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                analogDragging = false
                analogInput = nil
                resetAnalog()
            end
        end)
    end
end

flyAnalog.InputBegan:Connect(onAnalogBegan)
analogKnob.InputBegan:Connect(onAnalogBegan)

addConnection(UserInputService.InputChanged:Connect(function(input)
    if analogDragging and input == analogInput then
        updateAnalog(input)
    end
end))

-- ---------- Tombol Buka ----------
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 90, 0, 40)
openBtn.Position = UDim2.new(0, 16, 0, 16)
openBtn.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
openBtn.Text = "ALZZ"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextSize = 16
openBtn.Visible = false
openBtn.Parent = screenGui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 10)

if LOGO_IMAGE ~= "" then
    openBtn.Size = UDim2.new(0, 56, 0, 56)
    openBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    openBtn.Text = ""
    local corner = openBtn:FindFirstChildOfClass("UICorner")
    if corner then corner.CornerRadius = UDim.new(1, 0) end
    local logo = Instance.new("ImageLabel")
    logo.Size = UDim2.new(1, 0, 1, 0)
    logo.BackgroundTransparency = 1
    logo.ZIndex = 5
    logo.Image = LOGO_IMAGE
    logo.ScaleType = Enum.ScaleType.Crop
    logo.ClipsDescendants = true
    logo.Parent = openBtn
    Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
end

minimizeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    openBtn.Visible = true
end)
openBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = true
    openBtn.Visible = false
end)

-- ---------- Close ----------
closeBtn.MouseButton1Click:Connect(function()
    ESP_Grandma_On = false
    ESP_Player_On = false
    ESP_Key_On = false
    ESP_Custom_On = false
    for adornee in pairs(ESP_Registry) do removeESP(adornee) end
    setNoclip(false)
    setFly(false)
    setWalkSpeed(16)
    setJumpPower(50)
    setFullbright(false)
    setFPSBoost(false)
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = 70 end
    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    screenGui:Destroy()
    print("[PROJECT ALZZ HUB] Dimatikan.")
end)

-- ---------- Drag GUI ----------
local dragging, dragStart, startPos = false, nil, nil
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)

addConnection(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end))

-- ---------- Terapkan awal ----------
setWalkSpeed(WalkSpeed)
setJumpPower(Jump_Power)
setCameraFOV(Camera_FOV)
if SilentStep_On then applySilentStep() end

print("==================================")
print("  👵 PROJECT ALZZ HUB dimuat!")
print("  Khusus: Night with Grandma")
print("  Tab Grandma = ESP Grandma/Key/Player")
print("==================================")
