-- ============================================
-- BT脚本 · 大面板五分区版
-- ============================================

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local State = {
    ATM = true, Yacht = true, Decrypt = true, Gunlock = true, LogAll = false,
    Fly = false, FlyUp = false, FlyDown = false, FlySpeed = 60,
    VehicleFly = false, VehicleSpeed = 120,
    NoFall = false,
    RapidClick = false, RapidInterval = 0.1,
    ESP = false,
    SpeedOn = false, SpeedVal = 80,
    InfJump = false, Noclip = false, AntiRagdoll = false,
    InfAmmo = false, InfAmmoInterval = 0.1,
    Aim = false, AimFov = 140, AimSmooth = 20, AimWall = true,
    AutoTrack = false, TrackFov = 220, TrackSmooth = 15,
    Aura = false, AuraRange = 30, AuraInterval = 0.15,
    FlingLoop = false, FlingTargetName = "", FlingPower = 300, FlingInterval = 0.3,
}

local KEYWORDS = {
    ATM = { "hack", "atm", "minigame" },
    Yacht = { "yacht", "boat" },
    Decrypt = { "decrypt", "cipher", "device" },
    Gunlock = { "gunlock", "picklock", "lockpick", "lock", "safe" },
}
local function match(name, list)
    local s = tostring(name):lower()
    for _, k in ipairs(list) do if s:find(k, 1, true) then return true end end
    return false
end

local hookfunction = hookfunction or hookfunc
local getcallbackvalue = getcallbackvalue or getcallback
local remote = ReplicatedStorage:FindFirstChild("Remote")
local playerFunc = remote and remote:FindFirstChild("PlayerFunc")
local playerEvent = remote and remote:FindFirstChild("PlayerEvent")

if playerFunc and hookfunction and getcallbackvalue then
    local ok, original = pcall(getcallbackvalue, playerFunc, "OnClientInvoke")
    if ok and type(original) == "function" then
        pcall(hookfunction, original, function(name, ...)
            if State.LogAll then print("[BT脚本] PlayerFunc:", tostring(name)) end
            if State.ATM and match(name, KEYWORDS.ATM) then return true end
            if State.Yacht and match(name, KEYWORDS.Yacht) then return true end
            if State.Decrypt and match(name, KEYWORDS.Decrypt) then return true end
            if State.Gunlock and match(name, KEYWORDS.Gunlock) then return true end
            return original(name, ...)
        end)
    end
end

pcall(function()
    if not (getrawmetatable and setreadonly and getnamecallmethod and newcclosure and playerEvent) then return end
    local mt = getrawmetatable(game)
    local old = mt.__namecall
    if not old then return end
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        if getnamecallmethod() == "FireServer" and self == playerEvent then
            local args = table.pack(...)
            local verb = args[1]
            if State.NoFall and type(verb) == "string" then
                local v = verb:lower()
                if v:find("fall") or v == "takedamage" then
                    local a = args[2]
                    if not a or typeof(a) ~= "Instance" then return nil end
                end
            end
        end
        return old(self, ...)
    end)
    setreadonly(mt, true)
end)

local FlyState = { bv = nil, bg = nil, root = nil }
local VehicleState = { att = nil, lv = nil, part = nil }

local function getRoot()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
end

local function stickDir()
    local cam = Workspace.CurrentCamera
    if not cam then return Vector3.zero end
    local move = Vector3.zero
    pcall(function() move = UserInputService:GetMoveVector() end)
    if move.Magnitude < 0.05 then
        pcall(function()
            local ps = LocalPlayer:FindFirstChild("PlayerScripts")
            local pm = ps and ps:FindFirstChild("PlayerModule")
            if pm then move = require(pm):GetControls():GetMoveVector() end
        end)
    end
    if move.Magnitude > 0.05 then
        local dir = cam.CFrame.LookVector * (-move.Z) + cam.CFrame.RightVector * move.X
        return dir.Unit
    end
    return Vector3.zero
end

