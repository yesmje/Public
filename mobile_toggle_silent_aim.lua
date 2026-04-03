-- LocalScript for Roblox: Rage-style SilentAim + Modern mobile draggable UI
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

-- 모바일 전용 체크
if not UserInputService.TouchEnabled then
    warn("[MobileOnly] It is touch-only script.")
    return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function getChar()
    local char = player.Character or player.CharacterAdded:Wait()
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    return char, humanoid
end

local function findShootRemote()
    local names = {"Shoot", "Fire", "ShootEvent", "FireEvent", "ServerShoot"}
    for _, name in ipairs(names) do
        local remote = ReplicatedStorage:FindFirstChild(name, true)
        if remote and remote:IsA("RemoteEvent") then
            return remote
        end
    end
    return nil
end

local shootRemote = findShootRemote()
if shootRemote then
    print("[SilentAim] RemoteEvent found:", shootRemote:GetFullName())
else
    warn("[SilentAim] RemoteEvent not found. Only raycast-based debug mode.")
end

local function findBestTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end

    local center = Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
    local bestDist, bestTarget = math.huge, nil

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
            local h = plr.Character:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 then
                local hrp = plr.Character.HumanoidRootPart
                local pos, onScreen = cam:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestTarget = hrp
                    end
                end
            end
        end
    end
    return bestTarget
end

local function createModernMenu()
    local gui = Instance.new("ScreenGui")
    gui.Name = "RageSilentAimUI"
    gui.ResetOnSpawn = false
    gui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.Name = "Container"
    frame.Size = UDim2.new(0, 340, 0, 430)
    frame.Position = UDim2.new(0.04, 0, 0.1, 0)
    frame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 18)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 46)
    title.BackgroundTransparency = 1
    title.Text = "Rage SilentAim"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 18
    title.Parent = frame

    local actionLabel = Instance.new("TextLabel")
    actionLabel.Name = "ActionLabel"
    actionLabel.Size = UDim2.new(0.9, 0, 0, 24)
    actionLabel.Position = UDim2.new(0.05, 0, 0.08, 0)
    actionLabel.BackgroundTransparency = 0.5
    actionLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 54)
    actionLabel.Text = "Touch toggles below"
    actionLabel.TextColor3 = Color3.fromRGB(220, 220, 255)
    actionLabel.Font = Enum.Font.Gotham
    actionLabel.TextSize = 13
    actionLabel.Parent = frame
    Instance.new("UICorner", actionLabel).CornerRadius = UDim.new(0, 8)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 28, 0, 28)
    closeBtn.Position = UDim2.new(1, -34, 0, 8)
    closeBtn.Text = "╳"
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 18
    closeBtn.TextColor3 = Color3.fromRGB(255, 200, 200)
    closeBtn.BackgroundColor3 = Color3.fromRGB(210, 40, 40)
    closeBtn.Parent = frame
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 9)

    local openBtn = Instance.new("TextButton")
    openBtn.Name = "OpenBtn"
    openBtn.Size = UDim2.new(0, 120, 0, 30)
    openBtn.Position = UDim2.new(0.05, 0, 0.85, 0)
    openBtn.Text = "Open Menu"
    openBtn.Font = Enum.Font.GothamSemibold
    openBtn.TextSize = 14
    openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    openBtn.BackgroundColor3 = Color3.fromRGB(40, 130, 220)
    openBtn.Visible = false
    openBtn.Parent = gui
    Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 10)

    local layout = Instance.new("UIListLayout")
    layout.Parent = frame
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() end)

    local function makeSmoothButton(text, order)
        local b = Instance.new("TextButton")
        b.Name = text .. "Btn"
        b.Size = UDim2.new(0.9, 0, 0, 44)
        b.LayoutOrder = order
        b.BackgroundColor3 = Color3.fromRGB(55, 55, 68)
        b.TextColor3 = Color3.fromRGB(234, 234, 255)
        b.Font = Enum.Font.GothamSemibold
        b.TextSize = 15
        b.Text = text .. " (OFF)"
        b.Parent = frame
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
        return b
    end

    local toggles = {
        AutoFire = makeSmoothButton("AutoFire", 1),
        SilentAim = makeSmoothButton("SilentAim", 2),
        ESP = makeSmoothButton("ESP", 3),
        SpeedBoost = makeSmoothButton("SpeedBoost", 4),
    }

    local state = {
        AutoFire = false,
        SilentAim = true,
        ESP = false,
        SpeedBoost = false,
    }

    local function setButtonState(k)
        local b = toggles[k]
        b.Text = k .. " (" .. (state[k] and "ON" or "OFF") .. ")"
        b.BackgroundColor3 = state[k] and Color3.fromRGB(85, 170, 90) or Color3.fromRGB(55, 55, 68)
    end

    for k, b in pairs(toggles) do
        b.MouseButton1Click:Connect(function()
            state[k] = not state[k]
            setButtonState(k)
            showToast(k .. " " .. (state[k] and "ON" or "OFF"))
        end)
        setButtonState(k)
    end

    closeBtn.MouseButton1Click:Connect(function()
        frame.Visible = false
        openBtn.Visible = true
    end)
    openBtn.MouseButton1Click:Connect(function()
        frame.Visible = true
        openBtn.Visible = false
    end)

    -- Dragging
    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            local startPos = input.Position
            local initPos = frame.Position
            local conn
            conn = input.Changed:Connect(function(prop)
                if prop == "UserInputState" and input.UserInputState == Enum.UserInputState.End then
                    conn:Disconnect()
                end
            end)
            input.Changed:Connect(function() end)
            UserInputService.InputChanged:Connect(function(move)
                if move.UserInputType == Enum.UserInputType.Touch then
                    local delta = move.Position - startPos
                    frame.Position = UDim2.new(0, math.clamp(initPos.X.Offset + delta.X, 0, workspace.CurrentCamera.ViewportSize.X - frame.AbsoluteSize.X), 0, math.clamp(initPos.Y.Offset + delta.Y, 0, workspace.CurrentCamera.ViewportSize.Y - frame.AbsoluteSize.Y))
                end
            end)
        end
    end)

    local function updateFeatureVisuals()
        if state.SpeedBoost then
            local _, humanoid = getChar()
            if humanoid then humanoid.WalkSpeed = 30 end
        else
            local _, humanoid = getChar()
            if humanoid then humanoid.WalkSpeed = 16 end
        end

        if state.ESP then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local exists = p.Character:FindFirstChildOfClass("Highlight")
                    if not exists then
                        local hl = Instance.new("Highlight")
                        hl.FillColor = Color3.fromRGB(255, 60, 60)
                        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                        hl.Adornee = p.Character
                        hl.Parent = p.Character
                    end
                end
            end
        else
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character then
                    local highlight = p.Character:FindFirstChildOfClass("Highlight")
                    if highlight then highlight:Destroy() end
                end
            end
        end
    end

    return {
        state = state,
        updateFeatureVisuals = updateFeatureVisuals,
        frame = frame,
    }
