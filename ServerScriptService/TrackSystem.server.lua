-- TrackSystem.server.lua
-- ExciteBike Arcade Track - Big ramps, mud, walls

-- Track config
local TrackConfig = {
	TrackLength = 5000,
	TrackWidth = 50,
	LaneCount = 4,
	LaneWidth = 12,
}

-- Create the main track
local function createTrack()
	local track = Instance.new("Model")
	track.Name = "ExciteTrack"

	-- Ground segments
	local segmentLength = 500
	local numSegments = math.ceil(TrackConfig.TrackLength / segmentLength)

	for i = 1, numSegments do
		local segmentStart = (i - 1) * segmentLength
		local segmentSize = math.min(segmentLength, TrackConfig.TrackLength - segmentStart)

		local ground = Instance.new("Part")
		ground.Name = "Ground_" .. i
		ground.Size = Vector3.new(segmentSize, 3, TrackConfig.TrackWidth)
		ground.Position = Vector3.new(segmentStart + segmentSize / 2, -1.5, 0)
		ground.Color = Color3.fromRGB(50, 50, 55)
		ground.Material = Enum.Material.Asphalt
		ground.Anchored = true
		ground.CanCollide = true
		ground.Parent = track
	end

	-- Lane dividers (subtle)
	for i = 1, TrackConfig.LaneCount - 1 do
		local zPos = -TrackConfig.TrackWidth/2 + (i * TrackConfig.LaneWidth)
		local divider = Instance.new("Part")
		divider.Name = "Divider_" .. i
		divider.Size = Vector3.new(TrackConfig.TrackLength, 0.05, 0.3)
		divider.Position = Vector3.new(TrackConfig.TrackLength / 2, 0.03, zPos)
		divider.Color = Color3.fromRGB(200, 200, 200)
		divider.Material = Enum.Material.Neon
		divider.Transparency = 0.5
		divider.Anchored = true
		divider.CanCollide = false
		divider.Parent = track
	end

	-- Side barriers (realistic concrete walls)
	for _, side in ipairs({{z = -1, name = "Left"}, {z = 1, name = "Right"}}) do
		local wallZ = side.z * (TrackConfig.TrackWidth/2 + 2)

		local wall = Instance.new("Part")
		wall.Name = side.name .. "Barrier"
		wall.Size = Vector3.new(TrackConfig.TrackLength, 4, 3)
		wall.Position = Vector3.new(TrackConfig.TrackLength / 2, 2, wallZ)
		wall.Color = Color3.fromRGB(70, 70, 75)
		wall.Material = Enum.Material.Concrete
		wall.Anchored = true
		wall.CanCollide = true
		wall.Parent = track

		-- Red stripe on top
		local stripe = Instance.new("Part")
		stripe.Name = side.name .. "Stripe"
		stripe.Size = Vector3.new(TrackConfig.TrackLength, 0.5, 3.1)
		stripe.Position = Vector3.new(TrackConfig.TrackLength / 2, 4.25, wallZ)
		stripe.Color = Color3.fromRGB(180, 30, 30)
		stripe.Material = Enum.Material.SmoothPlastic
		stripe.Anchored = true
		stripe.CanCollide = false
		stripe.Parent = track
	end

	-- Start/Finish lines
	local startLine = Instance.new("Part")
	startLine.Name = "StartLine"
	startLine.Size = Vector3.new(4, 0.1, TrackConfig.TrackWidth)
	startLine.Position = Vector3.new(20, 0.05, 0)
	startLine.Color = Color3.fromRGB(255, 255, 255)
	startLine.Material = Enum.Material.Neon
	startLine.Anchored = true
	startLine.CanCollide = false
	startLine.Parent = track

	local finishLine = Instance.new("Part")
	finishLine.Name = "FinishLine"
	finishLine.Size = Vector3.new(4, 0.1, TrackConfig.TrackWidth)
	finishLine.Position = Vector3.new(TrackConfig.TrackLength - 20, 0.05, 0)
	finishLine.Color = Color3.fromRGB(50, 255, 50)
	finishLine.Material = Enum.Material.Neon
	finishLine.Anchored = true
	finishLine.CanCollide = false
	finishLine.Parent = track

	track.Parent = workspace
	return track
end

