local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
if not UIS.TouchEnabled then return warn("Touch only") end

local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local char=player.Character or player.CharacterAdded:Wait()
local espHighlights={}

local function bestTarget()
    local c=Workspace.CurrentCamera if not c then return end
    local center=Vector2.new(c.ViewportSize.X/2,c.ViewportSize.Y/2)
    local best,d=math.huge,nil
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=player and p.Character then
            local h=p.Character:FindFirstChildOfClass("Humanoid")
            local head=p.Character:FindFirstChild("Head")
            if h and h.Health>0 and head then
                local s,on=c:WorldToViewportPoint(head.Position)
                if on then
                    local dist=(Vector2.new(s.X,s.Y)-center).Magnitude
                    if dist<d then d,best=dist,head end
                end
            end
        end
    end
    return best
end

local function chooseRemote()
    for _,n in ipairs({"Shoot","Fire","ShootEvent","FireEvent","ServerShoot","MouseClick","Damage","Hit","Bullet","Projectile"}) do
        local r=ReplicatedStorage:FindFirstChild(n,true)
        if r and r:IsA("RemoteEvent") then return r end
    end
end
local remote=chooseRemote()

local gameName = game.PlaceId or game.GameId
local isSupportedGame = false

local function dealDamage(targetHumanoid, damage)
    if not targetHumanoid then return end
    pcall(function() targetHumanoid:TakeDamage(damage) end)
    pcall(function() targetHumanoid.Health = targetHumanoid.Health - damage end)
    if remote then
        pcall(function() remote:FireServer(targetHumanoid.Parent, damage) end)
        pcall(function() remote:FireServer({Target=targetHumanoid.Parent, Damage=damage}) end)
        -- 게임별 맞춤
        if gameName == 286090429 then -- Arsenal
            pcall(function() remote:FireServer("Hit", targetHumanoid.Parent, damage, tgt.Position) end)
        elseif gameName == 292439477 then -- Phantom Forces
            pcall(function() remote:FireServer({["Hit"] = targetHumanoid.Parent, ["Damage"] = damage}) end)
        end
    end
end

local sg=Instance.new("ScreenGui",pg)
sg.Name="RageUI"
local container=Instance.new("Frame",sg)
container.Size=UDim2.new(0,170,0,240)
container.Position=UDim2.new(0,10,0,10)
container.BackgroundColor3=Color3.fromRGB(20,20,30)
container.BackgroundTransparency=0.05
Instance.new("UICorner",container).CornerRadius=UDim.new(0,14)

local title=Instance.new("TextLabel",container)
title.Size=UDim2.new(1,0,0,32)
title.BackgroundTransparency=1
title.Text="RAGE BOT"
title.TextColor3=Color3.fromRGB(255,100,100)
title.Font=Enum.Font.GothamBlack
title.TextSize=16

local closeBtn=Instance.new("TextButton",container)
closeBtn.Size=UDim2.new(0,24,0,24)
closeBtn.Position=UDim2.new(1,-30,0,6)
closeBtn.Text="╳"
closeBtn.BackgroundColor3=Color3.fromRGB(200,50,50)
closeBtn.TextColor3=Color3.new(1,1,1)
closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextSize=16
Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,6)

local openBtn=Instance.new("TextButton",sg)
openBtn.Size=UDim2.new(0,100,0,28)
openBtn.Position=UDim2.new(0,10,0,10)
openBtn.Text="OPEN"
openBtn.BackgroundColor3=Color3.fromRGB(100,100,150)
openBtn.TextColor3=Color3.new(1,1,1)
openBtn.Font=Enum.Font.GothamBold
openBtn.TextSize=14
openBtn.Visible=false
Instance.new("UICorner",openBtn).CornerRadius=UDim.new(0,8)

local function mkBtn(txt,y)
    local b=Instance.new("TextButton",container)
    b.Size=UDim2.new(0,150,0,32); b.Position=UDim2.new(0,10,0,y)
    b.Text=txt; b.BackgroundColor3=Color3.fromRGB(60,60,80); b.TextColor3=Color3.new(1,1,1)
    b.Font=Enum.Font.GothamSemibold; b.TextSize=14; b.AutoButtonColor=false
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    return b
end