end

local ui = createModernMenu()

local lastTick = 0
local fireRate = 0.06 -- rage rate

RunService.RenderStepped:Connect(function(dt)
    ui.updateFeatureVisuals()

    if not ui.state.AutoFire then
        return
    end

    lastTick = lastTick + dt
    if lastTick < fireRate then return end
    lastTick = 0

    local cam = Workspace.CurrentCamera
    if not cam then return end

    local isTarget = ui.state.SilentAim and findBestTarget()
    local dir

    if isTarget then
        -- Rage mode: through walls by doing a direct vector to target
        dir = (isTarget.Position - cam.CFrame.Position).Unit * 4000
    else
        -- Standard line-of-sight fallback
        dir = cam.CFrame.LookVector * 4000
    end

    -- 충돌 플래그를 걸고 벽 무시
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    local c = getChar()
    raycastParams.FilterDescendantsInstances = c and {c, Workspace.Terrain} or {Workspace.Terrain}
    raycastParams.IgnoreWater = true

    local origin = cam.CFrame.Position
    local result = Workspace:Raycast(origin, dir, raycastParams)

    if result and result.Instance then
        -- 벽 뚫고 헤드/바디 타겟 웨이 포인트로 대미지
        if ui.state.SilentAim and isTarget and result.Instance:IsDescendantOf(isTarget.Parent) then
            showToast("RAGE HIT: " .. isTarget.Parent.Name)
        end

        if shootRemote then
            pcall(function()
                local payload = {
                    Origin = origin,
                    Direction = dir,
                    HitPosition = result.Position,
                    TargetName = isTarget and isTarget.Parent and isTarget.Parent.Name or "",
                }
                shootRemote:FireServer(payload)
            end)
        end
    end
end)
