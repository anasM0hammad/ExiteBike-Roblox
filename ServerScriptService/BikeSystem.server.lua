-- BikeSystem.server.lua
-- FAST arcade bike physics - ExciteBike style!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Events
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

local PlayerBikes = {}
local BikeStates = {}

-- FAST ARCADE PHYSICS!
local CONFIG = {
	-- SPEED (FAST!)
	MaxSpeed = 130,
	BoostMaxSpeed = 180,
	Acceleration = 80,
	Deceleration = 12,
	BrakeForce = 70,
	TurnSpeed = 3.0,

	-- JUMP (Fun arcade feel)
	JumpMultiplier = 1.2,
	MaxJumpVelocity = 55,
	Gravity = 90,
	AirControl = 0.4,

	-- MUD (Drag only, never stop)
	MudDrag = 40,
	MudMinSpeed = 25,
}

local function createBike()
	local bike = Instance.new("Model")
	bike.Name = "ExciteBike"

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(3, 1.5, 6)
	body.Color = Color3.fromRGB(255, 50, 0)
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = false
	body.CanCollide = true
	body.Parent = bike

	local frontWheel = Instance.new("Part")
	frontWheel.Name = "FrontWheel"
	frontWheel.Shape = Enum.PartType.Cylinder
	frontWheel.Size = Vector3.new(1, 2.5, 2.5)
	frontWheel.Color = Color3.fromRGB(20, 20, 20)
	frontWheel.Material = Enum.Material.Rubber
	frontWheel.Anchored = false
	frontWheel.CanCollide = true
	frontWheel.Parent = bike

	local backWheel = Instance.new("Part")
	backWheel.Name = "BackWheel"
	backWheel.Shape = Enum.PartType.Cylinder
	backWheel.Size = Vector3.new(1, 2.5, 2.5)
	backWheel.Color = Color3.fromRGB(20, 20, 20)
	backWheel.Material = Enum.Material.Rubber
	backWheel.Anchored = false
	backWheel.CanCollide = true
	backWheel.Parent = bike

	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(30, 30, 30)
	seat.Anchored = false
	seat.CanCollide = false
	seat.Parent = bike

	bike.PrimaryPart = body

	body.CFrame = CFrame.new(0, 2.5, 0)
	frontWheel.CFrame = CFrame.new(0, 2, -2.5) * CFrame.Angles(0, 0, math.rad(90))
	backWheel.CFrame = CFrame.new(0, 2, 2.5) * CFrame.Angles(0, 0, math.rad(90))
	seat.CFrame = CFrame.new(0, 3.5, 0)

	local function weld(p1, p2)
		local w = Instance.new("WeldConstraint")
		w.Part0 = p1
		w.Part1 = p2
		w.Parent = p1
	end
	weld(body, frontWheel)
	weld(body, backWheel)
	weld(body, seat)

	local gyro = Instance.new("BodyGyro")
	gyro.Name = "Gyro"
	gyro.MaxTorque = Vector3.new(100000, 100000, 100000)
	gyro.P = 20000
	gyro.D = 1000
	gyro.Parent = body

	local vel = Instance.new("BodyVelocity")
	vel.Name = "Velocity"
	vel.MaxForce = Vector3.new(100000, 100000, 100000)
	vel.Velocity = Vector3.zero
	vel.Parent = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Ride"
	prompt.ObjectText = "EXCITEBIKE"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 12
	prompt.Parent = body

	return bike
end

