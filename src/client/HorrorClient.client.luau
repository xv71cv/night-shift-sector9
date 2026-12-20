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
