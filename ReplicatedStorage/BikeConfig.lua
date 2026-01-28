-- BikeConfig.lua
-- Shared configuration for bike mechanics

local BikeConfig = {
	-- Mounting
	MountDistance = 8, -- How close player needs to be to mount
	MountKey = Enum.KeyCode.E,

	-- Bike Physics
	MaxSpeed = 80,
	Acceleration = 25,
	Deceleration = 15,
	TurnSpeed = 3,

	-- Jump/Ramp mechanics
	JumpForce = 50,

	-- Overheat system (like original ExciteBike)
	MaxHeat = 100,
	HeatPerBoost = 10,
	CooldownRate = 5,
	OverheatPenalty = 3, -- seconds of slowdown when overheated
}

return BikeConfig
