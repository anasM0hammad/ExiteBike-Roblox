-- BikeSystem.server.lua
-- Server-side bike mounting and physics (ExciteBike style)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create RemoteEvents
local BikeEvents = Instance.new("Folder")
BikeEvents.Name = "BikeEvents"
BikeEvents.Parent = ReplicatedStorage

local MountBikeEvent = Instance.new("RemoteEvent")
MountBikeEvent.Name = "MountBike"
MountBikeEvent.Parent = BikeEvents

local DismountBikeEvent = Instance.new("RemoteEvent")
DismountBikeEvent.Name = "DismountBike"
DismountBikeEvent.Parent = BikeEvents

local BikeInputEvent = Instance.new("RemoteEvent")
BikeInputEvent.Name = "BikeInput"
BikeInputEvent.Parent = BikeEvents

-- Track players and bikes
local PlayerBikes = {}
local BikeStates = {}

-- Bike physics config (tuned for natural feel)
local BIKE_CONFIG = {
	MaxSpeed = 70,
	BoostMaxSpeed = 95,
	Acceleration = 35,
	Deceleration = 12,
	BrakeForce = 50,
	TurnSpeed = 2.2,
	-- Jump physics (reduced for natural feel)
	BaseJumpMultiplier = 0.6, -- Multiplier applied to ramp's jump force
	MaxJumpVelocity = 25, -- Cap on vertical velocity
	Gravity = 60, -- Gravity for falling
	-- Mud slowdown
	MudSlowdown = 0.5, -- Speed multiplier when in mud
}

-- Create bike model
local function createBike()
	local bike = Instance.new("Model")
	bike.Name = "ExciteBike"

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 1.5, 6)
	body.Color = Color3.fromRGB(255, 50, 50)
	body.Anchored = false
	body.CanCollide = true
	body.Parent = bike

	local frontWheel = Instance.new("Part")
	frontWheel.Name = "FrontWheel"
	frontWheel.Shape = Enum.PartType.Cylinder
	frontWheel.Size = Vector3.new(1, 2, 2)
	frontWheel.Color = Color3.fromRGB(30, 30, 30)
	frontWheel.Anchored = false
	frontWheel.CanCollide = true
	frontWheel.Parent = bike

	local backWheel = Instance.new("Part")
	backWheel.Name = "BackWheel"
	backWheel.Shape = Enum.PartType.Cylinder
	backWheel.Size = Vector3.new(1, 2, 2)
	backWheel.Color = Color3.fromRGB(30, 30, 30)
	backWheel.Anchored = false
	backWheel.CanCollide = true
	backWheel.Parent = bike

	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(50, 50, 50)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Parent = bike

	bike.PrimaryPart = body

	body.CFrame = CFrame.new(0, 2, 0)
	frontWheel.CFrame = CFrame.new(0, 1.5, -2.5) * CFrame.Angles(0, 0, math.rad(90))
	backWheel.CFrame = CFrame.new(0, 1.5, 2.5) * CFrame.Angles(0, 0, math.rad(90))
	seat.CFrame = CFrame.new(0, 3, 0)

	local function weldTo(part, parent)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = parent
	end

	weldTo(frontWheel, body)
	weldTo(backWheel, body)
	weldTo(seat, body)

	local gyro = Instance.new("BodyGyro")
	gyro.Name = "StabilityGyro"
	gyro.MaxTorque = Vector3.new(100000, 100000, 100000)
	gyro.P = 10000
	gyro.D = 500
	gyro.Parent = body

	local velocity = Instance.new("BodyVelocity")
	velocity.Name = "DriveVelocity"
	velocity.MaxForce = Vector3.new(50000, 50000, 50000)
	velocity.Velocity = Vector3.new(0, 0, 0)
	velocity.Parent = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MountPrompt"
	prompt.ActionText = "Ride Bike"
	prompt.ObjectText = "ExciteBike"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.Parent = body

	return bike
end

