-- TrackSystem.server.lua
-- Clean ExciteBike-style track with 3 obstacle types

-- Track config
local TrackConfig = {
	TrackLength = 5000, -- Very long track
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
		ground.Size = Vector3.new(segmentSize, 2, TrackConfig.TrackWidth)
		ground.Position = Vector3.new(segmentStart + segmentSize / 2, -1, 0)
		ground.Color = Color3.fromRGB(60, 60, 60)
		ground.Material = Enum.Material.Asphalt
		ground.Anchored = true
		ground.CanCollide = true
		ground.Parent = track
	end

	-- Lane markers (dashed lines every 50 studs)
	for i = 1, TrackConfig.LaneCount - 1 do
		local zPos = -TrackConfig.TrackWidth/2 + (i * TrackConfig.LaneWidth)
		for dash = 0, math.floor(TrackConfig.TrackLength / 50) - 1 do
			local dashPart = Instance.new("Part")
			dashPart.Name = "Dash_" .. i .. "_" .. dash
			dashPart.Size = Vector3.new(20, 0.1, 0.4)
			dashPart.Position = Vector3.new(dash * 50 + 25, 0.05, zPos)
			dashPart.Color = Color3.fromRGB(255, 255, 255)
			dashPart.Material = Enum.Material.Neon
			dashPart.Transparency = 0.3
			dashPart.Anchored = true
			dashPart.CanCollide = false
			dashPart.Parent = track
		end
	end

	-- Side walls
	local leftWall = Instance.new("Part")
	leftWall.Name = "LeftWall"
	leftWall.Size = Vector3.new(TrackConfig.TrackLength, 6, 3)
	leftWall.Position = Vector3.new(TrackConfig.TrackLength / 2, 3, -TrackConfig.TrackWidth/2 - 1.5)
	leftWall.Color = Color3.fromRGB(80, 80, 80)
	leftWall.Material = Enum.Material.Concrete
	leftWall.Anchored = true
	leftWall.CanCollide = true
	leftWall.Parent = track

	local rightWall = Instance.new("Part")
	rightWall.Name = "RightWall"
	rightWall.Size = Vector3.new(TrackConfig.TrackLength, 6, 3)
	rightWall.Position = Vector3.new(TrackConfig.TrackLength / 2, 3, TrackConfig.TrackWidth/2 + 1.5)
	rightWall.Color = Color3.fromRGB(80, 80, 80)
	rightWall.Material = Enum.Material.Concrete
	rightWall.Anchored = true
	rightWall.CanCollide = true
	rightWall.Parent = track

	-- Start line
	local startLine = Instance.new("Part")
	startLine.Name = "StartLine"
	startLine.Size = Vector3.new(3, 0.2, TrackConfig.TrackWidth)
	startLine.Position = Vector3.new(15, 0.1, 0)
	startLine.Color = Color3.fromRGB(255, 255, 255)
	startLine.Material = Enum.Material.Neon
	startLine.Anchored = true
	startLine.CanCollide = false
	startLine.Parent = track

	-- Finish line
	local finishLine = Instance.new("Part")
	finishLine.Name = "FinishLine"
	finishLine.Size = Vector3.new(3, 0.2, TrackConfig.TrackWidth)
	finishLine.Position = Vector3.new(TrackConfig.TrackLength - 15, 0.1, 0)
	finishLine.Color = Color3.fromRGB(50, 255, 50)
	finishLine.Material = Enum.Material.Neon
	finishLine.Anchored = true
	finishLine.CanCollide = false
	finishLine.Parent = track

	track.Parent = workspace
	return track
end

--==================================
-- OBSTACLE TYPE 1: MUD PATCH (Brown - Slows down)
--==================================
local function createMudPatch(position, size)
	local mud = Instance.new("Part")
	mud.Name = "MudPatch"
	mud.Size = size
	mud.Position = position
	mud.Color = Color3.fromRGB(120, 72, 40) -- Clear brown
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = true
	mud.Transparency = 0

	-- Visual border to make it more visible
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(100, 60, 30)
	highlight.FillTransparency = 0.8
	highlight.OutlineColor = Color3.fromRGB(80, 50, 20)
	highlight.OutlineTransparency = 0.5
	highlight.Parent = mud

	mud:SetAttribute("IsMud", true)

	return mud
end

--==================================
-- OBSTACLE TYPE 2: SLIDE/RAMP (Green - Jump)
--==================================
local function createSlide(position, size, jumpForce)
	local slide = Instance.new("Model")
	slide.Name = "Slide"

	-- Main ramp wedge
	local rampPart = Instance.new("WedgePart")
	rampPart.Name = "SlideSurface"
	rampPart.Size = size
	rampPart.Color = Color3.fromRGB(50, 200, 50) -- Bright green
	rampPart.Material = Enum.Material.SmoothPlastic
	rampPart.Anchored = true
	rampPart.CanCollide = true
	-- Rotate so bike going +X rides UP
	rampPart.CFrame = CFrame.new(position) * CFrame.Angles(0, math.rad(90), 0)
	rampPart.Parent = slide

	-- Glowing edge for visibility
	local edgeGlow = Instance.new("Part")
	edgeGlow.Name = "EdgeGlow"
	edgeGlow.Size = Vector3.new(size.X + 0.5, 0.3, 0.5)
	edgeGlow.Color = Color3.fromRGB(100, 255, 100)
	edgeGlow.Material = Enum.Material.Neon
	edgeGlow.Transparency = 0.2
	edgeGlow.Anchored = true
	edgeGlow.CanCollide = false
	-- Position at the top edge of the ramp
	edgeGlow.CFrame = CFrame.new(position + Vector3.new(size.Z/2, size.Y, 0))
	edgeGlow.Parent = slide

	rampPart:SetAttribute("IsRamp", true)
	rampPart:SetAttribute("JumpForce", jumpForce)

	slide.PrimaryPart = rampPart
	return slide
end

--==================================
-- OBSTACLE TYPE 3: WALL BLOCK (Red - Full Stop)
--==================================
local function createWallBlock(position, size)
	local wall = Instance.new("Model")
	wall.Name = "WallBlock"

	-- Main wall
	local wallPart = Instance.new("Part")
	wallPart.Name = "Wall"
	wallPart.Size = size
	wallPart.Position = position
	wallPart.Color = Color3.fromRGB(200, 40, 40) -- Bright red
	wallPart.Material = Enum.Material.Brick
	wallPart.Anchored = true
	wallPart.CanCollide = true
	wallPart.Parent = wall

	-- Warning stripes on top
	local stripes = Instance.new("Part")
	stripes.Name = "WarningStripes"
	stripes.Size = Vector3.new(size.X, 0.3, size.Z)
	stripes.Position = position + Vector3.new(0, size.Y/2 + 0.15, 0)
	stripes.Color = Color3.fromRGB(255, 200, 0) -- Yellow warning
	stripes.Material = Enum.Material.Neon
	stripes.Anchored = true
	stripes.CanCollide = false
	stripes.Parent = wall

	-- Side warning lights
	local leftLight = Instance.new("Part")
	leftLight.Name = "LeftLight"
	leftLight.Shape = Enum.PartType.Ball
	leftLight.Size = Vector3.new(1, 1, 1)
	leftLight.Position = position + Vector3.new(0, size.Y/2, -size.Z/2 - 0.5)
	leftLight.Color = Color3.fromRGB(255, 0, 0)
	leftLight.Material = Enum.Material.Neon
	leftLight.Anchored = true
	leftLight.CanCollide = false
	leftLight.Parent = wall

	local rightLight = Instance.new("Part")
	rightLight.Name = "RightLight"
	rightLight.Shape = Enum.PartType.Ball
	rightLight.Size = Vector3.new(1, 1, 1)
	rightLight.Position = position + Vector3.new(0, size.Y/2, size.Z/2 + 0.5)
	rightLight.Color = Color3.fromRGB(255, 0, 0)
	rightLight.Material = Enum.Material.Neon
	rightLight.Anchored = true
	rightLight.CanCollide = false
	rightLight.Parent = wall

	wallPart:SetAttribute("IsWall", true)

	wall.PrimaryPart = wallPart
	return wall
end

-- Populate track with obstacles (LOW FREQUENCY)
local function populateTrack(track)
	local obstaclesFolder = Instance.new("Folder")
	obstaclesFolder.Name = "Obstacles"
	obstaclesFolder.Parent = track

	local function getLaneZ(lane)
		return -TrackConfig.TrackWidth/2 + (lane - 0.5) * TrackConfig.LaneWidth
	end

	-- Distribute obstacles sparsely across 5000 stud track
	-- Average spacing: ~200-300 studs between obstacle groups

	--=== MUD PATCHES (Brown - Slow down) ===
	local mudPositions = {
		-- Section 1 (0-1000)
		{x = 300, lane = 2},
		{x = 600, lane = 3},
		{x = 900, lane = 1},
		-- Section 2 (1000-2000)
		{x = 1200, lane = 4},
		{x = 1500, lane = 2},
		{x = 1800, lane = 3},
		-- Section 3 (2000-3000)
		{x = 2200, lane = 1},
		{x = 2600, lane = 4},
		{x = 2900, lane = 2},
		-- Section 4 (3000-4000)
		{x = 3300, lane = 3},
		{x = 3700, lane = 1},
		-- Section 5 (4000-5000)
		{x = 4100, lane = 4},
		{x = 4500, lane = 2},
		{x = 4800, lane = 3},
	}

	for _, pos in ipairs(mudPositions) do
		local mud = createMudPatch(
			Vector3.new(pos.x, 0.1, getLaneZ(pos.lane)),
			Vector3.new(20, 0.2, 10) -- Wide and visible
		)
		mud.Parent = obstaclesFolder
	end

	--=== SLIDES/RAMPS (Green - Jump) - Various sizes ===
	local slidePositions = {
		-- Small slides (gentle jump)
		{x = 200, lane = 1, size = "small"},
		{x = 500, lane = 4, size = "small"},
		{x = 1100, lane = 2, size = "small"},
		{x = 1700, lane = 1, size = "small"},
		{x = 2400, lane = 3, size = "small"},
		{x = 3100, lane = 4, size = "small"},
		{x = 3500, lane = 2, size = "small"},
		{x = 4300, lane = 1, size = "small"},
		{x = 4700, lane = 4, size = "small"},

		-- Medium slides (moderate jump)
		{x = 800, lane = 3, size = "medium"},
		{x = 1400, lane = 4, size = "medium"},
		{x = 2100, lane = 2, size = "medium"},
		{x = 2800, lane = 1, size = "medium"},
		{x = 3400, lane = 3, size = "medium"},
		{x = 4000, lane = 2, size = "medium"},
		{x = 4600, lane = 3, size = "medium"},

		-- Large slides (big jump)
		{x = 1000, lane = 2, size = "large"},
		{x = 2000, lane = 3, size = "large"},
		{x = 3000, lane = 1, size = "large"},
		{x = 4200, lane = 4, size = "large"},
	}

	local slideSizes = {
		small = {size = Vector3.new(10, 0.8, 6), force = 12},
		medium = {size = Vector3.new(10, 1.2, 8), force = 18},
		large = {size = Vector3.new(12, 1.8, 10), force = 24},
	}

	for _, pos in ipairs(slidePositions) do
		local config = slideSizes[pos.size]
		local slide = createSlide(
			Vector3.new(pos.x, config.size.Y / 2, getLaneZ(pos.lane)),
			config.size,
			config.force
		)
		slide.Parent = obstaclesFolder
	end

	--=== WALL BLOCKS (Red - Full stop) - Sparse! ===
	local wallPositions = {
		{x = 400, lane = 3},
		{x = 700, lane = 1},
		{x = 1300, lane = 4},
		{x = 1600, lane = 2},
		{x = 1900, lane = 1},
		{x = 2300, lane = 3},
		{x = 2700, lane = 4},
		{x = 3200, lane = 2},
		{x = 3600, lane = 1},
		{x = 3900, lane = 3},
		{x = 4400, lane = 4},
		{x = 4900, lane = 2},
	}

	for _, pos in ipairs(wallPositions) do
		local wall = createWallBlock(
			Vector3.new(pos.x, 1.5, getLaneZ(pos.lane)),
			Vector3.new(3, 3, 8) -- Tall wall block
		)
		wall.Parent = obstaclesFolder
	end

	print("=== Track Populated ===")
	print("Track length: " .. TrackConfig.TrackLength .. " studs")
	print("Mud patches: " .. #mudPositions .. " (brown - slows down)")
	print("Slides: " .. #slidePositions .. " (green - jump)")
	print("Wall blocks: " .. #wallPositions .. " (red - stops)")
end

-- Initialize
local track = createTrack()
populateTrack(track)

print("TrackSystem initialized!")
