-- ============================================================
-- GO UP FOR BRAINROTS - MainGame.lua v3.0
-- Place in: ServerScriptService > Script
-- ============================================================

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local DataStoreService   = game:GetService("DataStoreService")
local RunService         = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local GameDataStore = DataStoreService:GetDataStore("GoUpBrainrots_v4")

-- ============================================================
-- ADMIN LIST (add your Roblox username here)
-- ============================================================
local ADMINS = {
	"YourUsernameHere",  -- replace with your Roblox username
}

local function isAdmin(player)
	for _, name in ipairs(ADMINS) do
		if player.Name == name then return true end
	end
	return false
end

-- ============================================================
-- REMOTES
-- ============================================================
local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder", ReplicatedStorage)
Remotes.Name = "Remotes"

local function mkR(name, class)
	if not Remotes:FindFirstChild(name) then
		local r = Instance.new(class or "RemoteEvent"); r.Name = name; r.Parent = Remotes
	end
	return Remotes[name]
end

local UpdateHUD       = mkR("UpdateHUD")
local JumpEvent       = mkR("JumpEvent")
local SellEvent       = mkR("SellEvent")
local RebirthEvent    = mkR("RebirthEvent")
local PremRebirthEvt  = mkR("PremiumRebirthEvent")
local UpgradeEvent    = mkR("UpgradeEvent")
local SpawnBrainrot   = mkR("SpawnBrainrot")
local MutateEvent     = mkR("MutateEvent")
local ManageEvent     = mkR("ManageEvent")
local TradeRequest    = mkR("TradeRequest")
local TradeResponse   = mkR("TradeResponse")
local TimerUpdate     = mkR("TimerUpdate")
local PartyEvent      = mkR("PartyEvent")
local DivineEvent     = mkR("DivineEvent")
local BaseUpgradeEv   = mkR("BaseUpgradeEvent")
local AdminEvent      = mkR("AdminEvent")
local ObstacleEvent   = mkR("ObstacleEvent")
local ReviveEvent     = mkR("ReviveEvent")
local GetLeaderboard  = mkR("GetLeaderboard", "RemoteFunction")

-- ============================================================
-- GAME CONSTANTS
-- ============================================================
local MAX_JUMP       = 400
local MAX_REBIRTHS   = 20
local MAX_BASE_FLOOR = 4
local MAX_BASE_UPGRADES_PER_FLOOR = 10  -- 10 per floor = 40 total

-- Jump cost: low early, scales up
-- Floor 1 (jump 0-50): very cheap
-- Formula: base * 1.12^jump  (12% growth = affordable early)
local BASE_JUMP_COST   = 10
local JUMP_COST_GROWTH = 1.12

local function getJumpCost(j)
	return math.floor(BASE_JUMP_COST * (JUMP_COST_GROWTH ^ j))
end

-- Rebirth multiplier: x1 → x1.5 → x2.25 → x3.37...
local function getRebirthMult(r)
	if r == 0 then return 1 end
	local m = 1
	for i = 1, r do m = m * 1.5 end
	return m
end

-- Base upgrade cost per upgrade (each one more expensive)
local function getBaseUpgradeCost(currentUpgrades)
	return math.floor(500 * (1.4 ^ currentUpgrades))
end

-- ============================================================
-- ROBUX PRODUCT IDs (replace with real IDs)
-- ============================================================
local PRODUCTS = {
	[1001] = { name="VIP Pass",           isVIP=true,                   robux=499  },
	[1002] = { name="Auto Cash Collector",isAuto=true,                  robux=250  },
	[1003] = { name="500K Cash Pack",     cashBonus=500000,             robux=50   },
	[1004] = { name="5M Cash Pack",       cashBonus=5000000,            robux=50   },
	[1005] = { name="50M Cash Pack",      cashBonus=50000000,           robux=100  },
	[1006] = { name="5B Cash Pack",       cashBonus=5000000000,         robux=300  },
	[1007] = { name="Premium Rebirth",    isPremReb=true,               robux=100  },
	[1008] = { name="Revive Token",       isRevive=true,                robux=25   },
}

