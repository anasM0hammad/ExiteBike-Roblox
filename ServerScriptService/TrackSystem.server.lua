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

	-- Track boundary walls (visible barriers on both sides)
	for _, side in ipairs({-1, 1}) do
		-- Main barrier wall
		local wall = Instance.new("Part")
		wall.Name = "BoundaryWall"
		wall.Size = Vector3.new(TrackConfig.TrackLength, 6, 3)
		wall.Position = Vector3.new(TrackConfig.TrackLength/2, 3, side * (TrackConfig.TrackWidth/2 + 1.5))
		wall.Color = Color3.fromRGB(80, 80, 90)
		wall.Material = Enum.Material.Concrete
		wall.Anchored = true
		wall.CanCollide = true
		wall.Parent = track

		-- Yellow/black warning stripe on top
		local stripe = Instance.new("Part")
		stripe.Name = "WarningStripe"
		stripe.Size = Vector3.new(TrackConfig.TrackLength, 0.5, 3.2)
		stripe.Position = Vector3.new(TrackConfig.TrackLength/2, 6.25, side * (TrackConfig.TrackWidth/2 + 1.5))
		stripe.Color = Color3.fromRGB(255, 200, 0)
		stripe.Material = Enum.Material.Neon
		stripe.Anchored = true
		stripe.CanCollide = false
		stripe.Parent = track

		-- Inner edge line (white line marking track edge)
		local edgeLine = Instance.new("Part")
		edgeLine.Name = "EdgeLine"
		edgeLine.Size = Vector3.new(TrackConfig.TrackLength, 0.1, 0.5)
		edgeLine.Position = Vector3.new(TrackConfig.TrackLength/2, 0.05, side * (TrackConfig.TrackWidth/2 - 0.5))
		edgeLine.Color = Color3.fromRGB(255, 255, 255)
		edgeLine.Material = Enum.Material.Neon
		edgeLine.Anchored = true
		edgeLine.CanCollide = false
		edgeLine.Parent = track
	end

	-- End wall (prevents going past finish)
	local endWall = Instance.new("Part")
	endWall.Name = "EndWall"
	endWall.Size = Vector3.new(5, 10, TrackConfig.TrackWidth + 10)
	endWall.Position = Vector3.new(TrackConfig.TrackLength + 50, 5, 0)
	endWall.Color = Color3.fromRGB(100, 100, 110)
	endWall.Material = Enum.Material.Concrete
	endWall.Anchored = true
	endWall.CanCollide = true
	endWall.Parent = track

	-- Start wall (prevents going backwards off track)
	local startWall = Instance.new("Part")
	startWall.Name = "StartWall"
	startWall.Size = Vector3.new(5, 10, TrackConfig.TrackWidth + 10)
	startWall.Position = Vector3.new(-20, 5, 0)
	startWall.Color = Color3.fromRGB(100, 100, 110)
	startWall.Material = Enum.Material.Concrete
	startWall.Anchored = true
	startWall.CanCollide = true
	startWall.Parent = track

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
-- RAMP - Smooth rideable incline aligned with track direction (+X)
-- Bike travels in +X direction, ramp tilts around Z axis
--==================================
local function createRamp(position, rampSize)
	local rampModel = Instance.new("Model")
	rampModel.Name = "Ramp"

	-- Ramp sizes like ExciteBike
	local sizes = {
		small = {length = 20, height = 4, width = 10},
		medium = {length = 30, height = 6, width = 10},
		large = {length = 42, height = 10, width = 11},
	}

	local config = sizes[rampSize] or sizes.medium

	-- Calculate the angle and slope length
	local angle = math.atan(config.height / config.length)
	local slopeLength = math.sqrt(config.length^2 + config.height^2)

	-- MAIN RAMP SURFACE - tilted around Z axis so bike rides UP in +X direction
	local rampSurface = Instance.new("Part")
	rampSurface.Name = "RampSurface"
	rampSurface.Size = Vector3.new(slopeLength, 1, config.width)
	rampSurface.Color = Color3.fromRGB(50, 200, 50) -- Bright green
	rampSurface.Material = Enum.Material.SmoothPlastic
	rampSurface.Anchored = true
	rampSurface.CanCollide = true
	-- Tilt around Z axis: +X goes UP, -X stays low (bike rides up toward +X)
	rampSurface.CFrame = CFrame.new(
		position.X + config.length/2,
		position.Y + config.height/2 + 0.5,
		position.Z
	) * CFrame.Angles(0, 0, angle)
	rampSurface.Parent = rampModel

	-- Flat top platform (launch point)
	local topPlatform = Instance.new("Part")
	topPlatform.Name = "TopPlatform"
	topPlatform.Size = Vector3.new(6, 1, config.width)
	topPlatform.Color = Color3.fromRGB(60, 220, 60)
	topPlatform.Material = Enum.Material.SmoothPlastic
	topPlatform.Anchored = true
	topPlatform.CanCollide = true
	topPlatform.Position = Vector3.new(
		position.X + config.length + 3,
		position.Y + config.height + 0.5,
		position.Z
	)
	topPlatform.Parent = rampModel

	-- Back slope (down ramp) - slopes DOWN in +X direction
	local backSlopeRatio = 0.7
	local backLength = config.length * backSlopeRatio
	local backHeight = config.height
	local backAngle = math.atan(backHeight / backLength)
	local backSlopeLength = math.sqrt(backLength^2 + backHeight^2)

	local backSlope = Instance.new("Part")
	backSlope.Name = "BackSlope"
	backSlope.Size = Vector3.new(backSlopeLength, 1, config.width)
	backSlope.Color = Color3.fromRGB(40, 180, 40)
	backSlope.Material = Enum.Material.SmoothPlastic
	backSlope.Anchored = true
	backSlope.CanCollide = true
	-- Negative angle: +X goes DOWN
	backSlope.CFrame = CFrame.new(
		position.X + config.length + 6 + backLength/2,
		position.Y + config.height/2 + 0.5,
		position.Z
	) * CFrame.Angles(0, 0, -backAngle)
	backSlope.Parent = rampModel

	-- Side rails (yellow, like ExciteBike)
	local totalRampLength = config.length + 6 + backLength
	for _, side in ipairs({-1, 1}) do
		local rail = Instance.new("Part")
		rail.Name = "Rail"
		rail.Size = Vector3.new(totalRampLength, 1, 0.5)
		rail.Color = Color3.fromRGB(255, 220, 0)
		rail.Material = Enum.Material.Metal
		rail.Anchored = true
		rail.CanCollide = false
		rail.Position = Vector3.new(
			position.X + totalRampLength/2,
			position.Y + config.height/2 + 1.5,
			position.Z + side * (config.width/2 + 0.3)
		)
		rail.Parent = rampModel
	end

	-- Arrow indicator on ramp
	local arrow = Instance.new("Part")
	arrow.Name = "Arrow"
	arrow.Size = Vector3.new(5, 0.1, 3)
	arrow.Color = Color3.fromRGB(255, 255, 255)
	arrow.Material = Enum.Material.Neon
	arrow.Transparency = 0.3
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CFrame = CFrame.new(
		position.X + config.length * 0.3,
		position.Y + config.height * 0.3 + 1,
		position.Z
	) * CFrame.Angles(0, 0, angle)
	arrow.Parent = rampModel

	-- Mark as ramp for bike physics
	rampSurface:SetAttribute("IsRamp", true)
	rampSurface:SetAttribute("RampHeight", config.height)
	topPlatform:SetAttribute("IsRamp", true)
	topPlatform:SetAttribute("IsRampTop", true)
	topPlatform:SetAttribute("RampHeight", config.height)
	backSlope:SetAttribute("IsRamp", true)

	rampModel.PrimaryPart = rampSurface
	return rampModel
end

--==================================
-- MUD PATCH - Slows down (no collision blocking)
--==================================
local function createMudPatch(position, size)
	local mudModel = Instance.new("Model")
	mudModel.Name = "MudPatch"

	-- Main mud (NO COLLISION)
	local mud = Instance.new("Part")
	mud.Name = "MudSurface"
	mud.Size = Vector3.new(size.X, 0.2, size.Z)
	mud.Position = position
	mud.Color = Color3.fromRGB(80, 50, 20)
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = false -- IMPORTANT: No collision!
	mud.Parent = mudModel

	-- Border
	local border = Instance.new("Part")
	border.Size = Vector3.new(size.X + 2, 0.1, size.Z + 2)
	border.Position = position - Vector3.new(0, 0.05, 0)
	border.Color = Color3.fromRGB(50, 30, 10)
	border.Material = Enum.Material.Slate
	border.Anchored = true
	border.CanCollide = false
	border.Parent = mudModel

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
		local mud = createMudPatch(Vector3.new(m.x, 0.1, getLaneZ(m.lane)), Vector3.new(20, 0.2, 9))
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
