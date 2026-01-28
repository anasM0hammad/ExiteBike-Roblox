-- TrackSystem.server.lua
-- ExciteBike-style track with ramps and obstacles

-- Track config
local TrackConfig = {
	TrackLength = 2500, -- 5x longer
	TrackWidth = 50,
	LaneCount = 4,
	LaneWidth = 12,
}

-- Create the main track
local function createTrack()
	local track = Instance.new("Model")
	track.Name = "ExciteTrack"

	-- Ground (split into segments for large track)
	local segmentLength = 500
	local numSegments = math.ceil(TrackConfig.TrackLength / segmentLength)

	for i = 1, numSegments do
		local segmentStart = (i - 1) * segmentLength
		local segmentSize = math.min(segmentLength, TrackConfig.TrackLength - segmentStart)

		local ground = Instance.new("Part")
		ground.Name = "Ground_" .. i
		ground.Size = Vector3.new(segmentSize, 2, TrackConfig.TrackWidth)
		ground.Position = Vector3.new(segmentStart + segmentSize / 2, -1, 0)
		ground.Color = Color3.fromRGB(80, 80, 80)
		ground.Material = Enum.Material.Concrete
		ground.Anchored = true
		ground.CanCollide = true
		ground.Parent = track
	end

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

-- Create a ramp facing the correct direction (+X travel direction)
local function createRamp(position, size, jumpForce)
	local ramp = Instance.new("Model")
	ramp.Name = "Ramp"

	-- WedgePart: slope faces -Z by default
	-- Rotate +90 degrees around Y so slope faces -X (bike coming from -X going +X rides UP)
	local rampPart = Instance.new("WedgePart")
	rampPart.Name = "RampSurface"
	rampPart.Size = size -- (width, height, length)
	rampPart.Color = Color3.fromRGB(139, 90, 43)
	rampPart.Material = Enum.Material.Wood
	rampPart.Anchored = true
	rampPart.CanCollide = true
	-- Rotate so bike going +X direction rides UP the slope
	rampPart.CFrame = CFrame.new(position) * CFrame.Angles(0, math.rad(90), 0)
	rampPart.Parent = ramp

	-- Mark as ramp for jump detection
	rampPart:SetAttribute("IsRamp", true)
	rampPart:SetAttribute("JumpForce", jumpForce)

	ramp.PrimaryPart = rampPart
	return ramp
end

-- Create a mud/dirt patch (slowdown zone)
local function createMudPatch(position, size)
	local mud = Instance.new("Part")
	mud.Name = "MudPatch"
	mud.Size = size
	mud.Position = position
	mud.Color = Color3.fromRGB(101, 67, 33)
	mud.Material = Enum.Material.Mud
	mud.Anchored = true
	mud.CanCollide = true
	mud.Transparency = 0

	-- Mark as mud for slowdown detection
	mud:SetAttribute("IsMud", true)
	mud:SetAttribute("SlowdownFactor", 0.4) -- Reduce speed to 40%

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
	boost.CanCollide = true
	boost.Transparency = 0.3

	boost:SetAttribute("IsBoost", true)
	boost:SetAttribute("BoostAmount", 25)

	return boost
end

-- Create a small barrier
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

	return barrier
end

