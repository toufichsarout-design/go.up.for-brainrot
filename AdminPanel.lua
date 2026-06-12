-- ============================================================
-- GO UP FOR BRAINROTS - Admin Panel
-- Place in: StarterGui > LocalScript
-- Only visible to admins (server confirms)
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")
local AdminEvent= Remotes:WaitForChild("AdminEvent")
local UpdateHUD = Remotes:WaitForChild("UpdateHUD")

local isAdmin = false

local adminPanel = Instance.new("ScreenGui")
adminPanel.Name = "AdminPanel"
adminPanel.ResetOnSpawn = false
adminPanel.Enabled = true
adminPanel.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
adminPanel.Parent = playerGui

local function mkFrame(par,size,pos,bg,trans,name)
	local f=Instance.new("Frame"); f.Name=name or "Frame"
	f.Size=size; f.Position=pos; f.BackgroundColor3=bg or Color3.fromRGB(10,10,20)
	f.BackgroundTransparency=trans or 0; f.BorderSizePixel=0; f.Parent=par; return f
end
local function mkLabel(par,text,size,pos,col,bgTrans,font)
	local l=Instance.new("TextLabel"); l.Size=size; l.Position=pos; l.Text=text
	l.TextColor3=col or Color3.new(1,1,1); l.BackgroundTransparency=bgTrans==nil and 1 or bgTrans
	l.TextScaled=true; l.BorderSizePixel=0; l.Font=font or Enum.Font.GothamBold; l.Parent=par; return l
end
local function mkBtn(par,text,size,pos,bg,tc)
	local b=Instance.new("TextButton"); b.Size=size; b.Position=pos; b.Text=text
	b.TextColor3=tc or Color3.new(1,1,1); b.BackgroundColor3=bg or Color3.fromRGB(0,100,200)
	b.TextScaled=true; b.BorderSizePixel=0; b.Font=Enum.Font.GothamBold; b.Parent=par
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0.1,0); c.Parent=b; return b
end
local function mkInput(par,placeholder,size,pos)
	local i=Instance.new("TextBox"); i.Size=size; i.Position=pos
	i.PlaceholderText=placeholder; i.Text=""
	i.TextColor3=Color3.new(1,1,1); i.PlaceholderColor3=Color3.fromRGB(150,150,150)
	i.BackgroundColor3=Color3.fromRGB(20,20,40); i.TextScaled=true; i.BorderSizePixel=0
	i.Font=Enum.Font.Gotham; i.Parent=par
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0.1,0); c.Parent=i; return i
end
local function addCorner(f,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 8); c.Parent=f end
local function addStroke(f,col,thick) local s=Instance.new("UIStroke"); s.Color=col or Color3.fromRGB(200,0,0); s.Thickness=thick or 2; s.Parent=f end

-- Toggle button (always visible, clicking does nothing if not admin)
local toggleBtn = mkBtn(adminPanel,"🛡 ADMIN",UDim2.new(0,80,0,26),UDim2.new(0,8,0.5,-13),Color3.fromRGB(120,0,0))
addStroke(toggleBtn,Color3.fromRGB(255,50,50),2)
toggleBtn.Visible = false  -- hidden until confirmed admin

-- Main panel
local panel = mkFrame(adminPanel,UDim2.new(0,520,0,580),UDim2.new(0.5,-260,0.5,-290),Color3.fromRGB(8,8,20),0,"Panel")
addCorner(panel,14); addStroke(panel,Color3.fromRGB(200,0,0),3)
panel.Visible=false

local header=mkFrame(panel,UDim2.new(1,0,0,42),UDim2.new(0,0,0,0),Color3.fromRGB(140,0,0),0,"Header")
addCorner(header,14)
mkLabel(header,"🛡 GO UP FOR BRAINROTS — ADMIN PANEL",UDim2.new(1,-50,1,0),UDim2.new(0,8,0,0),Color3.fromRGB(255,220,0))
local closeBtn=mkBtn(header,"✕",UDim2.new(0,34,0,34),UDim2.new(1,-38,0,4),Color3.fromRGB(200,0,0))

local scroll=Instance.new("ScrollingFrame")
scroll.Size=UDim2.new(1,-10,1,-52); scroll.Position=UDim2.new(0,5,0,48)
scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=6
scroll.Parent=panel
local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,6); layout.Parent=scroll
local pad=Instance.new("UIPadding"); pad.PaddingTop=UDim.new(0,4); pad.PaddingLeft=UDim.new(0,4); pad.PaddingRight=UDim.new(0,4); pad.Parent=scroll

local statusLbl=mkLabel(panel,"Ready.",UDim2.new(1,-20,0,20),UDim2.new(0,10,1,-24),Color3.fromRGB(100,255,100),1,Enum.Font.Gotham)

-- Inputs
local playerInput   = mkInput(scroll,"Player name...",UDim2.new(1,-4,0,34),UDim2.new(0,0,0,0))
local brainrotInput = mkInput(scroll,"Brainrot name / cash amount...",UDim2.new(1,-4,0,34),UDim2.new(0,0,0,0))

local function mkSection(title,color)
	local s=mkFrame(scroll,UDim2.new(1,-4,0,28),UDim2.new(0,0,0,0),color or Color3.fromRGB(30,0,0),0)
	addCorner(s,6); mkLabel(s,title,UDim2.new(1,0,1,0),UDim2.new(0,8,0,0),Color3.fromRGB(255,220,100)); return s
