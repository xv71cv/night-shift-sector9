-- NIGHT SHIFT: SECTOR 9 (v2) — Tek Tıkla Roblox Studio Kurulum Scripti
-- Kullanım: Roblox Studio -> View -> Command Bar aç -> hepsini yapıştır -> Enter!
local function getOrCreateFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new('Folder'); f.Name = name; f.Parent = parent end
	return f
end
local function upsertScript(parent, className, name, source)
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	local s = Instance.new(className)
	s.Name = name
	s.Source = source
	s.Parent = parent
end
local roots = {
	ReplicatedStorage = game:GetService('ReplicatedStorage'),
	ServerScriptService = game:GetService('ServerScriptService'),
	StarterPlayerScripts = game:GetService('StarterPlayer'):WaitForChild('StarterPlayerScripts'),
}
upsertScript(getOrCreateFolder(roots.ReplicatedStorage, 'Shared'), 'ModuleScript', 'Config', [====[
--!strict
--[[
	Config.luau
	Centralized balance, progression, loot, shop, flashlight skins,
	daily quests, sound IDs, and monetization settings for
	"NIGHT SHIFT: SECTOR 9" (v2).
]]

local Config = {}

-- Round & Lobby settings
Config.Lobby = {
	MinPlayers = 1, -- Supports solo playtesting and 1-4 player co-op
	MaxPlayers = 4,
	CountdownSeconds = 6,
	IntermissionSeconds = 5,
}

-- Procedural Facility & Quota Scaling
Config.Facility = {
	BaseRooms = 6,
	RoomsPerFloor = 2,
	MaxRooms = 16,
	RoomSize = Vector3.new(32, 16, 32),
	BaseQuota = 100,
	QuotaPerFloor = 65,
	RoundTimeSeconds = 180, -- 3 minutes per floor
}

-- Entity 1: THE STALKER (Rushing corridor entity — hide in locker!)
Config.Stalker = {
	InitialGraceSeconds = 16,
	MinAttackInterval = 24,
	MaxAttackInterval = 36,
	FlickerWarningSeconds = 3.5,
	BaseSpeed = 34,
	SpeedPerFloor = 4,
	KillRadius = 11,
}

-- Entity 2: THE WATCHER (Weeping-Angel / Coil-Head — freezes when looked at!)
Config.Watcher = {
	SpawnDelaySeconds = 30, -- Appears after 30s so players experience both entities
	BaseSpeed = 17,
	SpeedPerFloor = 2.5,
	KillRadius = 5.5,
	LookDotThreshold = 0.55, -- ~56 degree cone counts as "looking at it"
	MaxLookDistance = 75,
}

-- Loot Table (Lethal Company style scrap & energy cells)
export type LootItem = {
	Id: string,
	Name: string,
	Value: number,
	Weight: number,
	Color: Color3,
	Size: Vector3,
	Material: Enum.Material,
}

Config.LootTable = {
	{
		Id = "RustyBolt",
		Name = "Scrap Metal",
		Value = 20,
		Weight = 45,
		Color = Color3.fromRGB(145, 130, 115),
		Size = Vector3.new(1.6, 1.0, 1.6),
		Material = Enum.Material.CorrodedMetal,
	},
	{
		Id = "PowerCell",
		Name = "Energy Cell",
		Value = 45,
		Weight = 32,
		Color = Color3.fromRGB(45, 225, 195),
		Size = Vector3.new(1.2, 2.0, 1.2),
		Material = Enum.Material.Neon,
	},
	{
		Id = "DataCore",
		Name = "Encrypted Core",
		Value = 80,
		Weight = 16,
		Color = Color3.fromRGB(255, 175, 45),
		Size = Vector3.new(1.8, 1.8, 1.8),
		Material = Enum.Material.Neon,
	},
	{
		Id = "GoldRelic",
		Name = "Sector-9 Artifact",
		Value = 150,
		Weight = 7,
		Color = Color3.fromRGB(255, 65, 95),
		Size = Vector3.new(1.5, 2.2, 1.5),
		Material = Enum.Material.Neon,
	},
} :: { LootItem }

-- Credit Shop Gear (Persistent via DataStore)
export type ShopItem = {
	Id: string,
	Name: string,
	Description: string,
	Price: number,
	Type: "Upgrade",
}

Config.ShopItems = {
	{
		Id = "ProFlashlight",
		Name = "Tactical Flashlight",
		Description = "2x wider & brighter beam in dark corridors.",
		Price = 150,
		Type = "Upgrade",
	},
	{
		Id = "SpeedBoots",
		Name = "Kinetic Boots",
		Description = "+20% sprint speed and faster stamina recovery.",
		Price = 300,
		Type = "Upgrade",
	},
	{
		Id = "MotionRadar",
		Name = "Entity Sensor",
		Description = "Early warning HUD alert + distance ping when Stalker approaches.",
		Price = 500,
		Type = "Upgrade",
	},
} :: { ShopItem }

-- Cosmetic Flashlight Skins (Persistent & Equippable)
export type FlashlightSkin = {
	Id: string,
	Name: string,
	Price: number,
	Color: Color3,
}

Config.FlashlightSkins = {
	{
		Id = "Classic",
		Name = "Classic Warm",
		Price = 0,
		Color = Color3.fromRGB(255, 244, 214),
	},
	{
		Id = "CyberCyan",
		Name = "Cyber Cyan",
		Price = 120,
		Color = Color3.fromRGB(65, 240, 255),
	},
	{
		Id = "BloodMoon",
		Name = "Blood Moon",
		Price = 200,
		Color = Color3.fromRGB(255, 65, 85),
	},
	{
		Id = "Ultraviolet",
		Name = "Ultraviolet",
		Price = 350,
		Color = Color3.fromRGB(190, 95, 255),
	},
	{
		Id = "GoldenBeam",
		Name = "Golden Beam",
		Price = 500,
		Color = Color3.fromRGB(255, 215, 65),
	},
} :: { FlashlightSkin }

-- Daily Quests (Retention loop)
export type QuestDef = {
	Id: string,
	Title: string,
	Goal: number,
	Reward: number,
}

Config.DailyQuests = {
	{
		Id = "CollectScrap",
		Title = "Collect 5 Loot Items",
		Goal = 5,
		Reward = 75,
	},
	{
		Id = "SurviveStalker",
		Title = "Survive 2 Stalker Attacks",
		Goal = 2,
		Reward = 100,
	},
	{
		Id = "ClearFloor",
		Title = "Clear a Facility Floor",
		Goal = 1,
		Reward = 150,
	},
} :: { QuestDef }

-- Sound Asset IDs (Standard Roblox Creator Store SFX — replace anytime with your favorites)
Config.Sounds = {
	FlashlightClick = "rbxassetid://12221967",
	LootPickup = "rbxassetid://12222253",
	LockerToggle = "rbxassetid://12222058",
	FlickerBuzz = "rbxassetid://9114221580",
	Heartbeat = "rbxassetid://9113883467",
	StalkerApproach = "rbxassetid://9114374011",
	Jumpscare = "rbxassetid://9114221735",
	WatcherFreeze = "rbxassetid://9114221469",
	QuestClaim = "rbxassetid://12222253",
}

-- Monetization IDs (Replace 0 with your real Roblox Gamepass / DevProduct IDs)
Config.Monetization = {
	ReviveProductId = 0, -- Developer Product: Instant Revive in run (e.g. 29 Robux)
	DoubleCreditsPassId = 0, -- Gamepass: 2x Credits permanently (e.g. 149 Robux)
	VipFlashlightPassId = 0, -- Gamepass: Ultra Flashlight + VIP tag (e.g. 99 Robux)
}

return Config

]====])
upsertScript(getOrCreateFolder(roots.ReplicatedStorage, 'Shared'), 'ModuleScript', 'Remotes', [====[
--!strict
--[[
	Remotes.luau
	Creates (on server) or waits for (on client) all RemoteEvents & RemoteFunctions.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "GameRemotes"

local EVENT_NAMES = {
	"StateUpdate", -- Server -> Client: round phase, floor, quota, timer, status banner
	"PlayerDataSync", -- Server -> Client: credits, bestFloor, ownedGear, skins, quests
	"StalkerWarning", -- Server -> Client: flicker/approach alert + distance
	"WatcherAlert", -- Server -> Client: Watcher spawned / frozen / hunting state
	"Jumpscare", -- Server -> Client: trigger jumpscare + death/revive UI
	"LockerStateChanged", -- Server -> Client: hiding = true/false, locker CFrame
	"LootCollected", -- Server -> Client: floating notification (+45 Energy Cell)
	"ToggleFlashlight", -- Client -> Server: replicate flashlight state
	"RequestRevive", -- Client -> Server: trigger DevProduct revive prompt
	"OpenShop", -- Server -> Client: open shop modal
}

local FUNCTION_NAMES = {
	"BuyShopItem", -- Client -> Server: purchase gear with Credits
	"BuyOrEquipSkin", -- Client -> Server: purchase or equip flashlight skin
	"ClaimQuest", -- Client -> Server: claim completed daily quest reward
}

local Remotes = {}

local function getFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end

		for _, name in ipairs(EVENT_NAMES) do
			if not folder:FindFirstChild(name) then
				local ev = Instance.new("RemoteEvent")
				ev.Name = name
				ev.Parent = folder
			end
		end

		for _, name in ipairs(FUNCTION_NAMES) do
			if not folder:FindFirstChild(name) then
				local fn = Instance.new("RemoteFunction")
				fn.Name = name
				fn.Parent = folder
			end
		end

		return folder :: Folder
	else
		return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	end
end

local folder = getFolder()

function Remotes.GetEvent(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.GetFunction(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end

return Remotes

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'ModuleScript', 'DataManager', [====[
--!strict
--[[
	DataManager.luau
	Persistent player profile manager using DataStoreService with safe retries,
	leaderstats, Gear, Cosmetic Flashlight Skins, and Daily Quests.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DATASTORE_NAME = "NightShift_Sector9_v2"
local MAX_RETRIES = 3

export type PlayerProfile = {
	Credits: number,
	BestFloor: number,
	TotalRuns: number,
	OwnedGear: { [string]: boolean },
	OwnedSkins: { [string]: boolean },
	EquippedSkin: string,
	QuestDay: string,
	QuestProgress: { [string]: number },
	ClaimedQuests: { [string]: boolean },
}

local DataManager = {}
local profiles: { [Player]: PlayerProfile } = {}
local dataStore: DataStore? = nil

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		dataStore = result
	else
		warn("[DataManager] DataStore unavailable (Studio API off?). Running in session-only mode.")
	end
end

local function getTodayKey(): string
	return os.date("!%Y-%m-%d")
end

local function createDefaultProfile(): PlayerProfile
	return {
		Credits = 75,
		BestFloor = 0,
		TotalRuns = 0,
		OwnedGear = {},
		OwnedSkins = { Classic = true },
		EquippedSkin = "Classic",
		QuestDay = getTodayKey(),
		QuestProgress = {},
		ClaimedQuests = {},
	}
end

local function syncLeaderstats(player: Player, profile: PlayerProfile)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player

		local creditsVal = Instance.new("IntValue")
		creditsVal.Name = "Credits"
		creditsVal.Parent = leaderstats

		local bestFloorVal = Instance.new("IntValue")
		bestFloorVal.Name = "BestFloor"
		bestFloorVal.Parent = leaderstats
	end

	local cVal = leaderstats:FindFirstChild("Credits") :: IntValue?
	local fVal = leaderstats:FindFirstChild("BestFloor") :: IntValue?
	if cVal then
		cVal.Value = profile.Credits
	end
	if fVal then
		fVal.Value = profile.BestFloor
	end

	Remotes.GetEvent("PlayerDataSync"):FireClient(player, {
		Credits = profile.Credits,
		BestFloor = profile.BestFloor,
		TotalRuns = profile.TotalRuns,
		OwnedGear = profile.OwnedGear,
		OwnedSkins = profile.OwnedSkins,
		EquippedSkin = profile.EquippedSkin,
		QuestProgress = profile.QuestProgress,
		ClaimedQuests = profile.ClaimedQuests,
	})
end

function DataManager.LoadProfile(player: Player): PlayerProfile
	local key = "Player_" .. tostring(player.UserId)
	local loaded: any = nil

	if dataStore then
		for attempt = 1, MAX_RETRIES do
			local ok, result = pcall(function()
				return (dataStore :: DataStore):GetAsync(key)
			end)
			if ok then
				loaded = result
				break
			else
				warn(string.format("[DataManager] Load attempt %d failed for %s: %s", attempt, player.Name, tostring(result)))
				task.wait(1)
			end
		end
	end

	local profile = createDefaultProfile()
	local today = getTodayKey()

	if type(loaded) == "table" then
		if type(loaded.Credits) == "number" then
			profile.Credits = loaded.Credits
		end
		if type(loaded.BestFloor) == "number" then
			profile.BestFloor = loaded.BestFloor
		end
		if type(loaded.TotalRuns) == "number" then
			profile.TotalRuns = loaded.TotalRuns
		end
		if type(loaded.OwnedGear) == "table" then
			profile.OwnedGear = loaded.OwnedGear
		end
		if type(loaded.OwnedSkins) == "table" then
			profile.OwnedSkins = loaded.OwnedSkins
			profile.OwnedSkins.Classic = true
		end
		if type(loaded.EquippedSkin) == "string" then
			profile.EquippedSkin = loaded.EquippedSkin
		end
		if loaded.QuestDay == today then
			profile.QuestDay = today
			if type(loaded.QuestProgress) == "table" then
				profile.QuestProgress = loaded.QuestProgress
			end
			if type(loaded.ClaimedQuests) == "table" then
				profile.ClaimedQuests = loaded.ClaimedQuests
			end
		end
	end

	profiles[player] = profile
	syncLeaderstats(player, profile)
	return profile
end

function DataManager.SaveProfile(player: Player)
	local profile = profiles[player]
	if not profile or not dataStore then
		return
	end

	local key = "Player_" .. tostring(player.UserId)
	for attempt = 1, MAX_RETRIES do
		local ok, err = pcall(function()
			(dataStore :: DataStore):SetAsync(key, profile)
		end)
		if ok then
			return
		else
			warn(string.format("[DataManager] Save attempt %d failed for %s: %s", attempt, player.Name, tostring(err)))
			task.wait(1)
		end
	end
end

function DataManager.GetProfile(player: Player): PlayerProfile
	local profile = profiles[player]
	if not profile then
		profile = DataManager.LoadProfile(player)
	end
	return profile
end

function DataManager.AddCredits(player: Player, amount: number)
	local profile = DataManager.GetProfile(player)
	profile.Credits = math.max(0, profile.Credits + math.floor(amount))
	syncLeaderstats(player, profile)
end

function DataManager.RecordFloor(player: Player, floor: number)
	local profile = DataManager.GetProfile(player)
	if floor > profile.BestFloor then
		profile.BestFloor = floor
	end
	syncLeaderstats(player, profile)
end

function DataManager.IncrementRuns(player: Player)
	local profile = DataManager.GetProfile(player)
	profile.TotalRuns += 1
	syncLeaderstats(player, profile)
end

function DataManager.HasGear(player: Player, gearId: string): boolean
	local profile = DataManager.GetProfile(player)
	return profile.OwnedGear[gearId] == true
end

function DataManager.GrantGear(player: Player, gearId: string)
	local profile = DataManager.GetProfile(player)
	profile.OwnedGear[gearId] = true
	syncLeaderstats(player, profile)
end

function DataManager.HasSkin(player: Player, skinId: string): boolean
	local profile = DataManager.GetProfile(player)
	return profile.OwnedSkins[skinId] == true
end

function DataManager.GrantAndEquipSkin(player: Player, skinId: string)
	local profile = DataManager.GetProfile(player)
	profile.OwnedSkins[skinId] = true
	profile.EquippedSkin = skinId
	syncLeaderstats(player, profile)
end

function DataManager.EquipSkin(player: Player, skinId: string)
	local profile = DataManager.GetProfile(player)
	if profile.OwnedSkins[skinId] then
		profile.EquippedSkin = skinId
		syncLeaderstats(player, profile)
	end
end

function DataManager.GetEquippedSkinColor(player: Player): Color3
	local profile = DataManager.GetProfile(player)
	for _, skin in ipairs(Config.FlashlightSkins) do
		if skin.Id == profile.EquippedSkin then
			return skin.Color
		end
	end
	return Color3.fromRGB(255, 244, 214)
end

function DataManager.IncrementQuest(player: Player, questId: string, amount: number?)
	local profile = DataManager.GetProfile(player)
	local today = getTodayKey()
	if profile.QuestDay ~= today then
		profile.QuestDay = today
		profile.QuestProgress = {}
		profile.ClaimedQuests = {}
	end
	local current = profile.QuestProgress[questId] or 0
	profile.QuestProgress[questId] = current + (amount or 1)
	syncLeaderstats(player, profile)
end

function DataManager.ClaimQuest(player: Player, questId: string): (boolean, string)
	local profile = DataManager.GetProfile(player)
	local questDef: Config.QuestDef? = nil
	for _, q in ipairs(Config.DailyQuests) do
		if q.Id == questId then
			questDef = q
			break
		end
	end
	if not questDef then
		return false, "Quest not found."
	end
	if profile.ClaimedQuests[questId] then
		return false, "Already claimed!"
	end
	local progress = profile.QuestProgress[questId] or 0
	if progress < questDef.Goal then
		return false, "Quest not finished yet."
	end

	profile.ClaimedQuests[questId] = true
	profile.Credits += questDef.Reward
	syncLeaderstats(player, profile)
	return true, string.format("Claimed +%d Credits!", questDef.Reward)
end

function DataManager.ReleaseProfile(player: Player)
	DataManager.SaveProfile(player)
	profiles[player] = nil
end

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		DataManager.SaveProfile(player)
	end
end)

return DataManager

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'ModuleScript', 'MapGenerator', [====[
--!strict
--[[
	MapGenerator.luau
	Procedurally builds the Lobby (Airlock + Shop Terminal) and each dark
	Facility floor with corridors, flickering lights, hideable lockers,
	collectible scrap/energy cells, and an Extraction Gate.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local MapGenerator = {}

export type FacilityData = {
	Folder: Folder,
	SpawnCFrame: CFrame,
	Waypoints: { Vector3 },
	Lights: { PointLight },
	ExtractionPrompt: ProximityPrompt,
	ExtractionDoor: BasePart,
}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Transparency: number?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.Concrete
	p.Anchored = if props.Anchored ~= nil then props.Anchored else true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function addSign(parent: BasePart, text: string, textColor: Color3, face: Enum.NormalId?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
end

local function pickWeightedLoot(): Config.LootItem
	local totalWeight = 0
	for _, item in ipairs(Config.LootTable) do
		totalWeight += item.Weight
	end
	local roll = math.random() * totalWeight
	local acc = 0
	for _, item in ipairs(Config.LootTable) do
		acc += item.Weight
		if roll <= acc then
			return item
		end
	end
	return Config.LootTable[1]
end

--[[
	Builds the permanent Lobby at origin (0, 0, 0).
	Returns references to the Airlock zone, Lobby spawn, and Shop prompt.
]]
function MapGenerator.BuildLobby(): {
	Folder: Folder,
	AirlockZone: BasePart,
	AirlockSign: TextLabel,
	ShopPrompt: ProximityPrompt,
	SpawnCFrame: CFrame,
}
	local existing = Workspace:FindFirstChild("Lobby")
	if existing then
		existing:Destroy()
	end

	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = Workspace

	-- Floor & ceiling
	makePart({
		Name = "LobbyFloor",
		Size = Vector3.new(64, 2, 64),
		CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(32, 34, 40),
		Material = Enum.Material.Metal,
		Parent = lobby,
	})
	makePart({
		Name = "LobbyCeiling",
		Size = Vector3.new(64, 2, 64),
		CFrame = CFrame.new(0, 20, 0),
		Color = Color3.fromRGB(22, 24, 28),
		Material = Enum.Material.Metal,
		Parent = lobby,
	})

	-- Perimeter walls
	local wallDefs = {
		{ Vector3.new(64, 20, 2), CFrame.new(0, 10, -31) },
		{ Vector3.new(64, 20, 2), CFrame.new(0, 10, 31) },
		{ Vector3.new(2, 20, 64), CFrame.new(-31, 10, 0) },
		{ Vector3.new(2, 20, 64), CFrame.new(31, 10, 0) },
	}
	for i, w in ipairs(wallDefs) do
		makePart({
			Name = "LobbyWall_" .. i,
			Size = w[1],
			CFrame = w[2],
			Color = Color3.fromRGB(40, 44, 52),
			Material = Enum.Material.Concrete,
			Parent = lobby,
		})
	end

	-- Warm industrial ceiling light
	local lightPart = makePart({
		Name = "LobbyLight",
		Size = Vector3.new(10, 0.5, 10),
		CFrame = CFrame.new(0, 18.8, 0),
		Color = Color3.fromRGB(210, 225, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = lobby,
	})
	local light = Instance.new("PointLight")
	light.Range = 55
	light.Brightness = 1.6
	light.Color = Color3.fromRGB(200, 220, 255)
	light.Parent = lightPart

	-- SpawnLocation
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "LobbySpawn"
	spawnLoc.Size = Vector3.new(10, 1, 10)
	spawnLoc.CFrame = CFrame.new(0, 1.5, 14)
	spawnLoc.Anchored = true
	spawnLoc.Color = Color3.fromRGB(48, 52, 60)
	spawnLoc.Material = Enum.Material.SmoothPlastic
	spawnLoc.Parent = lobby

	-- Airlock Elevator Zone (step onto pad to start run)
	local airlockPad = makePart({
		Name = "AirlockPad",
		Size = Vector3.new(14, 0.6, 12),
		CFrame = CFrame.new(0, 1.3, -20),
		Color = Color3.fromRGB(35, 190, 130),
		Material = Enum.Material.Neon,
		Parent = lobby,
	})

	local airlockZone = makePart({
		Name = "AirlockZone",
		Size = Vector3.new(14, 12, 12),
		CFrame = CFrame.new(0, 7, -20),
		Color = Color3.fromRGB(35, 190, 130),
		Transparency = 0.88,
		CanCollide = false,
		Parent = lobby,
	})

	local signBoard = makePart({
		Name = "AirlockSignBoard",
		Size = Vector3.new(16, 4.5, 0.8),
		CFrame = CFrame.new(0, 13.5, -28.5),
		Color = Color3.fromRGB(16, 18, 22),
		Material = Enum.Material.Metal,
		Parent = lobby,
	})
	local signGui = Instance.new("SurfaceGui")
	signGui.Face = Enum.NormalId.Front
	signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	signGui.PixelsPerStud = 30
	signGui.Parent = signBoard

	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.Text = "SECTOR 9 AIRLOCK\nSTEP ON PAD TO ENTER"
	signLabel.TextColor3 = Color3.fromRGB(80, 255, 170)
	signLabel.TextScaled = true
	signLabel.Font = Enum.Font.GothamBold
	signLabel.Parent = signGui

	-- Gear Shop Terminal
	local shopDesk = makePart({
		Name = "ShopTerminal",
		Size = Vector3.new(6, 5, 3),
		CFrame = CFrame.new(18, 3.5, 0) * CFrame.Angles(0, math.rad(-90), 0),
		Color = Color3.fromRGB(28, 32, 42),
		Material = Enum.Material.Metal,
		Parent = lobby,
	})
	addSign(shopDesk, "GEAR SHOP\n[E] UPGRADES", Color3.fromRGB(255, 200, 70), Enum.NormalId.Front)

	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.ActionText = "Open Gear Shop"
	shopPrompt.ObjectText = "Supply Terminal"
	shopPrompt.HoldDuration = 0
	shopPrompt.MaxActivationDistance = 12
	shopPrompt.Parent = shopDesk

	return {
		Folder = lobby,
		AirlockZone = airlockZone,
		AirlockSign = signLabel,
		ShopPrompt = shopPrompt,
		SpawnCFrame = CFrame.new(0, 4, 14),
	}
end

--[[
	Builds a procedural dark horror facility far from the lobby (at X = 0, Y = 0, Z = -250).
]]
function MapGenerator.GenerateFacility(
	floorNumber: number,
	onLootCollected: (player: Player, item: Config.LootItem, part: BasePart) -> (),
	onLockerInteract: (player: Player, lockerModel: Model) -> ()
): FacilityData
	local old = Workspace:FindFirstChild("ActiveFacility")
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "ActiveFacility"
	folder.Parent = Workspace

	local roomCount = math.min(
		Config.Facility.MaxRooms,
		Config.Facility.BaseRooms + (floorNumber - 1) * Config.Facility.RoomsPerFloor
	)
	local roomSize = Config.Facility.RoomSize
	local baseOrigin = Vector3.new(0, 0, -250)

	local waypoints: { Vector3 } = {}
	local lights: { PointLight } = {}
	local extractionPrompt: ProximityPrompt = nil :: any
	local extractionDoor: BasePart = nil :: any

	for i = 1, roomCount do
		local center = baseOrigin + Vector3.new(0, 0, -(i - 1) * roomSize.Z)
		table.insert(waypoints, center + Vector3.new(0, 4, 0))

		-- Floor & Ceiling
		makePart({
			Name = "Floor_" .. i,
			Size = Vector3.new(roomSize.X, 2, roomSize.Z),
			CFrame = CFrame.new(center),
			Color = Color3.fromRGB(24, 26, 30),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		makePart({
			Name = "Ceiling_" .. i,
			Size = Vector3.new(roomSize.X, 2, roomSize.Z),
			CFrame = CFrame.new(center + Vector3.new(0, roomSize.Y, 0)),
			Color = Color3.fromRGB(16, 18, 22),
			Material = Enum.Material.Metal,
			Parent = folder,
		})

		-- Left & Right Walls
		makePart({
			Name = "WallL_" .. i,
			Size = Vector3.new(2, roomSize.Y, roomSize.Z),
			CFrame = CFrame.new(center + Vector3.new(-roomSize.X / 2, roomSize.Y / 2, 0)),
			Color = Color3.fromRGB(34, 36, 42),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})
		makePart({
			Name = "WallR_" .. i,
			Size = Vector3.new(2, roomSize.Y, roomSize.Z),
			CFrame = CFrame.new(center + Vector3.new(roomSize.X / 2, roomSize.Y / 2, 0)),
			Color = Color3.fromRGB(34, 36, 42),
			Material = Enum.Material.Concrete,
			Parent = folder,
		})

		-- Back wall on first room
		if i == 1 then
			makePart({
				Name = "StartWall",
				Size = Vector3.new(roomSize.X, roomSize.Y, 2),
				CFrame = CFrame.new(center + Vector3.new(0, roomSize.Y / 2, roomSize.Z / 2)),
				Color = Color3.fromRGB(28, 30, 36),
				Material = Enum.Material.Metal,
				Parent = folder,
			})
		else
			-- Doorframe pillars between rooms for horror silhouette & tension
			makePart({
				Name = "ArchL_" .. i,
				Size = Vector3.new(10, roomSize.Y, 2),
				CFrame = CFrame.new(center + Vector3.new(-11, roomSize.Y / 2, roomSize.Z / 2)),
				Color = Color3.fromRGB(26, 28, 34),
				Material = Enum.Material.Metal,
				Parent = folder,
			})
			makePart({
				Name = "ArchR_" .. i,
				Size = Vector3.new(10, roomSize.Y, 2),
				CFrame = CFrame.new(center + Vector3.new(11, roomSize.Y / 2, roomSize.Z / 2)),
				Color = Color3.fromRGB(26, 28, 34),
				Material = Enum.Material.Metal,
				Parent = folder,
			})
			local archTop = makePart({
				Name = "ArchTop_" .. i,
				Size = Vector3.new(12, 5, 2),
				CFrame = CFrame.new(center + Vector3.new(0, roomSize.Y - 2.5, roomSize.Z / 2)),
				Color = Color3.fromRGB(26, 28, 34),
				Material = Enum.Material.Metal,
				Parent = folder,
			})
			addSign(archTop, string.format("SECTOR %02d", i), Color3.fromRGB(220, 95, 95), Enum.NormalId.Back)

			-- Subtle emergency wall beacon every 2 rooms
			if i % 2 == 0 then
				local beacon = makePart({
					Name = "Beacon_" .. i,
					Size = Vector3.new(0.6, 1.2, 0.6),
					CFrame = CFrame.new(center + Vector3.new(-roomSize.X / 2 + 1.3, 10, 0)),
					Color = Color3.fromRGB(220, 35, 45),
					Material = Enum.Material.Neon,
					CanCollide = false,
					Parent = folder,
				})
				local bLight = Instance.new("PointLight")
				bLight.Color = Color3.fromRGB(255, 40, 50)
				bLight.Range = 14
				bLight.Brightness = 0.85
				bLight.Parent = beacon
			end
		end

		-- Dim horror ceiling bulb (flickers when Stalker approaches)
		local bulb = makePart({
			Name = "Bulb_" .. i,
			Size = Vector3.new(4, 0.4, 1.2),
			CFrame = CFrame.new(center + Vector3.new(0, roomSize.Y - 1.2, 0)),
			Color = Color3.fromRGB(185, 200, 220),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = folder,
		})
		local ptLight = Instance.new("PointLight")
		ptLight.Range = 26
		ptLight.Brightness = 0.75
		ptLight.Color = Color3.fromRGB(165, 190, 215)
		ptLight.Parent = bulb
		table.insert(lights, ptLight)

		-- Spawn 2 Hideable Lockers per room (left & right side)
		for sideIdx, sideX in ipairs({ -roomSize.X / 2 + 2.6, roomSize.X / 2 - 2.6 }) do
			local lockerModel = Instance.new("Model")
			lockerModel.Name = string.format("Locker_%d_%d", i, sideIdx)
			lockerModel.Parent = folder

			local facingAngle = if sideX < 0 then math.rad(90) else math.rad(-90)
			local lockerCF = CFrame.new(center + Vector3.new(sideX, 4.5, (sideIdx == 1 and -4 or 4)))
				* CFrame.Angles(0, facingAngle, 0)

			local body = makePart({
				Name = "Body",
				Size = Vector3.new(3.2, 7.5, 2.8),
				CFrame = lockerCF,
				Color = Color3.fromRGB(52, 62, 74),
				Material = Enum.Material.Metal,
				Parent = lockerModel,
			})
			lockerModel.PrimaryPart = body

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Hide"
			prompt.ObjectText = "Steel Locker"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Parent = body

			prompt.Triggered:Connect(function(player: Player)
				onLockerInteract(player, lockerModel)
			end)
		end

		-- Spawn 1-2 Scrap / Energy Cell loot items in rooms 2..roomCount
		if i >= 2 then
			local lootCount = math.random(1, 2)
			for l = 1, lootCount do
				local item = pickWeightedLoot()
				local offsetX = math.random(-9, 9)
				local offsetZ = math.random(-9, 9)

				local lootPart = makePart({
					Name = "Loot_" .. item.Id,
					Size = item.Size,
					CFrame = CFrame.new(center + Vector3.new(offsetX, 1 + item.Size.Y / 2, offsetZ)),
					Color = item.Color,
					Material = item.Material,
					CanCollide = false,
					Parent = folder,
				})

				local glow = Instance.new("PointLight")
				glow.Range = 9
				glow.Brightness = 1.2
				glow.Color = item.Color
				glow.Parent = lootPart

				local lootPrompt = Instance.new("ProximityPrompt")
				lootPrompt.ActionText = string.format("Collect (+%d)", item.Value)
				lootPrompt.ObjectText = item.Name
				lootPrompt.HoldDuration = 0.25
				lootPrompt.MaxActivationDistance = 10
				lootPrompt.Parent = lootPart

				lootPrompt.Triggered:Connect(function(player: Player)
					if lootPart.Parent then
						onLootCollected(player, item, lootPart)
					end
				end)
			end
		end

		-- Extraction Gate at the final room
		if i == roomCount then
			makePart({
				Name = "EndWall",
				Size = Vector3.new(roomSize.X, roomSize.Y, 2),
				CFrame = CFrame.new(center + Vector3.new(0, roomSize.Y / 2, -roomSize.Z / 2)),
				Color = Color3.fromRGB(28, 30, 36),
				Material = Enum.Material.Metal,
				Parent = folder,
			})

			extractionDoor = makePart({
				Name = "ExtractionDoor",
				Size = Vector3.new(10, 10, 1.5),
				CFrame = CFrame.new(center + Vector3.new(0, 6, -roomSize.Z / 2 + 1.4)),
				Color = Color3.fromRGB(190, 45, 45), -- Red until quota met, then Neon Green
				Material = Enum.Material.Neon,
				Parent = folder,
			})
			addSign(extractionDoor, "EXTRACTION\nMEET QUOTA", Color3.fromRGB(255, 255, 255), Enum.NormalId.Front)

			extractionPrompt = Instance.new("ProximityPrompt")
			extractionPrompt.ActionText = "Extract / Next Floor"
			extractionPrompt.ObjectText = "Extraction Elevator"
			extractionPrompt.HoldDuration = 0.5
			extractionPrompt.MaxActivationDistance = 12
			extractionPrompt.Parent = extractionDoor
		end
	end

	return {
		Folder = folder,
		SpawnCFrame = CFrame.new(baseOrigin + Vector3.new(0, 4, 8)),
		Waypoints = waypoints,
		Lights = lights,
		ExtractionPrompt = extractionPrompt,
		ExtractionDoor = extractionDoor,
	}
end

return MapGenerator

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'ModuleScript', 'StalkerAI', [====[
--!strict
--[[
	StalkerAI.luau
	Doors-style rushing horror entity ("THE STALKER").
	1. Flickers all facility lights + sends warning event to clients.
	2. Spawns a glowing-eyed shadow entity that rushes down the corridor waypoints.
	3. Any active player within KillRadius who is NOT hiding in a locker gets jumpscared.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local StalkerAI = {}

local function createStalkerModel(startPos: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "TheStalker"

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(5.5, 6.5, 5.5)
	core.Color = Color3.fromRGB(10, 8, 12)
	core.Material = Enum.Material.SmoothPlastic
	core.Anchored = true
	core.CanCollide = false
	core.CFrame = CFrame.new(startPos)
	core.Parent = model

	-- Menacing red aura light
	local aura = Instance.new("PointLight")
	aura.Color = Color3.fromRGB(255, 25, 45)
	aura.Range = 28
	aura.Brightness = 3.2
	aura.Parent = core

	-- Glowing eyes billboard so it looks terrifying from any angle
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 70)
	bb.StudsOffset = Vector3.new(0, 1.2, 0)
	bb.AlwaysOnTop = false
	bb.Parent = core

	local eyes = Instance.new("TextLabel")
	eyes.Size = UDim2.fromScale(1, 1)
	eyes.BackgroundTransparency = 1
	eyes.Text = "◉   ◉"
	eyes.TextColor3 = Color3.fromRGB(255, 35, 55)
	eyes.TextScaled = true
	eyes.Font = Enum.Font.GothamBlack
	eyes.Parent = bb

	model.PrimaryPart = core
	model.Parent = Workspace
	return model
end

local function flickerLights(lights: { PointLight }, duration: number)
	local startTime = os.clock()
	while os.clock() - startTime < duration do
		local dim = math.random() < 0.55
		for _, l in ipairs(lights) do
			if l.Parent then
				l.Brightness = if dim then 0.05 else 0.95
				l.Color = if dim then Color3.fromRGB(255, 60, 60) else Color3.fromRGB(165, 190, 215)
			end
		end
		task.wait(math.random(7, 16) / 100)
	end

	-- Restore normal dim lighting
	for _, l in ipairs(lights) do
		if l.Parent then
			l.Brightness = 0.75
			l.Color = Color3.fromRGB(165, 190, 215)
		end
	end
end

--[[
	Runs a single Stalker rush event across the facility waypoints.
	`isActiveFn` returns false if the round ended early.
	`getTargetsFn` returns currently alive, non-extracted players in the run.
	`onPlayerCaught` is called when an unhidden player is within KillRadius.
]]
function StalkerAI.RunAttack(
	floorNumber: number,
	waypoints: { Vector3 },
	lights: { PointLight },
	isActiveFn: () -> boolean,
	getTargetsFn: () -> { Player },
	onPlayerCaught: (player: Player) -> ()
)
	if #waypoints < 2 or not isActiveFn() then
		return
	end

	local warningEvent = Remotes.GetEvent("StalkerWarning")

	-- 1. Flicker warning phase (gives players time to dash into a locker!)
	for _, player in ipairs(getTargetsFn()) do
		warningEvent:FireClient(player, {
			Phase = "Flicker",
			Message = "LIGHTS FLICKERING... HIDE IN A LOCKER!",
			Duration = Config.Stalker.FlickerWarningSeconds,
		})
	end

	flickerLights(lights, Config.Stalker.FlickerWarningSeconds)
	if not isActiveFn() then
		return
	end

	-- 2. Spawn entity and rush through waypoints
	local reverse = (floorNumber >= 2 and math.random() < 0.4)
	local path: { Vector3 } = {}
	if reverse then
		for i = #waypoints, 1, -1 do
			table.insert(path, waypoints[i])
		end
	else
		for i = 1, #waypoints do
			table.insert(path, waypoints[i])
		end
	end

	local stalker = createStalkerModel(path[1])
	local core = stalker.PrimaryPart :: BasePart
	local speed = Config.Stalker.BaseSpeed + (floorNumber - 1) * Config.Stalker.SpeedPerFloor
	local killRadius = Config.Stalker.KillRadius

	for _, player in ipairs(getTargetsFn()) do
		warningEvent:FireClient(player, {
			Phase = "Active",
			Message = "THE STALKER IS IN THE CORRIDOR!",
		})
	end

	local currentPos = path[1]
	for idx = 2, #path do
		if not isActiveFn() then
			break
		end
		local targetPos = path[idx]
		while isActiveFn() do
			local dt = RunService.Heartbeat:Wait()
			local diff = targetPos - currentPos
			local dist = diff.Magnitude
			local step = speed * dt

			if dist <= step then
				currentPos = targetPos
				core.CFrame = CFrame.new(currentPos)
				break
			else
				currentPos += diff.Unit * step
				-- Subtle floating hover motion
				local bob = math.sin(os.clock() * 10) * 0.6
				core.CFrame = CFrame.new(currentPos + Vector3.new(0, bob, 0))
			end

			-- Check all active players for proximity & Radar ping
			for _, player in ipairs(getTargetsFn()) do
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					local playerDist = (hrp.Position - currentPos).Magnitude
					local isHiding = player:GetAttribute("IsHiding") == true

					if playerDist <= killRadius and not isHiding then
						onPlayerCaught(player)
					elseif playerDist <= 60 then
						warningEvent:FireClient(player, {
							Phase = "Proximity",
							Distance = math.floor(playerDist),
						})
					end
				end
			end
		end
	end

	stalker:Destroy()

	for _, player in ipairs(getTargetsFn()) do
		warningEvent:FireClient(player, {
			Phase = "Clear",
			Message = "It's gone... for now.",
		})
	end
end

return StalkerAI

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'ModuleScript', 'WatcherAI', [====[
--!strict
--[[
	WatcherAI.luau
	Second horror entity: "THE WATCHER" (Weeping-Angel / Coil-Head style).
	- Freezes dead in its tracks whenever ANY alive player is looking at it.
	- Glides rapidly toward the nearest unhidden player when nobody is looking.
	- Safe if player is hiding inside a locker.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WatcherAI = {}

local function createWatcherModel(startPos: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "TheWatcher"

	local body = Instance.new("Part")
	body.Name = "Torso"
	body.Size = Vector3.new(2.6, 7.2, 2.2)
	body.Color = Color3.fromRGB(28, 30, 38)
	body.Material = Enum.Material.Slate
	body.Anchored = true
	body.CanCollide = false
	body.CFrame = CFrame.new(startPos)
	body.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(2.4, 2.4, 2.4)
	head.Color = Color3.fromRGB(215, 220, 230)
	head.Material = Enum.Material.SmoothPlastic
	head.Anchored = true
	head.CanCollide = false
	head.CFrame = CFrame.new(startPos + Vector3.new(0, 4.6, 0))
	head.Parent = model

	local glow = Instance.new("PointLight")
	glow.Name = "WatcherGlow"
	glow.Color = Color3.fromRGB(140, 220, 255)
	glow.Range = 20
	glow.Brightness = 2.0
	glow.Parent = head

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 60)
	bb.StudsOffset = Vector3.new(0, 0.2, 0)
	bb.Parent = head

	local face = Instance.new("TextLabel")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundTransparency = 1
	face.Text = "◎   ◎"
	face.TextColor3 = Color3.fromRGB(120, 230, 255)
	face.TextScaled = true
	face.Font = Enum.Font.GothamBlack
	face.Parent = bb

	model.PrimaryPart = body
	model.Parent = Workspace
	return model
end

local function isAnyPlayerLookingAt(watcherPos: Vector3, players: { Player }): boolean
	local threshold = Config.Watcher.LookDotThreshold
	local maxDist = Config.Watcher.MaxLookDistance

	for _, player in ipairs(players) do
		if player:GetAttribute("IsHiding") == true then
			continue
		end
		local char = player.Character
		local head = char and char:FindFirstChild("Head") :: BasePart?
		if head then
			local toWatcher = watcherPos - head.Position
			local dist = toWatcher.Magnitude
			if dist > 0.1 and dist <= maxDist then
				local dot = head.CFrame.LookVector:Dot(toWatcher.Unit)
				if dot >= threshold then
					return true
				end
			end
		end
	end

	return false
end

local function findNearestTarget(watcherPos: Vector3, players: { Player }): (Player?, Vector3?)
	local bestPlayer: Player? = nil
	local bestPos: Vector3? = nil
	local bestDist = math.huge

	for _, player in ipairs(players) do
		if player:GetAttribute("IsHiding") == true then
			continue
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local dist = (hrp.Position - watcherPos).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestPlayer = player
				bestPos = hrp.Position
			end
		end
	end

	return bestPlayer, bestPos
end

--[[
	Spawns The Watcher for the duration of a floor.
	Runs until `isActiveFn()` returns false.
]]
function WatcherAI.RunForFloor(
	floorNumber: number,
	spawnPos: Vector3,
	isActiveFn: () -> boolean,
	getTargetsFn: () -> { Player },
	onPlayerCaught: (player: Player) -> ()
)
	if not isActiveFn() then
		return
	end

	local alertEvent = Remotes.GetEvent("WatcherAlert")
	local watcher = createWatcherModel(spawnPos)
	local body = watcher:FindFirstChild("Torso") :: BasePart
	local head = watcher:FindFirstChild("Head") :: BasePart
	local glow = head:FindFirstChild("WatcherGlow") :: PointLight
	local face = head:FindFirstChildOfClass("BillboardGui"):FindFirstChild("Face") :: TextLabel

	local speed = Config.Watcher.BaseSpeed + (floorNumber - 1) * Config.Watcher.SpeedPerFloor
	local killRadius = Config.Watcher.KillRadius
	local currentPos = spawnPos
	local wasFrozen = false

	for _, p in ipairs(getTargetsFn()) do
		alertEvent:FireClient(p, {
			State = "Spawned",
			Message = "THE WATCHER ENTERED — DON'T LOOK AWAY!",
		})
	end

	while isActiveFn() do
		local dt = RunService.Heartbeat:Wait()
		local targets = getTargetsFn()
		if #targets == 0 then
			break
		end

		local frozen = isAnyPlayerLookingAt(currentPos + Vector3.new(0, 4, 0), targets)
		if frozen ~= wasFrozen then
			wasFrozen = frozen
			glow.Color = if frozen then Color3.fromRGB(110, 210, 255) else Color3.fromRGB(255, 50, 75)
			face.TextColor3 = glow.Color
			if frozen then
				for _, p in ipairs(targets) do
					alertEvent:FireClient(p, { State = "Frozen" })
				end
			end
		end

		if not frozen then
			local targetPlayer, targetPos = findNearestTarget(currentPos, targets)
			if targetPlayer and targetPos then
				local flatTarget = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z)
				local diff = flatTarget - currentPos
				local dist = diff.Magnitude

				if dist <= killRadius then
					onPlayerCaught(targetPlayer)
					-- Brief pause after catching someone so it doesn't instant-wipe stacked players
					task.wait(2.0)
				elseif dist > 0.1 then
					currentPos += diff.Unit * math.min(dist, speed * dt)
					local lookCF = CFrame.lookAt(currentPos, flatTarget)
					body.CFrame = lookCF
					head.CFrame = lookCF * CFrame.new(0, 4.6, 0)
				end
			end
		end
	end

	watcher:Destroy()
end

return WatcherAI

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'ModuleScript', 'ShopManager', [====[
--!strict
--[[
	ShopManager.luau
	Handles Credit Gear purchases, Cosmetic Flashlight Skins, Daily Quest claims,
	and Roblox MarketplaceService monetization (Revive + Gamepasses).
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local ShopManager = {}

local reviveCallback: ((player: Player) -> boolean)? = nil
local skinChangedCallback: ((player: Player) -> ())? = nil

local function findShopItem(itemId: string): Config.ShopItem?
	for _, item in ipairs(Config.ShopItems) do
		if item.Id == itemId then
			return item
		end
	end
	return nil
end

local function findSkin(skinId: string): Config.FlashlightSkin?
	for _, skin in ipairs(Config.FlashlightSkins) do
		if skin.Id == skinId then
			return skin
		end
	end
	return nil
end

function ShopManager.HasDoubleCredits(player: Player): boolean
	local passId = Config.Monetization.DoubleCreditsPassId
	if passId <= 0 then
		return false
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	return ok and owns
end

function ShopManager.HasVipFlashlight(player: Player): boolean
	local passId = Config.Monetization.VipFlashlightPassId
	if passId <= 0 then
		return false
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	return ok and owns
end

function ShopManager.Init(
	onRevivePurchased: (player: Player) -> boolean,
	onSkinChanged: ((player: Player) -> ())?
)
	reviveCallback = onRevivePurchased
	skinChangedCallback = onSkinChanged

	-- Credit Gear Shop
	local buyFn = Remotes.GetFunction("BuyShopItem")
	buyFn.OnServerInvoke = function(player: Player, itemId: any)
		if type(itemId) ~= "string" then
			return { Success = false, Message = "Invalid item." }
		end

		local item = findShopItem(itemId)
		if not item then
			return { Success = false, Message = "Item not found." }
		end

		if DataManager.HasGear(player, item.Id) then
			return { Success = false, Message = "Already owned!" }
		end

		local profile = DataManager.GetProfile(player)
		if profile.Credits < item.Price then
			return { Success = false, Message = "Not enough Credits!" }
		end

		DataManager.AddCredits(player, -item.Price)
		DataManager.GrantGear(player, item.Id)
		if skinChangedCallback then
			skinChangedCallback(player)
		end
		return { Success = true, Message = "Purchased " .. item.Name .. "!" }
	end

	-- Cosmetic Flashlight Skin Purchase / Equip
	local skinFn = Remotes.GetFunction("BuyOrEquipSkin")
	skinFn.OnServerInvoke = function(player: Player, skinId: any)
		if type(skinId) ~= "string" then
			return { Success = false, Message = "Invalid skin." }
		end

		local skin = findSkin(skinId)
		if not skin then
			return { Success = false, Message = "Skin not found." }
		end

		if DataManager.HasSkin(player, skin.Id) then
			DataManager.EquipSkin(player, skin.Id)
			if skinChangedCallback then
				skinChangedCallback(player)
			end
			return { Success = true, Message = "Equipped " .. skin.Name .. "!" }
		end

		local profile = DataManager.GetProfile(player)
		if profile.Credits < skin.Price then
			return { Success = false, Message = "Not enough Credits!" }
		end

		DataManager.AddCredits(player, -skin.Price)
		DataManager.GrantAndEquipSkin(player, skin.Id)
		if skinChangedCallback then
			skinChangedCallback(player)
		end
		return { Success = true, Message = "Unlocked & Equipped " .. skin.Name .. "!" }
	end

	-- Daily Quest Claim
	local claimFn = Remotes.GetFunction("ClaimQuest")
	claimFn.OnServerInvoke = function(player: Player, questId: any)
		if type(questId) ~= "string" then
			return { Success = false, Message = "Invalid quest." }
		end
		local ok, msg = DataManager.ClaimQuest(player, questId)
		return { Success = ok, Message = msg }
	end

	-- Revive button request from client
	local reqRevive = Remotes.GetEvent("RequestRevive")
	reqRevive.OnServerEvent:Connect(function(player: Player)
		local prodId = Config.Monetization.ReviveProductId
		if prodId > 0 then
			MarketplaceService:PromptProductPurchase(player, prodId)
		else
			if reviveCallback then
				reviveCallback(player)
			end
		end
	end)

	-- ProcessReceipt for Developer Products (Revive)
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		if receiptInfo.ProductId == Config.Monetization.ReviveProductId then
			if reviveCallback and reviveCallback(player) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			DataManager.AddCredits(player, 150)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return ShopManager

]====])
upsertScript(getOrCreateFolder(roots.ServerScriptService, 'Server'), 'Script', 'GameManager', [====[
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

]====])
upsertScript(getOrCreateFolder(roots.StarterPlayerScripts, 'Client'), 'ModuleScript', 'SoundManager', [====[
--!strict
--[[
	SoundManager.luau
	Client-side horror SFX player using SoundService.
	Handles one-shot cues (flashlight click, loot pickup, locker clang,
	flicker buzz, Watcher freeze, jumpscare) and looped heartbeat tension.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local SoundManager = {}
local sounds: { [string]: Sound } = {}

local function getOrCreateSound(name: string, looped: boolean?, volume: number?): Sound
	local existing = sounds[name]
	if existing then
		return existing
	end

	local sound = Instance.new("Sound")
	sound.Name = "SFX_" .. name
	sound.SoundId = Config.Sounds[name] or ""
	sound.Looped = looped == true
	sound.Volume = volume or 0.75
	sound.Parent = SoundService
	sounds[name] = sound
	return sound
end

function SoundManager.Play(name: string, volume: number?, playbackSpeed: number?)
	local sound = getOrCreateSound(name, false, volume)
	if sound.SoundId == "" then
		return
	end
	sound.Volume = volume or 0.75
	sound.PlaybackSpeed = playbackSpeed or 1
	pcall(function()
		sound:Play()
	end)
end

function SoundManager.SetLoopPlaying(name: string, shouldPlay: boolean, volume: number?)
	local sound = getOrCreateSound(name, true, volume)
	if sound.SoundId == "" then
		return
	end
	if volume then
		sound.Volume = volume
	end
	pcall(function()
		if shouldPlay and not sound.IsPlaying then
			sound:Play()
		elseif not shouldPlay and sound.IsPlaying then
			sound:Stop()
		end
	end)
end

return SoundManager

]====])
upsertScript(getOrCreateFolder(roots.StarterPlayerScripts, 'Client'), 'LocalScript', 'HorrorClient', [====[
--!strict
--[[
	HorrorClient.client.luau
	Handles client-side horror feel + SFX triggers:
	- Flashlight toggle [F] + click sound
	- Sprint + Stamina system [LeftShift] (respects Kinetic Boots upgrade)
	- Camera shake + Heartbeat / Flicker SFX during Stalker attacks
	- Watcher freeze SFX + Locker hiding FOV & clang SFX
	- Jumpscare FOV punch + scare SFX
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local SoundManager = require(script.Parent:WaitForChild("SoundManager"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local flashlightEvent = Remotes.GetEvent("ToggleFlashlight")
local stalkerWarningEvent = Remotes.GetEvent("StalkerWarning")
local watcherAlertEvent = Remotes.GetEvent("WatcherAlert")
local lockerEvent = Remotes.GetEvent("LockerStateChanged")
local lootEvent = Remotes.GetEvent("LootCollected")
local jumpscareEvent = Remotes.GetEvent("Jumpscare")
local dataSyncEvent = Remotes.GetEvent("PlayerDataSync")

local isSprinting = false
local isHiding = false
local stamina = 100
local maxStamina = 100
local shakeIntensity = 0
local ownedGear: { [string]: boolean } = {}

player:SetAttribute("Stamina", stamina)

dataSyncEvent.OnClientEvent:Connect(function(data)
	if type(data) == "table" and type(data.OwnedGear) == "table" then
		ownedGear = data.OwnedGear
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		flashlightEvent:FireServer()
		SoundManager.Play("FlashlightClick", 0.65, 1.05)
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		isSprinting = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		isSprinting = false
	end
end)

lockerEvent.OnClientEvent:Connect(function(hiding: boolean)
	isHiding = hiding
	SoundManager.Play("LockerToggle", 0.7, if hiding then 0.9 else 1.1)
	local targetFOV = if hiding then 54 else 70
	TweenService:Create(camera, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
		FieldOfView = targetFOV,
	}):Play()
end)

lootEvent.OnClientEvent:Connect(function(payload)
	if type(payload) == "table" and (payload.Value or 0) > 0 then
		SoundManager.Play("LootPickup", 0.65, 1.1)
	end
end)

stalkerWarningEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.Phase == "Flicker" then
		shakeIntensity = math.max(shakeIntensity, 0.35)
		SoundManager.Play("FlickerBuzz", 0.8)
		SoundManager.SetLoopPlaying("Heartbeat", true, 0.55)
	elseif payload.Phase == "Active" then
		shakeIntensity = math.max(shakeIntensity, 0.5)
		SoundManager.Play("StalkerApproach", 0.9)
		SoundManager.SetLoopPlaying("Heartbeat", true, 0.85)
	elseif payload.Phase == "Proximity" and type(payload.Distance) == "number" then
		local closeness = math.clamp(1 - (payload.Distance / 60), 0.1, 1)
		shakeIntensity = math.max(shakeIntensity, closeness * 1.1)
		SoundManager.SetLoopPlaying("Heartbeat", true, 0.4 + closeness * 0.6)
	elseif payload.Phase == "Clear" then
		shakeIntensity = 0
		SoundManager.SetLoopPlaying("Heartbeat", false)
	end
end)

watcherAlertEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.State == "Spawned" then
		shakeIntensity = math.max(shakeIntensity, 0.4)
		SoundManager.Play("WatcherFreeze", 0.85, 0.8)
	elseif payload.State == "Frozen" then
		SoundManager.Play("WatcherFreeze", 0.55, 1.15)
	end
end)

jumpscareEvent.OnClientEvent:Connect(function()
	SoundManager.SetLoopPlaying("Heartbeat", false)
	SoundManager.Play("Jumpscare", 1.0)
	shakeIntensity = 2.4
	camera.FieldOfView = 45
	TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
		FieldOfView = 70,
	}):Play()
end)

RunService.RenderStepped:Connect(function(dt: number)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if hum and not isHiding then
		local hasBoots = ownedGear["SpeedBoots"] == true
		local baseWalk = if hasBoots then 19 else 16
		local sprintWalk = if hasBoots then 27 else 23
		local drainRate = if hasBoots then 20 else 28
		local regenRate = if hasBoots then 24 else 16

		local moving = hum.MoveDirection.Magnitude > 0.1
		if isSprinting and moving and stamina > 1 then
			stamina = math.max(0, stamina - drainRate * dt)
			hum.WalkSpeed = sprintWalk
		else
			stamina = math.min(maxStamina, stamina + regenRate * dt)
			hum.WalkSpeed = baseWalk
		end
		player:SetAttribute("Stamina", math.floor(stamina))
	end

	if shakeIntensity > 0.01 and hum then
		local rx = (math.random() - 0.5) * shakeIntensity
		local ry = (math.random() - 0.5) * shakeIntensity
		local rz = (math.random() - 0.5) * shakeIntensity
		hum.CameraOffset = Vector3.new(rx, ry, rz)
		shakeIntensity = math.max(0, shakeIntensity - dt * 1.6)
	elseif hum and hum.CameraOffset.Magnitude > 0.001 then
		hum.CameraOffset = Vector3.zero
	end
end)

]====])
upsertScript(getOrCreateFolder(roots.StarterPlayerScripts, 'Client'), 'LocalScript', 'HUD', [====[
--!strict
--[[
	HUD.client.luau
	Complete v2 Horror HUD:
	- Top Mission Bar (Floor, Quota progress, Timer)
	- Credits & Best Floor counter + 3-Tab Terminal Modal (UPGRADES | SKINS | QUESTS)
	- Stalker Warning, Watcher Alert, Loot Toasts & Entity Sensor
	- Bottom-left Stamina Bar + Keybind Hints
	- Locker Hiding Overlay + Entity-aware Jumpscare & Instant Revive Overlay
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SoundManager = require(script.Parent:WaitForChild("SoundManager"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local stateEvent = Remotes.GetEvent("StateUpdate")
local dataSyncEvent = Remotes.GetEvent("PlayerDataSync")
local stalkerWarningEvent = Remotes.GetEvent("StalkerWarning")
local watcherAlertEvent = Remotes.GetEvent("WatcherAlert")
local lootEvent = Remotes.GetEvent("LootCollected")
local lockerEvent = Remotes.GetEvent("LockerStateChanged")
local jumpscareEvent = Remotes.GetEvent("Jumpscare")
local openShopEvent = Remotes.GetEvent("OpenShop")
local requestReviveEvent = Remotes.GetEvent("RequestRevive")
local buyShopFn = Remotes.GetFunction("BuyShopItem")
local skinFn = Remotes.GetFunction("BuyOrEquipSkin")
local claimQuestFn = Remotes.GetFunction("ClaimQuest")

local profile = {
	Credits = 0,
	BestFloor = 0,
	OwnedGear = {} :: { [string]: boolean },
	OwnedSkins = { Classic = true } :: { [string]: boolean },
	EquippedSkin = "Classic",
	QuestProgress = {} :: { [string]: number },
	ClaimedQuests = {} :: { [string]: boolean },
}

local gui = Instance.new("ScreenGui")
gui.Name = "NightShiftHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function roundCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

-- 1. TOP MISSION BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(0, 440, 0, 62)
topBar.Position = UDim2.new(0.5, -220, 0, 18)
topBar.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
topBar.BackgroundTransparency = 0.2
topBar.Parent = gui
roundCorner(topBar, 10)

local floorLabel = Instance.new("TextLabel")
floorLabel.Size = UDim2.new(0.28, 0, 1, 0)
floorLabel.BackgroundTransparency = 1
floorLabel.Text = "LOBBY"
floorLabel.TextColor3 = Color3.fromRGB(120, 220, 255)
floorLabel.Font = Enum.Font.GothamBold
floorLabel.TextSize = 18
floorLabel.Parent = topBar

local quotaTitle = Instance.new("TextLabel")
quotaTitle.Size = UDim2.new(0.44, 0, 0.5, 0)
quotaTitle.Position = UDim2.new(0.28, 0, 0.08, 0)
quotaTitle.BackgroundTransparency = 1
quotaTitle.Text = "QUOTA: 0 / 100"
quotaTitle.TextColor3 = Color3.fromRGB(240, 240, 245)
quotaTitle.Font = Enum.Font.GothamBold
quotaTitle.TextSize = 15
quotaTitle.Parent = topBar

local quotaBg = Instance.new("Frame")
quotaBg.Size = UDim2.new(0.42, 0, 0, 10)
quotaBg.Position = UDim2.new(0.29, 0, 0.65, 0)
quotaBg.BackgroundColor3 = Color3.fromRGB(40, 44, 54)
quotaBg.BorderSizePixel = 0
quotaBg.Parent = topBar
roundCorner(quotaBg, 5)

local quotaFill = Instance.new("Frame")
quotaFill.Size = UDim2.new(0, 0, 1, 0)
quotaFill.BackgroundColor3 = Color3.fromRGB(255, 180, 50)
quotaFill.BorderSizePixel = 0
quotaFill.Parent = quotaBg
roundCorner(quotaFill, 5)

local timerLabel = Instance.new("TextLabel")
timerLabel.Size = UDim2.new(0.28, 0, 1, 0)
timerLabel.Position = UDim2.new(0.72, 0, 0, 0)
timerLabel.BackgroundTransparency = 1
timerLabel.Text = "--:--"
timerLabel.TextColor3 = Color3.fromRGB(255, 220, 140)
timerLabel.Font = Enum.Font.GothamBlack
timerLabel.TextSize = 20
timerLabel.Parent = topBar

-- 2. TOP-RIGHT CREDITS & TERMINAL BUTTON
local statsFrame = Instance.new("Frame")
statsFrame.Size = UDim2.new(0, 224, 0, 76)
statsFrame.Position = UDim2.new(1, -242, 0, 18)
statsFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
statsFrame.BackgroundTransparency = 0.2
statsFrame.Parent = gui
roundCorner(statsFrame, 10)

local creditsLabel = Instance.new("TextLabel")
creditsLabel.Size = UDim2.new(1, -16, 0, 28)
creditsLabel.Position = UDim2.new(0, 10, 0, 6)
creditsLabel.BackgroundTransparency = 1
creditsLabel.Text = "CREDITS: 0"
creditsLabel.TextColor3 = Color3.fromRGB(255, 210, 70)
creditsLabel.Font = Enum.Font.GothamBold
creditsLabel.TextSize = 16
creditsLabel.TextXAlignment = Enum.TextXAlignment.Left
creditsLabel.Parent = statsFrame

local bestFloorLabel = Instance.new("TextLabel")
bestFloorLabel.Size = UDim2.new(0.5, 0, 0, 24)
bestFloorLabel.Position = UDim2.new(0, 10, 0, 40)
bestFloorLabel.BackgroundTransparency = 1
bestFloorLabel.Text = "BEST: FL 0"
bestFloorLabel.TextColor3 = Color3.fromRGB(165, 175, 195)
bestFloorLabel.Font = Enum.Font.Gotham
bestFloorLabel.TextSize = 13
bestFloorLabel.TextXAlignment = Enum.TextXAlignment.Left
bestFloorLabel.Parent = statsFrame

local shopBtn = Instance.new("TextButton")
shopBtn.Size = UDim2.new(0, 96, 0, 28)
shopBtn.Position = UDim2.new(1, -106, 0, 38)
shopBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
shopBtn.Text = "SHOP / QUEST"
shopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
shopBtn.Font = Enum.Font.GothamBold
shopBtn.TextSize = 12
shopBtn.Parent = statsFrame
roundCorner(shopBtn, 6)

-- 3. ALERT BANNER
local alertLabel = Instance.new("TextLabel")
alertLabel.Size = UDim2.new(0, 640, 0, 42)
alertLabel.Position = UDim2.new(0.5, -320, 0, 92)
alertLabel.BackgroundTransparency = 1
alertLabel.Text = ""
alertLabel.TextColor3 = Color3.fromRGB(255, 95, 95)
alertLabel.TextStrokeTransparency = 0.4
alertLabel.Font = Enum.Font.GothamBlack
alertLabel.TextSize = 20
alertLabel.Parent = gui

local function showAlert(text: string, color: Color3, duration: number?)
	alertLabel.Text = text
	alertLabel.TextColor3 = color
	if duration and duration > 0 then
		task.delay(duration, function()
			if alertLabel.Text == text then
				alertLabel.Text = ""
			end
		end)
	end
end

-- 4. STAMINA & CONTROLS
local bottomFrame = Instance.new("Frame")
bottomFrame.Size = UDim2.new(0, 290, 0, 56)
bottomFrame.Position = UDim2.new(0, 20, 1, -76)
bottomFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
bottomFrame.BackgroundTransparency = 0.25
bottomFrame.Parent = gui
roundCorner(bottomFrame, 8)

local stamBg = Instance.new("Frame")
stamBg.Size = UDim2.new(1, -24, 0, 12)
stamBg.Position = UDim2.new(0, 12, 0, 12)
stamBg.BackgroundColor3 = Color3.fromRGB(40, 44, 52)
stamBg.BorderSizePixel = 0
stamBg.Parent = bottomFrame
roundCorner(stamBg, 6)

local stamFill = Instance.new("Frame")
stamFill.Size = UDim2.new(1, 0, 1, 0)
stamFill.BackgroundColor3 = Color3.fromRGB(70, 210, 255)
stamFill.BorderSizePixel = 0
stamFill.Parent = stamBg
roundCorner(stamFill, 6)

local controlsHint = Instance.new("TextLabel")
controlsHint.Size = UDim2.new(1, -24, 0, 22)
controlsHint.Position = UDim2.new(0, 12, 0, 28)
controlsHint.BackgroundTransparency = 1
controlsHint.Text = "[F] Light   [Shift] Sprint   [E] Hide / Loot"
controlsHint.TextColor3 = Color3.fromRGB(185, 195, 210)
controlsHint.Font = Enum.Font.Gotham
controlsHint.TextSize = 12
controlsHint.TextXAlignment = Enum.TextXAlignment.Left
controlsHint.Parent = bottomFrame

-- 5. LOCKER OVERLAY
local lockerOverlay = Instance.new("TextLabel")
lockerOverlay.Size = UDim2.new(0, 360, 0, 44)
lockerOverlay.Position = UDim2.new(0.5, -180, 1, -110)
lockerOverlay.BackgroundColor3 = Color3.fromRGB(12, 16, 22)
lockerOverlay.BackgroundTransparency = 0.2
lockerOverlay.Text = "HIDING IN LOCKER — SAFE ([E] TO EXIT)"
lockerOverlay.TextColor3 = Color3.fromRGB(100, 255, 165)
lockerOverlay.Font = Enum.Font.GothamBold
lockerOverlay.TextSize = 14
lockerOverlay.Visible = false
lockerOverlay.Parent = gui
roundCorner(lockerOverlay, 8)

-- 6. 3-TAB TERMINAL MODAL (UPGRADES | SKINS | DAILY QUESTS)
local shopModal = Instance.new("Frame")
shopModal.Size = UDim2.new(0, 520, 0, 420)
shopModal.Position = UDim2.new(0.5, -260, 0.5, -210)
shopModal.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
shopModal.Visible = false
shopModal.Parent = gui
roundCorner(shopModal, 12)

local shopHeader = Instance.new("TextLabel")
shopHeader.Size = UDim2.new(1, -60, 0, 44)
shopHeader.Position = UDim2.new(0, 20, 0, 6)
shopHeader.BackgroundTransparency = 1
shopHeader.Text = "SECTOR 9 — SUPPLY TERMINAL"
shopHeader.TextColor3 = Color3.fromRGB(255, 210, 80)
shopHeader.Font = Enum.Font.GothamBlack
shopHeader.TextSize = 19
shopHeader.TextXAlignment = Enum.TextXAlignment.Left
shopHeader.Parent = shopModal

local closeShopBtn = Instance.new("TextButton")
closeShopBtn.Size = UDim2.new(0, 34, 0, 34)
closeShopBtn.Position = UDim2.new(1, -44, 0, 10)
closeShopBtn.BackgroundColor3 = Color3.fromRGB(185, 50, 60)
closeShopBtn.Text = "X"
closeShopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeShopBtn.Font = Enum.Font.GothamBold
closeShopBtn.TextSize = 15
closeShopBtn.Parent = shopModal
roundCorner(closeShopBtn, 8)

-- Tab Bar
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -32, 0, 34)
tabBar.Position = UDim2.new(0, 16, 0, 52)
tabBar.BackgroundTransparency = 1
tabBar.Parent = shopModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabBar

local tabButtons: { [string]: TextButton } = {}
local tabPages: { [string]: ScrollingFrame } = {}

local function switchTab(tabName: string)
	for name, page in pairs(tabPages) do
		page.Visible = (name == tabName)
	end
	for name, btn in pairs(tabButtons) do
		btn.BackgroundColor3 = if name == tabName
			then Color3.fromRGB(45, 130, 220)
			else Color3.fromRGB(36, 40, 52)
	end
end

for _, tabName in ipairs({ "UPGRADES", "SKINS", "QUESTS" }) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.32, 0, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(36, 40, 52)
	btn.Text = tabName
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Parent = tabBar
	roundCorner(btn, 6)
	tabButtons[tabName] = btn

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, -32, 1, -104)
	page.Position = UDim2.new(0, 16, 0, 94)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 5
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.Parent = shopModal

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.Parent = page

	tabPages[tabName] = page

	btn.MouseButton1Click:Connect(function()
		switchTab(tabName)
	end)
end

-- Populate UPGRADES tab
local shopButtons: { [string]: TextButton } = {}
for _, item in ipairs(Config.ShopItems) do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -6, 0, 78)
	row.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	row.Parent = tabPages["UPGRADES"]
	roundCorner(row, 8)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(0.68, 0, 0, 26)
	nameLbl.Position = UDim2.new(0, 14, 0, 10)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = item.Name
	nameLbl.TextColor3 = Color3.fromRGB(245, 245, 250)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 16
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = row

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(0.68, 0, 0, 34)
	descLbl.Position = UDim2.new(0, 14, 0, 36)
	descLbl.BackgroundTransparency = 1
	descLbl.Text = item.Description
	descLbl.TextColor3 = Color3.fromRGB(175, 185, 200)
	descLbl.Font = Enum.Font.Gotham
	descLbl.TextSize = 12
	descLbl.TextWrapped = true
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.Parent = row

	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.new(0, 104, 0, 40)
	buyBtn.Position = UDim2.new(1, -118, 0.5, -20)
	buyBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
	buyBtn.Text = string.format("%d CR", item.Price)
	buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.TextSize = 14
	buyBtn.Parent = row
	roundCorner(buyBtn, 8)
	shopButtons[item.Id] = buyBtn

	buyBtn.MouseButton1Click:Connect(function()
		local res = buyShopFn:InvokeServer(item.Id)
		if type(res) == "table" then
			showAlert(res.Message or "", if res.Success then Color3.fromRGB(90, 255, 160) else Color3.fromRGB(255, 90, 90), 3)
		end
	end)
end

-- Populate SKINS tab
local skinButtons: { [string]: TextButton } = {}
for _, skin in ipairs(Config.FlashlightSkins) do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -6, 0, 64)
	row.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	row.Parent = tabPages["SKINS"]
	roundCorner(row, 8)

	local swatch = Instance.new("Frame")
	swatch.Size = UDim2.new(0, 34, 0, 34)
	swatch.Position = UDim2.new(0, 14, 0.5, -17)
	swatch.BackgroundColor3 = skin.Color
	swatch.Parent = row
	roundCorner(swatch, 8)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(0.55, 0, 1, 0)
	nameLbl.Position = UDim2.new(0, 60, 0, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = skin.Name
	nameLbl.TextColor3 = Color3.fromRGB(245, 245, 250)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 16
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = row

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0, 110, 0, 38)
	actionBtn.Position = UDim2.new(1, -124, 0.5, -19)
	actionBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
	actionBtn.Text = if skin.Price == 0 then "EQUIP" else string.format("%d CR", skin.Price)
	actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextSize = 14
	actionBtn.Parent = row
	roundCorner(actionBtn, 8)
	skinButtons[skin.Id] = actionBtn

	actionBtn.MouseButton1Click:Connect(function()
		local res = skinFn:InvokeServer(skin.Id)
		if type(res) == "table" then
			showAlert(res.Message or "", if res.Success then Color3.fromRGB(90, 255, 160) else Color3.fromRGB(255, 90, 90), 3)
		end
	end)
end

-- Populate DAILY QUESTS tab
local questRows: { [string]: { Progress: TextLabel, Button: TextButton } } = {}
for _, q in ipairs(Config.DailyQuests) do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -6, 0, 74)
	row.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	row.Parent = tabPages["QUESTS"]
	roundCorner(row, 8)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(0.65, 0, 0, 28)
	titleLbl.Position = UDim2.new(0, 14, 0, 10)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = q.Title
	titleLbl.TextColor3 = Color3.fromRGB(245, 245, 250)
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 15
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Parent = row

	local progLbl = Instance.new("TextLabel")
	progLbl.Size = UDim2.new(0.65, 0, 0, 24)
	progLbl.Position = UDim2.new(0, 14, 0, 40)
	progLbl.BackgroundTransparency = 1
	progLbl.Text = string.format("Progress: 0 / %d   •   Reward: +%d CR", q.Goal, q.Reward)
	progLbl.TextColor3 = Color3.fromRGB(175, 190, 210)
	progLbl.Font = Enum.Font.Gotham
	progLbl.TextSize = 12
	progLbl.TextXAlignment = Enum.TextXAlignment.Left
	progLbl.Parent = row

	local claimBtn = Instance.new("TextButton")
	claimBtn.Size = UDim2.new(0, 110, 0, 38)
	claimBtn.Position = UDim2.new(1, -124, 0.5, -19)
	claimBtn.BackgroundColor3 = Color3.fromRGB(60, 66, 80)
	claimBtn.Text = "IN PROGRESS"
	claimBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
	claimBtn.Font = Enum.Font.GothamBold
	claimBtn.TextSize = 12
	claimBtn.Parent = row
	roundCorner(claimBtn, 8)

	questRows[q.Id] = { Progress = progLbl, Button = claimBtn }

	claimBtn.MouseButton1Click:Connect(function()
		local res = claimQuestFn:InvokeServer(q.Id)
		if type(res) == "table" then
			if res.Success then
				SoundManager.Play("QuestClaim", 0.8)
			end
			showAlert(res.Message or "", if res.Success then Color3.fromRGB(100, 255, 170) else Color3.fromRGB(255, 130, 90), 3)
		end
	end)
end

switchTab("UPGRADES")

local function refreshTerminalUI()
	for _, item in ipairs(Config.ShopItems) do
		local btn = shopButtons[item.Id]
		if btn then
			if profile.OwnedGear[item.Id] then
				btn.Text = "OWNED"
				btn.BackgroundColor3 = Color3.fromRGB(50, 145, 95)
			else
				btn.Text = string.format("%d CR", item.Price)
				btn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
			end
		end
	end

	for _, skin in ipairs(Config.FlashlightSkins) do
		local btn = skinButtons[skin.Id]
		if btn then
			if profile.EquippedSkin == skin.Id then
				btn.Text = "EQUIPPED"
				btn.BackgroundColor3 = Color3.fromRGB(50, 165, 105)
			elseif profile.OwnedSkins[skin.Id] then
				btn.Text = "EQUIP"
				btn.BackgroundColor3 = Color3.fromRGB(80, 115, 175)
			else
				btn.Text = string.format("%d CR", skin.Price)
				btn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
			end
		end
	end

	for _, q in ipairs(Config.DailyQuests) do
		local ui = questRows[q.Id]
		if ui then
			local cur = math.min(q.Goal, profile.QuestProgress[q.Id] or 0)
			ui.Progress.Text = string.format("Progress: %d / %d   •   Reward: +%d CR", cur, q.Goal, q.Reward)
			if profile.ClaimedQuests[q.Id] then
				ui.Button.Text = "CLAIMED"
				ui.Button.BackgroundColor3 = Color3.fromRGB(45, 130, 85)
			elseif cur >= q.Goal then
				ui.Button.Text = "CLAIM!"
				ui.Button.BackgroundColor3 = Color3.fromRGB(235, 170, 35)
			else
				ui.Button.Text = "IN PROGRESS"
				ui.Button.BackgroundColor3 = Color3.fromRGB(60, 66, 80)
			end
		end
	end
end

shopBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = not shopModal.Visible
end)
closeShopBtn.MouseButton1Click:Connect(function()
	shopModal.Visible = false
end)
openShopEvent.OnClientEvent:Connect(function()
	shopModal.Visible = true
end)

-- 7. JUMPSCARE & REVIVE OVERLAY
local jumpscareFrame = Instance.new("Frame")
jumpscareFrame.Size = UDim2.fromScale(1, 1)
jumpscareFrame.BackgroundColor3 = Color3.fromRGB(140, 10, 20)
jumpscareFrame.BackgroundTransparency = 1
jumpscareFrame.Visible = false
jumpscareFrame.ZIndex = 20
jumpscareFrame.Parent = gui

local scareEyes = Instance.new("TextLabel")
scareEyes.Size = UDim2.new(1, 0, 0, 160)
scareEyes.Position = UDim2.new(0, 0, 0.25, 0)
scareEyes.BackgroundTransparency = 1
scareEyes.Text = "◉     ◉"
scareEyes.TextColor3 = Color3.fromRGB(255, 255, 255)
scareEyes.Font = Enum.Font.GothamBlack
scareEyes.TextScaled = true
scareEyes.ZIndex = 21
scareEyes.Parent = jumpscareFrame

local deathCard = Instance.new("Frame")
deathCard.Size = UDim2.new(0, 380, 0, 200)
deathCard.Position = UDim2.new(0.5, -190, 0.5, -60)
deathCard.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
deathCard.Visible = false
deathCard.ZIndex = 22
deathCard.Parent = jumpscareFrame
roundCorner(deathCard, 12)

local deathTitle = Instance.new("TextLabel")
deathTitle.Size = UDim2.new(1, 0, 0, 48)
deathTitle.Position = UDim2.new(0, 0, 0, 16)
deathTitle.BackgroundTransparency = 1
deathTitle.Text = "CAUGHT BY THE STALKER"
deathTitle.TextColor3 = Color3.fromRGB(255, 70, 85)
deathTitle.Font = Enum.Font.GothamBlack
deathTitle.TextSize = 21
deathTitle.ZIndex = 23
deathTitle.Parent = deathCard

local reviveBtn = Instance.new("TextButton")
reviveBtn.Size = UDim2.new(0.8, 0, 0, 46)
reviveBtn.Position = UDim2.new(0.1, 0, 0, 78)
reviveBtn.BackgroundColor3 = Color3.fromRGB(45, 200, 115)
reviveBtn.Text = "INSTANT REVIVE"
reviveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
reviveBtn.Font = Enum.Font.GothamBlack
reviveBtn.TextSize = 18
reviveBtn.ZIndex = 23
reviveBtn.Parent = deathCard
roundCorner(reviveBtn, 8)

local dismissDeathBtn = Instance.new("TextButton")
dismissDeathBtn.Size = UDim2.new(0.8, 0, 0, 36)
dismissDeathBtn.Position = UDim2.new(0.1, 0, 0, 138)
dismissDeathBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 72)
dismissDeathBtn.Text = "Return to Lobby"
dismissDeathBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
dismissDeathBtn.Font = Enum.Font.GothamBold
dismissDeathBtn.TextSize = 14
dismissDeathBtn.ZIndex = 23
dismissDeathBtn.Parent = deathCard
roundCorner(dismissDeathBtn, 8)

reviveBtn.MouseButton1Click:Connect(function()
	requestReviveEvent:FireServer()
	jumpscareFrame.Visible = false
	deathCard.Visible = false
end)
dismissDeathBtn.MouseButton1Click:Connect(function()
	jumpscareFrame.Visible = false
	deathCard.Visible = false
end)

-- Event Listeners
dataSyncEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then
		return
	end
	profile.Credits = data.Credits or 0
	profile.BestFloor = data.BestFloor or 0
	profile.OwnedGear = data.OwnedGear or {}
	profile.OwnedSkins = data.OwnedSkins or { Classic = true }
	profile.EquippedSkin = data.EquippedSkin or "Classic"
	profile.QuestProgress = data.QuestProgress or {}
	profile.ClaimedQuests = data.ClaimedQuests or {}

	creditsLabel.Text = "CREDITS: " .. tostring(profile.Credits)
	bestFloorLabel.Text = "BEST: FL " .. tostring(profile.BestFloor)
	refreshTerminalUI()
end)

stateEvent.OnClientEvent:Connect(function(state)
	if type(state) ~= "table" then
		return
	end
	if state.Phase == "Lobby" or state.Phase == "Intermission" then
		floorLabel.Text = "LOBBY"
		quotaTitle.Text = "STEP ON GREEN PAD"
		quotaFill.Size = UDim2.new(0, 0, 1, 0)
		timerLabel.Text = "--:--"
		shopBtn.Visible = true
	else
		floorLabel.Text = "FLOOR " .. tostring(state.Floor or 1)
		local q = state.Quota or 0
		local target = math.max(1, state.TargetQuota or 100)
		quotaTitle.Text = string.format("QUOTA: %d / %d", q, target)
		local ratio = math.clamp(q / target, 0, 1)
		quotaFill.Size = UDim2.new(ratio, 0, 1, 0)
		quotaFill.BackgroundColor3 = if state.QuotaMet then Color3.fromRGB(55, 240, 130) else Color3.fromRGB(255, 180, 50)

		local secs = state.TimeRemaining or 0
		timerLabel.Text = string.format("%02d:%02d", math.floor(secs / 60), secs % 60)
		shopBtn.Visible = false
		shopModal.Visible = false
	end

	if type(state.StatusText) == "string" and state.StatusText ~= "" then
		showAlert(state.StatusText, Color3.fromRGB(130, 235, 255), 4)
	end
end)

stalkerWarningEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.Phase == "Flicker" then
		showAlert("⚠ " .. (payload.Message or "HIDE IN A LOCKER!"), Color3.fromRGB(255, 75, 75), 4)
	elseif payload.Phase == "Active" then
		showAlert("☠ " .. (payload.Message or "THE STALKER IS HERE!"), Color3.fromRGB(255, 40, 60), 4)
	elseif payload.Phase == "Proximity" and profile.OwnedGear["MotionRadar"] then
		showAlert(string.format("📡 ENTITY SENSOR: %d STUDS AWAY", payload.Distance or 0), Color3.fromRGB(255, 190, 55), 1.5)
	elseif payload.Phase == "Clear" then
		showAlert(payload.Message or "Corridor clear.", Color3.fromRGB(130, 245, 175), 3)
	end
end)

watcherAlertEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.State == "Spawned" then
		showAlert("👁 " .. (payload.Message or "THE WATCHER ENTERED — DON'T LOOK AWAY!"), Color3.fromRGB(120, 225, 255), 4.5)
	end
end)

lootEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	if (payload.Value or 0) > 0 then
		showAlert(
			string.format("+%d Quota  |  %s  (+%d Credits)", payload.Value, payload.Name, payload.Credits or 0),
			Color3.fromRGB(110, 255, 180),
			2.8
		)
	else
		showAlert(payload.Name or "Meet Quota First!", Color3.fromRGB(255, 120, 80), 2.5)
	end
end)

lockerEvent.OnClientEvent:Connect(function(hiding: boolean)
	lockerOverlay.Visible = hiding
end)

jumpscareEvent.OnClientEvent:Connect(function(payload)
	local entity = if type(payload) == "table" and type(payload.Entity) == "string" then payload.Entity else "THE STALKER"
	deathTitle.Text = "CAUGHT BY " .. entity
	scareEyes.Text = if entity == "THE WATCHER" then "◎     ◎" else "◉     ◉"
	jumpscareFrame.BackgroundColor3 = if entity == "THE WATCHER"
		then Color3.fromRGB(25, 65, 115)
		else Color3.fromRGB(140, 10, 20)

	jumpscareFrame.Visible = true
	jumpscareFrame.BackgroundTransparency = 0.05
	scareEyes.Visible = true
	deathCard.Visible = false

	TweenService:Create(jumpscareFrame, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {
		BackgroundTransparency = 0.35,
	}):Play()

	task.delay(1.2, function()
		scareEyes.Visible = false
		deathCard.Visible = true
	end)
end)

RunService.RenderStepped:Connect(function()
	local stam = (player:GetAttribute("Stamina") :: number?) or 100
	stamFill.Size = UDim2.new(math.clamp(stam / 100, 0, 1), 0, 1, 0)
	stamFill.BackgroundColor3 = if stam < 25 then Color3.fromRGB(255, 90, 75) else Color3.fromRGB(70, 210, 255)
end)

]====])
print('✅ NIGHT SHIFT: SECTOR 9 (v2) başarıyla kuruldu! Şimdi Play (F5) tuşuna basabilirsin.')