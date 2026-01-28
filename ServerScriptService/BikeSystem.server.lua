-- BikeSystem.server.lua
-- Server-side bike mounting and physics

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create RemoteEvents for client-server communication
local BikeEvents = Instance.new("Folder")
BikeEvents.Name = "BikeEvents"
BikeEvents.Parent = ReplicatedStorage

local MountBikeEvent = Instance.new("RemoteEvent")
MountBikeEvent.Name = "MountBike"
MountBikeEvent.Parent = BikeEvents

local DismountBikeEvent = Instance.new("RemoteEvent")
DismountBikeEvent.Name = "DismountBike"
DismountBikeEvent.Parent = BikeEvents

-- Track which player is on which bike
local PlayerBikes = {}

-- Create a simple bike model
local function createBike()
	local bike = Instance.new("Model")
	bike.Name = "ExciteBike"

	-- Main body - long in Z axis (forward/backward direction)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 1.5, 6)
	body.Color = Color3.fromRGB(255, 50, 50)
	body.Anchored = false
	body.CanCollide = true
	body.Parent = bike

	-- Front wheel
	local frontWheel = Instance.new("Part")
	frontWheel.Name = "FrontWheel"
	frontWheel.Shape = Enum.PartType.Cylinder
	frontWheel.Size = Vector3.new(1, 2, 2)
	frontWheel.Color = Color3.fromRGB(30, 30, 30)
	frontWheel.Anchored = false
	frontWheel.CanCollide = true
	frontWheel.Parent = bike

	-- Back wheel
	local backWheel = Instance.new("Part")
	backWheel.Name = "BackWheel"
	backWheel.Shape = Enum.PartType.Cylinder
	backWheel.Size = Vector3.new(1, 2, 2)
	backWheel.Color = Color3.fromRGB(30, 30, 30)
	backWheel.Anchored = false
	backWheel.CanCollide = true
	backWheel.Parent = bike

	-- Seat
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(50, 50, 50)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Parent = bike

	bike.PrimaryPart = body

	-- Position parts - all relative, no rotation yet
	body.CFrame = CFrame.new(0, 2, 0)
	frontWheel.CFrame = CFrame.new(0, 1.5, -2.5) * CFrame.Angles(0, 0, math.rad(90))
	backWheel.CFrame = CFrame.new(0, 1.5, 2.5) * CFrame.Angles(0, 0, math.rad(90))
	seat.CFrame = CFrame.new(0, 3, 0)

	-- Weld all parts to body
	local function weldTo(part, parent)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = parent
	end

	weldTo(frontWheel, body)
	weldTo(backWheel, body)
	weldTo(seat, body)

	-- BodyGyro keeps bike upright and controls steering
	local gyro = Instance.new("BodyGyro")
	gyro.Name = "StabilityGyro"
	gyro.MaxTorque = Vector3.new(100000, 100000, 100000)
	gyro.P = 10000
	gyro.D = 500
	gyro.CFrame = CFrame.new()
	gyro.Parent = body

	-- BodyVelocity controls movement
	local velocity = Instance.new("BodyVelocity")
	velocity.Name = "DriveVelocity"
	velocity.MaxForce = Vector3.new(50000, 0, 50000)
	velocity.Velocity = Vector3.new(0, 0, 0)
	velocity.Parent = body

	-- Proximity prompt for mounting
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MountPrompt"
	prompt.ActionText = "Ride Bike"
	prompt.ObjectText = "ExciteBike"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.Parent = body

	return bike
end

-- Setup bike in workspace
local function setupBike()
	local bike = createBike()

	-- Spawn facing +X (along the track)
	-- Y rotation of -90 degrees makes LookVector point to +X
	local spawnRotation = math.rad(-90)
	bike:SetPrimaryPartCFrame(CFrame.new(10, 3, 0) * CFrame.Angles(0, spawnRotation, 0))
	bike.Parent = workspace

	local body = bike.PrimaryPart
	local seat = bike:FindFirstChild("Seat")
	local prompt = body:FindFirstChild("MountPrompt")
	local gyro = body:FindFirstChild("StabilityGyro")

	-- Track current Y rotation (in radians)
	local currentYRotation = spawnRotation

	-- Set initial gyro orientation
	gyro.CFrame = CFrame.Angles(0, currentYRotation, 0)

	-- Handle mounting
	if prompt then
		prompt.Triggered:Connect(function(player)
			if seat.Occupant then return end

			local character = player.Character
			if not character then return end

			local humanoid = character:FindFirstChild("Humanoid")
			if not humanoid then return end

			seat:Sit(humanoid)
		end)
	end

	-- Track seat occupancy
	if seat then
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occupant = seat.Occupant
			if occupant then
				local character = occupant.Parent
				local player = Players:GetPlayerFromCharacter(character)
				if player then
					PlayerBikes[player] = bike
					prompt.Enabled = false
					MountBikeEvent:FireClient(player, bike)
				end
			else
				for player, playerBike in pairs(PlayerBikes) do
					if playerBike == bike then
						PlayerBikes[player] = nil
						prompt.Enabled = true
						DismountBikeEvent:FireClient(player)
						-- Stop the bike
						local driveVelocity = body:FindFirstChild("DriveVelocity")
						if driveVelocity then
							driveVelocity.Velocity = Vector3.new(0, 0, 0)
						end
						break
					end
				end
			end
		end)
	end

	-- Handle input from client
	local BikeInputEvent = Instance.new("RemoteEvent")
	BikeInputEvent.Name = "BikeInput"
	BikeInputEvent.Parent = BikeEvents

	BikeInputEvent.OnServerEvent:Connect(function(player, throttle, steer)
		local playerBike = PlayerBikes[player]
		if not playerBike or playerBike ~= bike then return end

		local bikeBody = playerBike.PrimaryPart
		if not bikeBody then return end

		local driveVelocity = bikeBody:FindFirstChild("DriveVelocity")
		local stabilityGyro = bikeBody:FindFirstChild("StabilityGyro")

		if not driveVelocity or not stabilityGyro then return end

		-- Steering: A (steer=-1) should turn left, D (steer=1) should turn right
		-- In Roblox, positive Y rotation = counter-clockwise from above = turning left
		-- So: A (left) needs positive rotation change, D (right) needs negative
		local turnSpeed = 2.0
		currentYRotation = currentYRotation - (steer * turnSpeed * 0.016)

		-- Update gyro to rotate the bike visually
		stabilityGyro.CFrame = CFrame.Angles(0, currentYRotation, 0)

		-- Calculate forward direction based on current Y rotation
		-- In Roblox: at Y=0, forward is -Z. We use the standard rotation formula.
		-- forward = (-sin(Y), 0, -cos(Y))
		local forwardX = -math.sin(currentYRotation)
		local forwardZ = -math.cos(currentYRotation)
		local forwardVector = Vector3.new(forwardX, 0, forwardZ)

		-- Apply speed
		local maxSpeed = 60
		local speed = throttle * maxSpeed

		driveVelocity.Velocity = forwardVector * speed
	end)

	return bike
end

-- Initialize
local bike = setupBike()

-- Clean up
Players.PlayerRemoving:Connect(function(player)
	PlayerBikes[player] = nil
end)

print("BikeSystem initialized!")
