-- BikeController.client.lua
-- Client-side bike controls and UI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer

-- Wait for events to be created by server
local BikeEvents = ReplicatedStorage:WaitForChild("BikeEvents")
local MountBikeEvent = BikeEvents:WaitForChild("MountBike")
local DismountBikeEvent = BikeEvents:WaitForChild("DismountBike")
local BikeInputEvent = BikeEvents:WaitForChild("BikeInput")

-- State
local currentBike = nil
local isOnBike = false
local currentSpeed = 0
local currentHeat = 0
local isOverheated = false

-- Input state
local throttleInput = 0 -- W/S: 1 = forward, -1 = backward
local steerInput = 0    -- A/D: -1 = left, 1 = right
local isBoosting = false

-- Config
local MAX_HEAT = 100
local HEAT_PER_BOOST = 15
local COOLDOWN_RATE = 8
local OVERHEAT_DURATION = 2
local BOOST_MULTIPLIER = 1.5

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
	controlsLabel.Size = UDim2.new(0, 400, 0, 30)
	controlsLabel.Position = UDim2.new(0.5, -200, 0, 10)
	controlsLabel.BackgroundTransparency = 1
	controlsLabel.Text = "WASD to drive | SHIFT to boost | SPACE to dismount"
	controlsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	controlsLabel.TextScaled = true
	controlsLabel.Font = Enum.Font.SourceSans
	controlsLabel.Parent = screenGui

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

	-- Change heat bar color based on level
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

-- Disable character jumping when on bike
local function disableJump()
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
	end
end

-- Enable character jumping when off bike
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
	print("Mounted bike! Use WASD to drive, SHIFT to boost, SPACE to dismount")
end)

-- Handle dismounting
DismountBikeEvent.OnClientEvent:Connect(function()
	currentBike = nil
	isOnBike = false
	bikeUI.Enabled = false
	currentSpeed = 0
	currentHeat = 0
	throttleInput = 0
	steerInput = 0
	isBoosting = false
	enableJump()
	print("Dismounted bike!")
end)

-- Input handling
local function onInputBegan(input, gameProcessed)
	if gameProcessed then return end
	if not isOnBike then return end

	if input.KeyCode == Enum.KeyCode.W then
		throttleInput = 1
	elseif input.KeyCode == Enum.KeyCode.S then
		throttleInput = -1
	elseif input.KeyCode == Enum.KeyCode.A then
		steerInput = -1
	elseif input.KeyCode == Enum.KeyCode.D then
		steerInput = 1
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		-- Boost
		if not isOverheated then
			isBoosting = true
		end
	elseif input.KeyCode == Enum.KeyCode.Space then
		-- Dismount
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChild("Humanoid")
			if humanoid then
				humanoid.Jump = true -- This will unseat the player
			end
		end
	end
end

local function onInputEnded(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.W then
		if throttleInput > 0 then throttleInput = 0 end
	elseif input.KeyCode == Enum.KeyCode.S then
		if throttleInput < 0 then throttleInput = 0 end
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
				print("OVERHEATED! Wait to cool down...")

				task.delay(OVERHEAT_DURATION, function()
					isOverheated = false
					currentHeat = MAX_HEAT / 2
				end)
			end
		else
			-- Cool down when not boosting
			currentHeat = math.max(0, currentHeat - (COOLDOWN_RATE * deltaTime))
		end

		-- Calculate effective throttle (with boost)
		local effectiveThrottle = throttleInput
		if isBoosting and throttleInput > 0 then
			effectiveThrottle = throttleInput * BOOST_MULTIPLIER
		end

		-- Send input to server
		BikeInputEvent:FireServer(effectiveThrottle, steerInput)

		-- Calculate display speed
		local body = currentBike:FindFirstChild("Body")
		if body then
			currentSpeed = body.AssemblyLinearVelocity.Magnitude
		end

		updateUI()
	end
end)

print("BikeController initialized!")
