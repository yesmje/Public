-- Arsenal Raycast Bot (Mobile)
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")

if not UIS.TouchEnabled then return warn("Mobile only") end
if game.PlaceId ~= 286090429 then return warn("Arsenal only") end

local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local char=player.Character or player.CharacterAdded:Wait()

local function findGun()
    if char and char:FindFirstChildOfClass("Tool") then
        return char:FindFirstChildOfClass("Tool")
    end
end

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

local function findShootRemote()
    for _,r in pairs(ReplicatedStorage:FindFirstChild("Remotes",true):GetChildren() or {}) do
        if r.Name=="Fire" or r.Name=="Shoot" or r.Name=="Hit" then return r end
    end
    local r=ReplicatedStorage:FindFirstChild("Fire",true) or ReplicatedStorage:FindFirstChild("Shoot",true)
    return r
end
local shootRemote=findShootRemote()

local sg=Instance.new("ScreenGui",pg)
sg.Name="ArsenalBot"
sg.ZIndex=999

local main=Instance.new("Frame",sg)
main.Size=UDim2.new(0,180,0,260)
main.Position=UDim2.new(0,15,0,15)
main.BackgroundColor3=Color3.fromRGB(15,15,25)
main.BorderSizePixel=0
Instance.new("UICorner",main).CornerRadius=UDim.new(0,16)

local grad=Instance.new("UIGradient",main)
grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(200,50,50)),ColorSequenceKeypoint.new(1,Color3.fromRGB(50,50,100))})
main.BackgroundTransparency=0.2

local header=Instance.new("Frame",main)
header.Size=UDim2.new(1,0,0,40)
header.BackgroundColor3=Color3.fromRGB(200,50,50)
header.BorderSizePixel=0
Instance.new("UICorner",header).CornerRadius=UDim.new(0,16)

local title=Instance.new("TextLabel",header)
title.Size=UDim2.new(1,0,1,0)
title.BackgroundTransparency=1
title.Text="ARSENAL BOT"
title.TextColor3=Color3.new(1,1,1)
title.Font=Enum.Font.GothamBlack
title.TextSize=18

local closeBtn=Instance.new("TextButton",header)
closeBtn.Size=UDim2.new(0,28,0,28)
closeBtn.Position=UDim2.new(1,-32,0.5,-14)
closeBtn.Text="✕"
closeBtn.BackgroundColor3=Color3.fromRGB(150,30,30)
closeBtn.TextColor3=Color3.new(1,1,1)
closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextSize=18
closeBtn.AutoButtonColor=false
Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,6)

local openBtn=Instance.new("TextButton",sg)
openBtn.Size=UDim2.new(0,120,0,32)
openBtn.Position=UDim2.new(0,15,0,15)
openBtn.Text="ARSENAL BOT"
openBtn.BackgroundColor3=Color3.fromRGB(200,50,50)
openBtn.TextColor3=Color3.new(1,1,1)
openBtn.Font=Enum.Font.GothamBlack
openBtn.TextSize=14
openBtn.Visible=false
openBtn.AutoButtonColor=false
Instance.new("UICorner",openBtn).CornerRadius=UDim.new(0,10)

local function mkSwitch(txt,y)
    local container=Instance.new("Frame",main)
    container.Size=UDim2.new(0.9,0,0,36)
    container.Position=UDim2.new(0.05,0,0,y)
    container.BackgroundColor3=Color3.fromRGB(50,50,70)
    container.BorderSizePixel=0
    Instance.new("UICorner",container).CornerRadius=UDim.new(0,8)
    
    local label=Instance.new("TextLabel",container)
    label.Size=UDim2.new(0.7,0,1,0)
    label.BackgroundTransparency=1
    label.Text=txt
    label.TextColor3=Color3.new(1,1,1)
    label.Font=Enum.Font.Gotham
    label.TextSize=13
    
    local toggle=Instance.new("TextButton",container)
    toggle.Size=UDim2.new(0,28,0,28)
    toggle.Position=UDim2.new(1,-30,0.5,-14)
    toggle.BackgroundColor3=Color3.fromRGB(100,100,150)
    toggle.Text="OFF"
    toggle.TextColor3=Color3.new(1,1,1)
    toggle.Font=Enum.Font.GothamBold
    toggle.TextSize=12
    toggle.AutoButtonColor=false
    Instance.new("UICorner",toggle).CornerRadius=UDim.new(0,6)
    
    return {container=container,toggle=toggle,state=false}
