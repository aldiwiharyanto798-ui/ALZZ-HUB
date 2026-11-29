-- ============================================================
--   █████╗ ██╗     ███████╗███████╗    ██╗  ██╗██╗   ██╗██████╗
--  ██╔══██╗██║     ╚══███╔╝╚══███╔╝    ██║  ██║██║   ██║██╔══██╗
--  ███████║██║       ███╔╝   ███╔╝     ███████║██║   ██║██████╔╝
--  ██╔══██║██║      ███╔╝   ███╔╝      ██╔══██║██║   ██║██╔══██╗
--  ██║  ██║███████╗███████╗███████╗    ██║  ██║╚██████╔╝██████╔╝
--  ╚═╝  ╚═╝╚══════╝╚══════╝╚══════╝    ╚═╝  ╚═╝ ╚═════╝ ╚═════╝
--
--  ALZZ HUB V2 - UNIVERSAL / UMUM
--  Fitur: ESP Player, WalkSpeed, Jump Power, Infinite Jump,
--         Noclip, Fly + Analog, Aimbot, Hitbox Expander,
--         Teleport Player, Click TP, Waypoint, Anti-AFK,
--         Fullbright, FOV Changer, FPS Boost, Rejoin, Server Hop
-- ============================================================

-- ===== SERVICES =====
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local LocalPlayer      = Players.LocalPlayer
local Mouse            = LocalPlayer:GetMouse()

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

-- ============================================================
--  LOGO ALZZ HUB
--  Prioritas 1 : file "alzz_logo.png" di folder workspace
--                executor (lewat getcustomasset).
--  Prioritas 2 : rbxthumb dari DECAL ID di bawah. Metode ini
--                membaca Decal ID langsung (SUDAH DITES: logo
--                muncul), tidak perlu konversi ke Image ID.
-- ============================================================
local LOGO_DECAL_ID  = 83987779002234 -- Decal ID logo resmi ALZZ HUB
local LOGO_FILE_NAME = "alzz_logo.png"

local function getLogoImage()
    if getcustomasset then
        if (not isfile) or isfile(LOGO_FILE_NAME) then
            local ok, asset = pcall(function()
                return getcustomasset(LOGO_FILE_NAME)
            end)
            if ok and asset and asset ~= "" then return asset end
        end
    end
    if LOGO_DECAL_ID and LOGO_DECAL_ID ~= 0 then
        return "rbxthumb://type=Asset&id=" .. tostring(LOGO_DECAL_ID) .. "&w=420&h=420"
    end
    return ""
end

local LOGO_IMAGE = getLogoImage()

-- ============================================================
--  SAVE / LOAD SETTINGS (otomatis, kalau executor mendukung)
-- ============================================================
local SETTINGS_FILE = "ALZZ_HUB_V2_settings.json"

-- Dideklarasikan di sini, diisi setelah STATE dibuat (lihat saveSettings di bawah)
local saveSettings

local Settings = {
    WalkSpeed        = 16,
    JumpPower        = 50,
    FlySpeed         = 50,
    ESP_TeamCheck    = false,
    ESP_MaxDistance  = 1000,
    Aimbot_TeamCheck = true,
    Aimbot_FOV       = 150,
    Aimbot_Smooth    = 5,
    Hitbox_Size      = 10,
    CameraFOV        = 70,
}

saveSettings = function()
    pcall(function()
        if not writefile then return end
        local data = {
            WalkSpeed        = WalkSpeed,
            JumpPower        = Jump_Power,
            FlySpeed         = Fly_Speed,
            ESP_TeamCheck    = ESP_TeamCheck,
            ESP_MaxDistance  = ESP_MaxDistance,
            Aimbot_TeamCheck = Aimbot_TeamCheck,
            Aimbot_FOV       = Aimbot_FOV,
            Aimbot_Smooth    = Aimbot_Smooth,
            Hitbox_Size      = Hitbox_Size,
            CameraFOV        = Camera_FOV,
        }
        writefile(SETTINGS_FILE, HttpService:JSONEncode(data))
    end)
end

pcall(function()
    if isfile and readfile and isfile(SETTINGS_FILE) then
        local decoded = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        for key, value in pairs(decoded) do
            if Settings[key] ~= nil then
                Settings[key] = value
            end
        end
    end
end)

-- ============================================================
--  STATE
-- ============================================================
local ESP_Enabled      = false
local ESP_TeamCheck    = Settings.ESP_TeamCheck
local ESP_MaxDistance  = tonumber(Settings.ESP_MaxDistance) or 1000
local ESP_ShowName     = true
local ESP_ShowDistance = true
local ESP_ShowHP       = true

local Noclip_Enabled   = false
local Fly_Enabled      = false
local Fly_Speed        = tonumber(Settings.FlySpeed) or 50
local FLY_VERTICAL     = 0 -- analog fly: -1 (turun) s/d 1 (naik)

