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
