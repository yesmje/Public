-- LocalScript for Roblox: Improved mobile menu + toggle + functionality + delta loop
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if not UserInputService.TouchEnabled then
    warn("[MobileOnly] Touch input unavailable. This script is mobile-only and will not run on non-touch devices.")
    return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function getLocalCharacter()
    local char = player.Character or player.CharacterAdded:Wait()
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    return char, humanoid
end

local function findShootRemote()
    local names = {"Shoot", "Fire", "ShootEvent", "FireEvent"}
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
    warn("[SilentAim] RemoteEvent not found in ReplicatedStorage. Raycasting only.")
end

local function showToast(text)
    local toast = Instance.new("TextLabel")
    toast.Size = UDim2.new(0.9, 0, 0, 36)
    toast.Position = UDim2.new(0.5, 0, 0.92, 0)
    toast.AnchorPoint = Vector2.new(0.5, 1)
    toast.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
    toast.BackgroundTransparency = 0.15
    toast.TextColor3 = Color3.new(1, 1, 1)
    toast.Text = text
    toast.Font = Enum.Font.Gotham
    toast.TextSize = 14
    toast.ZIndex = 999
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)
    toast.Parent = playerGui
    game:GetService("Debris"):AddItem(toast, 1.2)
end

local function createMenu()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MobileToggleMenu"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    mainFrame.Size = UDim2.new(0, 340, 0, 420)
    mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui

    Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 16)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, 0, 0, 52)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "Mobile Toggle Menu"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.Parent = mainFrame

    local closeButton = Instance.new("TextButton")
    closeButton.Name = "CloseButton"
    closeButton.Size = UDim2.new(0, 30, 0, 30)
    closeButton.Position = UDim2.new(1, -36, 0, 8)
    closeButton.BackgroundColor3 = Color3.fromRGB(190, 40, 40)
    closeButton.Text = "X"
    closeButton.TextColor3 = Color3.new(1, 1, 1)
    closeButton.Font = Enum.Font.GothamBold
    closeButton.TextSize = 18
    closeButton.Parent = mainFrame
    Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 8)

    local openButton = Instance.new("TextButton")
    openButton.Name = "OpenMenu"
    openButton.Size = UDim2.new(0, 130, 0, 32)
    openButton.Position = UDim2.new(0.05, 0, 0.9, 0)
    openButton.Text = "Open Menu"
    openButton.TextColor3 = Color3.new(1, 1, 1)
    openButton.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
    openButton.Font = Enum.Font.GothamBold
    openButton.TextSize = 14
    openButton.Parent = screenGui
    openButton.Visible = false
    Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 8)

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.Size = UDim2.new(0.95, 0, 0, 30)
    statusLabel.Position = UDim2.new(0.025, 0, 0.09, 0)
    statusLabel.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    statusLabel.TextColor3 = Color3.new(1, 1, 1)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 14
    statusLabel.Text = "Toggle features below"
    statusLabel.Parent = mainFrame
    Instance.new("UICorner", statusLabel).CornerRadius = UDim.new(0, 8)

    local layout = Instance.new("UIListLayout")
    layout.Parent = mainFrame
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Top

    local function makeToggle(name, order)
        local btn = Instance.new("TextButton")
        btn.Name = name .. "Btn"
        btn.Size = UDim2.new(0.9, 0, 0, 48)
        btn.LayoutOrder = order
        btn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
        btn.TextColor3 = Color3.fromRGB(240, 240, 255)
        btn.Font = Enum.Font.GothamSemibold
        btn.TextSize = 16
        btn.Text = name .. " (OFF)"
        btn.Parent = mainFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
        return btn
    end

    local buttons = {
        AutoFire = makeToggle("AutoFire", 1),
        ESP = makeToggle("ESP", 2),
        SpeedBoost = makeToggle("SpeedBoost", 3),
        SilentAim = makeToggle("SilentAim", 4),
    }

    local status = {
        AutoFire = false,
        ESP = false,
        SpeedBoost = false,
        SilentAim = false,
    }

    local espHighlights = {}

    local function setSpeedBoost(enabled)
        local char, humanoid = getLocalCharacter()
        if humanoid then
            humanoid.WalkSpeed = enabled and 30 or 16
        end
    end

    local function updateESPHighlights()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                if status.ESP then
                    if not espHighlights[p] then
                        local hl = Instance.new("Highlight")
                        hl.Adornee = p.Character
                        hl.FillColor = Color3.fromRGB(0, 255, 0)
                        hl.OutlineColor = Color3.fromRGB(0, 150, 255)
                        hl.Parent = p.Character
                        espHighlights[p] = hl
                    end
                else
                    if espHighlights[p] then
                        espHighlights[p]:Destroy()
                        espHighlights[p] = nil
                    end
                end
            end
        end
        if not status.ESP then
            for p, hl in pairs(espHighlights) do
                if hl then
                    hl:Destroy()
                end
                espHighlights[p] = nil
            end
        end
    end

    local function refreshAllFeatureVisuals()
        setSpeedBoost(status.SpeedBoost)
        updateESPHighlights()
    end

    local function updateToggle(key)
        local enabled = status[key]
        local btn = buttons[key]
        btn.Text = key .. " (" .. (enabled and "ON" or "OFF") .. ")"
        statusLabel.Text = string.format("%s is %s", key, enabled and "ON" or "OFF")
        refreshAllFeatureVisuals()
        showToast(string.format("%s %s", key, enabled and "enabled" or "disabled"))
    end

    for key, btn in pairs(buttons) do
        btn.MouseButton1Click:Connect(function()
            status[key] = not status[key]
            updateToggle(key)
        end)
    end

    closeButton.MouseButton1Click:Connect(function()
        mainFrame.Visible = false
        openButton.Visible = true
    end)

    openButton.MouseButton1Click:Connect(function()
        mainFrame.Visible = true
        openButton.Visible = false
    end)

    return {
        state = status,
        getMode = function() return status end,
        updateESP = updateESPHighlights,
        refresh = refreshAllFeatureVisuals,
    }
