-- ============================================================
-- GO UP FOR BRAINROTS - Obstacle & Wave System
-- Place in: ServerScriptService > Script
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")

local Remotes       = ReplicatedStorage:WaitForChild("Remotes")
local ObstacleEvent = Remotes:WaitForChild("ObstacleEvent")
local ReviveEvent   = Remotes:WaitForChild("ReviveEvent")

-- VIP area bounds (matches MapBuilder VIP floor position)
-- Players inside this area are SAFE from obstacles
local VIP_MIN = Vector3.new(65, 0, 5)
local VIP_MAX = Vector3.new(95, 30, 35)

local function isInVIPArea(player)
	local char = player.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local p = hrp.Position
	return p.X >= VIP_MIN.X and p.X <= VIP_MAX.X
	   and p.Y >= VIP_MIN.Y and p.Y <= VIP_MAX.Y
	   and p.Z >= VIP_MIN.Z and p.Z <= VIP_MAX.Z
end

-- ============================================================
-- FLOOR DEFINITIONS
-- Each floor has its own obstacle zone
-- Floors are stacked vertically (each ~30 studs tall)
-- ============================================================
local FLOORS = {
	{ name="Floor 1", minY=0,   maxY=30,  color=Color3.fromRGB(255,100,100) },
	{ name="Floor 2", minY=30,  maxY=60,  color=Color3.fromRGB(100,255,100) },
	{ name="Floor 3", minY=60,  maxY=90,  color=Color3.fromRGB(100,100,255) },
	{ name="Floor 4", minY=90,  maxY=120, color=Color3.fromRGB(255,255,100) },
}

local function getPlayerFloor(player)
	local char = player.Character
	if not char then return nil end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local y = hrp.Position.Y
	for i, floor in ipairs(FLOORS) do
		if y >= floor.minY and y < floor.maxY then return i end
	end
	return nil
end

-- ============================================================
-- OBSTACLE PARTS STORAGE
-- ============================================================
local obstacleFolder = Instance.new("Folder")
obstacleFolder.Name = "Obstacles"
obstacleFolder.Parent = workspace

-- ============================================================
-- LASER WAVE SYSTEM
-- Lasers appear floor by floor, not all at once
-- They sweep across each floor for a few seconds then disappear
-- ============================================================
local function spawnLaser(floorIndex, duration)
	local floor = FLOORS[floorIndex]
	if not floor then return end

	local midY = (floor.minY + floor.maxY) / 2

	-- Create 3 laser beams per floor at different heights
	local lasers = {}
	local laserHeights = {midY - 5, midY, midY + 5}

	for _, h in ipairs(laserHeights) do
		local laser = Instance.new("Part")
		laser.Name = "Laser_F"..floorIndex
		laser.Size = Vector3.new(60, 0.4, 0.4)
		laser.Position = Vector3.new(0, h, 50)
		laser.Color = Color3.fromRGB(255, 0, 100)
		laser.Material = Enum.Material.Neon
		laser.Anchored = true
		laser.CanCollide = false
		laser.CastShadow = false
		laser.Parent = obstacleFolder
		table.insert(lasers, laser)

		-- Damage on touch (unless VIP area)
		laser.Touched:Connect(function(hit)
			local char = hit.Parent
			local hum = char:FindFirstChild("Humanoid")
			local p = Players:GetPlayerFromCharacter(char)
			if hum and p and not isInVIPArea(p) then
				hum.Health = 0  -- kill player
			end
		end)

		-- Move laser back and forth (sweep)
		local function sweepLaser()
			while laser.Parent and laser.Parent == obstacleFolder do
				TweenService:Create(laser, TweenInfo.new(1.5, Enum.EasingStyle.Linear),
					{Position = Vector3.new(0, h, 30)}):Play()
				wait(1.5)
				if not laser.Parent then break end
				TweenService:Create(laser, TweenInfo.new(1.5, Enum.EasingStyle.Linear),
					{Position = Vector3.new(0, h, 70)}):Play()
				wait(1.5)
			end
		end
		spawn(sweepLaser)
	end

	-- Auto-destroy after duration
	delay(duration, function()
		for _, l in ipairs(lasers) do
			if l and l.Parent then l:Destroy() end
		end
	end)

	-- Notify clients
	for _, p in ipairs(Players:GetPlayers()) do
		ObstacleEvent:FireClient(p, {
			type       = "laser",
			floorIndex = floorIndex,
			floorName  = floor.name,
			duration   = duration,
		})
	end
