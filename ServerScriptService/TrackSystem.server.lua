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

	-- Ground (extends past finish line)
	for i = 1, 11 do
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

	-- Finish area ground (extra platform after finish)
	local finishGround = Instance.new("Part")
	finishGround.Name = "FinishGround"
	finishGround.Size = Vector3.new(200, 3, TrackConfig.TrackWidth + 20)
	finishGround.Position = Vector3.new(TrackConfig.TrackLength + 100, -1.5, 0)
	finishGround.Color = Color3.fromRGB(60, 60, 65)
	finishGround.Material = Enum.Material.Concrete
	finishGround.Anchored = true
	finishGround.CanCollide = true
	finishGround.Parent = track

	-- BOUNDARY WALLS - All 4 sides, player cannot escape
	-- Left wall (Z negative side)
	local leftWall = Instance.new("Part")
	leftWall.Name = "LeftWall"
	leftWall.Size = Vector3.new(TrackConfig.TrackLength + 50, 15, 5)
	leftWall.Position = Vector3.new(TrackConfig.TrackLength/2, 7.5, -(TrackConfig.TrackWidth/2 + 2.5))
	leftWall.Color = Color3.fromRGB(100, 100, 100)
	leftWall.Material = Enum.Material.Concrete
	leftWall.Anchored = true
	leftWall.CanCollide = true
	leftWall.Parent = track

	-- Right wall (Z positive side)
	local rightWall = Instance.new("Part")
	rightWall.Name = "RightWall"
	rightWall.Size = Vector3.new(TrackConfig.TrackLength + 50, 15, 5)
	rightWall.Position = Vector3.new(TrackConfig.TrackLength/2, 7.5, TrackConfig.TrackWidth/2 + 2.5)
	rightWall.Color = Color3.fromRGB(100, 100, 100)
	rightWall.Material = Enum.Material.Concrete
	rightWall.Anchored = true
	rightWall.CanCollide = true
	rightWall.Parent = track

	-- Back wall (behind start, X negative)
	local backWall = Instance.new("Part")
	backWall.Name = "BackWall"
	backWall.Size = Vector3.new(5, 15, TrackConfig.TrackWidth + 20)
	backWall.Position = Vector3.new(-15, 7.5, 0)
	backWall.Color = Color3.fromRGB(100, 100, 100)
	backWall.Material = Enum.Material.Concrete
	backWall.Anchored = true
	backWall.CanCollide = true
	backWall.Parent = track

	-- Front wall (after finish area, X positive)
	local frontWall = Instance.new("Part")
	frontWall.Name = "FrontWall"
	frontWall.Size = Vector3.new(5, 15, TrackConfig.TrackWidth + 20)
	frontWall.Position = Vector3.new(TrackConfig.TrackLength + 200, 7.5, 0)
	frontWall.Color = Color3.fromRGB(100, 100, 100)
	frontWall.Material = Enum.Material.Concrete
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
-- RAMP - Simple WedgePart, bike physically rides up and launches
--==================================
local function createRamp(position, rampSize)
	local rampModel = Instance.new("Model")
	rampModel.Name = "Ramp"

	local sizes = {
		small = {length = 25, height = 4, width = 12},
		medium = {length = 35, height = 6, width = 12},
		large = {length = 50, height = 9, width = 13},
	}

	local config = sizes[rampSize] or sizes.medium

	-- RAMP - WedgePart with collision, bike rides up naturally
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Ramp"
	ramp.Size = Vector3.new(config.width, config.height, config.length)
	ramp.Color = Color3.fromRGB(50, 180, 50)
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Anchored = true
	ramp.CanCollide = true
	-- +90° Y rotation: low end at -X, high end at +X, bike goes UP
	ramp.CFrame = CFrame.new(
		position.X + config.length/2,
		position.Y + config.height/2,
		position.Z
	) * CFrame.Angles(0, math.rad(90), 0)
	ramp.Parent = rampModel

	ramp:SetAttribute("IsRamp", true)
	rampModel.PrimaryPart = ramp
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