local function clearFly()
    if FlyState.bv then FlyState.bv:Destroy() FlyState.bv = nil end
    if FlyState.bg then FlyState.bg:Destroy() FlyState.bg = nil end
    FlyState.root = nil
end

local function applyFly()
    local root = getRoot()
    if not root then clearFly() return end
    if FlyState.root ~= root then
        clearFly()
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        bv.Velocity = Vector3.zero
        bv.Parent = root
        local bg = Instance.new("BodyGyro")
        bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        bg.P = 10000
        bg.Parent = root
        FlyState.bv, FlyState.bg, FlyState.root = bv, bg, root
    end
    local cam = Workspace.CurrentCamera
    if cam then FlyState.bg.CFrame = cam.CFrame end
    local dir = stickDir() * State.FlySpeed
    if State.FlyUp then dir += Vector3.new(0, State.FlySpeed, 0) end
    if State.FlyDown then dir -= Vector3.new(0, State.FlySpeed, 0) end
    FlyState.bv.Velocity = dir
end

local function getVehiclePart()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local seat = hum and hum.SeatPart
    if not seat then return nil end
    local model = seat:FindFirstAncestorOfClass("Model")
    return (model and model:FindFirstChild("_Chassis")) or seat
end

local function clearVehicle()
    if VehicleState.lv then VehicleState.lv:Destroy() VehicleState.lv = nil end
    if VehicleState.att then VehicleState.att:Destroy() VehicleState.att = nil end
    VehicleState.part = nil
end

local function applyVehicle()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local targetPart = getVehiclePart() or getRoot()
    if not targetPart then clearVehicle() return end
    if VehicleState.part ~= targetPart then
        clearVehicle()
        local att = Instance.new("Attachment")
        att.Parent = targetPart
        local lv = Instance.new("LinearVelocity")
        lv.Attachment0 = att
        lv.MaxForce = math.huge
        lv.VectorVelocity = Vector3.zero
        lv.Parent = targetPart
        VehicleState.att, VehicleState.lv, VehicleState.part = att, lv, targetPart
    end
    VehicleState.lv.VectorVelocity = cam.CFrame.LookVector * State.VehicleSpeed
end

local function findTargetInFov(fov)
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestD = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local part = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and part then
                local sp, on = cam:WorldToViewportPoint(part.Position)
                if on and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d <= fov and d < bestD then
                        bestD = d
                        best = { player = p, part = part, hum = hum }
                    end
                end
            end
        end
    end
    return best
end

local function stepAim()
    if not State.Aim then return end
    local cam = Workspace.CurrentCamera
    local t = findTargetInFov(State.AimFov)
    if not t or not cam then return end
    if State.AimWall then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LocalPlayer.Character }
        local r = Workspace:Raycast(cam.CFrame.Position, t.part.Position - cam.CFrame.Position, params)
        if r and not r.Instance:IsDescendantOf(t.player.Character) then return end
    end
    local goal = CFrame.new(cam.CFrame.Position, t.part.Position)
    local alpha = math.clamp(1 - State.AimSmooth / 100, 0.05, 1)
    cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

local function stepTrack()
    if not State.AutoTrack then return end
    local cam = Workspace.CurrentCamera
    local t = findTargetInFov(State.TrackFov)
    if not t or not cam then return end
    local goal = CFrame.new(cam.CFrame.Position, t.part.Position)
    local alpha = math.clamp(1 - State.TrackSmooth / 100, 0.05, 1)
    cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

local auraTimer = 0
local function stepAura(dt)
    if not State.Aura then return end
    auraTimer += dt
    if auraTimer < State.AuraInterval then return end
    auraTimer = 0
    local root = getRoot()
    if not root or not playerEvent then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and head then
                if (head.Position - root.Position).Magnitude <= State.AuraRange then
                    pcall(function()
                        local dir = (head.Position - root.Position).Unit
                        playerEvent:FireServer("bullet", {
                            pos = head.Position,
                            posDestroyX = head.Position.X,
                            weaponName = "Aura",
                        })
                        playerEvent:FireServer("damage", {
                            bodyParts = { { "Head", 1 } },
                            shotCode = { root.Position, dir },
                            pos = head.Position,
                            damageFactor = 1.5,
                            target = p,
                        })
                    end)
                end
            end
        end
    end