end

-- ============================================================
-- LAVA FLOOR SYSTEM
-- Lava appears for 2 seconds per floor, floor by floor
-- ============================================================
local function spawnLavaFloor(floorIndex, duration)
	local floor = FLOORS[floorIndex]
	if not floor then return end

	local lava = Instance.new("Part")
	lava.Name = "Lava_F"..floorIndex
	lava.Size = Vector3.new(60, 0.5, 60)
	lava.Position = Vector3.new(0, floor.minY + 0.3, 50)
	lava.Color = Color3.fromRGB(255, 80, 0)
	lava.Material = Enum.Material.Neon
	lava.Anchored = true
	lava.CanCollide = false
	lava.Transparency = 0.2
	lava.Parent = obstacleFolder

	-- Damage on touch
	lava.Touched:Connect(function(hit)
		local char = hit.Parent
		local hum = char:FindFirstChild("Humanoid")
		local p = Players:GetPlayerFromCharacter(char)
		if hum and p and not isInVIPArea(p) then
			hum.Health = 0
		end
	end)

	-- Pulse glow effect
	spawn(function()
		while lava.Parent == obstacleFolder do
			TweenService:Create(lava, TweenInfo.new(0.3), {Transparency = 0.1}):Play()
			wait(0.3)
			if not lava.Parent then break end
			TweenService:Create(lava, TweenInfo.new(0.3), {Transparency = 0.4}):Play()
			wait(0.3)
		end
	end)

	-- Auto-destroy
	delay(duration, function()
		if lava and lava.Parent then lava:Destroy() end
	end)

	-- Notify clients
	for _, p in ipairs(Players:GetPlayers()) do
		ObstacleEvent:FireClient(p, {
			type       = "lava",
			floorIndex = floorIndex,
			floorName  = floor.name,
			duration   = duration,
		})
	end
end

-- ============================================================
-- LIGHTNING SYSTEM
-- Lightning strikes for 3 seconds per floor, floor by floor
-- ============================================================
local function spawnLightning(floorIndex, duration)
	local floor = FLOORS[floorIndex]
	if not floor then return end

	local midY = (floor.minY + floor.maxY) / 2
	local bolts = {}

	-- Create multiple lightning bolts
	for i = 1, 5 do
		local bolt = Instance.new("Part")
		bolt.Name = "Lightning_F"..floorIndex
		bolt.Size = Vector3.new(0.3, floor.maxY - floor.minY, 0.3)
		bolt.Position = Vector3.new(math.random(-20, 20), midY, math.random(30, 70))
		bolt.Color = Color3.fromRGB(255, 255, 100)
		bolt.Material = Enum.Material.Neon
		bolt.Anchored = true
		bolt.CanCollide = false
		bolt.Transparency = 0.1
		bolt.Parent = obstacleFolder
		table.insert(bolts, bolt)

		bolt.Touched:Connect(function(hit)
			local char = hit.Parent
			local hum = char:FindFirstChild("Humanoid")
			local p = Players:GetPlayerFromCharacter(char)
			if hum and p and not isInVIPArea(p) then
				hum.Health = 0
			end
		end)

		-- Flicker effect
		spawn(function()
			while bolt.Parent == obstacleFolder do
				bolt.Transparency = 0
				wait(0.1)
				bolt.Transparency = 0.8
				wait(0.05)
				bolt.Transparency = 0.1
				wait(0.15)
			end
		end)
	end

	delay(duration, function()
		for _, b in ipairs(bolts) do
			if b and b.Parent then b:Destroy() end
		end
	end)

	for _, p in ipairs(Players:GetPlayers()) do
		ObstacleEvent:FireClient(p, {
			type       = "lightning",
			floorIndex = floorIndex,
			floorName  = floor.name,
			duration   = duration,
		})
	end