local WalkSpeed        = tonumber(Settings.WalkSpeed) or 16
local Jump_Power       = tonumber(Settings.JumpPower) or 50
local InfJump_Enabled  = false

local Aimbot_Enabled   = false
local Aimbot_TeamCheck = Settings.Aimbot_TeamCheck
local Aimbot_FOV       = tonumber(Settings.Aimbot_FOV) or 150
local Aimbot_Smooth    = tonumber(Settings.Aimbot_Smooth) or 5
local Aimbot_PartName  = "Head"

local Hitbox_Enabled   = false
local Hitbox_Size      = tonumber(Settings.Hitbox_Size) or 10

local ClickTP_Enabled  = false
local AntiAFK_Enabled  = false
local Fullbright_On    = false
local FPSBoost_On      = false
local Camera_FOV       = tonumber(Settings.CameraFOV) or 70

local SavedWayPoint    = nil

local Connections = {}
local function addConnection(conn)
    table.insert(Connections, conn)
    return conn
end

local function getCharacter()
    return LocalPlayer and LocalPlayer.Character
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
    local char = getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function isTeammate(player)
    return player.Team ~= nil and LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team
end

-- ============================================================
--  FITUR: ESP PLAYER (Chams + Nama + Jarak + HP)
-- ============================================================
local HIGHLIGHT_NAME = "ALZZ_ESP_Highlight"
local NAMETAG_NAME   = "ALZZ_ESP_NameTag"

local ESP_COLORS = {
    { Name = "Merah",  Color = Color3.fromRGB(255, 0, 0) },
    { Name = "Hijau",  Color = Color3.fromRGB(0, 255, 0) },
    { Name = "Biru",   Color = Color3.fromRGB(0, 170, 255) },
    { Name = "Ungu",   Color = Color3.fromRGB(170, 0, 255) },
    { Name = "Kuning", Color = Color3.fromRGB(255, 255, 0) },
    { Name = "Pink",   Color = Color3.fromRGB(255, 0, 170) },
}
local ESP_ColorIndex = 1

local function applyESP(player)
    if player == LocalPlayer then return end
    if ESP_TeamCheck and isTeammate(player) then return end

    local character = player.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    -- Cek jarak maksimum
    local myRoot = getRoot()
    local targetRoot = character:FindFirstChild("HumanoidRootPart")
    if myRoot and targetRoot then
        local distance = (myRoot.Position - targetRoot.Position).Magnitude
        if distance > ESP_MaxDistance then
            return
        end
    end

    local head = character:FindFirstChild("Head")

    -- Chams tembus dinding
    local highlight = character:FindFirstChild(HIGHLIGHT_NAME)
    if not highlight then
        highlight = Instance.new("Highlight")
        highlight.Name = HIGHLIGHT_NAME
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.5
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = character
        highlight.Parent = character
    end
    highlight.FillColor = ESP_COLORS[ESP_ColorIndex].Color

    -- Name tag
    if head and not head:FindFirstChild(NAMETAG_NAME) then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = NAMETAG_NAME
        billboard.Size = UDim2.new(0, 200, 0, 40)
        billboard.StudsOffset = Vector3.new(0, 2.5, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = head
        billboard.Parent = head

        local label = Instance.new("TextLabel")
        label.Name = "Info"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextStrokeTransparency = 0
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.Text = player.DisplayName
        label.Parent = billboard
    end
end

local function removeESP(player)
    local character = player and player.Character
    if not character then return end

    local highlight = character:FindFirstChild(HIGHLIGHT_NAME)
    if highlight then highlight:Destroy() end

    local head = character:FindFirstChild("Head")
    if head then
        local tag = head:FindFirstChild(NAMETAG_NAME)
        if tag then tag:Destroy() end
    end
end

local function refreshESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if ESP_Enabled then
            removeESP(player) -- bersihkan dulu biar setting baru langsung berlaku
            applyESP(player)
        else
            removeESP(player)
        end
    end
end

-- Update teks name tag (nama / jarak / HP)
addConnection(RunService.RenderStepped:Connect(function()
    if not ESP_Enabled then return end
    local myRoot = getRoot()
    if not myRoot then return end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local head = player.Character:FindFirstChild("Head")
            local tag = head and head:FindFirstChild(NAMETAG_NAME)
            local label = tag and tag:FindFirstChild("Info")
            local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
            if label and targetRoot then
                local parts = {}
                if ESP_ShowName then table.insert(parts, player.DisplayName) end
                if ESP_ShowDistance then
                    local distance = math.floor((myRoot.Position - targetRoot.Position).Magnitude)
                    table.insert(parts, "[" .. distance .. "m]")
                end
                if ESP_ShowHP then
                    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                    local hp = humanoid and math.floor(humanoid.Health) or 0
                    table.insert(parts, "HP: " .. hp)
                end
                label.Text = table.concat(parts, " ")
            end
        end
    end
end))

local function watchPlayer(player)
    if player == LocalPlayer then return end
    addConnection(player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESP_Enabled then applyESP(player) end
    end))
    addConnection(player:GetPropertyChangedSignal("Team"):Connect(function()
        if ESP_Enabled then refreshESP() end
    end))
