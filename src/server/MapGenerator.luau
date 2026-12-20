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