end

local rapidTimer = 0
local function stepRapid(dt)
    if not State.RapidClick then return end
    rapidTimer += dt
    if rapidTimer < State.RapidInterval then return end
    rapidTimer = 0
    local char = LocalPlayer.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then pcall(function() tool:Activate() end) end
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled and d.Parent then
            pcall(function() fireproximityprompt(d) end)
            break
        end
    end
end

local ammoTimer = 0
local function stepInfAmmo(dt)
    if not State.InfAmmo then return end
    ammoTimer += dt
    if ammoTimer < State.InfAmmoInterval then return end
    ammoTimer = 0
    local char = LocalPlayer.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        for _, d in ipairs(tool:GetDescendants()) do
            if d:IsA("ValueBase") and (d.Name:lower():find("ammo")) then
                pcall(function() d.Value = 999 end)
            end
        end
        pcall(function() tool:Activate() end)
    end
end

local function findSelectedTarget()
    local name = State.FlingTargetName
    if not name or name == "" then return LocalPlayer end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.DisplayName == name or p.Name == name then return p end
    end
    return LocalPlayer
end

local pivotId = 0
local function flingTarget(p)
    if not p or not p.Character then return end
    local char = p.Character
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    local cf = CFrame.new(root.Position + Vector3.new(0, State.FlingPower, 0))
    if playerEvent then
        pivotId = (pivotId % 100) + 1
        pcall(function() playerEvent:FireServer("charPivotTo", cf, char, pivotId) end)
    end
    pcall(function()
        hum.PlatformStand = true
        task.delay(1, function()
            if hum then pcall(function() hum.PlatformStand = false end) end
        end)
    end)
end

local flingTimer = 0
local function stepFling(dt)
    if not State.FlingLoop then return end
    flingTimer += dt
    if flingTimer < State.FlingInterval then return end
    flingTimer = 0
    flingTarget(findSelectedTarget())
end

local espGui = Instance.new("ScreenGui")
espGui.Name = "BT_ESP"
espGui.ResetOnSpawn = false
espGui.IgnoreGuiInset = true
espGui.DisplayOrder = 1
espGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
local espTracks = {}

local function updateESP()
    if not State.ESP then
        for _, t in pairs(espTracks) do t.lbl.Visible = false end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    for _, p in ipairs(Players:GetPlayers()) do
        local track = espTracks[p]
        if p ~= LocalPlayer and p.Character then
            local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if head and hum and hum.Health > 0 then
                local sp, on = cam:WorldToViewportPoint(head.Position)
                if on and sp.Z > 0 then
                    if not track then
                        local lbl = Instance.new("TextLabel")
                        lbl.BackgroundTransparency = 1
                        lbl.TextColor3 = Color3.fromRGB(200, 255, 220)
                        lbl.TextStrokeTransparency = 0.3
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 13
                        lbl.Parent = espGui
                        track = { lbl = lbl }
                        espTracks[p] = track
                    end
                    local dist = (head.Position - cam.CFrame.Position).Magnitude
                    local nm = p.DisplayName ~= "" and p.DisplayName or p.Name
                    track.lbl.Text = string.format("%s [%d]", nm, math.floor(dist))
                    track.lbl.Position = UDim2.fromOffset(sp.X, sp.Y - 24)
                    track.lbl.Visible = true
                elseif track then
                    track.lbl.Visible = false
                end
            elseif track then
                track.lbl.Visible = false
            end
        elseif track then
            track.lbl.Visible = false
        end
    end
end

local function applySpeed()
    if not State.SpeedOn then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = State.SpeedVal end
end

local function applyJump()
    if not State.InfJump then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = 120
    end
end

local function applyNoclip()
    if not State.Noclip then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
    end
end

local function applyAntiRagdoll()
    if not State.AntiRagdoll then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if hum.PlatformStand then hum.PlatformStand = false end
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end
end

