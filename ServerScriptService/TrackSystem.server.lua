-- TrackSystem.server.lua
-- Server-side track and obstacle generation

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Track configuration
local TrackConfig = {
	TrackLength = 500,
	TrackWidth = 40,
	LaneCount = 4,
	LaneWidth = 10,
}

-- Obstacle types
local ObstacleTypes = {
	SmallRamp = {
		Size = Vector3.new(6, 2, 8),
		Color = Color3.fromRGB(139, 90, 43),
		JumpMultiplier = 1.2,
	},
	BigRamp = {
		Size = Vector3.new(8, 4, 10),
		Color = Color3.fromRGB(139, 90, 43),
		JumpMultiplier = 1.8,
	},
	Barrier = {
		Size = Vector3.new(4, 3, 4),
		Color = Color3.fromRGB(255, 200, 0),
		SlowdownFactor = 0.5,
	},
	MudPit = {
		Size = Vector3.new(8, 0.5, 10),
		Color = Color3.fromRGB(101, 67, 33),
		SlowdownFactor = 0.3,
	},
}

-- Create the main track
local function createTrack()
	local track = Instance.new("Model")
	track.Name = "ExciteTrack"

	-- Ground/Base
	local ground = Instance.new("Part")
	ground.Name = "Ground"
	ground.Size = Vector3.new(TrackConfig.TrackLength, 2, TrackConfig.TrackWidth)
	ground.Position = Vector3.new(TrackConfig.TrackLength / 2, -1, 0)
	ground.Color = Color3.fromRGB(100, 100, 100)
	ground.Material = Enum.Material.Concrete
	ground.Anchored = true
	ground.CanCollide = true
	ground.Parent = track

	-- Lane markers
	for i = 0, TrackConfig.LaneCount do
		local laneMarker = Instance.new("Part")
		laneMarker.Name = "LaneMarker_" .. i
		laneMarker.Size = Vector3.new(TrackConfig.TrackLength, 0.1, 0.5)
		local zPos = -TrackConfig.TrackWidth/2 + (i * TrackConfig.LaneWidth)
		laneMarker.Position = Vector3.new(TrackConfig.TrackLength / 2, 0.1, zPos)
		laneMarker.Color = Color3.fromRGB(255, 255, 255)
		laneMarker.Material = Enum.Material.Neon
		laneMarker.Anchored = true
		laneMarker.CanCollide = false
		laneMarker.Parent = track
	end

	-- Side walls
	local leftWall = Instance.new("Part")
	leftWall.Name = "LeftWall"
	leftWall.Size = Vector3.new(TrackConfig.TrackLength, 5, 2)
	leftWall.Position = Vector3.new(TrackConfig.TrackLength / 2, 2.5, -TrackConfig.TrackWidth/2 - 1)
	leftWall.Color = Color3.fromRGB(200, 50, 50)
	leftWall.Anchored = true
	leftWall.CanCollide = true
	leftWall.Parent = track

	local rightWall = Instance.new("Part")
	rightWall.Name = "RightWall"
	rightWall.Size = Vector3.new(TrackConfig.TrackLength, 5, 2)
	rightWall.Position = Vector3.new(TrackConfig.TrackLength / 2, 2.5, TrackConfig.TrackWidth/2 + 1)
	rightWall.Color = Color3.fromRGB(200, 50, 50)
	rightWall.Anchored = true
	rightWall.CanCollide = true
	rightWall.Parent = track

	-- Start line
	local startLine = Instance.new("Part")
	startLine.Name = "StartLine"
	startLine.Size = Vector3.new(2, 0.2, TrackConfig.TrackWidth)
	startLine.Position = Vector3.new(5, 0.1, 0)
	startLine.Color = Color3.fromRGB(255, 255, 255)
	startLine.Material = Enum.Material.Neon
	startLine.Anchored = true
	startLine.CanCollide = false
	startLine.Parent = track

	-- Finish line
	local finishLine = Instance.new("Part")
	finishLine.Name = "FinishLine"
	finishLine.Size = Vector3.new(2, 0.2, TrackConfig.TrackWidth)
	finishLine.Position = Vector3.new(TrackConfig.TrackLength - 5, 0.1, 0)
	finishLine.Color = Color3.fromRGB(0, 255, 0)
	finishLine.Material = Enum.Material.Neon
	finishLine.Anchored = true
	finishLine.CanCollide = false
	finishLine.Parent = track

	track.Parent = workspace
	return track
end

-- Create an obstacle
local function createObstacle(obstacleType, position)
	local config = ObstacleTypes[obstacleType]
	if not config then return nil end

	local obstacle = Instance.new("Part")
	obstacle.Name = obstacleType
	obstacle.Size = config.Size
	obstacle.Position = position
	obstacle.Color = config.Color
	obstacle.Anchored = true
	obstacle.CanCollide = true

	-- Add attribute for game logic
	if config.JumpMultiplier then
		obstacle:SetAttribute("JumpMultiplier", config.JumpMultiplier)
		-- Make ramps wedge-shaped
		obstacle.Shape = Enum.PartType.Block
		-- Rotate slightly to act as ramp
		obstacle.Orientation = Vector3.new(-15, 0, 0)
	end

	if config.SlowdownFactor then
		obstacle:SetAttribute("SlowdownFactor", config.SlowdownFactor)
	end

	return obstacle
end

-- Populate track with obstacles
local function populateTrack(track)
	local obstaclesFolder = Instance.new("Folder")
	obstaclesFolder.Name = "Obstacles"
	obstaclesFolder.Parent = track

	-- Place obstacles at regular intervals
	local obstaclePositions = {
		{type = "SmallRamp", x = 50, lane = 1},
		{type = "SmallRamp", x = 50, lane = 3},
		{type = "Barrier", x = 80, lane = 2},
		{type = "MudPit", x = 100, lane = 1},
		{type = "MudPit", x = 100, lane = 4},
		{type = "BigRamp", x = 130, lane = 2},
		{type = "BigRamp", x = 130, lane = 3},
		{type = "SmallRamp", x = 170, lane = 1},
		{type = "Barrier", x = 170, lane = 4},
		{type = "SmallRamp", x = 200, lane = 2},
		{type = "MudPit", x = 230, lane = 3},
		{type = "BigRamp", x = 260, lane = 1},
		{type = "BigRamp", x = 260, lane = 4},
		{type = "Barrier", x = 300, lane = 2},
		{type = "Barrier", x = 300, lane = 3},
		{type = "SmallRamp", x = 340, lane = 1},
		{type = "SmallRamp", x = 340, lane = 2},
		{type = "SmallRamp", x = 340, lane = 3},
		{type = "SmallRamp", x = 340, lane = 4},
		{type = "MudPit", x = 380, lane = 2},
		{type = "BigRamp", x = 420, lane = 2},
		{type = "BigRamp", x = 420, lane = 3},
		{type = "Barrier", x = 460, lane = 1},
		{type = "Barrier", x = 460, lane = 4},
	}

	for _, obsData in ipairs(obstaclePositions) do
		-- Calculate lane Z position
		local laneZ = -TrackConfig.TrackWidth/2 + (obsData.lane - 0.5) * TrackConfig.LaneWidth
		local position = Vector3.new(obsData.x, 1, laneZ)

		local obstacle = createObstacle(obsData.type, position)
		if obstacle then
			obstacle.Parent = obstaclesFolder
		end
	end

	print("Track populated with " .. #obstaclePositions .. " obstacles")
end

-- Initialize
local track = createTrack()
populateTrack(track)

print("TrackSystem initialized!")
