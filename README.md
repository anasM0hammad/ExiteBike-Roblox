# ExciteBike for Roblox

A Roblox remake of the classic NES ExciteBike racing game.

## Project Structure

```
exciteBike/
├── ServerScriptService/
│   ├── BikeSystem.server.lua    -- Bike spawning and mounting logic
│   └── TrackSystem.server.lua   -- Track and obstacle generation
├── StarterPlayerScripts/
│   └── BikeController.client.lua -- Client controls and UI
├── ReplicatedStorage/
│   └── BikeConfig.lua           -- Shared configuration
└── Workspace/
    └── (Game objects created at runtime)
```

## Setup in Roblox Studio

1. Open Roblox Studio and create a new Baseplate project
2. Copy each script to its corresponding location:
   - `BikeSystem.server.lua` → ServerScriptService
   - `TrackSystem.server.lua` → ServerScriptService
   - `BikeController.client.lua` → StarterPlayer → StarterPlayerScripts
   - `BikeConfig.lua` → ReplicatedStorage

3. Rename scripts appropriately (remove .lua extension in Roblox)

## Current Features

- [x] Player can walk around freely
- [x] Bike spawns in the world
- [x] Proximity prompt to mount bike (press E)
- [x] Basic bike UI (speed, heat meter)
- [x] Track with 4 lanes
- [x] Obstacles: Ramps, Barriers, Mud Pits
- [x] Heat/overheat system (press SPACE to boost)

## Controls

- **WASD** - Move (on foot) / Steer (on bike)
- **E** - Mount/Dismount bike
- **SPACE** - Boost (builds heat)

## Next Steps (Roadmap)

1. **Camera System** - Side-scrolling camera that follows the bike
2. **Improved Physics** - Better ramp jumping, landing mechanics
3. **Race Timer** - Lap timing and best time tracking
4. **AI Opponents** - NPC racers to compete against
5. **Track Editor** - Let players create custom tracks
6. **Multiplayer** - Race against other players
7. **Sound Effects** - Engine sounds, crash sounds
8. **Visual Polish** - Better bike model, particle effects