-- Setup bike
local function setupBike()
	local bike = createBike()

	local spawnRotation = math.rad(-90)
	bike:SetPrimaryPartCFrame(CFrame.new(10, 3, 0) * CFrame.Angles(0, spawnRotation, 0))
	bike.Parent = workspace

	local body = bike.PrimaryPart
	local seat = bike:FindFirstChild("Seat")
	local prompt = body:FindFirstChild("MountPrompt")
	local gyro = body:FindFirstChild("StabilityGyro")
	local driveVelocity = body:FindFirstChild("DriveVelocity")

	-- Bike state
	local bikeState = {
		currentSpeed = 0,
		currentYRotation = spawnRotation,
		verticalVelocity = 0,
		isGrounded = true,
		isInMud = false,
		justLaunchedFromRamp = false,
	}
	BikeStates[bike] = bikeState

	gyro.CFrame = CFrame.Angles(0, spawnRotation, 0)

	-- Check what's under the bike
	local function checkGround()
		local rayOrigin = body.Position
		local rayDirection = Vector3.new(0, -2.5, 0)
		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {bike}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		local result = workspace:Raycast(rayOrigin, rayDirection, rayParams)

		if result then
			local hitPart = result.Instance

			-- Check if on mud
			if hitPart:GetAttribute("IsMud") then
				bikeState.isInMud = true
			else
				bikeState.isInMud = false
			end

			-- Check if on boost pad
			if hitPart:GetAttribute("IsBoost") then
				local boostAmount = hitPart:GetAttribute("BoostAmount") or 20
				bikeState.currentSpeed = math.min(bikeState.currentSpeed + boostAmount * 0.1, BIKE_CONFIG.BoostMaxSpeed)
			end

			-- Check if on ramp and moving fast enough
			if hitPart:GetAttribute("IsRamp") then
				local rampJumpForce = hitPart:GetAttribute("JumpForce") or 20
				local speedRatio = bikeState.currentSpeed / BIKE_CONFIG.MaxSpeed

				-- Only jump if going fast enough and not already jumping
				if speedRatio > 0.25 and bikeState.isGrounded and not bikeState.justLaunchedFromRamp then
					-- Calculate jump velocity based on speed and ramp force
					local jumpVel = rampJumpForce * speedRatio * BIKE_CONFIG.BaseJumpMultiplier
					jumpVel = math.min(jumpVel, BIKE_CONFIG.MaxJumpVelocity)
					bikeState.verticalVelocity = jumpVel
					bikeState.isGrounded = false
					bikeState.justLaunchedFromRamp = true
				end
			else
				bikeState.justLaunchedFromRamp = false
			end

			-- Grounded
			if bikeState.verticalVelocity <= 0 then
				bikeState.isGrounded = true
				bikeState.verticalVelocity = 0
			end

			return true
		else
			-- In the air
			bikeState.isGrounded = false
			bikeState.isInMud = false
			return false
		end
	end

	-- Mounting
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

	-- Seat occupancy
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
						bikeState.currentSpeed = 0
						driveVelocity.Velocity = Vector3.new(0, 0, 0)
						break
					end
				end
			end
		end)
	end

	-- Handle input
	BikeInputEvent.OnServerEvent:Connect(function(player, isAccelerating, isBraking, isBoosting, steer)
		local playerBike = PlayerBikes[player]
		if not playerBike or playerBike ~= bike then return end

		local bikeBody = playerBike.PrimaryPart
		if not bikeBody then return end

		local state = BikeStates[bike]
		if not state then return end

		local dt = 0.016

		-- Check ground state
		checkGround()

		-- Determine effective max speed
		local maxSpeed = isBoosting and BIKE_CONFIG.BoostMaxSpeed or BIKE_CONFIG.MaxSpeed

		-- Apply mud slowdown
		if state.isInMud then
			maxSpeed = maxSpeed * BIKE_CONFIG.MudSlowdown
		end

		-- Handle acceleration/braking
		if isAccelerating then
			local accel = isBoosting and BIKE_CONFIG.Acceleration * 1.4 or BIKE_CONFIG.Acceleration
			-- Slower acceleration in mud
			if state.isInMud then
				accel = accel * 0.5
			end
			state.currentSpeed = math.min(state.currentSpeed + accel * dt, maxSpeed)
		elseif isBraking then
			state.currentSpeed = math.max(state.currentSpeed - BIKE_CONFIG.BrakeForce * dt, 0)
		else
			-- Natural deceleration (faster in mud)
			local decel = state.isInMud and BIKE_CONFIG.Deceleration * 2 or BIKE_CONFIG.Deceleration
			state.currentSpeed = math.max(state.currentSpeed - decel * dt, 0)
		end

		-- Clamp speed if in mud
		if state.isInMud and state.currentSpeed > maxSpeed then
			state.currentSpeed = math.max(state.currentSpeed - BIKE_CONFIG.BrakeForce * dt, maxSpeed)
		end

		-- Steering (only when moving)
		if state.currentSpeed > 3 then
			local turnAmount = steer * BIKE_CONFIG.TurnSpeed * dt
			local speedFactor = 1 - (state.currentSpeed / BIKE_CONFIG.BoostMaxSpeed) * 0.3
			state.currentYRotation = state.currentYRotation - (turnAmount * speedFactor)
		end

		-- Update gyro
		gyro.CFrame = CFrame.Angles(0, state.currentYRotation, 0)

		-- Calculate forward direction
		local forwardX = -math.sin(state.currentYRotation)
		local forwardZ = -math.cos(state.currentYRotation)
		local forwardVector = Vector3.new(forwardX, 0, forwardZ)

		-- Apply gravity when in air
		if not state.isGrounded then
			state.verticalVelocity = state.verticalVelocity - BIKE_CONFIG.Gravity * dt
		end

		-- Apply velocity
		local horizontalVelocity = forwardVector * state.currentSpeed
		local finalVelocity = Vector3.new(horizontalVelocity.X, state.verticalVelocity, horizontalVelocity.Z)
		driveVelocity.Velocity = finalVelocity
	end)

	return bike
end

-- Initialize
local bike = setupBike()

-- Cleanup
Players.PlayerRemoving:Connect(function(player)
	PlayerBikes[player] = nil
end)

print("BikeSystem initialized!")