end

local autoFire=mkSwitch("AutoFire",46)
local silentAim=mkSwitch("SilentAim",92)
local esp=mkSwitch("ESP",138)

for _,s in ipairs({autoFire,silentAim,esp}) do
    s.toggle.MouseButton1Click:Connect(function()
        s.state=not s.state
        s.toggle.Text=s.state and "ON" or "OFF"
        s.toggle.BackgroundColor3=s.state and Color3.fromRGB(50,200,50) or Color3.fromRGB(100,100,150)
    end)
end

autoFire.state=true autoFire.toggle.Text="ON" autoFire.toggle.BackgroundColor3=Color3.fromRGB(50,200,50)
silentAim.state=true silentAim.toggle.Text="ON" silentAim.toggle.BackgroundColor3=Color3.fromRGB(50,200,50)

local isDrag=false
local dragStart=nil
local dragPos=nil

main.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        isDrag=true
        dragStart=input.Position
        dragPos=main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if isDrag and input.UserInputType==Enum.UserInputType.Touch then
        local delta=input.Position-dragStart
        local cam=Workspace.CurrentCamera
        if cam then
            main.Position=UDim2.new(0,math.clamp(dragPos.X.Offset+delta.X,0,cam.ViewportSize.X-main.AbsoluteSize.X),0,math.clamp(dragPos.Y.Offset+delta.Y,0,cam.ViewportSize.Y-main.AbsoluteSize.Y))
        end
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        isDrag=false
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    main.Visible=false
    openBtn.Visible=true
end)

openBtn.MouseButton1Click:Connect(function()
    main.Visible=true
    openBtn.Visible=false
end)

local lastShot=0
local cacheTarget=nil
local cacheTime=0

RunService.Heartbeat:Connect(function(dt)
    if not char then char=player.Character end
    if not char then return end
    
    cacheTime=cacheTime+dt
    if cacheTime>=0.05 then
        cacheTarget=silentAim.state and bestTarget() or nil
        cacheTime=0
    end
    
    if esp.state then
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player and p.Character and not p.Character:FindFirstChildOfClass("Highlight") then
                local hl=Instance.new("Highlight",p.Character)
                hl.Adornee=p.Character
                hl.FillColor=Color3.fromRGB(255,50,50)
                hl.OutlineColor=Color3.fromRGB(255,255,255)
                hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
            end
        end
    end
    
    if not autoFire.state then return end
    lastShot=lastShot+dt
    if lastShot<0.001 then return end
    lastShot=0
    
    local cam=Workspace.CurrentCamera if not cam then return end
    local tgt=cacheTarget
    if not tgt or not tgt.Parent then return end
    
    local targetHum=tgt.Parent:FindFirstChildOfClass("Humanoid")
    if not targetHum or targetHum.Health<=0 then return end
    
    local dir=(tgt.Position-cam.CFrame.Position).Unit*15000
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances={char,Workspace.Terrain}
    params.IgnoreWater=true
    
    local res=Workspace:Raycast(cam.CFrame.Position,dir,params)
    if res then
        pcall(function()
            targetHum:TakeDamage(50)
        end)
        if shootRemote then
            pcall(function()
                shootRemote:FireServer(tgt,50,cam.CFrame.Position,dir)
            end)
            pcall(function()
                shootRemote:FireServer({Target=tgt,Damage=50,Origin=cam.CFrame.Position})
            end)
        end
    end
end)

player.CharacterAdded:Connect(function(newChar)
    char=newChar
end)