end

for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
addConnection(Players.PlayerAdded:Connect(watchPlayer))
addConnection(Players.PlayerRemoving:Connect(function(player) removeESP(player) end))

-- ============================================================
--  FITUR: MOVEMENT (WalkSpeed, Jump Power, Infinite Jump, Noclip)
-- ============================================================
local function setWalkSpeed(value)
    WalkSpeed = math.clamp(value, 0, 500)
    local humanoid = getHumanoid()
    if humanoid then humanoid.WalkSpeed = WalkSpeed end
    saveSettings()
end

local function setJumpPower(value)
    Jump_Power = math.clamp(value, 0, 1000)
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = Jump_Power
    end
    saveSettings()
end

addConnection(UserInputService.JumpRequest:Connect(function()
    if not InfJump_Enabled then return end
    local humanoid = getHumanoid()
    if humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

addConnection(RunService.Stepped:Connect(function()
    if not Noclip_Enabled then return end
    local character = getCharacter()
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end))

local function setNoclip(state)
    Noclip_Enabled = state
    if not state then
        local character = getCharacter()
        if character then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
    print("[ALZZ HUB] Noclip:", state and "ON" or "OFF")
end

-- ============================================================
--  FITUR: FLY
-- ============================================================
local flyBV, flyBG, flyConn

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local humanoid = getHumanoid()
    if humanoid then humanoid.PlatformStand = false end
end

local function startFly()
    local root = getRoot()
    local humanoid = getHumanoid()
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
        if not Fly_Enabled then return end
        local cam = workspace.CurrentCamera
        local hrp = getRoot()
        local hum = getHumanoid()
        if not cam or not hrp or not hum or not flyBV or not flyBG then return end

        local direction = Vector3.new(0, 0, 0)

        -- Kontrol keyboard (PC)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction = direction + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction = direction - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction = direction - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction = direction + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction = direction + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) then
            direction = direction - Vector3.new(0, 1, 0)
        end

        -- Kontrol joystick (Mobile)
        if direction.Magnitude == 0 and hum.MoveDirection.Magnitude > 0 then
            direction = hum.MoveDirection
        end

        -- Analog naik/turun (Mobile)
        if FLY_VERTICAL ~= 0 then
            direction = direction + Vector3.new(0, FLY_VERTICAL, 0)
        end

        if direction.Magnitude > 0 then
            flyBV.Velocity = direction.Unit * Fly_Speed
        else
            flyBV.Velocity = Vector3.new(0, 0, 0)
        end
        flyBG.CFrame = cam.CFrame
    end)
    addConnection(flyConn)
end

local function setFly(state)
    Fly_Enabled = state
    if state then startFly() else stopFly() end
    print("[ALZZ HUB] Fly:", state and "ON" or "OFF")
end

-- ============================================================
--  FITUR: AIMBOT
-- ============================================================
local fovCircle = nil
pcall(function()
    if Drawing then
        fovCircle = Drawing.new("Circle")
        fovCircle.Color = Color3.fromRGB(255, 45, 85)
        fovCircle.Thickness = 2
        fovCircle.NumSides = 64
        fovCircle.Filled = false
        fovCircle.Transparency = 1
        fovCircle.Visible = false
    end
end)

local function getClosestPlayerToCrosshair()
    local camera = workspace.CurrentCamera
    if not camera then return nil end

    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local closest, closestDist = nil, Aimbot_FOV

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            if Aimbot_TeamCheck and isTeammate(player) then continue end

            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            local part = player.Character:FindFirstChild(Aimbot_PartName)
            if humanoid and humanoid.Health > 0 and part then
                local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist < closestDist then
                        closestDist = dist
                        closest = part
                    end
                end
            end
        end
    end
    return closest
end

addConnection(RunService.RenderStepped:Connect(function()
    local camera = workspace.CurrentCamera

    if fovCircle then
        fovCircle.Visible = Aimbot_Enabled and camera ~= nil
        if camera then
            fovCircle.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
            fovCircle.Radius = Aimbot_FOV
        end
    end

    if not Aimbot_Enabled or not camera then return end

    local targetPart = getClosestPlayerToCrosshair()
    if targetPart then
        local targetCFrame = CFrame.new(camera.CFrame.Position, targetPart.Position)
        local alpha = math.clamp(1.5 / math.max(Aimbot_Smooth, 1), 0.05, 1)
        if Aimbot_Smooth <= 1 then
            camera.CFrame = targetCFrame -- lock instan
        else
            camera.CFrame = camera.CFrame:Lerp(targetCFrame, alpha)
        end
    end
end))

-- ============================================================
--  FITUR: HITBOX EXPANDER
-- ============================================================
local hitboxOriginal = {}