end
local function mkRow(label,btnText,btnColor,fn)
	local row=mkFrame(scroll,UDim2.new(1,-4,0,44),UDim2.new(0,0,0,0),Color3.fromRGB(15,15,30),0)
	addCorner(row,6)
	mkLabel(row,label,UDim2.new(0.55,0,1,0),UDim2.new(0,6,0,0),Color3.fromRGB(200,200,200),1,Enum.Font.Gotham)
	local b=mkBtn(row,btnText,UDim2.new(0.4,0,0.65,0),UDim2.new(0.58,0,0.175,0),btnColor or Color3.fromRGB(0,120,0))
	b.MouseButton1Click:Connect(fn); return row
end

-- EVENTS
mkSection("🎉 GLOBAL EVENTS",Color3.fromRGB(80,0,80))
mkRow("🌋 Volcano Event (all floors lava+lightning)","VOLCANO",Color3.fromRGB(200,50,0),function()
	AdminEvent:FireServer("volcanoEvent","",""); statusLbl.Text="✓ Volcano started!"
end)
mkRow("🎉 Party Event (2x money 5min)","PARTY",Color3.fromRGB(180,0,180),function()
	AdminEvent:FireServer("partyEventAdmin","",""); statusLbl.Text="✓ Party started!"
end)
mkRow("⚡ Divine Spawn for all players","DIVINE",Color3.fromRGB(0,80,200),function()
	AdminEvent:FireServer("spawnBrainrotForAll","","Alligato Alligato"); statusLbl.Text="✓ Divine spawned!"
end)

-- SPAWN BRAINROTS (admin only rarities)
mkSection("🦎 SPAWN ADMIN BRAINROTS",Color3.fromRGB(0,60,0))
local adminBrainrots={"Cocofanto Elefanto","Garamararaman","Strawberry Elephant","Nuclearo Dinossauro","Il Fantasma Eterno","Skibidi Toilet OG","Meowl"}
for _,bName in ipairs(adminBrainrots) do
	mkRow(bName,"FOR ALL",Color3.fromRGB(0,120,0),function()
		AdminEvent:FireServer("spawnBrainrotForAll","",bName)
		statusLbl.Text="✓ Spawned "..bName.." for all!"
	end)
end

mkSection("🎯 SPAWN FOR PLAYER (use fields above)",Color3.fromRGB(0,40,80))
mkRow("Spawn brainrot for 1 player","SPAWN →",Color3.fromRGB(0,80,150),function()
	AdminEvent:FireServer("spawnBrainrotForPlayer",playerInput.Text,brainrotInput.Text)
	statusLbl.Text="✓ Spawned for "..playerInput.Text
end)

-- PLAYER MANAGEMENT
mkSection("👤 PLAYER MANAGEMENT",Color3.fromRGB(60,40,0))
mkRow("Give VIP (lifetime)","VIP",Color3.fromRGB(180,130,0),function()
	AdminEvent:FireServer("giveVIP",playerInput.Text,""); statusLbl.Text="✓ VIP → "..playerInput.Text
end)
mkRow("Set jump to max (400)","MAX JUMP",Color3.fromRGB(0,100,150),function()
	AdminEvent:FireServer("maxJumpPlayer",playerInput.Text,""); statusLbl.Text="✓ Max jump → "..playerInput.Text
end)
mkRow("Set rebirths to max (20)","MAX REB",Color3.fromRGB(100,0,150),function()
	AdminEvent:FireServer("maxRebirthPlayer",playerInput.Text,""); statusLbl.Text="✓ Max reb → "..playerInput.Text
end)
mkRow("Give cash (amount in field below)","GIVE $",Color3.fromRGB(0,130,0),function()
	AdminEvent:FireServer("giveCash",playerInput.Text,brainrotInput.Text)
	statusLbl.Text="✓ Cash → "..playerInput.Text
end)
mkRow("Reset player data (WARNING!)","RESET ⚠",Color3.fromRGB(180,0,0),function()
	AdminEvent:FireServer("resetPlayer",playerInput.Text,""); statusLbl.Text="✓ Reset "..playerInput.Text
end)
mkRow("Kick player from game","KICK",Color3.fromRGB(200,50,0),function()
	AdminEvent:FireServer("kickPlayer",playerInput.Text,""); statusLbl.Text="✓ Kicked "..playerInput.Text
end)

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	scroll.CanvasSize=UDim2.new(0,0,0,layout.AbsoluteContentSize.Y+20)
end)

AdminEvent.OnClientEvent:Connect(function(data)
	if data and data.success then
		statusLbl.Text="✓ Done: "..tostring(data.action)
		statusLbl.TextColor3=Color3.fromRGB(100,255,100)
	else
		statusLbl.TextColor3=Color3.fromRGB(255,100,100)
	end
end)

UpdateHUD.OnClientEvent:Connect(function(data)
	if data.isAdmin and not isAdmin then
		isAdmin=true
		toggleBtn.Visible=true
	end
end)

toggleBtn.MouseButton1Click:Connect(function()
	panel.Visible=not panel.Visible
end)
closeBtn.MouseButton1Click:Connect(function() panel.Visible=false end)

-- Drag
local drag,dStart,dPos=false
header.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; dStart=i.Position; dPos=panel.Position end
end)
UserInputService.InputChanged:Connect(function(i)
	if drag and i.UserInputType==Enum.UserInputType.MouseMovement then
		local d=i.Position-dStart
		panel.Position=UDim2.new(dPos.X.Scale,dPos.X.Offset+d.X,dPos.Y.Scale,dPos.Y.Offset+d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end
end)

UserInputService.InputBegan:Connect(function(i,p)
	if p then return end
	if i.KeyCode==Enum.KeyCode.F9 and isAdmin then panel.Visible=not panel.Visible end
end)

print("[AdminPanel] Ready. F9 to open (admin only).")
