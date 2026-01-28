-- BikeSystem.server.lua
-- Arcade-style bike physics like ExciteBike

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

-- ARCADE PHYSICS CONFIG (Fast and Fun!)
local BIKE_CONFIG = {
	-- Speed (INCREASED)
	MaxSpeed = 85,
	BoostMaxSpeed = 120,
	Acceleration = 45,
	Deceleration = 8,
	BrakeForce = 55,
	TurnSpeed = 2.5,

	-- Jump physics (Arcade feel - floaty and fun)
	JumpMultiplier = 1.0,
	MaxJumpVelocity = 40,
	Gravity = 65,
	AirControl = 0.3, -- Some control while airborne

	-- Mud physics (Drag, NOT stop)
	MudSpeedMultiplier = 0.4, -- Reduce speed TO 40% over time
	MudDragRate = 25, -- How fast speed reduces in mud
	MudMinSpeed = 15, -- Never go below this in mud
}

-- Create bike model
local function createBike()
	local bike = Instance.new("Model")
	bike.Name = "ExciteBike"

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 1.5, 6)
	body.Color = Color3.fromRGB(255, 60, 20)
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = false
	body.CanCollide = true
	body.Parent = bike

	local frontWheel = Instance.new("Part")
	frontWheel.Name = "FrontWheel"
	frontWheel.Shape = Enum.PartType.Cylinder
	frontWheel.Size = Vector3.new(1, 2.2, 2.2)
	frontWheel.Color = Color3.fromRGB(25, 25, 25)
	frontWheel.Material = Enum.Material.Rubber
	frontWheel.Anchored = false
	frontWheel.CanCollide = true
	frontWheel.Parent = bike

	local backWheel = Instance.new("Part")
	backWheel.Name = "BackWheel"
	backWheel.Shape = Enum.PartType.Cylinder
	backWheel.Size = Vector3.new(1, 2.2, 2.2)
	backWheel.Color = Color3.fromRGB(25, 25, 25)
	backWheel.Material = Enum.Material.Rubber
	backWheel.Anchored = false
	backWheel.CanCollide = true
	backWheel.Parent = bike

	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(40, 40, 40)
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

	-- Gyro for stability and steering
	local gyro = Instance.new("BodyGyro")
	gyro.Name = "StabilityGyro"
	gyro.MaxTorque = Vector3.new(100000, 100000, 100000)
	gyro.P = 15000
	gyro.D = 800
	gyro.Parent = body

	-- Velocity for movement
	local velocity = Instance.new("BodyVelocity")
	velocity.Name = "DriveVelocity"
	velocity.MaxForce = Vector3.new(80000, 80000, 80000)
	velocity.Velocity = Vector3.new(0, 0, 0)
	velocity.Parent = body

	-- Mount prompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MountPrompt"
	prompt.ActionText = "Ride"
	prompt.ObjectText = "ExciteBike"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 10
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
		isOnRamp = false,
		rampAngle = 0,
	}
	BikeStates[bike] = bikeState

	gyro.CFrame = CFrame.Angles(0, spawnRotation, 0)

	-- Ground and obstacle detection
	local function checkEnvironment()
		local rayOrigin = body.Position
		local rayDirection = Vector3.new(0, -3, 0)
		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {bike}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		local result = workspace:Raycast(rayOrigin, rayDirection, rayParams)

		-- Reset states
		bikeState.isInMud = false
		bikeState.isOnRamp = false

		if result then
			local hitPart = result.Instance
			local surfaceNormal = result.Normal

			-- Check surface angle for ramp detection
			local groundAngle = math.deg(math.acos(surfaceNormal.Y))

			-- MUD CHECK (by attribute)
			if hitPart:GetAttribute("IsMud") then
				bikeState.isInMud = true
			end

			-- RAMP CHECK (by attribute OR by angle)
			if hitPart:GetAttribute("IsRamp") then
				bikeState.isOnRamp = true
				bikeState.rampAngle = groundAngle

				local rampForce = hitPart:GetAttribute("JumpForce") or 30
				local speedRatio = math.min(bikeState.currentSpeed / BIKE_CONFIG.MaxSpeed, 1.5)

				-- Launch off ramp at the peak (when surface angle is steep)
				if groundAngle > 25 and bikeState.isGrounded and speedRatio > 0.2 then
					-- Calculate jump based on speed and ramp angle
					local angleBonus = groundAngle / 45 -- Higher angle = more lift
					local jumpVel = rampForce * speedRatio * angleBonus * BIKE_CONFIG.JumpMultiplier
					jumpVel = math.min(jumpVel, BIKE_CONFIG.MaxJumpVelocity)

					bikeState.verticalVelocity = jumpVel
					bikeState.isGrounded = false
				end
			end

			-- Ground state
			if bikeState.verticalVelocity <= 0 and not bikeState.isOnRamp then
				bikeState.isGrounded = true
				bikeState.verticalVelocity = 0
			elseif bikeState.isOnRamp and bikeState.verticalVelocity <= 0 then
				-- On ramp surface, follow it
				bikeState.isGrounded = true
			end

			return true
		else
			bikeState.isGrounded = false
			return false
		end
	end

	-- Wall collision check
	local function checkWallCollision()
		local forwardX = -math.sin(bikeState.currentYRotation)
		local forwardZ = -math.cos(bikeState.currentYRotation)
		local forwardDir = Vector3.new(forwardX, 0, forwardZ)

		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {bike}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		-- Check ahead
		local result = workspace:Raycast(body.Position, forwardDir * 5, rayParams)
		if result and result.Instance:GetAttribute("IsWall") then
			return true, result.Distance
		end
		return false, 0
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

	-- Main input handler
	BikeInputEvent.OnServerEvent:Connect(function(player, isAccelerating, isBraking, isBoosting, steer)
		local playerBike = PlayerBikes[player]
		if not playerBike or playerBike ~= bike then return end

		local state = BikeStates[bike]
		if not state then return end

		local dt = 0.016

		-- Check environment
		checkEnvironment()
		local wallHit, wallDist = checkWallCollision()

		-- Wall collision - rapid deceleration
		if wallHit and wallDist < 3 then
			state.currentSpeed = state.currentSpeed * 0.7 -- Bounce back effect
			if state.currentSpeed < 5 then
				state.currentSpeed = 0
			end
		end

		-- Determine max speed and acceleration
		local maxSpeed = isBoosting and BIKE_CONFIG.BoostMaxSpeed or BIKE_CONFIG.MaxSpeed
		local accel = isBoosting and BIKE_CONFIG.Acceleration * 1.4 or BIKE_CONFIG.Acceleration

		-- MUD PHYSICS (Gradual drag, never full stop)
		if state.isInMud then
			-- Target speed in mud
			local mudTargetSpeed = math.max(state.currentSpeed * BIKE_CONFIG.MudSpeedMultiplier, BIKE_CONFIG.MudMinSpeed)

			-- Gradually reduce toward target (drag effect)
			if state.currentSpeed > mudTargetSpeed then
				state.currentSpeed = state.currentSpeed - BIKE_CONFIG.MudDragRate * dt
				state.currentSpeed = math.max(state.currentSpeed, mudTargetSpeed)
			end

			-- Can still accelerate, but slower
			if isAccelerating then
				state.currentSpeed = math.min(state.currentSpeed + accel * 0.3 * dt, mudTargetSpeed + 10)
			end
		else
			-- Normal physics
			if isAccelerating and not wallHit then
				state.currentSpeed = math.min(state.currentSpeed + accel * dt, maxSpeed)
			elseif isBraking then
				state.currentSpeed = math.max(state.currentSpeed - BIKE_CONFIG.BrakeForce * dt, 0)
			else
				state.currentSpeed = math.max(state.currentSpeed - BIKE_CONFIG.Deceleration * dt, 0)
			end
		end

		-- Steering
		local steerMultiplier = state.isGrounded and 1.0 or BIKE_CONFIG.AirControl
		if state.currentSpeed > 2 then
			local turnAmount = steer * BIKE_CONFIG.TurnSpeed * steerMultiplier * dt
			local speedFactor = 1 - (state.currentSpeed / BIKE_CONFIG.BoostMaxSpeed) * 0.2
			state.currentYRotation = state.currentYRotation - (turnAmount * speedFactor)
		end

		-- Update gyro
		gyro.CFrame = CFrame.Angles(0, state.currentYRotation, 0)

		-- Calculate movement direction
		local forwardX = -math.sin(state.currentYRotation)
		local forwardZ = -math.cos(state.currentYRotation)
		local forwardVector = Vector3.new(forwardX, 0, forwardZ)

		-- Gravity when airborne
		if not state.isGrounded then
			state.verticalVelocity = state.verticalVelocity - BIKE_CONFIG.Gravity * dt
			-- Terminal velocity
			state.verticalVelocity = math.max(state.verticalVelocity, -60)
		end

		-- Apply final velocity
		local horizontalVelocity = forwardVector * state.currentSpeed
		local finalVelocity = Vector3.new(horizontalVelocity.X, state.verticalVelocity, horizontalVelocity.Z)
		driveVelocity.Velocity = finalVelocity
	end)

	return bike
end

-- Initialize
local bike = setupBike()

Players.PlayerRemoving:Connect(function(player)
	PlayerBikes[player] = nil
end)

print("BikeSystem initialized - Arcade Mode!")
