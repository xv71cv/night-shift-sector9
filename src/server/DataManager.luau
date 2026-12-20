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
