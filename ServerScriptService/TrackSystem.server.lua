-- TrackSystem.server.lua
-- ExciteBike Arcade - Smooth rideable ramps!

local TrackConfig = {
	TrackLength = 5000,
	TrackWidth = 50,
	LaneCount = 4,
	LaneWidth = 12,
}

local function createTrack()
	local track = Instance.new("Model")
	track.Name = "ExciteTrack"

	-- Ground
	for i = 1, 10 do
		local ground = Instance.new("Part")
		ground.Name = "Ground_" .. i
		ground.Size = Vector3.new(500, 3, TrackConfig.TrackWidth)
		ground.Position = Vector3.new((i - 1) * 500 + 250, -1.5, 0)
		ground.Color = Color3.fromRGB(45, 45, 50)
		ground.Material = Enum.Material.Asphalt
		ground.Anchored = true
		ground.CanCollide = true
		ground.Parent = track
	end

	-- COMPLETE BOUNDARY - All 4 sides
	-- Left and Right walls
	for _, side in ipairs({-1, 1}) do
		local sideWall = Instance.new("Part")
		sideWall.Name = "SideWall"
		sideWall.Size = Vector3.new(TrackConfig.TrackLength + 100, 10, 3)
		sideWall.Position = Vector3.new(TrackConfig.TrackLength/2, 5, side * (TrackConfig.TrackWidth/2 + 1.5))
		sideWall.Color = Color3.fromRGB(120, 60, 60)
		sideWall.Material = Enum.Material.Brick
		sideWall.Anchored = true
		sideWall.CanCollide = true
		sideWall.Parent = track
	end

	-- Back wall (behind start)
	local backWall = Instance.new("Part")
	backWall.Name = "BackWall"
	backWall.Size = Vector3.new(3, 10, TrackConfig.TrackWidth + 10)
	backWall.Position = Vector3.new(-10, 5, 0)
	backWall.Color = Color3.fromRGB(120, 60, 60)
	backWall.Material = Enum.Material.Brick
	backWall.Anchored = true
	backWall.CanCollide = true
	backWall.Parent = track

	-- Front wall (after finish)
	local frontWall = Instance.new("Part")
	frontWall.Name = "FrontWall"
	frontWall.Size = Vector3.new(3, 10, TrackConfig.TrackWidth + 10)
	frontWall.Position = Vector3.new(TrackConfig.TrackLength + 10, 5, 0)
	frontWall.Color = Color3.fromRGB(120, 60, 60)
	frontWall.Material = Enum.Material.Brick
	frontWall.Anchored = true
	frontWall.CanCollide = true
	frontWall.Parent = track

	-- Start/Finish
	local startLine = Instance.new("Part")
	startLine.Size = Vector3.new(5, 0.1, TrackConfig.TrackWidth)
	startLine.Position = Vector3.new(25, 0.05, 0)
	startLine.Color = Color3.fromRGB(255, 255, 255)
	startLine.Material = Enum.Material.Neon
	startLine.Anchored = true
	startLine.CanCollide = false
	startLine.Parent = track

	local finishLine = Instance.new("Part")
	finishLine.Size = Vector3.new(5, 0.1, TrackConfig.TrackWidth)
	finishLine.Position = Vector3.new(TrackConfig.TrackLength - 25, 0.05, 0)
	finishLine.Color = Color3.fromRGB(0, 255, 0)
	finishLine.Material = Enum.Material.Neon
	finishLine.Anchored = true
	finishLine.CanCollide = false
	finishLine.Parent = track

	track.Parent = workspace
	return track
end

