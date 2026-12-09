--[[
	skat - Survive and Kill the Killers in Area 51 Toolkit
	Internal Lua script hub (loadstring / executor)

	Architecture:
		init.luau       -> entry point, loads modules, starts menu
		config.luau     -> persistent JSON config (save/load/hotkeys)
		math.luau       -> vector math, world-to-screen, prediction
		utils.luau      -> game refs, instance helpers, remotes, ByteNet
		esp.luau        -> ESP (players, killers, items, doors, perks, boxes, power, teleporter)
		chams.luau      -> chams/material overrides (visual only)
		radar.luau      -> 2D minimap radar
		aimbot.luau     -> aimbot/silent aim/triggerbot/FOV/smoothing
		triggerbot.luau -> triggerbot logic
		auto.luau       -> auto-buy (doors, weapons, perks, mystery box, power, teleporter, traps)
		movement.luau   -> speed, fly, noclip, infinite jump, godmode
		combat.luau     -> godmode, infinite ammo, no recoil, no spread, rapid fire
		unlock.luau     -> unlock skins, killers, weapons, gamepasses
		killer.luau     -> killer ESP, aimbot, ability spam, instant kill
		visual.luau     -> fullbright, no fog, FOV, crosshair, hitbox viz, tracers
		hooks.luau      -> function hooks, metatable hooks, remote hooks
		bytenet.luau    -> ByteNet packet intercept/forge
		menu.luau       -> ImGui tabs: ESP, AIM, AUTO, MOVEMENT, COMBAT, UNLOCK, KILLER, VISUAL, CONFIG
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")
local Camera = Workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")

-- Module loader
local modules = {}
local function require_module(name)
	if modules[name] then return modules[name] end
	local ok, mod = pcall(function()
		return loadstring(readfile("skat/" .. name .. ".luau"))()
	end)
	if not ok then
		warn("[skat] Failed to load " .. name .. ": " .. tostring(mod))
		return nil
	end
	modules[name] = mod
	return mod
end

-- Load core modules
local Config = require_module("config")
local Math = require_module("math")
local Utils = require_module("utils")
local Hooks = require_module("hooks")
local ByteNet = require_module("bytenet")

-- Load feature modules
local ESP = require_module("esp")
local Chams = require_module("chams")
local Radar = require_module("radar")
local Aimbot = require_module("aimbot")
local Triggerbot = require_module("triggerbot")
local Auto = require_module("auto")
local Movement = require_module("movement")
local Combat = require_module("combat")
local Unlock = require_module("unlock")
local Killer = require_module("killer")
local Visual = require_module("visual")
local Menu = require_module("menu")

-- Initialize
local function initialize()
	print("[skat] Initializing...")

	-- Load config first
	Config:Load()
	_G.skat_config = Config.current
	_G.skat_config_obj = Config

	Utils:CacheGameReferences()
	Hooks:Initialize()

	-- Safe init: if ByteNet fails (e.g. executor's getconnections structure),
	-- fall back so the rest of the hub loads.
	local ok, err = pcall(function() ByteNet:Initialize() end)
	if not ok then
		_G.skat_bytenet_ok = false
		print("[skat] ByteNet disabled — " .. tostring(err))
	else
		_G.skat_bytenet_ok = true
	end

	ESP:Initialize()
	Chams:Initialize()
	Radar:Initialize()
	Aimbot:Initialize()
	Triggerbot:Initialize()
	Auto:Initialize()
	Movement:Initialize()
	Combat:Initialize()
	Unlock:Initialize()
	Killer:Initialize()
	Visual:Initialize()
	Menu:Initialize()

	-- Main loop
	RunService.RenderStepped:Connect(function(deltaTime)
		ESP:Update(deltaTime)
		Chams:Update(deltaTime)
		Radar:Update(deltaTime)
		Aimbot:Update(deltaTime)
		Triggerbot:Update(deltaTime)
		Auto:Update(deltaTime)
		Movement:Update(deltaTime)
		Combat:Update(deltaTime)
		Killer:Update(deltaTime)
		Visual:Update(deltaTime)
	end)

	-- Save config on leave
	Players.PlayerRemoving:Connect(function(player)
		if player == LocalPlayer then
			Config:Save()
		end
	end)

	print("[skat] Initialized successfully")
end

-- Hot reload support
if _G.skat_initialized then
	print("[skat] Hot reload detected, reinitializing...")
	_G.skat_initialized = false
	initialize()
else
	_G.skat_initialized = true
	initialize()
end