local function restoreHitboxes()
    for rootPart, size in pairs(hitboxOriginal) do
        pcall(function()
            if rootPart and rootPart.Parent then
                rootPart.Size = size
                rootPart.Transparency = 0.3 -- 0 ditolak beberapa game (error 773)
                rootPart.CanCollide = true
            end
        end)
    end
    hitboxOriginal = {}
end

task.spawn(function()
    while task.wait(0.25) do
        if Hitbox_Enabled then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
                    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                    if rootPart and humanoid and humanoid.Health > 0 then
                        if not hitboxOriginal[rootPart] then
                            hitboxOriginal[rootPart] = rootPart.Size
                        end
                        rootPart.Size = Vector3.new(Hitbox_Size, Hitbox_Size, Hitbox_Size)
                        rootPart.Transparency = 0.7
                        rootPart.CanCollide = false
                    end
                end
            end
        end
    end
end)

-- ============================================================
--  FITUR: TELEPORT PLAYER & CLICK TP & WAYPOINT
-- ============================================================
local selectedPlayer = nil
local playerSelectLabel = nil

local function getOtherPlayers()
    local list = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(list, player)
        end
    end
    return list
end

local function refreshPlayerSelector()
    if not playerSelectLabel then return end
    if selectedPlayer and selectedPlayer.Parent then
        playerSelectLabel.Text = selectedPlayer.DisplayName .. " (@" .. selectedPlayer.Name .. ")"
    else
        playerSelectLabel.Text = "-- Pilih Player --"
    end
end

local function cyclePlayer(direction)
    local list = getOtherPlayers()
    if #list == 0 then
        selectedPlayer = nil
        refreshPlayerSelector()
        return
    end

    local index = 1
    for i, player in ipairs(list) do
        if player == selectedPlayer then index = i break end
    end

    index = index + direction
    if index > #list then index = 1 end
    if index < 1 then index = #list end

    selectedPlayer = list[index]
    refreshPlayerSelector()
end

local function teleportToSelected()
    local root = getRoot()
    if not root then return end
    if not selectedPlayer or not selectedPlayer.Character then
        print("[ALZZ HUB] Pilih player dulu!")
        return
    end
    local targetRoot = selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
    if targetRoot then
        root.CFrame = targetRoot.CFrame * CFrame.new(0, 3, 3)
        print("[ALZZ HUB] Teleport ke", selectedPlayer.DisplayName)
    end
end

addConnection(Players.PlayerRemoving:Connect(function(player)
    if player == selectedPlayer then
        selectedPlayer = nil
        refreshPlayerSelector()
    end
end))

addConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if not ClickTP_Enabled then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        local root = getRoot()
        if root and Mouse.Hit then
            root.CFrame = CFrame.new(Mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
    end
end))

-- ============================================================
--  FITUR: MISC (Anti-AFK, Fullbright, FOV, FPS Boost)
-- ============================================================
addConnection(LocalPlayer.Idled:Connect(function()
    if AntiAFK_Enabled and VirtualUser then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end))

local LightingOriginal = {
    Brightness     = Lighting.Brightness,
    ClockTime      = Lighting.ClockTime,
    FogEnd         = Lighting.FogEnd,
    GlobalShadows  = Lighting.GlobalShadows,
    Ambient        = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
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

local function setCameraFOV(value)
    Camera_FOV = math.clamp(value, 30, 120)
    local camera = workspace.CurrentCamera
    if camera then camera.FieldOfView = Camera_FOV end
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
        for _, effect in ipairs(Lighting:GetChildren()) do
            if effect:IsA("PostEffect") then
                fpsDisabled[effect] = effect.Enabled
                effect.Enabled = false
            end
        end
    else
        for obj, enabled in pairs(fpsDisabled) do
            pcall(function()
                if obj and obj.Parent then obj.Enabled = enabled end
            end)
        end
        fpsDisabled = {}
    end
    print("[ALZZ HUB] FPS Boost:", state and "ON" or "OFF")
end

-- ============================================================
--  RESPAWN HANDLER
-- ============================================================
addConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.WalkSpeed = WalkSpeed
        humanoid.UseJumpPower = true
        humanoid.JumpPower = Jump_Power
    end
    setCameraFOV(Camera_FOV)
    if Fly_Enabled then startFly() end
    if ESP_Enabled then refreshESP() end
end))

-- ============================================================
--  GUI: ALZZ HUB V2
-- ============================================================
local guiParent
pcall(function() guiParent = gethui and gethui() or game:GetService("CoreGui") end)
if not guiParent then guiParent = LocalPlayer:WaitForChild("PlayerGui") end

local oldGui = guiParent:FindFirstChild("ALZZHubV2GUI")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ALZZHubV2GUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = guiParent