RunService.Heartbeat:Connect(function(dt)
    pcall(function()
        if State.Fly then applyFly() else clearFly() end
        if State.VehicleFly then applyVehicle() else clearVehicle() end
        stepAim()
        stepTrack()
        stepAura(dt)
        stepRapid(dt)
        stepInfAmmo(dt)
        stepFling(dt)
        updateESP()
        applySpeed()
        applyJump()
        applyNoclip()
        applyAntiRagdoll()
    end)
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Space then State.FlyUp = true end
    if input.KeyCode == Enum.KeyCode.LeftShift then State.FlyDown = true end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.Space then State.FlyUp = false end
    if input.KeyCode == Enum.KeyCode.LeftShift then State.FlyDown = false end
end)

-- ============================================
-- UI（大面板）
-- ============================================
local gui = Instance.new("ScreenGui")
gui.Name = "BT_Script_UI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0.56, 0, 0.72, 0)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = Color3.fromRGB(18, 22, 26)
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local stroke = Instance.new("UIStroke", panel)
stroke.Color = Color3.fromRGB(100, 220, 160)
stroke.Thickness = 1.6
stroke.Transparency = 0.3

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 50)
header.BackgroundColor3 = Color3.fromRGB(22, 30, 26)
header.BackgroundTransparency = 0.2
header.BorderSizePixel = 0
header.Parent = panel
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 16)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 240, 1, 0)
title.Position = UDim2.fromOffset(18, 0)
title.BackgroundTransparency = 1
title.Text = "BT脚本"
title.TextColor3 = Color3.fromRGB(170, 255, 200)
title.Font = Enum.Font.GothamBold
title.TextSize = 19
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(30, 30)
closeBtn.Position = UDim2.new(1, -40, 0.5, -15)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.fromRGB(200, 220, 210)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 22
closeBtn.Parent = header
closeBtn.MouseButton1Click:Connect(function() gui.Enabled = false end)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(30, 30)
minBtn.Position = UDim2.new(1, -74, 0.5, -15)
minBtn.BackgroundTransparency = 1
minBtn.Text = "—"
minBtn.TextColor3 = Color3.fromRGB(200, 220, 210)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.Parent = header

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 126, 1, -58)
sidebar.Position = UDim2.fromOffset(0, 52)
sidebar.BackgroundTransparency = 1
sidebar.Parent = panel

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -136, 1, -64)
content.Position = UDim2.fromOffset(130, 54)
content.BackgroundColor3 = Color3.fromRGB(20, 26, 28)
content.BackgroundTransparency = 0.25
content.BorderSizePixel = 0
content.ClipsDescendants = true
content.Parent = panel
Instance.new("UICorner", content).CornerRadius = UDim.new(0, 10)

local pages, tabs = {}, {}

local function selectTab(id)
    for k, p in pairs(pages) do p.Visible = (k == id) end
    for k, t in pairs(tabs) do
        t.BackgroundColor3 = (k == id) and Color3.fromRGB(30, 60, 45) or Color3.fromRGB(22, 28, 28)
        t.TextColor3 = (k == id) and Color3.fromRGB(200, 255, 220) or Color3.fromRGB(140, 160, 150)
    end
end

local function makeTab(id, textStr, y)
    local t = Instance.new("TextButton")
    t.Size = UDim2.new(1, -14, 0, 40)
    t.Position = UDim2.fromOffset(7, y)
    t.BackgroundColor3 = Color3.fromRGB(22, 28, 28)
    t.Text = textStr
    t.TextColor3 = Color3.fromRGB(140, 160, 150)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 13
    t.Parent = sidebar
    Instance.new("UICorner", t).CornerRadius = UDim.new(0, 8)
    tabs[id] = t
    t.MouseButton1Click:Connect(function() selectTab(id) end)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ScrollBarThickness = 2
    page.ScrollBarImageColor3 = Color3.fromRGB(100, 220, 160)
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.Visible = false
    page.Parent = content
    local pad = Instance.new("UIPadding")
    pad.PaddingBottom = UDim.new(0, 12)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 6)
    pad.Parent = page
    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 6)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.Parent = page
    pages[id] = page
    return page