--==================================
-- MUD PATCH - Brown, causes drag (NO collision stop)
--==================================
local function createMudPatch(position, size)
	local mudModel = Instance.new("Model")
	mudModel.Name = "MudPatch"

	-- Main mud surface (slightly below ground so bike rides over it)
	local mud = Instance.new("Part")
	mud.Name = "MudSurface"
	mud.Size = Vector3.new(size.X, 0.3, size.Z)
	mud.Position = position
	mud.Color = Color3.fromRGB(90, 55, 25)
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = false -- NO COLLISION - only detected by raycast
	mud.Transparency = 0
	mud.Parent = mudModel

	-- Mud border for visibility
	local border = Instance.new("Part")
	border.Name = "MudBorder"
	border.Size = Vector3.new(size.X + 1, 0.15, size.Z + 1)
	border.Position = position - Vector3.new(0, 0.1, 0)
	border.Color = Color3.fromRGB(60, 35, 15)
	border.Material = Enum.Material.Slate
	border.Anchored = true
	border.CanCollide = false
	border.Transparency = 0
	border.Parent = mudModel

	-- Splatter details
	for i = 1, 4 do
		local splat = Instance.new("Part")
		splat.Name = "Splat_" .. i
		splat.Shape = Enum.PartType.Cylinder
		splat.Size = Vector3.new(0.1, math.random(2, 4), math.random(2, 4))
		splat.Position = position + Vector3.new(
			math.random(-size.X/3, size.X/3),
			0.1,
			math.random(-size.Z/3, size.Z/3)
		)
		splat.Orientation = Vector3.new(0, 0, 90)
		splat.Color = Color3.fromRGB(70 + math.random(0, 30), 40 + math.random(0, 20), 15)
		splat.Material = Enum.Material.Mud
		splat.Anchored = true
		splat.CanCollide = false
		splat.Parent = mudModel
	end

	mud:SetAttribute("IsMud", true)
	mudModel.PrimaryPart = mud

	return mudModel
end

