local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
if not UIS.TouchEnabled then return warn("Touch only") end

local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local char=player.Character or player.CharacterAdded:Wait()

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
    for _,n in ipairs({"Shoot","Fire","ShootEvent","FireEvent","ServerShoot"}) do
        local r=ReplicatedStorage:FindFirstChild(n,true)
        if r and r:IsA("RemoteEvent") then return r end
    end
end
local remote=chooseRemote()

local sg=Instance.new("ScreenGui",pg)
sg.Name="RageUI"
local container=Instance.new("Frame",sg)
container.Size=UDim2.new(0,160,0,200)
container.Position=UDim2.new(0,10,0,10)
container.BackgroundColor3=Color3.fromRGB(30,30,40)
container.BackgroundTransparency=0.1
Instance.new("UICorner",container).CornerRadius=UDim.new(0,12)

local function mkBtn(txt,y)
    local b=Instance.new("TextButton",container)
    b.Size=UDim2.new(0,140,0,35); b.Position=UDim2.new(0,10,0,y)
    b.Text=txt; b.BackgroundColor3=Color3.fromRGB(50,50,65); b.TextColor3=Color3.new(1,1,1)
    b.AutoButtonColor=false
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    return b
end

local state={AutoFire=true,SilentAim=true,ESP=false,SpeedBoost=false}
local bA=mkBtn("AutoFire:ON",10); local bS=mkBtn("SilentAim:ON",55)
local bE=mkBtn("ESP:OFF",100); local bV=mkBtn("Speed:OFF",145)
for k,b in pairs({AutoFire=bA,SilentAim=bS,ESP=bE,SpeedBoost=bV}) do
    b.MouseButton1Click:Connect(function()
        state[k]=not state[k]
        b.Text=k..":"..(state[k] and "ON" or "OFF")
    end)
end

local dragConn
container.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch then
        local startPos=input.Position
        local initPos=container.Position
        if dragConn then dragConn:Disconnect() end
        dragConn=UIS.InputChanged:Connect(function(move)
            if move.UserInputType==Enum.UserInputType.Touch then
                local delta=move.Position-startPos
                local cam=Workspace.CurrentCamera
                local newX=math.clamp(initPos.X.Offset+delta.X,0,cam.ViewportSize.X-container.AbsoluteSize.X)
                local newY=math.clamp(initPos.Y.Offset+delta.Y,0,cam.ViewportSize.Y-container.AbsoluteSize.Y)
                container.Position=UDim2.new(0,newX,0,newY)
            end
        end)
        input.Changed:Connect(function()
            if input.UserInputState==Enum.UserInputState.End then
                if dragConn then dragConn:Disconnect() end
            end
        end)
    end
end)

local lastFire=0
local cacheTarget; local cacheTimer=0
RunService.Heartbeat:Connect(function(dt)
    if not char then char=player.Character end
    if not char then return end
    
    lastFire=lastFire+dt; cacheTimer=cacheTimer+dt
    if cacheTimer>=0.15 then cacheTarget=bestTarget(); cacheTimer=0 end
    
    if state.SpeedBoost then
        local h=char:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed=30 end
    else 
        local h=char:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed=16 end
    end
    
    if state.ESP then
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player and p.Character then
                if not p.Character:FindFirstChildOfClass("Highlight") then
                    local hl=Instance.new("Highlight",p.Character); hl.Adornee=p.Character
                    hl.FillColor=Color3.fromRGB(255,80,80); hl.OutlineColor=Color3.new(1,1,1)
                end
            end
        end
    end
    
    if not state.AutoFire then return end
    if lastFire<0.02 then return end
    lastFire=0
    
    local cam=Workspace.CurrentCamera if not cam then return end
    local tgt=(state.SilentAim and cacheTarget) or nil
    local dir=(tgt and (tgt.Position-cam.CFrame.Position).Unit*5000) or cam.CFrame.LookVector*5000
    
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances={char,Workspace.Terrain}
    params.IgnoreWater=true
    
    local res=Workspace:Raycast(cam.CFrame.Position,dir,params)
    if res and res.Instance and remote then
        pcall(function()
            remote:FireServer({Origin=cam.CFrame.Position,Direction=dir,Hit=res.Instance,Target=tgt and tgt.Parent.Name or ""})
        end)
    end
end)

player.CharacterAdded:Connect(function(newChar)
    char=newChar
end)