-- ---------- Splash Logo (muncul sebentar saat script dimuat) ----------
if LOGO_IMAGE ~= "" then
    local splash = Instance.new("ImageLabel")
    splash.Name = "SplashLogo"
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
        fadeIn:Play()
        fadeIn.Completed:Wait()
        task.wait(1.1)
        local fadeOut = TweenService:Create(splash, TweenInfo.new(0.5), { ImageTransparency = 1 })
        fadeOut:Play()
        fadeOut.Completed:Wait()
        splash:Destroy()
    end)
end

-- ---------- Frame Utama ----------
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 340, 0, 440)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -220)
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
titleBar.Name = "TitleBar"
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

-- Logo bulat di title bar
local titleLogo = Instance.new("ImageLabel")
titleLogo.Name = "Logo"
titleLogo.Size = UDim2.new(0, 32, 0, 32)
titleLogo.Position = UDim2.new(0, 8, 0.5, -16)
titleLogo.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
titleLogo.Image = LOGO_IMAGE
titleLogo.ScaleType = Enum.ScaleType.Crop
titleLogo.Visible = (LOGO_IMAGE ~= "")
titleLogo.Parent = titleBar
Instance.new("UICorner", titleLogo).CornerRadius = UDim.new(1, 0)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -138, 1, 0)
titleLabel.Position = UDim2.new(0, 48, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "⚡ ALZZ HUB V2"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 20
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

-- ---------- Helper GUI ----------
local function createToggle(parent, text, yPos, initialState, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 42)
    btn.Position = UDim2.new(0, 0, 0, yPos)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 15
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
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size = UDim2.new(0, 48, 0, 32)
    minusBtn.Position = UDim2.new(0, 0, 0, yPos + 20)
    minusBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minusBtn.Font = Enum.Font.GothamBold
    minusBtn.TextSize = 18
    minusBtn.Parent = parent
    Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 8)

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -112, 0, 32)
    valueLabel.Position = UDim2.new(0, 56, 0, yPos + 20)
    valueLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextSize = 15
    valueLabel.Parent = parent
    Instance.new("UICorner", valueLabel).CornerRadius = UDim.new(0, 8)

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size = UDim2.new(0, 48, 0, 32)
    plusBtn.Position = UDim2.new(1, -48, 0, yPos + 20)
    plusBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 60)
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    plusBtn.Font = Enum.Font.GothamBold
    plusBtn.TextSize = 18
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
    btn.TextSize = 15
    btn.AutoButtonColor = true
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

local function createPage(canvasHeight)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -24, 1, -148)
    page.Position = UDim2.new(0, 12, 0, 96)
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
local pages = {}
local tabButtons = {}
local TAB_NAMES = { "Main", "ESP", "Aim", "Tele", "Misc" }

for i, tabName in ipairs(TAB_NAMES) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 34)
    btn.Position = UDim2.new(0, 12 + (i - 1) * 64, 0, 52)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
    btn.Text = tabName
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = mainFrame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    tabButtons[tabName] = btn

    btn.MouseButton1Click:Connect(function()
        for name, page in pairs(pages) do
            page.Visible = (name == tabName)
        end
        for name, b in pairs(tabButtons) do
            b.BackgroundColor3 = (name == tabName) and Color3.fromRGB(255, 45, 85) or Color3.fromRGB(35, 35, 42)
        end
    end)
end

-- ============================================================
--  TAB: MAIN
-- ============================================================
local mainPage = createPage(430)
pages["Main"] = mainPage

createStepper(mainPage, "WalkSpeed", 0, WalkSpeed, 2, 0, 500, function(value)
    setWalkSpeed(value)
end)

createStepper(mainPage, "Jump Power", 60, Jump_Power, 5, 0, 1000, function(value)
    setJumpPower(value)
end)

createToggle(mainPage, "♾  Infinite Jump", 120, false, function(state)
    InfJump_Enabled = state
    print("[ALZZ HUB] Infinite Jump:", state and "ON" or "OFF")
end)

createToggle(mainPage, "👻  Noclip", 170, false, function(state)
    setNoclip(state)
end)

createToggle(mainPage, "🕊  Fly", 220, false, function(state)
    setFly(state)
    if flyAnalog then
        flyAnalog.Visible = state
    end
    FLY_VERTICAL = 0
end)

createStepper(mainPage, "Fly Speed", 270, Fly_Speed, 10, 10, 500, function(value)
    Fly_Speed = value
    saveSettings()
end)

createButton(mainPage, "↺  Reset Movement (Default)", 340, Color3.fromRGB(120, 60, 20), function()
    setWalkSpeed(16)
    setJumpPower(50)
    Fly_Speed = 50
    print("[ALZZ HUB] Movement direset. Atur ulang lewat stepper di atas.")
end)