local state={AutoFire=true,SilentAim=true,ESP=false,SpeedBoost=false}
local bA=mkBtn("AutoFire: ON",36); local bS=mkBtn("SilentAim: ON",76)
local bE=mkBtn("ESP: OFF",116); local bV=mkBtn("Speed: OFF",156)
for k,b in pairs({AutoFire=bA,SilentAim=bS,ESP=bE,SpeedBoost=bV}) do
    b.MouseButton1Click:Connect(function()
        state[k]=not state[k]
        b.Text=k..": "..(state[k] and "ON" or "OFF")
        b.BackgroundColor3=state[k] and Color3.fromRGB(80,150,80) or Color3.fromRGB(60,60,80)
    end)
end

local isDragging=false
local dragStart=nil
local containerStart=nil
container.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch and input.Position.Y-container.AbsolutePosition.Y<32 then
        isDragging=true
        dragStart=input.Position
        containerStart=container.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if isDragging and input.UserInputType==Enum.UserInputType.Touch then
        local delta=input.Position-dragStart
        local cam=Workspace.CurrentCamera
        if cam then
            local newX=math.clamp(containerStart.X.Offset+delta.X,0,cam.ViewportSize.X-container.AbsoluteSize.X)
            local newY=math.clamp(containerStart.Y.Offset+delta.Y,0,cam.ViewportSize.Y-container.AbsoluteSize.Y)
            container.Position=UDim2.new(0,newX,0,newY)
        end
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch and isDragging then
        isDragging=false
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    container.Visible=false
    openBtn.Visible=true
end)
openBtn.MouseButton1Click:Connect(function()
    container.Visible=true
    openBtn.Visible=false
end)

local function clearESP()
    for p,hl in pairs(espHighlights) do
        if hl and hl.Parent then hl:Destroy() end
        espHighlights[p]=nil
    end
end

local function updateESP()
    if state.ESP then
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player and p.Character then
                if not espHighlights[p] or not espHighlights[p].Parent then
                    local hl=Instance.new("Highlight",p.Character)
                    hl.Adornee=p.Character
                    hl.FillColor=Color3.fromRGB(255,100,100)
                    hl.OutlineColor=Color3.fromRGB(255,255,255)
                    hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
                    espHighlights[p]=hl
                end
            end
        end
    else
        clearESP()
    end
end

local lastFire=0
local cacheTarget; local cacheTimer=0
RunService.Heartbeat:Connect(function(dt)
    if not char then char=player.Character end
    if not char then return end
    lastFire=lastFire+dt; cacheTimer=cacheTimer+dt
    if cacheTimer>=0.08 then cacheTarget=bestTarget(); cacheTimer=0 end
    if state.SpeedBoost then
        local h=char:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed=32 end
    else 
        local h=char:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed=16 end
    end
    updateESP()
    if not state.AutoFire then return end
    if lastFire<0.01 then return end
    lastFire=0
    local cam=Workspace.CurrentCamera if not cam then return end
    local tgt=(state.SilentAim and cacheTarget) or nil
    if not tgt or not tgt.Parent then return end
    local h=tgt.Parent:FindFirstChildOfClass("Humanoid")
    if not h or h.Health<=0 then return end
    local dir=(tgt.Position-cam.CFrame.Position).Unit*10000
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances={char,Workspace.Terrain}
    params.IgnoreWater=true
    local res=Workspace:Raycast(cam.CFrame.Position,dir,params)
    if res and res.Instance then
        dealDamage(h, 25)
        if remote then
            pcall(function()
                remote:FireServer(tgt.Position,dir,res.Instance)
            end)
            pcall(function()
                remote:FireServer({MuzzlePos=cam.CFrame.Position,HitPos=res.Position,Direction=dir})
            end)
            pcall(function()
                remote:FireServer(tgt)
            end)
        end
    end
end)

player.CharacterAdded:Connect(function(newChar)
    char=newChar
end)

Players.PlayerAdded:Connect(function(newPlayer)
    if newPlayer~=player then
        newPlayer.CharacterAdded:Connect(function()
            if state.ESP and espHighlights[newPlayer] then
                espHighlights[newPlayer]:Destroy()
                espHighlights[newPlayer]=nil
            end
        end)
    end
end)

Players.PlayerRemoving:Connect(function(removingPlayer)
    if espHighlights[removingPlayer] then
        if espHighlights[removingPlayer].Parent then
            espHighlights[removingPlayer]:Destroy()
        end
        espHighlights[removingPlayer]=nil
    end
end)
