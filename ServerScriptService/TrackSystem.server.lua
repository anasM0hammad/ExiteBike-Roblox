-- TrackSystem.server.lua
-- ExciteBike-style track with ramps and obstacles

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Track config
local TrackConfig = {
	TrackLength = 500,
	TrackWidth = 50,
	LaneCount = 4,
	LaneWidth = 12,
}

-- Create the main track
local function createTrack()
	local track = Instance.new("Model")
	track.Name = "ExciteTrack"

	-- Ground
	local ground = Instance.new("Part")
	ground.Name = "Ground"
	ground.Size = Vector3.new(TrackConfig.TrackLength, 2, TrackConfig.TrackWidth)
	ground.Position = Vector3.new(TrackConfig.TrackLength / 2, -1, 0)
	ground.Color = Color3.fromRGB(80, 80, 80)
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

-- Create a ramp (jump obstacle)
local function createRamp(position, size, jumpForce)
	local ramp = Instance.new("Model")
	ramp.Name = "Ramp"

	-- Ramp base - wedge shape using a part with rotation
	local rampPart = Instance.new("WedgePart")
	rampPart.Name = "RampSurface"
	rampPart.Size = size -- (width, height, length)
	rampPart.Color = Color3.fromRGB(139, 90, 43)
	rampPart.Material = Enum.Material.Wood
	rampPart.Anchored = true
	rampPart.CanCollide = true
	-- Rotate so the slope faces the +X direction (direction of travel)
	rampPart.CFrame = CFrame.new(position) * CFrame.Angles(0, math.rad(-90), 0)
	rampPart.Parent = ramp

	-- Mark as ramp for jump detection
	rampPart:SetAttribute("IsRamp", true)
	rampPart:SetAttribute("JumpForce", jumpForce)

	ramp.PrimaryPart = rampPart
	return ramp
end

-- Create a mud pit (slowdown zone)
local function createMudPit(position, size)
	local mud = Instance.new("Part")
	mud.Name = "MudPit"
	mud.Size = size
	mud.Position = position
	mud.Color = Color3.fromRGB(101, 67, 33)
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = false -- Don't block, just slow down
	mud.Transparency = 0.3

	mud:SetAttribute("IsMud", true)
	mud:SetAttribute("SlowdownFactor", 0.5)

	return mud
end

-- Create a speed boost pad
local function createBoostPad(position, size)
	local boost = Instance.new("Part")
	boost.Name = "BoostPad"
	boost.Size = size
	boost.Position = position
	boost.Color = Color3.fromRGB(0, 200, 255)
	boost.Material = Enum.Material.Neon
	boost.Anchored = true
	boost.CanCollide = false
	boost.Transparency = 0.3

	boost:SetAttribute("IsBoost", true)
	boost:SetAttribute("BoostAmount", 30)

	return boost
end

-- Create a barrier (small obstacle to avoid)
local function createBarrier(position)
	local barrier = Instance.new("Part")
	barrier.Name = "Barrier"
	barrier.Size = Vector3.new(2, 1.5, 2)
	barrier.Position = position
	barrier.Color = Color3.fromRGB(255, 200, 0)
	barrier.Material = Enum.Material.Metal
	barrier.Anchored = true
	barrier.CanCollide = true

	barrier:SetAttribute("IsBarrier", true)
	barrier:SetAttribute("SlowdownOnHit", 20)

	return barrier
end

-- Populate track with ExciteBike-style obstacles
local function populateTrack(track)
	local obstaclesFolder = Instance.new("Folder")
	obstaclesFolder.Name = "Obstacles"
	obstaclesFolder.Parent = track

	-- Helper to get lane Z position
	local function getLaneZ(lane)
		return -TrackConfig.TrackWidth/2 + (lane - 0.5) * TrackConfig.LaneWidth
	end

	-- Small ramps (low jumps)
	local smallRampPositions = {
		{x = 50, lane = 1},
		{x = 50, lane = 3},
		{x = 120, lane = 2},
		{x = 120, lane = 4},
		{x = 200, lane = 1},
		{x = 200, lane = 2},
		{x = 280, lane = 3},
		{x = 280, lane = 4},
		{x = 360, lane = 1},
		{x = 360, lane = 2},
		{x = 360, lane = 3},
		{x = 360, lane = 4},
	}

	for _, pos in ipairs(smallRampPositions) do
		local ramp = createRamp(
			Vector3.new(pos.x, 0.75, getLaneZ(pos.lane)),
			Vector3.new(8, 1.5, 10), -- width, height, length
			35 -- jump force
		)
		ramp.Parent = obstaclesFolder
	end

	-- Big ramps (high jumps)
	local bigRampPositions = {
		{x = 80, lane = 2},
		{x = 160, lane = 3},
		{x = 240, lane = 1},
		{x = 240, lane = 4},
		{x = 320, lane = 2},
		{x = 400, lane = 2},
		{x = 400, lane = 3},
	}

	for _, pos in ipairs(bigRampPositions) do
		local ramp = createRamp(
			Vector3.new(pos.x, 1.25, getLaneZ(pos.lane)),
			Vector3.new(8, 2.5, 12), -- wider, taller
			55 -- higher jump force
		)
		ramp.Parent = obstaclesFolder
	end

	-- Mud pits
	local mudPositions = {
		{x = 100, lane = 1},
		{x = 100, lane = 4},
		{x = 180, lane = 2},
		{x = 260, lane = 3},
		{x = 340, lane = 1},
		{x = 420, lane = 4},
	}

	for _, pos in ipairs(mudPositions) do
		local mud = createMudPit(
			Vector3.new(pos.x, 0.25, getLaneZ(pos.lane)),
			Vector3.new(12, 0.5, 10)
		)
		mud.Parent = obstaclesFolder
	end

	-- Boost pads
	local boostPositions = {
		{x = 70, lane = 4},
		{x = 150, lane = 1},
		{x = 220, lane = 3},
		{x = 300, lane = 2},
		{x = 380, lane = 4},
		{x = 450, lane = 1},
	}

	for _, pos in ipairs(boostPositions) do
		local boost = createBoostPad(
			Vector3.new(pos.x, 0.25, getLaneZ(pos.lane)),
			Vector3.new(10, 0.5, 10)
		)
		boost.Parent = obstaclesFolder
	end

	-- Barriers (small obstacles to avoid)
	local barrierPositions = {
		{x = 90, lane = 3},
		{x = 140, lane = 1},
		{x = 190, lane = 4},
		{x = 250, lane = 2},
		{x = 310, lane = 1},
		{x = 370, lane = 3},
		{x = 430, lane = 2},
		{x = 470, lane = 4},
	}

	for _, pos in ipairs(barrierPositions) do
		local barrier = createBarrier(
			Vector3.new(pos.x, 0.75, getLaneZ(pos.lane))
		)
		barrier.Parent = obstaclesFolder
	end

	print("Track populated with obstacles!")
	print("- Small ramps: " .. #smallRampPositions)
	print("- Big ramps: " .. #bigRampPositions)
	print("- Mud pits: " .. #mudPositions)
	print("- Boost pads: " .. #boostPositions)
	print("- Barriers: " .. #barrierPositions)
end

-- Initialize
local track = createTrack()
populateTrack(track)

print("TrackSystem initialized!")