--==================================
-- RAMP - No collision, bike smoothly rides over via code
--==================================
local function createRamp(position, rampSize)
	local rampModel = Instance.new("Model")
	rampModel.Name = "Ramp"

	local sizes = {
		small = {length = 30, height = 5, width = 10},
		medium = {length = 45, height = 8, width = 10},
		large = {length = 60, height = 12, width = 11},
	}

	local config = sizes[rampSize] or sizes.medium
	local angle = math.atan2(config.height, config.length)
	local slopeLen = math.sqrt(config.length^2 + config.height^2)

	-- UP RAMP - NO COLLISION, raycast only
	local rampPart = Instance.new("Part")
	rampPart.Name = "RampSurface"
	rampPart.Size = Vector3.new(slopeLen, 0.5, config.width)
	rampPart.Color = Color3.fromRGB(50, 200, 50)
	rampPart.Material = Enum.Material.SmoothPlastic
	rampPart.Anchored = true
	rampPart.CanCollide = false
	rampPart.CFrame = CFrame.new(
		position.X + config.length/2,
		position.Y + config.height/2,
		position.Z
	) * CFrame.Angles(0, 0, angle)
	rampPart.Parent = rampModel

	-- TOP PLATFORM - NO COLLISION
	local topPlatform = Instance.new("Part")
	topPlatform.Name = "TopPlatform"
	topPlatform.Size = Vector3.new(8, 0.5, config.width)
	topPlatform.Color = Color3.fromRGB(60, 220, 60)
	topPlatform.Material = Enum.Material.SmoothPlastic
	topPlatform.Anchored = true
	topPlatform.CanCollide = false
	topPlatform.Position = Vector3.new(
		position.X + config.length + 4,
		position.Y + config.height,
		position.Z
	)
	topPlatform.Parent = rampModel

	-- DOWN RAMP - NO COLLISION
	local backLen = config.length * 0.5
	local backSlopeLen = math.sqrt(backLen^2 + config.height^2)
	local backAngle = math.atan2(config.height, backLen)

	local backPart = Instance.new("Part")
	backPart.Name = "BackSlope"
	backPart.Size = Vector3.new(backSlopeLen, 0.5, config.width)
	backPart.Color = Color3.fromRGB(40, 180, 40)
	backPart.Material = Enum.Material.SmoothPlastic
	backPart.Anchored = true
	backPart.CanCollide = false
	backPart.CFrame = CFrame.new(
		position.X + config.length + 8 + backLen/2,
		position.Y + config.height/2,
		position.Z
	) * CFrame.Angles(0, 0, -backAngle)
	backPart.Parent = rampModel

	-- Mark for physics detection
	rampPart:SetAttribute("IsRamp", true)
	rampPart:SetAttribute("RampHeight", config.height)
	topPlatform:SetAttribute("IsRamp", true)
	topPlatform:SetAttribute("IsRampTop", true)
	topPlatform:SetAttribute("RampHeight", config.height)
	backPart:SetAttribute("IsRamp", true)

	rampModel.PrimaryPart = rampPart
	return rampModel
end

--==================================
-- MUD PATCH - Flat surface, no collision, drag only via raycast
--==================================
local function createMudPatch(position, size)
	local mudModel = Instance.new("Model")
	mudModel.Name = "MudPatch"

	-- Flat mud surface - NO COLLISION (bike passes through, raycast detects it)
	local mud = Instance.new("Part")
	mud.Name = "MudSurface"
	mud.Size = Vector3.new(size.X, 0.1, size.Z)
	mud.Position = Vector3.new(position.X, 0.05, position.Z)
	mud.Color = Color3.fromRGB(70, 45, 15)
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = false
	mud.Parent = mudModel

	mud:SetAttribute("IsMud", true)
	mudModel.PrimaryPart = mud
	return mudModel
end

--==================================
-- WALL OBSTACLE - Avoid this!
--==================================
local function createWall(position)
	local wallModel = Instance.new("Model")
	wallModel.Name = "Wall"

	local wall = Instance.new("Part")
	wall.Name = "WallBlock"
	wall.Size = Vector3.new(3, 5, 8)
	wall.Position = position
	wall.Color = Color3.fromRGB(200, 40, 40)
	wall.Material = Enum.Material.Brick
	wall.Anchored = true
	wall.CanCollide = true
	wall.Parent = wallModel

	-- Warning stripe
	local stripe = Instance.new("Part")
	stripe.Size = Vector3.new(3.2, 1.5, 8.2)
	stripe.Position = position + Vector3.new(0, 2, 0)
	stripe.Color = Color3.fromRGB(255, 200, 0)
	stripe.Material = Enum.Material.Neon
	stripe.Transparency = 0.2
	stripe.Anchored = true
	stripe.CanCollide = false
	stripe.Parent = wallModel

	-- Light
	local light = Instance.new("Part")
	light.Shape = Enum.PartType.Ball
	light.Size = Vector3.new(1.2, 1.2, 1.2)
	light.Position = position + Vector3.new(0, 3.5, 0)
	light.Color = Color3.fromRGB(255, 0, 0)
	light.Material = Enum.Material.Neon
	light.Anchored = true
	light.CanCollide = false
	light.Parent = wallModel

	wall:SetAttribute("IsWall", true)
	wallModel.PrimaryPart = wall
	return wallModel
