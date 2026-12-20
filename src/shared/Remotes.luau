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