-- ============================================================
-- BRAINROT DATA
-- High rarity (BrainrotGod, Secret, OG) = ADMIN ONLY via admin panel
-- Divine floor brainrots = special rare spawns
-- ============================================================
local BRAINROTS = {
	-- COMMON (jump 0+)
	{ name="Noobini Pizzanini",    rarity="Common",    income=10,    unlockJump=0,   adminOnly=false },
	{ name="Pipi Corni",           rarity="Common",    income=18,    unlockJump=0,   adminOnly=false },
	{ name="Trippi Troppi",        rarity="Common",    income=28,    unlockJump=0,   adminOnly=false },
	{ name="Brr Brr Patapim",      rarity="Common",    income=40,    unlockJump=0,   adminOnly=false },
	{ name="Glorbo Fruttolio",     rarity="Common",    income=55,    unlockJump=10,  adminOnly=false },
	{ name="Bobritto Bandito",     rarity="Common",    income=70,    unlockJump=20,  adminOnly=false },
	{ name="Capucino Mafioso",     rarity="Common",    income=90,    unlockJump=30,  adminOnly=false },
	{ name="Lirilì Larilà",        rarity="Common",    income=110,   unlockJump=40,  adminOnly=false },
	{ name="Pipo Gatto Normale",   rarity="Common",    income=130,   unlockJump=45,  adminOnly=false },

	-- RARE (jump 50+)
	{ name="Tralalero Tralala",    rarity="Rare",      income=200,   unlockJump=50,  adminOnly=false },
	{ name="Frigo Camelo",         rarity="Rare",      income=280,   unlockJump=55,  adminOnly=false },
	{ name="Odin Din Din Dun",     rarity="Rare",      income=360,   unlockJump=60,  adminOnly=false },
	{ name="Trulimero Trulicina",  rarity="Rare",      income=450,   unlockJump=70,  adminOnly=false },
	{ name="Pipo Pipo Gatto",      rarity="Rare",      income=550,   unlockJump=80,  adminOnly=false },
	{ name="Ballerina Cappuccina", rarity="Rare",      income=650,   unlockJump=90,  adminOnly=false },
	{ name="Pesciolin Danzante",   rarity="Rare",      income=750,   unlockJump=95,  adminOnly=false },

	-- EPIC (jump 100+)
	{ name="Cappuccino Assassino", rarity="Epic",      income=1500,  unlockJump=100, adminOnly=false },
	{ name="Chimpanzini Bananini", rarity="Epic",      income=2000,  unlockJump=110, adminOnly=false },
	{ name="Burbaloni Luliloli",   rarity="Epic",      income=2800,  unlockJump=120, adminOnly=false },
	{ name="Bombombini Gusini",    rarity="Epic",      income=3500,  unlockJump=135, adminOnly=false },
	{ name="Crocodilo Magnifico",  rarity="Epic",      income=4500,  unlockJump=150, adminOnly=false },

	-- LEGENDARY (jump 150+)
	{ name="Bombardino Crocodilo", rarity="Legendary", income=12000, unlockJump=150, adminOnly=false },
	{ name="Lirili Larila",        rarity="Legendary", income=18000, unlockJump=165, adminOnly=false },
	{ name="Tung Tung Sahur",      rarity="Legendary", income=25000, unlockJump=180, adminOnly=false },
	{ name="Magnifico El Grande",  rarity="Legendary", income=35000, unlockJump=200, adminOnly=false },

	-- MYTHIC (jump 200+)
	{ name="Boneca Ambalabu",      rarity="Mythic",    income=80000, unlockJump=200, adminOnly=false },
	{ name="La Vaca Saturno",      rarity="Mythic",    income=120000,unlockJump=220, adminOnly=false },
	{ name="Pinguino Bombarino",   rarity="Mythic",    income=180000,unlockJump=250, adminOnly=false },
	{ name="Elefantico Magnifico", rarity="Mythic",    income=250000,unlockJump=280, adminOnly=false },

	-- DIVINE FLOOR BRAINROTS (rare spawns on divine floor only)
	{ name="Alligato Alligato",    rarity="Divine",    income=500000, unlockJump=300, adminOnly=false, divineOnly=true },
	{ name="Spagheti Tualletiu",   rarity="Divine",    income=750000, unlockJump=320, adminOnly=false, divineOnly=true },
	{ name="Canneloni Draguni",    rarity="Divine",    income=1000000,unlockJump=340, adminOnly=false, divineOnly=true },
	{ name="Pizzarollo Volante",   rarity="Divine",    income=1500000,unlockJump=360, adminOnly=false, divineOnly=true },
	{ name="Risotto Serpentino",   rarity="Divine",    income=2000000,unlockJump=380, adminOnly=false, divineOnly=true },

	-- ADMIN ONLY (BrainrotGod, Secret, OG — only spawnable via admin panel)
	{ name="Cocofanto Elefanto",   rarity="BrainrotGod",income=5000000, unlockJump=0, adminOnly=true },
	{ name="Garamararaman",        rarity="BrainrotGod",income=8000000, unlockJump=0, adminOnly=true },
	{ name="Strawberry Elephant",  rarity="Secret",    income=20000000, unlockJump=0, adminOnly=true },
	{ name="Nuclearo Dinossauro",  rarity="Secret",    income=35000000, unlockJump=0, adminOnly=true },
	{ name="Il Fantasma Eterno",   rarity="Secret",    income=50000000, unlockJump=0, adminOnly=true },
	{ name="Skibidi Toilet OG",    rarity="OG",        income=99999999, unlockJump=0, adminOnly=true },
	{ name="Meowl",                rarity="OG",        income=99999999, unlockJump=0, adminOnly=true },
}

