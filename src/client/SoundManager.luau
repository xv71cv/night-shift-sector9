--!strict
--[[
	SoundManager.luau
	Client-side horror SFX player using SoundService.
	Handles one-shot cues (flashlight click, loot pickup, locker clang,
	flicker buzz, Watcher freeze, jumpscare) and looped heartbeat tension.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local SoundManager = {}
local sounds: { [string]: Sound } = {}

local function getOrCreateSound(name: string, looped: boolean?, volume: number?): Sound
	local existing = sounds[name]
	if existing then
		return existing
	end

	local sound = Instance.new("Sound")
	sound.Name = "SFX_" .. name
	sound.SoundId = Config.Sounds[name] or ""
	sound.Looped = looped == true
	sound.Volume = volume or 0.75
	sound.Parent = SoundService
	sounds[name] = sound
	return sound
end

function SoundManager.Play(name: string, volume: number?, playbackSpeed: number?)
	local sound = getOrCreateSound(name, false, volume)
	if sound.SoundId == "" then
		return
	end
	sound.Volume = volume or 0.75
	sound.PlaybackSpeed = playbackSpeed or 1
	pcall(function()
		sound:Play()
	end)
end

function SoundManager.SetLoopPlaying(name: string, shouldPlay: boolean, volume: number?)
	local sound = getOrCreateSound(name, true, volume)
	if sound.SoundId == "" then
		return
	end
	if volume then
		sound.Volume = volume
	end
	pcall(function()
		if shouldPlay and not sound.IsPlaying then
			sound:Play()
		elseif not shouldPlay and sound.IsPlaying then
			sound:Stop()
		end
	end)
end

return SoundManager
