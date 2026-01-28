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

	-- Main body - oriented so Z is the long axis (forward/backward)
	-- Size: X=width, Y=height, Z=length
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 1.5, 6) -- 3 wide, 6 long
	body.Color = Color3.fromRGB(255, 50, 50)
	body.Anchored = false
	body.CanCollide = true
	body.Parent = bike

	-- Front wheel (at front of bike, -Z direction)
	local frontWheel = Instance.new("Part")
	frontWheel.Name = "FrontWheel"
	frontWheel.Shape = Enum.PartType.Cylinder
	frontWheel.Size = Vector3.new(1, 2, 2)
	frontWheel.Color = Color3.fromRGB(30, 30, 30)
	frontWheel.Anchored = false
	frontWheel.CanCollide = true
	frontWheel.Parent = bike

	-- Back wheel (at back of bike, +Z direction)
	local backWheel = Instance.new("Part")
	backWheel.Name = "BackWheel"
	backWheel.Shape = Enum.PartType.Cylinder
	backWheel.Size = Vector3.new(1, 2, 2)
	backWheel.Color = Color3.fromRGB(30, 30, 30)
	backWheel.Anchored = false
	backWheel.CanCollide = true
	backWheel.Parent = bike

	-- Seat on top of body, facing forward (-Z is forward in Roblox)
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(50, 50, 50)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Parent = bike

	-- Set primary part before positioning
	bike.PrimaryPart = body

	-- Position all parts (body at origin, others relative to it)
	-- No rotation at creation - we rotate the whole model at spawn
	body.CFrame = CFrame.new(0, 2, 0)
	-- Front wheel: in front (-Z), below body center
	frontWheel.CFrame = CFrame.new(0, 1.5, -2.5) * CFrame.Angles(0, 0, math.rad(90))
	-- Back wheel: behind (+Z), below body center
	backWheel.CFrame = CFrame.new(0, 1.5, 2.5) * CFrame.Angles(0, 0, math.rad(90))
	-- Seat: on top of body, no rotation (inherits from model)
	seat.CFrame = CFrame.new(0, 3, 0)

	-- Weld everything to body
	local function weldTo(part, parent)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = parent
	end

	weldTo(frontWheel, body)
	weldTo(backWheel, body)
	weldTo(seat, body)

	-- Add BodyGyro to keep bike upright and handle steering
	local gyro = Instance.new("BodyGyro")
	gyro.Name = "StabilityGyro"
	gyro.MaxTorque = Vector3.new(100000, 100000, 100000)
	gyro.P = 10000
	gyro.D = 500
	gyro.CFrame = CFrame.Angles(0, math.rad(90), 0) -- Start facing +X (track direction)
	gyro.Parent = body

	-- Add BodyVelocity for movement (starts at zero)
	local velocity = Instance.new("BodyVelocity")
	velocity.Name = "DriveVelocity"
	velocity.MaxForce = Vector3.new(50000, 0, 50000)
	velocity.Velocity = Vector3.new(0, 0, 0)
	velocity.Parent = body

	-- Add proximity prompt for mounting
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

	-- Spawn bike facing +X direction (along the track)
	-- Rotate 90 degrees around Y so LookVector points to +X
	bike:SetPrimaryPartCFrame(CFrame.new(10, 3, 0) * CFrame.Angles(0, math.rad(-90), 0))
	bike.Parent = workspace

	local body = bike.PrimaryPart
	local seat = bike:FindFirstChild("Seat")
	local prompt = body:FindFirstChild("MountPrompt")

	-- Store initial facing direction for gyro
	local currentYRotation = math.rad(-90) -- Facing +X

	-- Handle proximity prompt (mount)
	if prompt then
		prompt.Triggered:Connect(function(player)
			if seat.Occupant then return end -- Already occupied

			local character = player.Character
			if not character then return end

			local humanoid = character:FindFirstChild("Humanoid")
			if not humanoid then return end

			-- Sit the player
			seat:Sit(humanoid)
		end)
	end

	-- Track seat occupancy changes
	if seat then
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occupant = seat.Occupant
			if occupant then
				-- Player mounted
				local character = occupant.Parent
				local player = Players:GetPlayerFromCharacter(character)
				if player then
					PlayerBikes[player] = bike
					-- Hide mount prompt while occupied
					prompt.Enabled = false
					-- Send current rotation so client knows orientation
					MountBikeEvent:FireClient(player, bike, currentYRotation)
				end
			else
				-- Player dismounted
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

	-- Handle bike movement from client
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

		-- Apply steering (update Y rotation)
		local turnSpeed = 1.5
		currentYRotation = currentYRotation - (steer * turnSpeed * 0.016)

		-- Update gyro to new facing direction
		stabilityGyro.CFrame = CFrame.Angles(0, currentYRotation, 0)

		-- Calculate forward direction from current rotation
		local forwardX = math.cos(currentYRotation + math.rad(90))
		local forwardZ = math.sin(currentYRotation + math.rad(90))
		local forwardVector = Vector3.new(forwardX, 0, forwardZ)

		-- Calculate speed (throttle: -1.5 to 1.5 with boost)
		local maxSpeed = 60
		local speed = throttle * maxSpeed

		-- Apply velocity in forward direction
		driveVelocity.Velocity = forwardVector * speed
	end)

	return bike
end

-- Initialize
local bike = setupBike()

-- Clean up when player leaves
Players.PlayerRemoving:Connect(function(player)
	PlayerBikes[player] = nil
end)

print("BikeSystem initialized!")