end

local function addToggle(parent, textStr, key)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 38)
    row.BackgroundColor3 = Color3.fromRGB(26, 34, 32)
    row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -70, 1, 0)
    l.Position = UDim2.fromOffset(12, 0)
    l.BackgroundTransparency = 1
    l.Text = textStr
    l.TextColor3 = Color3.fromRGB(220, 240, 230)
    l.Font = Enum.Font.Gotham
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(48, 22)
    btn.Position = UDim2.new(1, -56, 0.5, -11)
    btn.BackgroundColor3 = State[key] and Color3.fromRGB(60, 180, 110) or Color3.fromRGB(60, 66, 70)
    btn.Text = State[key] and "开" or "关"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    btn.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        btn.BackgroundColor3 = State[key] and Color3.fromRGB(60, 180, 110) or Color3.fromRGB(60, 66, 70)
        btn.Text = State[key] and "开" or "关"
    end)
end

local function addSlider(parent, textStr, key, minV, maxV, step)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 50)
    row.BackgroundColor3 = Color3.fromRGB(26, 34, 32)
    row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -110, 0, 18)
    l.Position = UDim2.fromOffset(12, 4)
    l.BackgroundTransparency = 1
    l.Text = textStr
    l.TextColor3 = Color3.fromRGB(220, 240, 230)
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = row

    local valLabel = Instance.new("TextLabel")
    valLabel.Size = UDim2.fromOffset(50, 18)
    valLabel.Position = UDim2.new(1, -62, 0, 4)
    valLabel.BackgroundTransparency = 1
    valLabel.Text = tostring(State[key])
    valLabel.TextColor3 = Color3.fromRGB(170, 255, 200)
    valLabel.Font = Enum.Font.GothamBold
    valLabel.TextSize = 12
    valLabel.TextXAlignment = Enum.TextXAlignment.Right
    valLabel.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -24, 0, 6)
    track.Position = UDim2.fromOffset(12, 30)
    track.BackgroundColor3 = Color3.fromRGB(45, 55, 50)
    track.BorderSizePixel = 0
    track.Parent = row
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((State[key]-minV)/(maxV-minV), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(80, 200, 140)
    fill.BorderSizePixel = 0
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 0, 22)
    hit.Position = UDim2.fromOffset(0, 22)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = row

    local dragging = false
    local function updateFromInput(input)
        local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local v = minV + (maxV - minV) * alpha
        if step then v = math.floor(v / step + 0.5) * step end
        v = math.clamp(v, minV, maxV)
        State[key] = v
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        valLabel.Text = tostring(v)
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromInput(input)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function addButton(parent, textStr, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -4, 0, 36)
    btn.BackgroundColor3 = Color3.fromRGB(36, 70, 52)
    btn.Text = textStr
    btn.TextColor3 = Color3.fromRGB(210, 255, 225)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(function()
        if callback then task.spawn(callback) end
    end)
    return btn
end

-- 1. 自动刷钱
local pageMoney = makeTab("money", "自动刷钱", 8)
addToggle(pageMoney, "通用 ATM 小游戏", "ATM")
addToggle(pageMoney, "游艇小游戏", "Yacht")
addToggle(pageMoney, "破译装置", "Decrypt")
addToggle(pageMoney, "撬锁装置", "Gunlock")
addToggle(pageMoney, "打印调用名（调试）", "LogAll")

-- 2. 通用
local pageGeneral = makeTab("general", "通用", 54)
addToggle(pageGeneral, "飞行（摇杆移动）", "Fly")
addSlider(pageGeneral, "飞行速度", "FlySpeed", 20, 200, 5)
addToggle(pageGeneral, "飞车（朝屏幕前推）", "VehicleFly")
addSlider(pageGeneral, "飞车速度", "VehicleSpeed", 40, 300, 10)
addToggle(pageGeneral, "免疫掉落伤害", "NoFall")
addToggle(pageGeneral, "快速点击（快速触发按钮）", "RapidClick")
addSlider(pageGeneral, "快速点击间隔（秒）", "RapidInterval", 0.05, 1, 0.05)

