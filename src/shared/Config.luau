--!strict
-- Global tuning values shared by server and client.

local Config = {}

Config.GameTitle = "TOLD IN THE DARK"
Config.EpisodeTitle = "Episode 1: Wrenfield Farm"

-- Movement (studs / second). Deliberately slow, like a real person walking a house at night.
Config.WalkSpeed = 9
Config.SprintSpeed = 15
Config.CrouchSpeed = 5
Config.JumpHeight = 2.2
Config.StaminaMax = 5 -- seconds of sprinting
Config.StaminaRegen = 0.6 -- stamina regained per second while not sprinting

-- Camera
Config.FieldOfView = 70
Config.CrouchCameraDrop = 1.6
Config.HeadBobWalk = 0.06
Config.HeadBobSprint = 0.12
Config.MouseSensitivity = 0.6

-- Interaction
Config.InteractDistance = 9
Config.InteractTag = "Interactable"

-- Stalker AI
Config.StalkerWalkSpeed = 8
Config.StalkerSearchSpeed = 7
Config.StalkerChaseSpeed = 15 -- same as sprinting: you only escape while your stamina lasts
Config.StalkerSightRange = 55
Config.StalkerSightAngle = 70 -- half-angle in degrees
Config.StalkerCatchDistance = 4

-- Hiding
Config.BreathCapacity = 9 -- seconds the player can hold their breath
Config.BreathRequired = 5 -- seconds the stalker lingers at a hiding spot

return Config