-- Brainrot disappear timers
-- Secret & below (Divine included) = 25 seconds
-- BrainrotGod and above = 30 seconds
local function getDisappearTime(rarity)
	if rarity == "BrainrotGod" or rarity == "Secret" or rarity == "OG" then
		return 30
	end
	return 25
end

-- Rarity spawn weights (for normal machine)
local RARITY_WEIGHTS = {
	Common    = 5500,
	Rare      = 2000,
	Epic      = 800,
	Legendary = 300,
	Mythic    = 100,
}

-- Mutation machine: 4 slots, percentages
local MUTATION_CHANCES = {
	{ tier=2, name="Gold",    chance=55 },  -- 55%
	{ tier=3, name="Diamond", chance=28 },  -- 28%
	{ tier=4, name="Rainbow", chance=12 },  -- 12%
	{ tier=5, name="Galaxy",  chance=4  },  -- 4%
	{ tier=6, name="Cosmic",  chance=1  },  -- 1%
}

local TIER_NAMES   = {"Normal","Gold","Diamond","Rainbow","Galaxy","Cosmic"}
local TIER_MULT    = {1, 2, 4, 8, 16, 32}

-- ============================================================
-- PLAYER DATA
-- ============================================================
local function defaultData()
	return {
		cash           = 0,
		jump           = 0,
		rebirths       = 0,
		multiplier     = 1,
		baseFloor      = 0,       -- current floor (0=none, 1-4)
		baseUpgrades   = 0,       -- total upgrades bought (max 40)
		floorUpgrades  = {0,0,0,0}, -- upgrades per floor
		carrySlots     = 6,       -- starts at 6, +1 per base upgrade
		speedBonus     = 0,
		inventory      = {},
		collection     = {},
		isVIP          = false,
		autoCash       = false,
		totalEarned    = 0,
		premTokens     = 0,
		reviveTokens   = 0,
		lastPosition   = nil,
	}
end

local playerData   = {}
local pendingTrades = {}

-- ============================================================
-- UTILITY
-- ============================================================
local function fmt(n)
	local s={"","K","M","B","T","Qa","Qi","Sx","Sp","Oc"}
	local i=1
	while n>=1000 and i<#s do n=n/1000; i=i+1 end
	return string.format("$%.1f%s",n,s[i])
end

local function getBrainrot(name)
	for _,b in ipairs(BRAINROTS) do if b.name==name then return b end end
end

local function getAvailable(jumpLevel, divineFloor)
	local pool={}
	for _,b in ipairs(BRAINROTS) do
		if b.adminOnly then -- skip
		elseif divineFloor and b.divineOnly and jumpLevel >= b.unlockJump then
			table.insert(pool,b)
		elseif not divineFloor and not b.divineOnly and jumpLevel >= b.unlockJump then
			table.insert(pool,b)
		end
	end
	return pool
end