end

--==================================
-- POPULATE TRACK
--==================================
local function populateTrack(track)
	local folder = Instance.new("Folder")
	folder.Name = "Obstacles"
	folder.Parent = track

	local function getLaneZ(lane)
		return -TrackConfig.TrackWidth/2 + (lane - 0.5) * TrackConfig.LaneWidth
	end

	-- RAMPS - Well spaced, variety of sizes
	local ramps = {
		{x = 100, lane = 2, size = "small"},
		{x = 200, lane = 4, size = "small"},
		{x = 350, lane = 1, size = "medium"},
		{x = 500, lane = 3, size = "small"},
		{x = 700, lane = 2, size = "large"},
		{x = 900, lane = 4, size = "medium"},
		{x = 1100, lane = 1, size = "small"},
		{x = 1300, lane = 3, size = "large"},
		{x = 1550, lane = 2, size = "medium"},
		{x = 1800, lane = 4, size = "small"},
		{x = 2000, lane = 1, size = "large"},
		{x = 2250, lane = 3, size = "medium"},
		{x = 2500, lane = 2, size = "small"},
		{x = 2750, lane = 4, size = "large"},
		{x = 3000, lane = 1, size = "medium"},
		{x = 3300, lane = 3, size = "small"},
		{x = 3550, lane = 2, size = "large"},
		{x = 3800, lane = 4, size = "medium"},
		{x = 4100, lane = 1, size = "small"},
		{x = 4350, lane = 3, size = "large"},
		{x = 4600, lane = 2, size = "medium"},
		{x = 4850, lane = 4, size = "small"},
	}

	for _, r in ipairs(ramps) do
		local ramp = createRamp(Vector3.new(r.x, 0, getLaneZ(r.lane)), r.size)
		ramp.Parent = folder
	end

	-- MUD PATCHES
	local muds = {
		{x = 150, lane = 1},
		{x = 450, lane = 4},
		{x = 800, lane = 3},
		{x = 1200, lane = 2},
		{x = 1650, lane = 1},
		{x = 2100, lane = 4},
		{x = 2600, lane = 3},
		{x = 3100, lane = 2},
		{x = 3650, lane = 1},
		{x = 4200, lane = 4},
		{x = 4700, lane = 3},
	}

	for _, m in ipairs(muds) do
		local mud = createMudPatch(Vector3.new(m.x, 0, getLaneZ(m.lane)), Vector3.new(30, 0.1, 10))
		mud.Parent = folder
	end

	-- WALLS - Obstacles to avoid
	local walls = {
		{x = 280, lane = 3},
		{x = 600, lane = 1},
		{x = 1000, lane = 2},
		{x = 1450, lane = 4},
		{x = 1900, lane = 3},
		{x = 2350, lane = 1},
		{x = 2850, lane = 2},
		{x = 3400, lane = 4},
		{x = 3950, lane = 3},
		{x = 4500, lane = 1},
	}

	for _, w in ipairs(walls) do
		local wall = createWall(Vector3.new(w.x, 2.5, getLaneZ(w.lane)))
		wall.Parent = folder
	end

	print("=== EXCITEBIKE TRACK READY ===")
	print("Ramps: " .. #ramps)
	print("Mud: " .. #muds)
	print("Walls: " .. #walls)
end

local track = createTrack()
populateTrack(track)
print("TrackSystem loaded!")
