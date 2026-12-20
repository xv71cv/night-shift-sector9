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
