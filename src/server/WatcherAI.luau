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