local mainNote = Instance.new("TextLabel")
mainNote.Size = UDim2.new(1, 0, 0, 36)
mainNote.Position = UDim2.new(0, 0, 0, 390)
mainNote.BackgroundTransparency = 1
mainNote.Text = "PC Fly: WASD + Space (naik) / Ctrl (turun)\nMobile Fly: joystick + analog kanan bawah"
mainNote.TextColor3 = Color3.fromRGB(150, 150, 150)
mainNote.Font = Enum.Font.Gotham
mainNote.TextSize = 11
mainNote.Parent = mainPage

-- ============================================================
--  TAB: ESP
-- ============================================================
local espPage = createPage(430)
pages["ESP"] = espPage

createToggle(espPage, "👁  ESP Player", 0, false, function(state)
    ESP_Enabled = state
    refreshESP()
    print("[ALZZ HUB] ESP Player:", state and "ON" or "OFF")
end)

createToggle(espPage, "🤝  Team Check", 50, ESP_TeamCheck, function(state)
    ESP_TeamCheck = state
    saveSettings()
    if ESP_Enabled then refreshESP() end
end)

createToggle(espPage, "🏷  Tampilkan Nama", 100, true, function(state)
    ESP_ShowName = state
end)

createToggle(espPage, "❤  Tampilkan HP", 150, true, function(state)
    ESP_ShowHP = state
end)

createToggle(espPage, "📏  Tampilkan Jarak", 200, true, function(state)
    ESP_ShowDistance = state
end)

createStepper(espPage, "Max Distance ESP (m)", 250, ESP_MaxDistance, 50, 50, 5000, function(value)
    ESP_MaxDistance = value
    saveSettings()
    if ESP_Enabled then refreshESP() end
end)

local espColorBtn = createButton(espPage, "🎨  Warna ESP: " .. ESP_COLORS[ESP_ColorIndex].Name, 320, Color3.fromRGB(35, 35, 42), function()
    ESP_ColorIndex = ESP_ColorIndex + 1
    if ESP_ColorIndex > #ESP_COLORS then ESP_ColorIndex = 1 end
    espColorBtn.Text = "🎨  Warna ESP: " .. ESP_COLORS[ESP_ColorIndex].Name
    if ESP_Enabled then refreshESP() end
end)

-- ============================================================
--  TAB: AIM
-- ============================================================
local aimPage = createPage(450)
pages["Aim"] = aimPage

createToggle(aimPage, "🎯  Aimbot", 0, false, function(state)
    Aimbot_Enabled = state
    print("[ALZZ HUB] Aimbot:", state and "ON" or "OFF")
end)

createToggle(aimPage, "🤝  Aimbot Team Check", 50, Aimbot_TeamCheck, function(state)
    Aimbot_TeamCheck = state
    saveSettings()
end)

local aimPartBtn = createButton(aimPage, "🎯  Aim Part: " .. Aimbot_PartName, 100, Color3.fromRGB(35, 35, 42), function()
    if Aimbot_PartName == "Head" then
        Aimbot_PartName = "HumanoidRootPart"
    else
        Aimbot_PartName = "Head"
    end
    aimPartBtn.Text = "🎯  Aim Part: " .. Aimbot_PartName
end)

createStepper(aimPage, "Aimbot FOV (radius)", 150, Aimbot_FOV, 10, 30, 500, function(value)
    Aimbot_FOV = value
    saveSettings()
end)

createStepper(aimPage, "Aimbot Smooth (1 = instan)", 210, Aimbot_Smooth, 1, 1, 20, function(value)
    Aimbot_Smooth = value
    saveSettings()
end)

createToggle(aimPage, "📦  Hitbox Expander", 270, false, function(state)
    Hitbox_Enabled = state
    if not state then restoreHitboxes() end
    print("[ALZZ HUB] Hitbox Expander:", state and "ON" or "OFF")
end)

createStepper(aimPage, "Ukuran Hitbox", 320, Hitbox_Size, 1, 2, 30, function(value)
    Hitbox_Size = value
    saveSettings()
end)

local aimNote = Instance.new("TextLabel")
aimNote.Size = UDim2.new(1, 0, 0, 36)
aimNote.Position = UDim2.new(0, 0, 0, 390)
aimNote.BackgroundTransparency = 1
aimNote.Text = "Aimbot mengunci musuh terdekat dari tengah layar\n(lurus crosshair) selama masih di dalam FOV."
aimNote.TextColor3 = Color3.fromRGB(150, 150, 150)
aimNote.Font = Enum.Font.Gotham
aimNote.TextSize = 11
aimNote.Parent = aimPage

-- ============================================================
--  TAB: TELEPORT
-- ============================================================
local telePage = createPage(400)
pages["Tele"] = telePage

local teleTitle = Instance.new("TextLabel")
teleTitle.Size = UDim2.new(1, 0, 0, 18)
teleTitle.BackgroundTransparency = 1
teleTitle.Text = "Pilih Player"
teleTitle.TextColor3 = Color3.fromRGB(220, 220, 220)
teleTitle.Font = Enum.Font.GothamBold
teleTitle.TextSize = 14
teleTitle.TextXAlignment = Enum.TextXAlignment.Left
teleTitle.Parent = telePage

