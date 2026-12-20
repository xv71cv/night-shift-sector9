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
