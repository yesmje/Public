-- LocalScript (StarterGui에 붙여넣거나, 스튜디오에서 같은 내용으로 파일 생성)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local character = player.Character or player.CharacterAdded:Wait()
local camera = Workspace.CurrentCamera
local replicatedStorage = game:GetService("ReplicatedStorage")

local function getLocalCharacter()
    character = player.Character or player.CharacterAdded:Wait()
    return character
end

local function findShootRemote()
    local names = {"Shoot", "Fire", "ShootEvent", "FireEvent"}
    for _, name in ipairs(names) do
        local remote = replicatedStorage:FindFirstChild(name, true)
        if remote and remote:IsA("RemoteEvent") then
            return remote
        end
    end
    return nil
end

local shootRemote = findShootRemote()
if shootRemote then
    print("Shoot remote found:", shootRemote:GetFullName())
else
    warn("No shoot remote found in ReplicatedStorage. SilentAim will raycast only.")
end

local function createMobileToggleMenu()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MobileToggleMenu"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    mainFrame.Size = UDim2.new(0, 320, 0, 380)
    mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    mainFrame.BorderSizePixel = 0
    mainFrame.BackgroundTransparency = 0.05
    mainFrame.Parent = screenGui
    mainFrame.ClipsDescendants = true

    Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, 0, 0, 52)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "기능 토글 메뉴"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.Parent = mainFrame

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.AnchorPoint = Vector2.new(0.5, 0)
    statusLabel.Position = UDim2.new(0.5, 0, 0, 52)
    statusLabel.Size = UDim2.new(0.92, 0, 0, 30)
    statusLabel.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    statusLabel.TextColor3 = Color3.new(1, 1, 1)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 14
    statusLabel.Text = "토글을 눌러 기능을 켜거나 끄세요."
    statusLabel.Parent = mainFrame

    local list = Instance.new("UIListLayout")
    list.Parent = mainFrame
    list.Padding = UDim.new(0, 8)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.FillDirection = Enum.FillDirection.Vertical

    local function createToggleButton(text, order)
        local btn = Instance.new("TextButton")
        btn.Name = text .. "Btn"
        btn.Text = text .. " (OFF)"
        btn.Font = Enum.Font.GothamSemibold
        btn.TextSize = 16
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        btn.Size = UDim2.new(0.92, 0, 0, 48)
        btn.LayoutOrder = order
        btn.Parent = mainFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
        return btn
    end

    local states = {
        AutoFire = false,
        ESP = false,
        SpeedBoost = false,
        SilentAim = false,
    }

    local buttons = {
        AutoFire = createToggleButton("AutoFire", 1),
        ESP = createToggleButton("ESP", 2),
        SpeedBoost = createToggleButton("SpeedBoost", 3),
        SilentAim = createToggleButton("SilentAim", 4),
    }

    local function showToast(msg)
        local toast = Instance.new("TextLabel")
        toast.Size = UDim2.new(0.82, 0, 0, 34)
        toast.Position = UDim2.new(0.5, 0, 0.95, 0)
        toast.AnchorPoint = Vector2.new(0.5, 1)
        toast.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
        toast.TextColor3 = Color3.new(1, 1, 1)
        toast.Font = Enum.Font.Gotham
        toast.TextSize = 14
        toast.Text = msg
        toast.BackgroundTransparency = 0.1
        Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)
        toast.Parent = screenGui
        game.Debris:AddItem(toast, 1.2)
    end

    local function updateButton(key)
        local on = states[key]
        local btn = buttons[key]
        local label = btn.Text:match("^[^(]+")
        label = label and label:match("(%S+)%s*$") or key
        btn.Text = string.format("%s (%s)", label, (on and "ON" or "OFF"))
        statusLabel.Text = string.format("[%s] %s", key, (on and "활성" or "비활성"))
        showToast(string.format("%s %s", key, (on and "활성화됨" or "비활성화됨")))
    end

    local function makeToggle(key)
        buttons[key].MouseButton1Click:Connect(function()
            states[key] = not states[key]
            updateButton(key)
        end)
    end

    makeToggle("AutoFire")
    makeToggle("ESP")
    makeToggle("SpeedBoost")
    makeToggle("SilentAim")

    return states
end

local status = createMobileToggleMenu()

-- 사일런트 에임 로직
local function getClosestEnemyFromViewportCenter()
    if not camera then
        return nil
    end
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local bestTarget, bestDist = nil, math.huge

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid") then
            local humanoid = p.Character.Humanoid
            if humanoid.Health > 0 then
                local hrp = p.Character.HumanoidRootPart
                local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local d = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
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

local function normalizedDirection(to)
    local from = camera.CFrame.Position
    local dir = (to - from)
    if dir.Magnitude <= 0 then
        return Vector3.new(0, 0, 0)
    end
    return dir.Unit
end

local lastFire = 0
local fireInterval = 0.15

RunService.RenderStepped:Connect(function(deltaTime)
    if status.AutoFire then
        lastFire = lastFire + deltaTime
        if lastFire >= fireInterval then
            lastFire = 0

            local target = nil
            if status.SilentAim then
                target = getClosestEnemyFromViewportCenter()
            end

            local origin = camera.CFrame.Position
            local dir
            if target then
                dir = normalizedDirection(target.Position) * 2000
            else
                dir = camera.CFrame.LookVector * 2000
            end

            local raycastParams = RaycastParams.new()
            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
            local localChar = getLocalCharacter()
            raycastParams.FilterDescendantsInstances = {localChar, Workspace.Terrain}
            raycastParams.IgnoreWater = true

            local result = Workspace:Raycast(origin, dir, raycastParams)
            if result and result.Instance then
                if target and target.Parent and result.Instance:IsDescendantOf(target.Parent) then
                    showToast("SilentAim 히트: " .. target.Parent.Name)
                else
                    showToast("Ray hit: " .. result.Instance:GetFullName())
                end

                -- 실제 대미지/발사신호 전송 (RemoteEvent가 있을 때)
                if shootRemote then
                    -- 예: 일부 게임은 (origin, direction) 또는 (targetPosition) 형태
                    -- 반드시 해당 게임에 맞춰 파라미터 수정 필요
                    local payload = {
                        Origin = origin,
                        Direction = dir,
                        HitPart = result.Instance,
                    }
                    shootRemote:FireServer(payload)
                end
            end
        end
    end
end)
