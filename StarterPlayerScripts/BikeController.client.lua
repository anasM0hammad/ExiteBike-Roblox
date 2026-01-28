-- BikeController.client.lua
-- Client-side bike controls and UI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- Wait for events
local BikeEvents = ReplicatedStorage:WaitForChild("BikeEvents")
local MountBikeEvent = BikeEvents:WaitForChild("MountBike")
local DismountBikeEvent = BikeEvents:WaitForChild("DismountBike")
local BikeInputEvent = BikeEvents:WaitForChild("BikeInput")
local StartTimerEvent = BikeEvents:WaitForChild("StartTimer")
local StopTimerEvent = BikeEvents:WaitForChild("StopTimer")

-- State
local currentBike = nil
local isOnBike = false
local currentSpeed = 0
local currentHeat = 0
local isOverheated = false

-- Input state
local isAccelerating = false  -- W key
local isBraking = false       -- S key
local steerInput = 0          -- A/D: -1 = left, 1 = right
local isBoosting = false      -- Shift key

-- Config
local MAX_HEAT = 100
local HEAT_PER_BOOST = 20
local COOLDOWN_RATE = 12
local OVERHEAT_DURATION = 1.5

-- Timer
local raceStartTime = 0
local raceTime = 0
local timerRunning = false
local raceFinished = false

-- UI Setup
local function createBikeUI()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BikeUI"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false

	-- Speed display
	local speedFrame = Instance.new("Frame")
	speedFrame.Name = "SpeedFrame"
	speedFrame.Size = UDim2.new(0, 150, 0, 60)
	speedFrame.Position = UDim2.new(0, 20, 1, -80)
	speedFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	speedFrame.BorderSizePixel = 0
	speedFrame.Parent = screenGui

	local speedCorner = Instance.new("UICorner")
	speedCorner.CornerRadius = UDim.new(0, 8)
	speedCorner.Parent = speedFrame

	local speedLabel = Instance.new("TextLabel")
	speedLabel.Name = "SpeedLabel"
	speedLabel.Size = UDim2.new(1, 0, 1, 0)
	speedLabel.BackgroundTransparency = 1
	speedLabel.Text = "0 MPH"
	speedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	speedLabel.TextScaled = true
	speedLabel.Font = Enum.Font.SourceSansBold
	speedLabel.Parent = speedFrame

	-- Heat meter
	local heatFrame = Instance.new("Frame")
	heatFrame.Name = "HeatFrame"
	heatFrame.Size = UDim2.new(0, 200, 0, 25)
	heatFrame.Position = UDim2.new(0, 20, 1, -120)
	heatFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	heatFrame.BorderSizePixel = 0
	heatFrame.Parent = screenGui

	local heatCorner = Instance.new("UICorner")
	heatCorner.CornerRadius = UDim.new(0, 4)
	heatCorner.Parent = heatFrame

	local heatBar = Instance.new("Frame")
	heatBar.Name = "HeatBar"
	heatBar.Size = UDim2.new(0, 0, 1, 0)
	heatBar.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
	heatBar.BorderSizePixel = 0
	heatBar.Parent = heatFrame

	local heatBarCorner = Instance.new("UICorner")
	heatBarCorner.CornerRadius = UDim.new(0, 4)
	heatBarCorner.Parent = heatBar

	local heatLabel = Instance.new("TextLabel")
	heatLabel.Name = "HeatLabel"
	heatLabel.Size = UDim2.new(1, 0, 1, 0)
	heatLabel.BackgroundTransparency = 1
	heatLabel.Text = "HEAT"
	heatLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	heatLabel.TextScaled = true
	heatLabel.Font = Enum.Font.SourceSansBold
	heatLabel.ZIndex = 2
	heatLabel.Parent = heatFrame

	-- Controls hint
	local controlsLabel = Instance.new("TextLabel")
	controlsLabel.Name = "ControlsLabel"
	controlsLabel.Size = UDim2.new(0, 500, 0, 30)
	controlsLabel.Position = UDim2.new(0.5, -250, 0, 10)
	controlsLabel.BackgroundTransparency = 1
	controlsLabel.Text = "W = Gas | S = Brake | A/D = Steer | SHIFT = Boost | SPACE = Dismount"
	controlsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	controlsLabel.TextScaled = true
	controlsLabel.Font = Enum.Font.SourceSans
	controlsLabel.Parent = screenGui

	-- Timer display (top right corner)
	local timerFrame = Instance.new("Frame")
	timerFrame.Name = "TimerFrame"
	timerFrame.Size = UDim2.new(0, 150, 0, 45)
	timerFrame.Position = UDim2.new(1, -170, 0, 20)
	timerFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	timerFrame.BorderSizePixel = 0
	timerFrame.Parent = screenGui

	local timerCorner = Instance.new("UICorner")
	timerCorner.CornerRadius = UDim.new(0, 10)
	timerCorner.Parent = timerFrame

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Name = "TimerLabel"
	timerLabel.Size = UDim2.new(1, 0, 1, 0)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Text = "00:00.00"
	timerLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
	timerLabel.TextScaled = true
	timerLabel.Font = Enum.Font.Code
	timerLabel.Parent = timerFrame

	screenGui.Parent = player.PlayerGui
	return screenGui