local function weightedRoll(pool)
	local weighted={}
	for _,b in ipairs(pool) do
		local w = RARITY_WEIGHTS[b.rarity] or 50
		for _=1,math.max(1,math.floor(w/100)) do table.insert(weighted,b) end
	end
	if #weighted==0 then return pool[1] end
	return weighted[math.random(1,#weighted)]
end

local function getItemIncome(item)
	local b=getBrainrot(item.name)
	if not b then return 0 end
	return b.income * (TIER_MULT[item.tier] or 1)
end

-- ============================================================
-- SAVE / LOAD
-- ============================================================
local function save(player)
	local d=playerData[player.UserId]
	if not d then return end
	pcall(function() GameDataStore:SetAsync(tostring(player.UserId),d) end)
end

local function load(player)
	local ok,d=pcall(function() return GameDataStore:GetAsync(tostring(player.UserId)) end)
	if ok and d then
		local def=defaultData()
		for k,v in pairs(def) do if d[k]==nil then d[k]=v end end
		for i,item in ipairs(d.inventory) do
			if type(item)=="string" then d.inventory[i]={name=item,tier=1,forTrade=false} end
		end
		playerData[player.UserId]=d
	else
		playerData[player.UserId]=defaultData()
	end
end

-- ============================================================
-- LEADERBOARD + HUD
-- ============================================================
local function setupLS(player)
	local ls=Instance.new("Folder"); ls.Name="leaderstats"; ls.Parent=player
	local j=Instance.new("IntValue",ls);    j.Name="Jump"
	local r=Instance.new("IntValue",ls);    r.Name="Rebirths"
	local c=Instance.new("StringValue",ls); c.Name="Cash"
end

local function sendHUD(player)
	local d=playerData[player.UserId]
	if not d then return end
	local ls=player:FindFirstChild("leaderstats")
	if ls then ls.Jump.Value=d.jump; ls.Rebirths.Value=d.rebirths; ls.Cash.Value=fmt(d.cash) end

	-- Calculate total carry slots: base 6 + 1 per base upgrade
	local totalSlots = 6 + d.baseUpgrades

	-- Current floor
	local floor=0
	if d.baseUpgrades >= 1  then floor=1 end
	if d.baseUpgrades >= 11 then floor=2 end
	if d.baseUpgrades >= 21 then floor=3 end
	if d.baseUpgrades >= 31 then floor=4 end

	-- Next base upgrade cost
	local nextBaseCost = d.baseUpgrades < 40 and getBaseUpgradeCost(d.baseUpgrades) or nil

	UpdateHUD:FireClient(player,{
		cash            = d.cash,
		cashStr         = fmt(d.cash),
		jump            = d.jump,
		maxJump         = MAX_JUMP,
		rebirths        = d.rebirths,
		maxRebirths     = MAX_REBIRTHS,
		multiplier      = d.multiplier,
		carrySlots      = totalSlots,
		inventory       = d.inventory,
		isVIP           = d.isVIP,
		baseUpgrades    = d.baseUpgrades,
		baseFloor       = floor,
		nextJumpCost    = fmt(getJumpCost(d.jump)),
		nextJumpCostRaw = getJumpCost(d.jump),
		nextBaseCost    = nextBaseCost and fmt(nextBaseCost) or "MAX",
		isAdmin         = isAdmin(player),
	})
end

-- ============================================================
-- PASSIVE INCOME
-- ============================================================
local incTimer=0
RunService.Stepped:Connect(function(_,dt)
	incTimer=incTimer+dt
	if incTimer>=1 then
		incTimer=0
		for _,p in ipairs(Players:GetPlayers()) do
			local d=playerData[p.UserId]
			if d then
				local inc=0
				for _,item in ipairs(d.inventory) do
					if not item.forTrade then inc=inc+getItemIncome(item) end
				end
				inc=inc*d.multiplier
				if d.isVIP then inc=inc*2 end
				if inc>0 then
					d.cash=d.cash+inc
					d.totalEarned=d.totalEarned+inc
					sendHUD(p)
				end
			end
		end
	end
end)

-- ============================================================
-- JUMP EVENT
-- ============================================================
JumpEvent.OnServerEvent:Connect(function(player)
	local d=playerData[player.UserId]
	if not d or d.jump>=MAX_JUMP then return end
	d.jump=d.jump+1
	sendHUD(player)
end)

-- ============================================================
-- SELL
-- ============================================================
SellEvent.OnServerEvent:Connect(function(player,mode,idx)
	local d=playerData[player.UserId]
	if not d then return end
	if mode=="all" then
		local total=0; local kept={}
		for _,item in ipairs(d.inventory) do
			if item.forTrade then table.insert(kept,item)
			else total=total+getItemIncome(item)*100 end
		end
		d.inventory=kept
		d.cash=d.cash+total*d.multiplier
	elseif mode=="one" and idx then
		local item=d.inventory[idx]
		if item and not item.forTrade then
			d.cash=d.cash+(getItemIncome(item)*100*d.multiplier)
			table.remove(d.inventory,idx)
		end
	end
	sendHUD(player)
end)

-- ============================================================
-- REBIRTH
-- ============================================================
RebirthEvent.OnServerEvent:Connect(function(player)
	local d=playerData[player.UserId]
	if not d or d.rebirths>=MAX_REBIRTHS or d.jump<10 then return end
	d.rebirths=d.rebirths+1
	d.multiplier=getRebirthMult(d.rebirths)
	d.jump=0; d.cash=0
	local kept={}
	for _,item in ipairs(d.inventory) do if item.forTrade then table.insert(kept,item) end end
	d.inventory=kept
	sendHUD(player)
end)

PremRebirthEvt.OnServerEvent:Connect(function(player)
	local d=playerData[player.UserId]
	if not d or d.rebirths>=MAX_REBIRTHS or d.jump<10 or d.premTokens<=0 then return end
	d.premTokens=d.premTokens-1
	d.rebirths=d.rebirths+1
	d.multiplier=getRebirthMult(d.rebirths)
	d.cash=0
	local kept={}
	for _,item in ipairs(d.inventory) do if item.forTrade then table.insert(kept,item) end end
	d.inventory=kept
	sendHUD(player)
end)

-- ============================================================
-- UPGRADE SHOP (jump upgrades)
-- ============================================================
UpgradeEvent.OnServerEvent:Connect(function(player,upgradeType)
	local d=playerData[player.UserId]
	if not d then return end
	if upgradeType=="jump1" then
		if d.jump>=MAX_JUMP then return end
		local cost=getJumpCost(d.jump)
		if d.cash>=cost then d.cash=d.cash-cost; d.jump=math.min(MAX_JUMP,d.jump+1); sendHUD(player) end
	elseif upgradeType=="jump10" then
		if d.jump>=MAX_JUMP then return end
		local total=0
		for i=0,9 do total=total+getJumpCost(d.jump+i) end
		if d.cash>=total then d.cash=d.cash-total; d.jump=math.min(MAX_JUMP,d.jump+10); sendHUD(player) end
	elseif upgradeType=="speed1" then
		if d.rebirths<14 then return end
		local cost=5e12
		if d.cash>=cost then
			d.cash=d.cash-cost; d.speedBonus=(d.speedBonus or 0)+1
			local char=player.Character
			if char then local h=char:FindFirstChild("Humanoid"); if h then h.WalkSpeed=16+d.speedBonus*4 end end
			sendHUD(player)
		end
	end
end)

-- ============================================================
-- BASE UPGRADE (4 floors, 10 upgrades each, +1 slot per upgrade)
-- ============================================================
BaseUpgradeEv.OnServerEvent:Connect(function(player)
	local d=playerData[player.UserId]
	if not d then return end
	if d.baseUpgrades>=40 then
		BaseUpgradeEv:FireClient(player,{success=false,msg="Base is fully upgraded! (Max 40)"})
		return
	end
	local cost=getBaseUpgradeCost(d.baseUpgrades)
	if d.cash<cost then
		BaseUpgradeEv:FireClient(player,{success=false,msg="Need "..fmt(cost).." cash!"})
		return
	end
	d.cash=d.cash-cost
	d.baseUpgrades=d.baseUpgrades+1
	d.carrySlots=6+d.baseUpgrades  -- +1 slot per upgrade

	-- Determine floor
	local floor=math.ceil(d.baseUpgrades/10)
	BaseUpgradeEv:FireClient(player,{
		success=true,
		totalUpgrades=d.baseUpgrades,
		floor=floor,
		slots=d.carrySlots,
		nextCost=d.baseUpgrades<40 and fmt(getBaseUpgradeCost(d.baseUpgrades)) or "MAX",
	})
	sendHUD(player)
end)

-- ============================================================
-- SPAWN BRAINROT (machine)
-- ============================================================
SpawnBrainrot.OnServerEvent:Connect(function(player, isDivine)
	local d=playerData[player.UserId]
	if not d then return end
	local totalSlots=6+d.baseUpgrades
	if #d.inventory>=totalSlots then
		SpawnBrainrot:FireClient(player,{error="Inventory full! Upgrade your base for more slots."})
		return
	end
	local pool=getAvailable(d.jump, isDivine==true)
	if #pool==0 then pool=getAvailable(0,false) end
	local b=weightedRoll(pool)
	local newItem={name=b.name,tier=1,forTrade=false}
	table.insert(d.inventory,newItem)
	if not d.collection[b.name] then d.collection[b.name]={count=0,highestTier=1} end
	d.collection[b.name].count=d.collection[b.name].count+1
	sendHUD(player)
	SpawnBrainrot:FireClient(player,{
		name=b.name, rarity=b.rarity, income=b.income,
		disappearTime=getDisappearTime(b.rarity),
	})
end)

-- ============================================================
-- MANAGE (sell/upgrade/trade mark from inventory)
-- ============================================================
ManageEvent.OnServerEvent:Connect(function(player,action,idx)
	local d=playerData[player.UserId]
	if not d then return end
	local item=d.inventory[idx]
	if not item then return end

	if action=="sell" then
		if item.forTrade then return end
		local earn=getItemIncome(item)*100*d.multiplier
		d.cash=d.cash+earn
		table.remove(d.inventory,idx)
		sendHUD(player)
		ManageEvent:FireClient(player,{success=true,action="sell",cash=fmt(earn)})

	elseif action=="upgrade" then
		local tierCosts={1000,15000,200000,3000000,50000000}
		local t=item.tier or 1
		if t>=#TIER_NAMES then ManageEvent:FireClient(player,{success=false,msg="Already Cosmic (max tier)!"}); return end
		local cost=tierCosts[t]
		if d.cash>=cost then
			d.cash=d.cash-cost; item.tier=t+1
			if d.collection[item.name] then
				d.collection[item.name].highestTier=math.max(d.collection[item.name].highestTier or 1,item.tier)
			end
			sendHUD(player)
			ManageEvent:FireClient(player,{success=true,action="upgrade",newTier=item.tier,tierName=TIER_NAMES[item.tier]})
		else
			ManageEvent:FireClient(player,{success=false,msg="Need "..fmt(cost).."!"})
		end

	elseif action=="markTrade" then
		item.forTrade=true; sendHUD(player)
		ManageEvent:FireClient(player,{success=true,action="markTrade"})

	elseif action=="unmarkTrade" then
		item.forTrade=false; sendHUD(player)
		ManageEvent:FireClient(player,{success=true,action="unmarkTrade"})
	end
end)

-- ============================================================
-- MUTATION MACHINE (4 brainrots, percentage-based)
-- ============================================================
MutateEvent.OnServerEvent:Connect(function(player, idx)
	local d=playerData[player.UserId]
	if not d then return end
	local item=d.inventory[idx]
	if not item then return end
	local t=item.tier or 1
	if t>=#TIER_NAMES then
		MutateEvent:FireClient(player,{success=false,msg="Already Cosmic! Max mutation."})
		return
	end
	-- Cost per mutation attempt
	local mutateCosts={2000,25000,300000,5000000,80000000}
	local cost=mutateCosts[t] or 99999999
	if d.cash<cost then
		MutateEvent:FireClient(player,{success=false,msg="Need "..fmt(cost).." to mutate!"})
		return
	end
	d.cash=d.cash-cost
	-- Roll for result
	local roll=math.random(1,100)
	local cumulative=0
	local result=nil
	for _,mc in ipairs(MUTATION_CHANCES) do
		if mc.tier==t+1 then  -- only roll for next tier
			result=mc
			break
		end
	end
	-- Simple: 70% success, 30% fail (but cost is paid either way)
	if math.random(1,100)<=70 then
		item.tier=t+1
		sendHUD(player)
		MutateEvent:FireClient(player,{success=true,newTier=item.tier,tierName=TIER_NAMES[item.tier]})
	else
		sendHUD(player)
		MutateEvent:FireClient(player,{success=false,msg="Mutation failed! (70% chance next try)"})
	end
end)

-- ============================================================
-- TRADING
-- ============================================================
TradeRequest.OnServerEvent:Connect(function(player,action,targetName,offerIdx,wantName)
	local d=playerData[player.UserId]
	if not d then return end
	if action=="send" then
		local target=Players:FindFirstChild(targetName)
		if not target or target==player then
			TradeRequest:FireClient(player,{success=false,msg="Player not found!"}); return
		end
		local offerItem=d.inventory[offerIdx]
		if not offerItem or not offerItem.forTrade then
			TradeRequest:FireClient(player,{success=false,msg="Mark item for trade first!"}); return
		end
		pendingTrades[player.UserId]={targetId=target.UserId,offerIdx=offerIdx,
			offerName=offerItem.name,offerTier=offerItem.tier,wantName=wantName or ""}
		local b=getBrainrot(offerItem.name)
		TradeResponse:FireClient(target,{action="incoming",fromName=player.Name,
			offerName=offerItem.name,offerRarity=b and b.rarity or "?",
			offerTier=offerItem.tier,wantName=wantName or ""})
		TradeRequest:FireClient(player,{success=true,msg="Trade sent to "..target.Name.."!"})

	elseif action=="accept" then
		local senderId,tradeData=nil,nil
		for uid,t in pairs(pendingTrades) do
			if t.targetId==player.UserId then senderId=uid; tradeData=t; break end
		end
		if not tradeData then TradeResponse:FireClient(player,{action="fail",msg="Trade expired!"}); return end
		local sender=Players:GetPlayerByUserId(senderId)
		if not sender then pendingTrades[senderId]=nil; TradeResponse:FireClient(player,{action="fail",msg="Sender left!"}); return end
		local sd=playerData[senderId]; local td=playerData[player.UserId]
		local offerItem=sd.inventory[tradeData.offerIdx]
		if not offerItem or offerItem.name~=tradeData.offerName then
			TradeResponse:FireClient(player,{action="fail",msg="Item no longer available!"}); pendingTrades[senderId]=nil; return
		end
		local wantIdx=nil
		if tradeData.wantName~="" then
			for i,item in ipairs(td.inventory) do
				if item.name==tradeData.wantName and item.forTrade then wantIdx=i; break end
			end
			if not wantIdx then TradeResponse:FireClient(player,{action="fail",msg="You don't have that item marked for trade!"}); return end
		end
		local offerCopy={name=offerItem.name,tier=offerItem.tier,forTrade=false}
		table.remove(sd.inventory,tradeData.offerIdx)
		if wantIdx then
			local wantCopy={name=td.inventory[wantIdx].name,tier=td.inventory[wantIdx].tier,forTrade=false}
			table.remove(td.inventory,wantIdx)
			table.insert(sd.inventory,wantCopy)
		end
		table.insert(td.inventory,offerCopy)
		pendingTrades[senderId]=nil
		sendHUD(sender); sendHUD(player)
		TradeResponse:FireClient(sender,{action="success",msg="Trade completed!"}); TradeResponse:FireClient(player,{action="success",msg="Trade completed!"})

	elseif action=="decline" then
		for uid,t in pairs(pendingTrades) do
			if t.targetId==player.UserId then
				local sender=Players:GetPlayerByUserId(uid)
				if sender then TradeRequest:FireClient(sender,{success=false,msg=player.Name.." declined."}) end
				pendingTrades[uid]=nil; break
			end
		end
	end
end)

-- ============================================================
-- REVIVE (after dying from obstacle)
-- ============================================================
ReviveEvent.OnServerEvent:Connect(function(player, useToken)
	local d=playerData[player.UserId]
	if not d then return end
	if useToken and d.reviveTokens>0 then
		d.reviveTokens=d.reviveTokens-1
		-- Respawn at last position handled client-side
		ReviveEvent:FireClient(player,{success=true,useToken=true})
	else
		ReviveEvent:FireClient(player,{success=false,msg="No revive tokens! Buy with Robux."})
	end
end)

-- ============================================================
-- ADMIN PANEL EVENTS
-- ============================================================
AdminEvent.OnServerEvent:Connect(function(player,action,targetName,brainrotName)
	if not isAdmin(player) then return end

	if action=="spawnBrainrotForAll" then
		local b=getBrainrot(brainrotName)
		if not b then return end
		for _,p in ipairs(Players:GetPlayers()) do
			local d=playerData[p.UserId]
			if d then
				table.insert(d.inventory,{name=b.name,tier=1,forTrade=false})
				if not d.collection[b.name] then d.collection[b.name]={count=0,highestTier=1} end
				d.collection[b.name].count=d.collection[b.name].count+1
				sendHUD(p)
				SpawnBrainrot:FireClient(p,{name=b.name,rarity=b.rarity,income=b.income,disappearTime=30})
			end
		end

	elseif action=="spawnBrainrotForPlayer" then
		local target=Players:FindFirstChild(targetName)
		if not target then return end
		local b=getBrainrot(brainrotName)
		if not b then return end
		local d=playerData[target.UserId]
		if d then
			table.insert(d.inventory,{name=b.name,tier=1,forTrade=false})
			if not d.collection[b.name] then d.collection[b.name]={count=0,highestTier=1} end
			d.collection[b.name].count=d.collection[b.name].count+1
			sendHUD(target)
			SpawnBrainrot:FireClient(target,{name=b.name,rarity=b.rarity,income=b.income,disappearTime=30})
		end

	elseif action=="giveVIP" then
		local target=Players:FindFirstChild(targetName)
		if target then
			playerData[target.UserId].isVIP=true
			sendHUD(target)
		end

	elseif action=="resetPlayer" then
		local target=Players:FindFirstChild(targetName)
		if target then
			playerData[target.UserId]=defaultData()
			sendHUD(target)
		end

	elseif action=="giveCash" then
		-- targetName = player, brainrotName reused as amount string
		local target=Players:FindFirstChild(targetName)
		if target then
			local amount=tonumber(brainrotName) or 0
			playerData[target.UserId].cash=playerData[target.UserId].cash+amount
			sendHUD(target)
		end

	elseif action=="volcanoEvent" then
		for _,p in ipairs(Players:GetPlayers()) do
			ObstacleEvent:FireClient(p,{type="volcano"})
		end

	elseif action=="partyEventAdmin" then
		for _,p in ipairs(Players:GetPlayers()) do
			PartyEvent:FireClient(p)
			local d=playerData[p.UserId]
			if d then d.multiplier=d.multiplier*2; sendHUD(p) end
		end
		delay(300,function()
			for _,p in ipairs(Players:GetPlayers()) do
				local d=playerData[p.UserId]
				if d then d.multiplier=math.max(getRebirthMult(d.rebirths),d.multiplier/2); sendHUD(p) end
			end
		end)

	elseif action=="kickPlayer" then
		local target=Players:FindFirstChild(targetName)
		if target then target:Kick("Kicked by admin.") end

	elseif action=="maxJumpPlayer" then
		local target=Players:FindFirstChild(targetName)
		if target then playerData[target.UserId].jump=MAX_JUMP; sendHUD(target) end

	elseif action=="maxRebirthPlayer" then
		local target=Players:FindFirstChild(targetName)
		if target then
			playerData[target.UserId].rebirths=MAX_REBIRTHS
			playerData[target.UserId].multiplier=getRebirthMult(MAX_REBIRTHS)
			sendHUD(target)
		end
	end

	-- Confirm back to admin
	AdminEvent:FireClient(player,{success=true,action=action})
end)

-- ============================================================
-- LEADERBOARD
-- ============================================================
GetLeaderboard.OnServerInvoke=function()
	local list={}
	for _,p in ipairs(Players:GetPlayers()) do
		local d=playerData[p.UserId]
		if d then
			table.insert(list,{name=p.Name,rebirths=d.rebirths,jump=d.jump,cashStr=fmt(d.cash),total=d.totalEarned or 0})
		end
	end
	table.sort(list,function(a,b) return a.total>b.total end)
	return list
end

-- ============================================================
-- PARTY + DIVINE TIMERS
-- ============================================================
local partyTimer=20*60; local divineTimer=(5*24+1)*3600; local timerTick=0

RunService.Stepped:Connect(function(_,dt)
	partyTimer=partyTimer-dt; divineTimer=divineTimer-dt; timerTick=timerTick+dt
	if partyTimer<=0 then
		partyTimer=20*60
		for _,p in ipairs(Players:GetPlayers()) do
			PartyEvent:FireClient(p)
			local d=playerData[p.UserId]; if d then d.multiplier=d.multiplier*2; sendHUD(p) end
		end
		delay(300,function()
			for _,p in ipairs(Players:GetPlayers()) do
				local d=playerData[p.UserId]
				if d then d.multiplier=math.max(getRebirthMult(d.rebirths),d.multiplier/2); sendHUD(p) end
			end
		end)
	end
	if divineTimer<=0 then
		divineTimer=(5*24+1)*3600
		for _,p in ipairs(Players:GetPlayers()) do
			DivineEvent:FireClient(p)
			local d=playerData[p.UserId]
			if d then
				local pool=getAvailable(d.jump,true)
				if #pool>0 then
					local b=pool[math.random(1,#pool)]
					table.insert(d.inventory,{name=b.name,tier=1,forTrade=false})
					sendHUD(p)
				end
			end
		end
	end
	if timerTick>=1 then
		timerTick=0
		for _,p in ipairs(Players:GetPlayers()) do
			TimerUpdate:FireClient(p,{partyTime=math.max(0,math.floor(partyTimer)),divineTime=math.max(0,math.floor(divineTimer))})
		end
	end
end)

-- ============================================================
-- ROBUX PURCHASE
-- ============================================================
MarketplaceService.ProcessReceipt=function(r)
	local player=Players:GetPlayerByUserId(r.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local d=playerData[player.UserId]
	if not d then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local prod=PRODUCTS[r.ProductId]
	if prod then
		if prod.cashBonus and prod.cashBonus>0 then d.cash=d.cash+prod.cashBonus end
		if prod.isAuto    then d.autoCash=true end
		if prod.isVIP     then d.isVIP=true end
		if prod.isPremReb then d.premTokens=(d.premTokens or 0)+1 end
		if prod.isRevive  then d.reviveTokens=(d.reviveTokens or 0)+3 end
		sendHUD(player); save(player)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ============================================================
-- PLAYER ADDED / REMOVING
-- ============================================================
Players.PlayerAdded:Connect(function(player)
	load(player); setupLS(player); sendHUD(player)
	player.CharacterAdded:Connect(function(char)
		local hum=char:WaitForChild("Humanoid")
		local d=playerData[player.UserId]
		if d then
			if d.speedBonus and d.speedBonus>0 then hum.WalkSpeed=16+d.speedBonus*4 end
			hum.JumpPower=50+(d.jump*0.12)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	save(player); playerData[player.UserId]=nil; pendingTrades[player.UserId]=nil
end)

while true do
	wait(60)
	for _,p in ipairs(Players:GetPlayers()) do save(p) end
end