--==================================
-- RAMP/SLIDE - Big, 40-60 degree angle like ExciteBike
--==================================
local function createRamp(position, rampType)
	local rampModel = Instance.new("Model")
	rampModel.Name = "Ramp_" .. rampType

	-- Ramp configurations (ExciteBike style - BIG ramps)
	local configs = {
		small = {
			length = 12,
			height = 5,
			width = 10,
			jumpForce = 25,
			color = Color3.fromRGB(40, 180, 40),
		},
		medium = {
			length = 16,
			height = 8,
			width = 10,
			jumpForce = 35,
			color = Color3.fromRGB(50, 200, 50),
		},
		large = {
			length = 22,
			height = 12,
			width = 11,
			jumpForce = 45,
			color = Color3.fromRGB(60, 220, 60),
		},
	}

	local config = configs[rampType] or configs.medium

	-- Calculate angle (should be 40-55 degrees)
	local angle = math.deg(math.atan(config.height / config.length))

	-- Main ramp surface using WedgePart
	local ramp = Instance.new("WedgePart")
	ramp.Name = "RampSurface"
	ramp.Size = Vector3.new(config.width, config.height, config.length)
	ramp.Color = config.color
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Anchored = true
	ramp.CanCollide = true
	-- Rotate to face +X direction (bike travels +X)
	ramp.CFrame = CFrame.new(position + Vector3.new(config.length/2, config.height/2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	ramp.Parent = rampModel

	-- Ramp base/support
	local base = Instance.new("Part")
	base.Name = "RampBase"
	base.Size = Vector3.new(config.length, 0.5, config.width)
	base.Position = position + Vector3.new(config.length/2, 0.25, 0)
	base.Color = Color3.fromRGB(80, 80, 85)
	base.Material = Enum.Material.Concrete
	base.Anchored = true
	base.CanCollide = true
	base.Parent = rampModel

	-- Side rails (like ExciteBike)
	for _, side in ipairs({-1, 1}) do
		local rail = Instance.new("Part")
		rail.Name = "Rail"
		rail.Size = Vector3.new(config.length + 2, 1, 0.5)
		rail.Color = Color3.fromRGB(255, 220, 50)
		rail.Material = Enum.Material.Metal
		rail.Anchored = true
		rail.CanCollide = false
		rail.CFrame = CFrame.new(
			position + Vector3.new(config.length/2, config.height/2 + 0.5, side * (config.width/2 + 0.3))
		) * CFrame.Angles(0, 0, math.rad(-angle))
		rail.Parent = rampModel
	end

	-- Arrow indicators on ramp
	local arrow = Instance.new("Part")
	arrow.Name = "Arrow"
	arrow.Size = Vector3.new(3, 0.1, 2)
	arrow.Color = Color3.fromRGB(255, 255, 255)
	arrow.Material = Enum.Material.Neon
	arrow.Transparency = 0.3
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CFrame = CFrame.new(position + Vector3.new(config.length/3, config.height/3 + 0.1, 0)) * CFrame.Angles(math.rad(-angle), math.rad(90), 0)
	arrow.Parent = rampModel

	-- Set attributes
	ramp:SetAttribute("IsRamp", true)
	ramp:SetAttribute("JumpForce", config.jumpForce)
	ramp:SetAttribute("RampAngle", angle)

	rampModel.PrimaryPart = ramp

	return rampModel
end

--==================================
-- WALL BLOCK - Red barrier, full stop
--==================================
local function createWallBlock(position, size)
	local wallModel = Instance.new("Model")
	wallModel.Name = "WallBlock"

	-- Main wall structure
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Size = size
	wall.Position = position
	wall.Color = Color3.fromRGB(180, 35, 35)
	wall.Material = Enum.Material.Brick
	wall.Anchored = true
	wall.CanCollide = true
	wall.Parent = wallModel

	-- Concrete base
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(size.X + 1, 0.5, size.Z + 1)
	base.Position = position - Vector3.new(0, size.Y/2 - 0.25, 0)
	base.Color = Color3.fromRGB(60, 60, 65)
	base.Material = Enum.Material.Concrete
	base.Anchored = true
	base.CanCollide = true
	base.Parent = wallModel

	-- Warning stripes (yellow/black pattern)
	local stripes = Instance.new("Part")
	stripes.Name = "WarningStripes"
	stripes.Size = Vector3.new(size.X + 0.2, size.Y * 0.3, size.Z + 0.2)
	stripes.Position = position + Vector3.new(0, size.Y * 0.35, 0)
	stripes.Color = Color3.fromRGB(255, 200, 0)
	stripes.Material = Enum.Material.Neon
	stripes.Transparency = 0.2
	stripes.Anchored = true
	stripes.CanCollide = false
	stripes.Parent = wallModel

	-- Top warning light
	local light = Instance.new("Part")
	light.Name = "WarningLight"
	light.Shape = Enum.PartType.Ball
	light.Size = Vector3.new(1.5, 1.5, 1.5)
	light.Position = position + Vector3.new(0, size.Y/2 + 1, 0)
	light.Color = Color3.fromRGB(255, 50, 0)
	light.Material = Enum.Material.Neon
	light.Anchored = true
	light.CanCollide = false
	light.Parent = wallModel

	-- Point light for glow effect
	local pointLight = Instance.new("PointLight")
	pointLight.Color = Color3.fromRGB(255, 50, 0)
	pointLight.Brightness = 2
	pointLight.Range = 12
	pointLight.Parent = light

	wall:SetAttribute("IsWall", true)
	wallModel.PrimaryPart = wall

	return wallModel
end

--==================================
-- POPULATE TRACK
--==================================
local function populateTrack(track)
	local obstaclesFolder = Instance.new("Folder")
	obstaclesFolder.Name = "Obstacles"
	obstaclesFolder.Parent = track

	local function getLaneZ(lane)
		return -TrackConfig.TrackWidth/2 + (lane - 0.5) * TrackConfig.LaneWidth
	end

	-- RAMPS (Various sizes, well spaced)
	local rampPositions = {
		-- Early section
		{x = 150, lane = 2, type = "small"},
		{x = 350, lane = 3, type = "small"},
		{x = 550, lane = 1, type = "medium"},
		{x = 800, lane = 4, type = "small"},

		-- Mid section
		{x = 1100, lane = 2, type = "medium"},
		{x = 1400, lane = 3, type = "large"},
		{x = 1700, lane = 1, type = "small"},
		{x = 2000, lane = 4, type = "medium"},
		{x = 2300, lane = 2, type = "small"},

		-- Later section
		{x = 2700, lane = 3, type = "large"},
		{x = 3000, lane = 1, type = "medium"},
		{x = 3400, lane = 4, type = "small"},
		{x = 3700, lane = 2, type = "medium"},
		{x = 4000, lane = 3, type = "large"},
		{x = 4400, lane = 1, type = "small"},
		{x = 4700, lane = 4, type = "medium"},
	}

	for _, pos in ipairs(rampPositions) do
		local ramp = createRamp(
			Vector3.new(pos.x, 0, getLaneZ(pos.lane)),
			pos.type
		)
		ramp.Parent = obstaclesFolder
	end

	-- MUD PATCHES (Spread out)
	local mudPositions = {
		{x = 250, lane = 1},
		{x = 500, lane = 4},
		{x = 900, lane = 2},
		{x = 1250, lane = 3},
		{x = 1600, lane = 1},
		{x = 1900, lane = 4},
		{x = 2500, lane = 2},
		{x = 2900, lane = 3},
		{x = 3300, lane = 1},
		{x = 3600, lane = 4},
		{x = 4100, lane = 2},
		{x = 4500, lane = 3},
	}

	for _, pos in ipairs(mudPositions) do
		local mud = createMudPatch(
			Vector3.new(pos.x, 0.15, getLaneZ(pos.lane)),
			Vector3.new(18, 0.3, 9)
		)
		mud.Parent = obstaclesFolder
	end

	-- WALL BLOCKS (Strategic placement)
	local wallPositions = {
		{x = 450, lane = 2},
		{x = 750, lane = 3},
		{x = 1050, lane = 1},
		{x = 1500, lane = 4},
		{x = 1850, lane = 2},
		{x = 2200, lane = 3},
		{x = 2600, lane = 1},
		{x = 3100, lane = 4},
		{x = 3500, lane = 2},
		{x = 3900, lane = 3},
		{x = 4300, lane = 1},
		{x = 4600, lane = 4},
	}

	for _, pos in ipairs(wallPositions) do
		local wall = createWallBlock(
			Vector3.new(pos.x, 2, getLaneZ(pos.lane)),
			Vector3.new(4, 4, 8)
		)
		wall.Parent = obstaclesFolder
	end

	print("=== EXCITEBIKE TRACK READY ===")
	print("Track: " .. TrackConfig.TrackLength .. " studs")
	print("Ramps: " .. #rampPositions .. " (green - JUMP!)")
	print("Mud: " .. #mudPositions .. " (brown - drag)")
	print("Walls: " .. #wallPositions .. " (red - STOP)")
end

-- Initialize
local track = createTrack()
populateTrack(track)

print("TrackSystem initialized!")
