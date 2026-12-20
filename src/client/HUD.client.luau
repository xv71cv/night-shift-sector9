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