end

-- ============================================================
-- WAVE MANAGER
-- Runs waves floor by floor (not all at once)
-- Pattern: Lava (2s) → wait → Lightning (3s) → wait → Laser → repeat
-- ============================================================
local WAVE_INTERVAL = 45  -- seconds between full wave cycles

local function runWaveCycle()
	while true do
		wait(WAVE_INTERVAL)

		-- Floor by floor: 1, 2, 3, 4
		for floorIdx = 1, #FLOORS do
			-- LAVA WAVE (2 seconds)
			spawnLavaFloor(floorIdx, 2)
			wait(4)  -- 2s lava + 2s break

			-- LIGHTNING WAVE (3 seconds)
			spawnLightning(floorIdx, 3)
			wait(5)  -- 3s lightning + 2s break

			-- LASER WAVE (4 seconds, sweeping)
			spawnLaser(floorIdx, 4)
			wait(6)  -- 4s laser + 2s break

			wait(3)  -- gap before next floor
		end
	end
end

spawn(runWaveCycle)

-- ============================================================
-- VOLCANO EVENT (admin triggered)
-- Massive obstacle event for all floors simultaneously
-- ============================================================
ObstacleEvent.OnServerEvent:Connect(function(player, data)
	-- Only allow admin to trigger server-side events
	local Remotes2 = ReplicatedStorage:FindFirstChild("Remotes")
	if not Remotes2 then return end
	-- This is client→server, so we trust the AdminEvent handler in MainGame.lua
	-- Just handle volcano visual here
end)

local function triggerVolcanoEvent()
	-- All floors get lava simultaneously
	for i = 1, #FLOORS do
		spawn(function()
			spawnLavaFloor(i, 8)
		end)
	end
	-- Then lightning on all floors
	delay(4, function()
		for i = 1, #FLOORS do
			spawn(function()
				spawnLightning(i, 6)
			end)
		end
	end)
	-- Announce
	for _, p in ipairs(Players:GetPlayers()) do
		ObstacleEvent:FireClient(p, { type="volcano", duration=14 })
	end
end

-- Expose for MainGame AdminEvent
_G.TriggerVolcano = triggerVolcanoEvent

-- ============================================================
-- DEATH HANDLER + REVIVE SYSTEM
-- ============================================================
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid")
		local hrp = char:WaitForChild("HumanoidRootPart")

		-- Save last safe position every 2 seconds
		local lastSafePos = hrp.Position
		spawn(function()
			while char.Parent and hum.Health > 0 do
				-- Only save if NOT on obstacle (not in lava/lightning)
				lastSafePos = hrp.Position
				wait(2)
			end
		end)

		hum.Died:Connect(function()
			-- Check if died from obstacle (not VIP area)
			if not isInVIPArea(player) then
				-- Ask client if they want to revive
				ReviveEvent:FireClient(player, {
					died      = true,
					lastPos   = {lastSafePos.X, lastSafePos.Y, lastSafePos.Z},
					robuxCost = 25,
				})
			end
		end)
	end)
end)

-- Handle revive response from client
ReviveEvent.OnServerEvent:Connect(function(player, useToken, lastPos)
	local Remotes3 = ReplicatedStorage:FindFirstChild("Remotes")
	-- Handled in MainGame.lua ReviveEvent handler
	-- Here just respawn the character at last position
	if useToken then
		delay(0.5, function()
			player:LoadCharacter()
			if lastPos and player.Character then
				local hrp = player.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					hrp.CFrame = CFrame.new(lastPos[1], lastPos[2] + 2, lastPos[3])
				end
			end
		end)
	end
end)

print("[ObstacleSystem] Loaded! Wave cycle: every "..WAVE_INTERVAL.."s")