local prevBtn = Instance.new("TextButton")
prevBtn.Size = UDim2.new(0, 48, 0, 32)
prevBtn.Position = UDim2.new(0, 0, 0, 20)
prevBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
prevBtn.Text = "<"
prevBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
prevBtn.Font = Enum.Font.GothamBold
prevBtn.TextSize = 18
prevBtn.Parent = telePage
Instance.new("UICorner", prevBtn).CornerRadius = UDim.new(0, 8)

playerSelectLabel = Instance.new("TextLabel")
playerSelectLabel.Size = UDim2.new(1, -112, 0, 32)
playerSelectLabel.Position = UDim2.new(0, 56, 0, 20)
playerSelectLabel.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
playerSelectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
playerSelectLabel.Font = Enum.Font.GothamBold
playerSelectLabel.TextSize = 13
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
nextBtn.TextSize = 18
nextBtn.Parent = telePage
Instance.new("UICorner", nextBtn).CornerRadius = UDim.new(0, 8)

prevBtn.MouseButton1Click:Connect(function() cyclePlayer(-1) end)
nextBtn.MouseButton1Click:Connect(function() cyclePlayer(1) end)
refreshPlayerSelector()

createButton(telePage, "📍  Teleport ke Player", 62, Color3.fromRGB(255, 45, 85), function()
    teleportToSelected()
end)

createToggle(telePage, "🖱  Click TP (Ctrl + Klik)", 114, false, function(state)
    ClickTP_Enabled = state
    print("[ALZZ HUB] Click TP:", state and "ON" or "OFF")
end)

createButton(telePage, "💾  Simpan Posisi (Waypoint)", 166, Color3.fromRGB(35, 35, 42), function()
    local root = getRoot()
    if root then
        SavedWayPoint = root.CFrame
        print("[ALZZ HUB] Waypoint disimpan!")
    end
end)

createButton(telePage, "🚀  Pergi ke Waypoint", 218, Color3.fromRGB(35, 35, 42), function()
    local root = getRoot()
    if root and SavedWayPoint then
        root.CFrame = SavedWayPoint
        print("[ALZZ HUB] Teleport ke waypoint!")
    else
        print("[ALZZ HUB] Belum ada waypoint. Simpan posisi dulu!")
    end
end)

-- ============================================================
--  TAB: MISC
-- ============================================================
local miscPage = createPage(430)
pages["Misc"] = miscPage

createToggle(miscPage, "⏰  Anti-AFK", 0, false, function(state)
    AntiAFK_Enabled = state
    print("[ALZZ HUB] Anti-AFK:", state and "ON" or "OFF")
end)

createToggle(miscPage, "💡  Fullbright", 50, false, function(state)
    setFullbright(state)
    print("[ALZZ HUB] Fullbright:", state and "ON" or "OFF")
end)

createToggle(miscPage, "⚡  FPS Boost", 100, false, function(state)
    setFPSBoost(state)
end)

createStepper(miscPage, "Camera FOV", 150, Camera_FOV, 2, 30, 120, function(value)
    setCameraFOV(value)
end)

createButton(miscPage, "🔄  Rejoin Server", 220, Color3.fromRGB(35, 35, 42), function()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)

createButton(miscPage, "🌐  Server Hop", 272, Color3.fromRGB(35, 35, 42), function()
    local success, result = pcall(function()
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local data = HttpService:JSONDecode(game:HttpGet(url))
        for _, server in ipairs(data.data) do
            if server.id ~= game.JobId and server.playing < server.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                return true
            end
        end
        return false
    end)
    if not success then
        print("[ALZZ HUB] Server Hop gagal:", tostring(result))
    end
end)

-- Halaman awal: Main
pages["Main"].Visible = true
tabButtons["Main"].BackgroundColor3 = Color3.fromRGB(255, 45, 85)

-- ---------- Footer ----------
local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -24, 0, 20)
footer.Position = UDim2.new(0, 12, 1, -28)
footer.BackgroundTransparency = 1
footer.Text = "ALZZ HUB V2 • Universal • Setting tersimpan otomatis"
footer.TextColor3 = Color3.fromRGB(150, 150, 150)
footer.Font = Enum.Font.Gotham
footer.TextSize = 11
footer.Parent = mainFrame

-- ---------- Analog Fly Naik/Turun (Mobile) ----------
flyAnalog = Instance.new("Frame")
flyAnalog.Name = "FlyAnalog"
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
    return lbl
end
createAnalogLabel("▲", 0, 4)
createAnalogLabel("▼", 1, -20)

local analogKnob = Instance.new("Frame")
analogKnob.Name = "Knob"
analogKnob.Size = UDim2.new(0, 48, 0, 48)
analogKnob.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
analogKnob.BorderSizePixel = 0
analogKnob.Active = true
analogKnob.Parent = flyAnalog
Instance.new("UICorner", analogKnob).CornerRadius = UDim.new(1, 0)

