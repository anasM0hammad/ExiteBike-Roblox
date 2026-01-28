-- BikeSystem.server.lua
-- Server-side bike physics with natural mud drag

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

-- Bike physics config (SLOWER SPEEDS)
local BIKE_CONFIG = {
	MaxSpeed = 50,           -- Reduced from 70
	BoostMaxSpeed = 70,      -- Reduced from 95
	Acceleration = 28,       -- Slightly slower acceleration
	Deceleration = 10,
	BrakeForce = 45,
	TurnSpeed = 2.0,

	-- Jump physics (natural feel)
	BaseJumpMultiplier = 0.7,
	MaxJumpVelocity = 20,
	Gravity = 50,

	-- Mud physics (natural drag)
	MudMaxSpeed = 20,        -- Very slow in mud
	MudDrag = 35,            -- Strong drag force
	MudAcceleration = 12,    -- Hard to accelerate in mud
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

			-- Check if on ramp
			if hitPart:GetAttribute("IsRamp") then
				local rampJumpForce = hitPart:GetAttribute("JumpForce") or 15
				local speedRatio = bikeState.currentSpeed / BIKE_CONFIG.MaxSpeed

				if speedRatio > 0.2 and bikeState.isGrounded and not bikeState.justLaunchedFromRamp then
					local jumpVel = rampJumpForce * speedRatio * BIKE_CONFIG.BaseJumpMultiplier
					jumpVel = math.min(jumpVel, BIKE_CONFIG.MaxJumpVelocity)
					bikeState.verticalVelocity = jumpVel
					bikeState.isGrounded = false
					bikeState.justLaunchedFromRamp = true
				end
			else
				bikeState.justLaunchedFromRamp = false
			end

			-- Check if hit wall (stop completely)
			if hitPart:GetAttribute("IsWall") then
				bikeState.currentSpeed = 0
			end

			-- Grounded check
			if bikeState.verticalVelocity <= 0 then
				bikeState.isGrounded = true
				bikeState.verticalVelocity = 0
			end

			return true
		else
			bikeState.isGrounded = false
			bikeState.isInMud = false
			return false
		end
	end

	-- Check for wall collision (front raycast)
	local function checkWallAhead()
		local forwardX = -math.sin(bikeState.currentYRotation)
		local forwardZ = -math.cos(bikeState.currentYRotation)
		local forwardDir = Vector3.new(forwardX, 0, forwardZ)

		local rayOrigin = body.Position
		local rayDirection = forwardDir * 4 -- Check 4 studs ahead

		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {bike}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		local result = workspace:Raycast(rayOrigin, rayDirection, rayParams)

		if result and result.Instance:GetAttribute("IsWall") then
			return true
		end
		return false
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

		-- Check ground and walls
		checkGround()
		local wallAhead = checkWallAhead()

		-- If wall ahead, stop
		if wallAhead and state.currentSpeed > 0 then
			state.currentSpeed = math.max(state.currentSpeed - 100 * dt, 0)
		end

		-- Determine physics based on terrain
		local maxSpeed, accel, drag

		if state.isInMud then
			-- MUD: Heavy drag, low max speed, hard to accelerate
			maxSpeed = BIKE_CONFIG.MudMaxSpeed
			accel = BIKE_CONFIG.MudAcceleration
			drag = BIKE_CONFIG.MudDrag
		else
			-- NORMAL: Regular physics
			maxSpeed = isBoosting and BIKE_CONFIG.BoostMaxSpeed or BIKE_CONFIG.MaxSpeed
			accel = isBoosting and BIKE_CONFIG.Acceleration * 1.3 or BIKE_CONFIG.Acceleration
			drag = BIKE_CONFIG.Deceleration
		end

		-- Handle acceleration/braking
		if isAccelerating and not wallAhead then
			state.currentSpeed = math.min(state.currentSpeed + accel * dt, maxSpeed)
		elseif isBraking then
			state.currentSpeed = math.max(state.currentSpeed - BIKE_CONFIG.BrakeForce * dt, 0)
		else
			-- Natural deceleration / mud drag
			state.currentSpeed = math.max(state.currentSpeed - drag * dt, 0)
		end

		-- Apply extra mud drag when above mud max speed
		if state.isInMud and state.currentSpeed > BIKE_CONFIG.MudMaxSpeed then
			local extraDrag = (state.currentSpeed - BIKE_CONFIG.MudMaxSpeed) * 0.1
			state.currentSpeed = state.currentSpeed - extraDrag
		end

		-- Steering (only when moving)
		if state.currentSpeed > 2 then
			local turnAmount = steer * BIKE_CONFIG.TurnSpeed * dt
			local speedFactor = 1 - (state.currentSpeed / BIKE_CONFIG.BoostMaxSpeed) * 0.25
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