-- 3. 玩家
local pagePlayer = makeTab("player", "玩家", 100)
addToggle(pagePlayer, "ESP 透视（名字+距离）", "ESP")
addToggle(pagePlayer, "改移动速度", "SpeedOn")
addSlider(pagePlayer, "移动速度", "SpeedVal", 16, 250, 4)
addToggle(pagePlayer, "无限跳", "InfJump")
addToggle(pagePlayer, "穿墙 Noclip", "Noclip")
addToggle(pagePlayer, "防击倒", "AntiRagdoll")

-- 4. 攻击
local pageAttack = makeTab("attack", "攻击", 146)
addToggle(pageAttack, "无限子弹", "InfAmmo")
addSlider(pageAttack, "无限子弹间隔（秒）", "InfAmmoInterval", 0.05, 1, 0.05)
addToggle(pageAttack, "自瞄", "Aim")
addSlider(pageAttack, "自瞄 FOV", "AimFov", 40, 300, 10)
addSlider(pageAttack, "自瞄平滑度", "AimSmooth", 0, 100, 5)
addToggle(pageAttack, "穿墙自瞄", "AimWall")
addToggle(pageAttack, "自追", "AutoTrack")
addSlider(pageAttack, "自追 FOV", "TrackFov", 60, 400, 10)
addSlider(pageAttack, "自追平滑度", "TrackSmooth", 0, 100, 5)
addToggle(pageAttack, "杀戮光环", "Aura")
addSlider(pageAttack, "光环范围", "AuraRange", 5, 100, 5)
addSlider(pageAttack, "光环间隔（秒）", "AuraInterval", 0.05, 1, 0.05)

-- 5. 工具
local pageTools = makeTab("tools", "工具", 192)
local pickBtn = addButton(pageTools, "甩飞目标：点击选择", nil)
pickBtn.TextColor3 = Color3.fromRGB(200, 240, 210)