local function setupBike()
	local bike = createBike()
	local spawnRot = math.rad(-90)
	bike:SetPrimaryPartCFrame(CFrame.new(15, 4, 0) * CFrame.Angles(0, spawnRot, 0))
	bike.Parent = workspace

	local body = bike.PrimaryPart
	local seat = bike:FindFirstChild("Seat")
	local prompt = body:FindFirstChild("ProximityPrompt") or body:FindFirstChildOfClass("ProximityPrompt")
	local gyro = body:FindFirstChild("Gyro")
	local vel = body:FindFirstChild("Velocity")

	local state = {
		speed = 0,
		yRot = spawnRot,
		vertVel = 0,
		grounded = true,
		inMud = false,
		onRamp = false,
		lastY = 4,
	}
	BikeStates[bike] = state
	gyro.CFrame = CFrame.Angles(0, spawnRot, 0)

	-- Environment check
	local function checkEnv()
		local origin = body.Position
		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {bike}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		-- Down ray
		local downRay = workspace:Raycast(origin, Vector3.new(0, -4, 0), rayParams)

		state.inMud = false
		state.onRamp = false

		if downRay then
			local hit = downRay.Instance
			local dist = downRay.Distance
			local normal = downRay.Normal

			-- Ground angle
			local groundAngle = math.deg(math.acos(math.clamp(normal.Y, -1, 1)))

			-- Mud check
			if hit:GetAttribute("IsMud") then
				state.inMud = true
			end

			-- Ramp check - if on angled surface or ramp attribute
			if hit:GetAttribute("IsRamp") or groundAngle > 10 then
				state.onRamp = true

				-- At ramp top, launch!
				if hit:GetAttribute("IsRampTop") and state.grounded then
					local rampHeight = hit:GetAttribute("RampHeight") or 5
					local speedRatio = math.min(state.speed / CONFIG.MaxSpeed, 1.5)

					if speedRatio > 0.15 then
						local jumpForce = (rampHeight * 4 + 15) * speedRatio * CONFIG.JumpMultiplier
						jumpForce = math.min(jumpForce, CONFIG.MaxJumpVelocity)
						state.vertVel = jumpForce
						state.grounded = false
					end
				end
			end

			-- Grounded
			if dist < 3.5 and state.vertVel <= 0 then
				state.grounded = true
				state.vertVel = 0
				state.lastY = downRay.Position.Y + 2.5
			end
		else
			state.grounded = false
		end

		-- Wall check (forward)
		local fwdX = -math.sin(state.yRot)
		local fwdZ = -math.cos(state.yRot)
		local fwd = Vector3.new(fwdX, 0, fwdZ)
		local wallRay = workspace:Raycast(origin, fwd * 5, rayParams)

		if wallRay and wallRay.Instance:GetAttribute("IsWall") then
			return true, wallRay.Distance
		end
		return false, 0
	end

	-- Prompt
	prompt.Triggered:Connect(function(player)
		if seat.Occupant then return end
		local char = player.Character
		if char and char:FindFirstChild("Humanoid") then
			seat:Sit(char.Humanoid)
		end
	end)

	-- Seat
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local player = Players:GetPlayerFromCharacter(occ.Parent)
			if player then
				PlayerBikes[player] = bike
				prompt.Enabled = false
				MountBikeEvent:FireClient(player, bike)
			end
		else
			for p, b in pairs(PlayerBikes) do
				if b == bike then
					PlayerBikes[p] = nil
					prompt.Enabled = true
					DismountBikeEvent:FireClient(p)
					state.speed = 0
					vel.Velocity = Vector3.zero
					break
				end
			end
		end
	end)

	-- Input
	BikeInputEvent.OnServerEvent:Connect(function(player, accel, brake, boost, steer)
		if PlayerBikes[player] ~= bike then return end

		local dt = 0.016
		local wallHit, wallDist = checkEnv()

		-- Wall collision
		if wallHit and wallDist < 3 then
			state.speed = state.speed * 0.5
			if state.speed < 10 then state.speed = 0 end
		end

		-- Max speed
		local maxSpd = boost and CONFIG.BoostMaxSpeed or CONFIG.MaxSpeed
		local acc = boost and CONFIG.Acceleration * 1.5 or CONFIG.Acceleration

		-- MUD - drag only, never stop!
		if state.inMud then
			-- Apply drag
			state.speed = state.speed - CONFIG.MudDrag * dt
			-- Never go below minimum
			if state.speed < CONFIG.MudMinSpeed then
				state.speed = CONFIG.MudMinSpeed
			end
			-- Can still accelerate slowly
			if accel then
				state.speed = state.speed + acc * 0.25 * dt
			end
		else
			-- Normal
			if accel and not wallHit then
				state.speed = math.min(state.speed + acc * dt, maxSpd)
			elseif brake then
				state.speed = math.max(state.speed - CONFIG.BrakeForce * dt, 0)
			else
				state.speed = math.max(state.speed - CONFIG.Deceleration * dt, 0)
			end
		end

		-- Steering
		local steerMult = state.grounded and 1.0 or CONFIG.AirControl
		if state.speed > 5 then
			local turn = steer * CONFIG.TurnSpeed * steerMult * dt
			local spdFactor = 1 - (state.speed / CONFIG.BoostMaxSpeed) * 0.15
			state.yRot = state.yRot - turn * spdFactor
		end

		gyro.CFrame = CFrame.Angles(0, state.yRot, 0)

		-- Direction
		local fwdX = -math.sin(state.yRot)
		local fwdZ = -math.cos(state.yRot)
		local fwd = Vector3.new(fwdX, 0, fwdZ)

		-- Gravity
		if not state.grounded then
			state.vertVel = state.vertVel - CONFIG.Gravity * dt
			state.vertVel = math.max(state.vertVel, -80)
		end

		-- Final velocity
		local hVel = fwd * state.speed
		vel.Velocity = Vector3.new(hVel.X, state.vertVel, hVel.Z)
	end)

	return bike
end

local bike = setupBike()

Players.PlayerRemoving:Connect(function(p)
	PlayerBikes[p] = nil
end)

print("EXCITEBIKE - FAST MODE!")