end

local bikeUI = createBikeUI()

-- Update UI
local function updateUI()
	if not bikeUI.Enabled then return end

	local speedLabel = bikeUI.SpeedFrame.SpeedLabel
	speedLabel.Text = string.format("%d MPH", math.floor(currentSpeed))

	local heatBar = bikeUI.HeatFrame.HeatBar
	heatBar.Size = UDim2.new(currentHeat / MAX_HEAT, 0, 1, 0)

	if isOverheated then
		heatBar.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
	elseif currentHeat > 80 then
		heatBar.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
	elseif currentHeat > 50 then
		heatBar.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
	else
		heatBar.BackgroundColor3 = Color3.fromRGB(100, 255, 100)
	end
end

-- Disable/enable jumping
local function disableJump()
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
	end
end

local function enableJump()
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end
end

-- Handle mounting
MountBikeEvent.OnClientEvent:Connect(function(bike)
	currentBike = bike
	isOnBike = true
	bikeUI.Enabled = true
	disableJump()
	print("Mounted! W=Gas, S=Brake, A/D=Steer, SHIFT=Boost")
end)

-- Handle dismounting
DismountBikeEvent.OnClientEvent:Connect(function()
	currentBike = nil
	isOnBike = false
	bikeUI.Enabled = false
	currentSpeed = 0
	currentHeat = 0
	isAccelerating = false
	isBraking = false
	steerInput = 0
	isBoosting = false
	timerRunning = false
	enableJump()
	print("Dismounted!")
end)

-- Timer events
StartTimerEvent.OnClientEvent:Connect(function()
	raceStartTime = tick()
	raceTime = 0
	timerRunning = true
	raceFinished = false
	print("Race started!")
end)

StopTimerEvent.OnClientEvent:Connect(function()
	timerRunning = false
	raceFinished = true
	raceTime = tick() - raceStartTime
	print("Race finished! Time: " .. string.format("%.2f", raceTime) .. " seconds")
end)

-- Input handling
local function onInputBegan(input, gameProcessed)
	if gameProcessed then return end
	if not isOnBike then return end

	if input.KeyCode == Enum.KeyCode.W then
		isAccelerating = true
	elseif input.KeyCode == Enum.KeyCode.S then
		isBraking = true
	elseif input.KeyCode == Enum.KeyCode.A then
		steerInput = -1
	elseif input.KeyCode == Enum.KeyCode.D then
		steerInput = 1
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		if not isOverheated then
			isBoosting = true
		end
	elseif input.KeyCode == Enum.KeyCode.Space then
		-- Dismount
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChild("Humanoid")
			if humanoid then
				humanoid.Jump = true
			end
		end
	end
end

local function onInputEnded(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.W then
		isAccelerating = false
	elseif input.KeyCode == Enum.KeyCode.S then
		isBraking = false
	elseif input.KeyCode == Enum.KeyCode.A then
		if steerInput < 0 then steerInput = 0 end
	elseif input.KeyCode == Enum.KeyCode.D then
		if steerInput > 0 then steerInput = 0 end
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		isBoosting = false
	end
end

UserInputService.InputBegan:Connect(onInputBegan)
UserInputService.InputEnded:Connect(onInputEnded)

-- Update loop
RunService.Heartbeat:Connect(function(deltaTime)
	if isOnBike and currentBike then
		-- Handle boost heat
		if isBoosting and not isOverheated then
			currentHeat = math.min(currentHeat + (HEAT_PER_BOOST * deltaTime * 2), MAX_HEAT)

			if currentHeat >= MAX_HEAT then
				isOverheated = true
				isBoosting = false
				print("OVERHEATED!")

				task.delay(OVERHEAT_DURATION, function()
					isOverheated = false
					currentHeat = MAX_HEAT / 2
				end)
			end
		else
			currentHeat = math.max(0, currentHeat - (COOLDOWN_RATE * deltaTime))
		end

		-- Send input to server: accelerating, braking, boosting, steering
		BikeInputEvent:FireServer(isAccelerating, isBraking, isBoosting and not isOverheated, steerInput)

		-- Get current speed for display
		local body = currentBike:FindFirstChild("Body")
		if body then
			local velocity = body.AssemblyLinearVelocity
			-- Only count horizontal speed
			currentSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		end

		updateUI()

		-- Update timer
		if timerRunning then
			raceTime = tick() - raceStartTime
		end

		-- Update timer display
		local timerLabel = bikeUI:FindFirstChild("TimerFrame") and bikeUI.TimerFrame:FindFirstChild("TimerLabel")
		if timerLabel then
			local mins = math.floor(raceTime / 60)
			local secs = raceTime % 60
			timerLabel.Text = string.format("%02d:%05.2f", mins, secs)

			if raceFinished then
				timerLabel.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold when finished
			else
				timerLabel.TextColor3 = Color3.fromRGB(0, 255, 0) -- Green while racing
			end
		end
	end
end)

print("BikeController initialized!")