local pickerRef = nil
local function buildPicker()
    if pickerRef then pickerRef:Destroy() pickerRef = nil end
    local picker = Instance.new("Frame")
    picker.Size = UDim2.new(1, -4, 0, 160)
    picker.BackgroundColor3 = Color3.fromRGB(16, 20, 22)
    picker.BorderSizePixel = 0
    picker.Parent = pageTools
    pickerRef = picker

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 28)
    head.BackgroundTransparency = 1
    head.Parent = picker

    local headText = Instance.new("TextLabel")
    headText.Size = UDim2.new(1, -74, 1, 0)
    headText.Position = UDim2.fromOffset(8, 0)
    headText.BackgroundTransparency = 1
    headText.Text = "在线玩家（点选）"
    headText.TextColor3 = Color3.fromRGB(180, 220, 200)
    headText.Font = Enum.Font.Gotham
    headText.TextSize = 12
    headText.TextXAlignment = Enum.TextXAlignment.Left
    headText.Parent = head

    local refreshBtn = Instance.new("TextButton")
    refreshBtn.Size = UDim2.fromOffset(56, 22)
    refreshBtn.Position = UDim2.new(1, -60, 0.5, -11)
    refreshBtn.BackgroundColor3 = Color3.fromRGB(36, 70, 52)
    refreshBtn.Text = "刷新"
    refreshBtn.TextColor3 = Color3.fromRGB(210, 255, 225)
    refreshBtn.Font = Enum.Font.GothamBold
    refreshBtn.TextSize = 12
    refreshBtn.Parent = head
    Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 6)

    local sc = Instance.new("ScrollingFrame")
    sc.Size = UDim2.new(1, 0, 1, -30)
    sc.Position = UDim2.fromOffset(0, 30)
    sc.BackgroundTransparency = 1
    sc.BorderSizePixel = 0
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.ScrollBarThickness = 2
    sc.Parent = picker
    local ll2 = Instance.new("UIListLayout")
    ll2.Padding = UDim.new(0, 2)
    ll2.Parent = sc

    local function populate()
        for _, c in ipairs(sc:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local function addOpt(p)
            local label = p.DisplayName ~= "" and p.DisplayName or p.Name
            local o = Instance.new("TextButton")
            o.Size = UDim2.new(1, -8, 0, 26)
            o.BackgroundColor3 = Color3.fromRGB(24, 32, 28)
            o.BackgroundTransparency = 0.2
            o.Text = label
            o.TextColor3 = Color3.fromRGB(210, 240, 220)
            o.Font = Enum.Font.Gotham
            o.TextSize = 12
            o.Parent = sc
            o.MouseButton1Click:Connect(function()
                State.FlingTargetName = label
                pickBtn.Text = "甩飞目标：" .. label
                if pickerRef then pickerRef:Destroy() pickerRef = nil end
            end)
        end
        addOpt(LocalPlayer)
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then addOpt(p) end
        end
    end

    refreshBtn.MouseButton1Click:Connect(populate)
    populate()
end
pickBtn.MouseButton1Click:Connect(buildPicker)

addSlider(pageTools, "甩飞力度（向上）", "FlingPower", 50, 600, 25)
addSlider(pageTools, "循环间隔（秒）", "FlingInterval", 0.1, 2, 0.1)
addButton(pageTools, "甩飞一次", function()
    flingTarget(findSelectedTarget())
end)
addToggle(pageTools, "循环甩飞", "FlingLoop")

-- 悬浮胶囊
local floater = Instance.new("Frame")
floater.Size = UDim2.fromOffset(150, 46)
floater.Position = UDim2.new(0, 20, 0.5, -23)
floater.BackgroundColor3 = Color3.fromRGB(18, 24, 21)
floater.BackgroundTransparency = 0.08
floater.BorderSizePixel = 0
floater.Visible = false
floater.Parent = gui
Instance.new("UICorner", floater).CornerRadius = UDim.new(1, 0)

local border = Instance.new("Frame")
border.Size = UDim2.new(1, 4, 1, 4)
border.Position = UDim2.fromOffset(-2, -2)
border.BackgroundTransparency = 1
border.BorderSizePixel = 0
border.Parent = floater
Instance.new("UICorner", border).CornerRadius = UDim.new(1, 0)
local borderStroke = Instance.new("UIStroke", border)
borderStroke.Thickness = 2
borderStroke.Color = Color3.fromRGB(255, 255, 255)
local borderGradient = Instance.new("UIGradient", borderStroke)
borderGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 120, 255)),
    ColorSequenceKeypoint.new(0.33, Color3.fromRGB(90, 200, 255)),
    ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 255, 180)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 120, 255)),
})

task.spawn(function()
    while gui.Parent do
        borderGradient.Rotation = (borderGradient.Rotation + 1.5) % 360
        task.wait(0.03)
    end
end)

local dragHandle = Instance.new("TextButton")
dragHandle.Size = UDim2.fromOffset(38, 38)
dragHandle.Position = UDim2.fromOffset(4, 4)
dragHandle.BackgroundColor3 = Color3.fromRGB(24, 34, 30)
dragHandle.BackgroundTransparency = 0.3
dragHandle.Text = "✥"
dragHandle.TextColor3 = Color3.fromRGB(200, 240, 215)
dragHandle.Font = Enum.Font.GothamBold
dragHandle.TextSize = 18
dragHandle.Parent = floater
Instance.new("UICorner", dragHandle).CornerRadius = UDim.new(1, 0)

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(1, -50, 1, 0)
openBtn.Position = UDim2.fromOffset(48, 0)
openBtn.BackgroundTransparency = 1
openBtn.Text = "BT"
openBtn.TextColor3 = Color3.fromRGB(200, 245, 220)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 17
openBtn.Parent = floater

local dragging, dragStart, startPos = false, nil, nil
dragHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = floater.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        floater.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
openBtn.MouseButton1Click:Connect(function()
    panel.Visible = true
    floater.Visible = false
end)

minBtn.MouseButton1Click:Connect(function()
    panel.Visible = false
    floater.Visible = true
end)

selectTab("money")