local KNOB_CENTER_Y = (130 - 48) / 2
local KNOB_RANGE    = 34

local function resetAnalog()
    FLY_VERTICAL = 0
    analogKnob.Position = UDim2.new(0.5, -24, 0, KNOB_CENTER_Y)
end
resetAnalog()

local analogDragging = false
local analogInput = nil

local function updateAnalog(input)
    local topY = flyAnalog.AbsolutePosition.Y + 8
    local bottomY = flyAnalog.AbsolutePosition.Y + flyAnalog.AbsoluteSize.Y - 8 - 48
    local knobY = math.clamp(input.Position.Y - 24, topY, bottomY)

    local relativeY = knobY - flyAnalog.AbsolutePosition.Y
    analogKnob.Position = UDim2.new(0.5, -24, 0, relativeY)

    local offset = KNOB_CENTER_Y - relativeY
    FLY_VERTICAL = math.clamp(offset / KNOB_RANGE, -1, 1)
    if math.abs(FLY_VERTICAL) < 0.12 then
        FLY_VERTICAL = 0
    end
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

-- ---------- Tombol Buka (saat diminimize) ----------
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

-- Kalau logo tersedia, tombol buka jadi bulat bergambar logo
if LOGO_IMAGE ~= "" then
    openBtn.Size = UDim2.new(0, 56, 0, 56)
    openBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    openBtn.Text = ""
    local openBtnCorner = openBtn:FindFirstChildOfClass("UICorner")
    if openBtnCorner then openBtnCorner.CornerRadius = UDim.new(1, 0) end

    local openBtnLogo = Instance.new("ImageLabel")
    openBtnLogo.Name = "LogoImage"
    openBtnLogo.Size = UDim2.new(1, 0, 1, 0)
    openBtnLogo.BackgroundTransparency = 1
    openBtnLogo.ZIndex = 5
    openBtnLogo.Image = LOGO_IMAGE
    openBtnLogo.ScaleType = Enum.ScaleType.Crop
    openBtnLogo.ClipsDescendants = true
    openBtnLogo.Parent = openBtn
    Instance.new("UICorner", openBtnLogo).CornerRadius = UDim.new(1, 0)

    -- Kalau gambar gagal load, batalkan mode logo (balik teks ALZZ)
    task.spawn(function()
        task.wait(3)
        if openBtnLogo and openBtnLogo.Parent and openBtnLogo.ContentImageSize.X == 0 then
            warn("[ALZZ HUB] Logo gagal dimuat. Cek LOGO_DECAL_ID / file alzz_logo.png.")
            openBtnLogo:Destroy()
            openBtn.Size = UDim2.new(0, 90, 0, 40)
            openBtn.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
            openBtn.Text = "ALZZ"
            if openBtnCorner then openBtnCorner.CornerRadius = UDim.new(0, 10) end
        end
    end)
end

minimizeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    openBtn.Visible = true
end)
openBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = true
    openBtn.Visible = false
end)

-- ---------- Close / Unload ----------
closeBtn.MouseButton1Click:Connect(function()
    ESP_Enabled = false
    refreshESP()
    setNoclip(false)
    setFly(false)
    setWalkSpeed(16)
    setJumpPower(50)
    setFullbright(false)
    setFPSBoost(false)
    restoreHitboxes()
    Aimbot_Enabled = false
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    local camera = workspace.CurrentCamera
    if camera then camera.FieldOfView = 70 end
    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    screenGui:Destroy()
    print("[ALZZ HUB] V2 dimatikan. Sampai jumpa!")
end)

-- ---------- Drag GUI ----------
local dragging, dragStart, startPos = false, nil, nil

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)

addConnection(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end))

-- ---------- Loop Refresh ESP & Player Selector ----------
task.spawn(function()
    while screenGui and screenGui.Parent do
        if ESP_Enabled then
            -- Terapkan ESP tanpa menghapus tag (biar tidak flicker)
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    local shouldRemove = false
                    if ESP_TeamCheck and isTeammate(player) then
                        shouldRemove = true
                    else
                        local myRoot, targetChar = getRoot(), player.Character
                        local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
                        if myRoot and targetRoot
                            and (myRoot.Position - targetRoot.Position).Magnitude > ESP_MaxDistance then
                            shouldRemove = true
                        end
                    end
                    if shouldRemove then
                        removeESP(player)
                    else
                        applyESP(player)
                    end
                end
            end
        end
        refreshPlayerSelector()
        task.wait(1)
    end
end)

-- ---------- Terapkan setting awal ----------
setWalkSpeed(WalkSpeed)
setJumpPower(Jump_Power)
setCameraFOV(Camera_FOV)

print("==================================")
print("   ⚡ ALZZ HUB V2 berhasil dimuat! ⚡")
print("   Universal: ESP | Aimbot | Fly | TP | Misc")
print("==================================")
