--!strict
--[[
	GameManager.server.luau
	Main server orchestrator for "NIGHT SHIFT: SECTOR 9" (v2).
	- Dark horror lighting atmosphere
	- Lobby Airlock queue & countdown
	- Procedural Facility floors & Quota tracking
	- Entity 1: The Stalker (flicker warning + locker hide)
	- Entity 2: The Watcher (freezes when looked at, stalks when ignored)
	- Daily Quest progress tracking + Live Flashlight Skin updates + Revives
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataManager = require(script.Parent:WaitForChild("DataManager"))
local MapGenerator = require(script.Parent:WaitForChild("MapGenerator"))
local StalkerAI = require(script.Parent:WaitForChild("StalkerAI"))
local WatcherAI = require(script.Parent:WaitForChild("WatcherAI"))
local ShopManager = require(script.Parent:WaitForChild("ShopManager"))

local function setupLighting()
	Lighting.ClockTime = 0
	Lighting.Brightness = 0.25
	Lighting.Ambient = Color3.fromRGB(14, 16, 22)
	Lighting.OutdoorAmbient = Color3.fromRGB(10, 12, 18)
	Lighting.FogColor = Color3.fromRGB(8, 10, 14)
	Lighting.FogStart = 18
	Lighting.FogEnd = 85
	Lighting.GlobalShadows = true
end

setupLighting()

local lobby = MapGenerator.BuildLobby()

lobby.ShopPrompt.Triggered:Connect(function(player: Player)
	Remotes.GetEvent("OpenShop"):FireClient(player)
end)

-- Active Round State
local roundActive = false
local currentFloor = 1
local currentQuota = 0
local targetQuota = Config.Facility.BaseQuota
local timeRemaining = 0
local activePlayers: { [Player]: boolean } = {}
local downedPlayers: { [Player]: boolean } = {}
local hidingLockers: { [Player]: Model } = {}
local currentFacility: MapGenerator.FacilityData? = nil
local quotaMet = false

local stateUpdateEvent = Remotes.GetEvent("StateUpdate")
local lockerEvent = Remotes.GetEvent("LockerStateChanged")
local lootEvent = Remotes.GetEvent("LootCollected")
local jumpscareEvent = Remotes.GetEvent("Jumpscare")
local flashlightEvent = Remotes.GetEvent("ToggleFlashlight")

local function broadcastState(phase: string, statusText: string?)
	stateUpdateEvent:FireAllClients({
		Phase = phase,
		Floor = currentFloor,
		Quota = currentQuota,
		TargetQuota = targetQuota,
		TimeRemaining = math.max(0, math.floor(timeRemaining)),
		QuotaMet = quotaMet,
		StatusText = statusText or "",
	})
end

local function teleportPlayer(player: Player, cf: CFrame)
	local char = player.Character
	if char then
		char:PivotTo(cf)
	end
end

local function setPlayerLockerState(player: Player, locker: Model?)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if locker and locker.PrimaryPart and hrp and hum then
		hidingLockers[player] = locker
		player:SetAttribute("IsHiding", true)
		hrp.Anchored = true
		hum.WalkSpeed = 0
		hrp.CFrame = locker.PrimaryPart.CFrame * CFrame.new(0, -0.5, 0)
		lockerEvent:FireClient(player, true, locker.PrimaryPart.CFrame)
	else
		local prevLocker = hidingLockers[player]
		hidingLockers[player] = nil
		player:SetAttribute("IsHiding", false)
		if hrp and hum then
			hrp.Anchored = false
			hum.WalkSpeed = if DataManager.HasGear(player, "SpeedBoots") then 19 else 16
			if prevLocker and prevLocker.PrimaryPart then
				hrp.CFrame = prevLocker.PrimaryPart.CFrame * CFrame.new(0, 0, -4.2)
			end
		end
		lockerEvent:FireClient(player, false, nil)
	end
end

local function onLockerInteract(player: Player, lockerModel: Model)
	if not activePlayers[player] then
		return
	end
	if hidingLockers[player] then
		setPlayerLockerState(player, nil)
	else
		for _, occLocker in pairs(hidingLockers) do
			if occLocker == lockerModel then
				return
			end
		end
		setPlayerLockerState(player, lockerModel)
	end
end

-- Update or attach Flashlight with owned upgrades & equipped cosmetic skin
local function applyFlashlightProps(player: Player, light: SpotLight)
	local hasPro = DataManager.HasGear(player, "ProFlashlight")
	local hasVip = ShopManager.HasVipFlashlight(player)
	light.Range = if hasVip then 70 elseif hasPro then 58 else 38
	light.Angle = if hasPro or hasVip then 68 else 48
	light.Brightness = if hasVip then 3.5 elseif hasPro then 2.8 else 2.0
	light.Color = DataManager.GetEquippedSkinColor(player)
end

local function attachFlashlight(player: Player, char: Model)
	local head = char:WaitForChild("Head", 5) :: BasePart?
	if not head then
		return
	end
	local existing = head:FindFirstChild("PlayerFlashlight") :: SpotLight?
	local light = existing or Instance.new("SpotLight")
	light.Name = "PlayerFlashlight"
	light.Face = Enum.NormalId.Front
	if not existing then
		light.Enabled = true
	end
	applyFlashlightProps(player, light)
	light.Parent = head
end

local function refreshPlayerFlashlight(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local light = head and head:FindFirstChild("PlayerFlashlight") :: SpotLight?
	if light then
		applyFlashlightProps(player, light)
	end
end

flashlightEvent.OnServerEvent:Connect(function(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local light = head and head:FindFirstChild("PlayerFlashlight") :: SpotLight?
	if light then
		light.Enabled = not light.Enabled
	end
end)

local function getAliveActivePlayers(): { Player }
	local list: { Player } = {}
	for player, isAlive in pairs(activePlayers) do
		if isAlive and player.Parent == Players then
			table.insert(list, player)
		end
	end
	return list
end

local function eliminatePlayer(player: Player, entityName: string?)
	if not activePlayers[player] then
		return
	end
	setPlayerLockerState(player, nil)
	activePlayers[player] = nil
	downedPlayers[player] = true

	jumpscareEvent:FireClient(player, {
		Floor = currentFloor,
		Entity = entityName or "THE STALKER",
		CanRevive = true,
	})

	task.delay(1.8, function()
		if player.Parent == Players and downedPlayers[player] then
			teleportPlayer(player, lobby.SpawnCFrame)
		end
	end)
end

ShopManager.Init(function(player: Player): boolean
	if not roundActive or not downedPlayers[player] or not currentFacility then
		return false
	end
	downedPlayers[player] = nil
	activePlayers[player] = true
	teleportPlayer(player, currentFacility.SpawnCFrame)
	return true
end, refreshPlayerFlashlight)

Players.PlayerAdded:Connect(function(player: Player)
	DataManager.LoadProfile(player)
	player:SetAttribute("IsHiding", false)

	player.CharacterAdded:Connect(function(char: Model)
		attachFlashlight(player, char)
		local hum = char:WaitForChild("Humanoid", 5) :: Humanoid?
		if hum and DataManager.HasGear(player, "SpeedBoots") then
			hum.WalkSpeed = 19
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	activePlayers[player] = nil
	downedPlayers[player] = nil
	hidingLockers[player] = nil
	DataManager.ReleaseProfile(player)
end)

local function getPlayersInAirlock(): { Player }
	local zone = lobby.AirlockZone
	local found: { Player } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local rel = zone.CFrame:PointToObjectSpace(hrp.Position)
			local half = zone.Size / 2
			if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
				table.insert(found, player)
			end
		end
	end
	return found
end

local function startFloor(floorNum: number, participants: { Player }): boolean
	currentFloor = floorNum
	currentQuota = 0
	targetQuota = Config.Facility.BaseQuota + (floorNum - 1) * Config.Facility.QuotaPerFloor
	timeRemaining = Config.Facility.RoundTimeSeconds
	quotaMet = false
	local floorExtracted = false

	local function onLootCollected(player: Player, item: Config.LootItem, part: BasePart)
		if not activePlayers[player] or not part.Parent then
			return
		end
		part:Destroy()

		currentQuota += item.Value
		local mult = if ShopManager.HasDoubleCredits(player) then 2 else 1
		local creditReward = math.floor(item.Value * 0.5) * mult
		DataManager.AddCredits(player, creditReward)
		DataManager.IncrementQuest(player, "CollectScrap", 1)

		lootEvent:FireClient(player, {
			Name = item.Name,
			Value = item.Value,
			Credits = creditReward,
		})

		if not quotaMet and currentQuota >= targetQuota and currentFacility then
			quotaMet = true
			currentFacility.ExtractionDoor.Color = Color3.fromRGB(45, 235, 130)
			broadcastState("Playing", "QUOTA MET! REACH THE GREEN EXTRACTION GATE!")
		else
			broadcastState("Playing", "")
		end
	end

	local facility = MapGenerator.GenerateFacility(floorNum, onLootCollected, onLockerInteract)
	currentFacility = facility

	facility.ExtractionPrompt.Triggered:Connect(function(player: Player)
		if not activePlayers[player] then
			return
		end
		if quotaMet then
			floorExtracted = true
		else
			lootEvent:FireClient(player, {
				Name = "Quota Incomplete!",
				Value = 0,
				Credits = 0,
			})
		end
	end)

	for idx, p in ipairs(participants) do
		if p.Parent == Players then
			activePlayers[p] = true
			setPlayerLockerState(p, nil)
			local offset = Vector3.new(((idx - 1) % 2) * 4 - 2, 0, math.floor((idx - 1) / 2) * 4)
			teleportPlayer(p, facility.SpawnCFrame + offset)
		end
	end

	broadcastState("Playing", string.format("FLOOR %d — COLLECT %d QUOTA & SURVIVE", floorNum, targetQuota))

	local floorRunning = true
	local function isFloorActive(): boolean
		return floorRunning and roundActive
	end

	-- Background Loop 1: THE STALKER
	task.spawn(function()
		task.wait(Config.Stalker.InitialGraceSeconds)
		while isFloorActive() do
			StalkerAI.RunAttack(
				floorNum,
				facility.Waypoints,
				facility.Lights,
				isFloorActive,
				getAliveActivePlayers,
				function(p: Player)
					eliminatePlayer(p, "THE STALKER")
				end
			)
			-- Award SurviveStalker quest progress to survivors
			if isFloorActive() then
				for _, p in ipairs(getAliveActivePlayers()) do
					DataManager.IncrementQuest(p, "SurviveStalker", 1)
				end
			end
			local cooldown = math.random(Config.Stalker.MinAttackInterval, Config.Stalker.MaxAttackInterval)
			local waited = 0
			while waited < cooldown and isFloorActive() do
				task.wait(1)
				waited += 1
			end
		end
	end)

	-- Background Loop 2: THE WATCHER (spawns from the far end of the facility)
	task.spawn(function()
		local waited = 0
		while waited < Config.Watcher.SpawnDelaySeconds and isFloorActive() do
			task.wait(1)
			waited += 1
		end
		if isFloorActive() and #facility.Waypoints >= 2 then
			local spawnPos = facility.Waypoints[#facility.Waypoints]
			WatcherAI.RunForFloor(
				floorNum,
				spawnPos,
				isFloorActive,
				getAliveActivePlayers,
				function(p: Player)
					eliminatePlayer(p, "THE WATCHER")
				end
			)
		end
	end)

	-- Floor countdown loop
	while timeRemaining > 0 and not floorExtracted and #getAliveActivePlayers() > 0 do
		task.wait(1)
		timeRemaining -= 1
		broadcastState("Playing", "")
	end

	floorRunning = false

	for _, p in ipairs(getAliveActivePlayers()) do
		setPlayerLockerState(p, nil)
	end

	if floorExtracted and #getAliveActivePlayers() > 0 then
		for _, p in ipairs(getAliveActivePlayers()) do
			local mult = if ShopManager.HasDoubleCredits(p) then 2 else 1
			DataManager.AddCredits(p, (50 + floorNum * 25) * mult)
			DataManager.RecordFloor(p, floorNum)
			DataManager.IncrementQuest(p, "ClearFloor", 1)
		end
		broadcastState("FloorCleared", string.format("FLOOR %d CLEARED! DESCENDING DEEPER...", floorNum))
		task.wait(4)
		return true
	end

	return false
end

-- Main Lobby & Expedition Loop
task.spawn(function()
	while true do
		roundActive = false
		table.clear(activePlayers)
		table.clear(downedPlayers)
		table.clear(hidingLockers)
		broadcastState("Lobby", "Step onto the Green Airlock Pad to start a Night Shift!")

		local countdown = Config.Lobby.CountdownSeconds
		while true do
			local inPad = getPlayersInAirlock()
			if #inPad >= Config.Lobby.MinPlayers then
				lobby.AirlockSign.Text = string.format("LAUNCHING IN %d...\n(%d/%d PLAYERS)", countdown, #inPad, Config.Lobby.MaxPlayers)
				broadcastState("Lobby", string.format("Airlock launching in %ds...", countdown))
				task.wait(1)
				countdown -= 1
				if countdown <= 0 then
					local finalCrew = getPlayersInAirlock()
					if #finalCrew >= Config.Lobby.MinPlayers then
						roundActive = true
						for _, p in ipairs(finalCrew) do
							DataManager.IncrementRuns(p)
						end
						lobby.AirlockSign.Text = "SHIFT IN PROGRESS\nPLEASE WAIT"

						local floor = 1
						while roundActive do
							local cleared = startFloor(floor, if floor == 1 then finalCrew else getAliveActivePlayers())
							if cleared then
								floor += 1
							else
								break
							end
						end

						roundActive = false
						for _, p in ipairs(Players:GetPlayers()) do
							if activePlayers[p] or downedPlayers[p] then
								setPlayerLockerState(p, nil)
								teleportPlayer(p, lobby.SpawnCFrame)
							end
						end
						if currentFacility and currentFacility.Folder then
							currentFacility.Folder:Destroy()
							currentFacility = nil
						end

						broadcastState("Intermission", "SHIFT ENDED — RETURNING TO LOBBY")
						task.wait(Config.Lobby.IntermissionSeconds)
						break
					else
						countdown = Config.Lobby.CountdownSeconds
					end
				end
			else
				countdown = Config.Lobby.CountdownSeconds
				lobby.AirlockSign.Text = "SECTOR 9 AIRLOCK\nSTEP ON PAD TO ENTER"
				task.wait(0.5)
			end
		end
	end
end)