-- Populate track with obstacles
local function populateTrack(track)
	local obstaclesFolder = Instance.new("Folder")
	obstaclesFolder.Name = "Obstacles"
	obstaclesFolder.Parent = track

	-- Helper to get lane Z position
	local function getLaneZ(lane)
		return -TrackConfig.TrackWidth/2 + (lane - 0.5) * TrackConfig.LaneWidth
	end

	-- Generate ramp positions across the longer track
	local smallRampPositions = {}
	local bigRampPositions = {}
	local mudPositions = {}
	local boostPositions = {}
	local barrierPositions = {}

	-- Distribute obstacles across the 2500 stud track
	for section = 0, 4 do -- 5 sections
		local offset = section * 500

		-- Small ramps - every section
		table.insert(smallRampPositions, {x = offset + 50, lane = 1})
		table.insert(smallRampPositions, {x = offset + 50, lane = 3})
		table.insert(smallRampPositions, {x = offset + 120, lane = 2})
		table.insert(smallRampPositions, {x = offset + 120, lane = 4})
		table.insert(smallRampPositions, {x = offset + 250, lane = 1})
		table.insert(smallRampPositions, {x = offset + 250, lane = 2})
		table.insert(smallRampPositions, {x = offset + 350, lane = 3})
		table.insert(smallRampPositions, {x = offset + 350, lane = 4})
		table.insert(smallRampPositions, {x = offset + 450, lane = 2})

		-- Big ramps - fewer per section
		table.insert(bigRampPositions, {x = offset + 80, lane = 2})
		table.insert(bigRampPositions, {x = offset + 180, lane = 3})
		table.insert(bigRampPositions, {x = offset + 300, lane = 1})
		table.insert(bigRampPositions, {x = offset + 400, lane = 4})

		-- Mud patches - scattered
		table.insert(mudPositions, {x = offset + 100, lane = 1})
		table.insert(mudPositions, {x = offset + 100, lane = 4})
		table.insert(mudPositions, {x = offset + 200, lane = 2})
		table.insert(mudPositions, {x = offset + 280, lane = 3})
		table.insert(mudPositions, {x = offset + 380, lane = 1})
		table.insert(mudPositions, {x = offset + 420, lane = 4})
		table.insert(mudPositions, {x = offset + 480, lane = 2})

		-- Boost pads
		table.insert(boostPositions, {x = offset + 70, lane = 4})
		table.insert(boostPositions, {x = offset + 160, lane = 1})
		table.insert(boostPositions, {x = offset + 320, lane = 3})
		table.insert(boostPositions, {x = offset + 460, lane = 2})

		-- Barriers
		table.insert(barrierPositions, {x = offset + 90, lane = 3})
		table.insert(barrierPositions, {x = offset + 150, lane = 1})
		table.insert(barrierPositions, {x = offset + 220, lane = 4})
		table.insert(barrierPositions, {x = offset + 340, lane = 2})
		table.insert(barrierPositions, {x = offset + 440, lane = 3})
	end

	-- Create small ramps (gentle jumps)
	for _, pos in ipairs(smallRampPositions) do
		local ramp = createRamp(
			Vector3.new(pos.x, 0.5, getLaneZ(pos.lane)),
			Vector3.new(10, 1, 8), -- width, height, length (low height)
			18 -- low jump force for natural feel
		)
		ramp.Parent = obstaclesFolder
	end

	-- Create big ramps (higher jumps)
	for _, pos in ipairs(bigRampPositions) do
		local ramp = createRamp(
			Vector3.new(pos.x, 0.75, getLaneZ(pos.lane)),
			Vector3.new(10, 1.5, 10), -- slightly taller
			28 -- moderate jump force
		)
		ramp.Parent = obstaclesFolder
	end

	-- Create mud patches
	for _, pos in ipairs(mudPositions) do
		local mud = createMudPatch(
			Vector3.new(pos.x, 0.05, getLaneZ(pos.lane)),
			Vector3.new(15, 0.1, 10)
		)
		mud.Parent = obstaclesFolder
	end

	-- Create boost pads
	for _, pos in ipairs(boostPositions) do
		local boost = createBoostPad(
			Vector3.new(pos.x, 0.05, getLaneZ(pos.lane)),
			Vector3.new(12, 0.1, 10)
		)
		boost.Parent = obstaclesFolder
	end

	-- Create barriers
	for _, pos in ipairs(barrierPositions) do
		local barrier = createBarrier(
			Vector3.new(pos.x, 0.75, getLaneZ(pos.lane))
		)
		barrier.Parent = obstaclesFolder
	end

	print("Track populated!")
	print("Track length: " .. TrackConfig.TrackLength .. " studs")
	print("- Small ramps: " .. #smallRampPositions)
	print("- Big ramps: " .. #bigRampPositions)
	print("- Mud patches: " .. #mudPositions)
	print("- Boost pads: " .. #boostPositions)
	print("- Barriers: " .. #barrierPositions)
end

-- Initialize
local track = createTrack()
populateTrack(track)

print("TrackSystem initialized!")