end

local ui = createMenu()

local function getClosestEnemyFromCenter()
    local camera = Workspace.CurrentCamera
    if not camera then return nil end
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)

    local best, bestDist = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character:FindFirstChild("HumanoidRootPart") then
            local humanoid = p.Character.Humanoid
            if humanoid.Health > 0 then
                local hrp = p.Character.HumanoidRootPart
                local spos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local dist = (Vector2.new(spos.X, spos.Y) - center).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        best = hrp
                    end
                end
            end
        end
    end

    return best
end

local lastFire = 0
local fireInterval = 0.15

RunService.RenderStepped:Connect(function(dt)
    local status = ui.getMode()
    local _, humanoid = getLocalCharacter()
    if humanoid and status.SpeedBoost then
        humanoid.WalkSpeed = 30
    elseif humanoid then
        humanoid.WalkSpeed = 16
    end

    if status.ESP then
        ui.updateESP()
    end

    if not status.AutoFire then
        return
    end

    lastFire = lastFire + dt
    if lastFire < fireInterval then
        return
    end
    lastFire = 0

    local camera = Workspace.CurrentCamera
    if not camera then
        return
    end

    local direction
    local target = nil
    if status.SilentAim then
        target = getClosestEnemyFromCenter()
    end

    if target then
        direction = (target.Position - camera.CFrame.Position).Unit * 2000
    else
        direction = camera.CFrame.LookVector * 2000
    end

    local raycastParams = RaycastParams.new()
    local char, _ = getLocalCharacter()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {char, Workspace.Terrain}
    raycastParams.IgnoreWater = true

    local origin = camera.CFrame.Position
    local result = Workspace:Raycast(origin, direction, raycastParams)

    if result and result.Instance then
        if target and target.Parent and result.Instance:IsDescendantOf(target.Parent) then
            showToast("SilentAim target hit: " .. target.Parent.Name)
        end

        if shootRemote then
            local payload = {
                Origin = origin,
                Direction = direction,
                HitPart = result.Instance,
                Target = target and target.Parent and target.Parent.Name or nil,
            }
            pcall(function()
                shootRemote:FireServer(payload)
            end)
        end
    end
end)
