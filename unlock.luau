--[[
	skat/unlock.luau - Unlock skins, killers, weapons, gamepasses
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Unlock = {}
Unlock.__index = Unlock

Unlock.connections = {}

function Unlock:Initialize()
	print("[skat/unlock] Initialized")
end

function Unlock:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.unlock
	if not config or not config.enabled then return end

	self:UnlockSkins(config.skins)
	self:UnlockKillers(config.killers)
	self:UnlockWeapons(config.weapons)
	self:UnlockGamepasses(config.gamepasses)
end

-- Unlock Skins
function Unlock:UnlockSkins(config)
	if not config or not config.enabled then return end

	local skinsModule = ReplicatedStorage:FindFirstChild("Constants") and require(ReplicatedStorage.Constants)
	if not skinsModule or not skinsModule.KILLERS_PORTRAIT then return end

	-- Fire SkinsEquipped remote for all skins
	local remote = ReplicatedStorage:FindFirstChild("Character Remotes") and ReplicatedStorage["Character Remotes"]:FindFirstChild("SkinsEquipped")
	if not remote then return end

	for killerName, _ in pairs(skinsModule.KILLERS_PORTRAIT) do
		-- Each killer has multiple skins, we'd need to know skin names
		-- This is a placeholder - actual implementation would require skin data
	end
end

-- Unlock Killers (for Killer Mode)
function Unlock:UnlockKillers(config)
	if not config or not config.enabled then return end

	-- In Killer Mode, all killers are typically available
	-- This would modify the killer selection UI
	local killerLoader = Players.LocalPlayer:FindFirstChild("PlayerScripts") and Players.LocalPlayer.PlayerScripts:FindFirstChild("KillersLoader")
	if killerLoader then
		-- Hook the killer loader to show all killers
	end
end

-- Unlock Weapons (make all weapons free/available)
function Unlock:UnlockWeapons(config)
	if not config or not config.enabled then return end

	-- Make all world weapons free
	for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
		if weapon:IsA("Model") then
			local costObj = weapon:FindFirstChild("Cost")
			if costObj and costObj:IsA("IntValue") then
				if not self.original_values then self.original_values = {} end
				if not self.original_values[costObj] then
					self.original_values[costObj] = costObj.Value
				end
				costObj.Value = 0
			end

			local gamepass = weapon:FindFirstChild("Gamepass")
			if gamepass then
				local idObj = gamepass:FindFirstChild("ID")
				if idObj and idObj:IsA("IntValue") then
					if not self.original_values[idObj] then
						self.original_values[idObj] = idObj.Value
					end
					idObj.Value = 0
				end
				gamepass.Value = false
			end
		end
	end

	-- Also modify weapon modules to be free
	for _, weaponModule in ipairs(ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:GetChildren() or {}) do
		if weaponModule:IsA("ModuleScript") then
			local ok, mod = pcall(function() return require(weaponModule) end)
			if ok and mod then
				if mod.cost then
					if not self.original_values[weaponModule .. "_cost"] then
						self.original_values[weaponModule .. "_cost"] = mod.cost
					end
					mod.cost = 0
				end
			end
		end
	end
end

function Unlock:DisableUnlockWeapons()
	if self.original_values then
		for obj, value in pairs(self.original_values) do
			if obj and obj.Parent then
				if obj:IsA("IntValue") or obj:IsA("NumberValue") then
					obj.Value = value
				elseif type(obj) == "string" then
					-- Module value
					local moduleName, prop = string.match(obj, "(.+)_(.+)")
					if moduleName and prop then
						local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(moduleName)
						if weaponModule then
							local mod = require(weaponModule)
							mod[prop] = value
						end
					end
				end
			end
		end
	end
	self.original_values = {}
end

-- Unlock Gamepasses
function Unlock:UnlockGamepasses(config)
	if not config or not config.enabled then return end

	-- Hook MarketplaceService to return true for all gamepasses
	local oldUserOwnsGamePassAsync = MarketplaceService.UserOwnsGamePassAsync
	MarketplaceService.UserOwnsGamePassAsync = function(self, userId, gamepassId)
		return true
	end
	self.connections.gamepass_hook = true

	-- Also fire GamepassDetected for all known gamepasses
	local remote = ReplicatedStorage:FindFirstChild("Remote Events") and ReplicatedStorage["Remote Events"]:FindFirstChild("GamepassDetected")
	if remote then
		-- Known gamepasses from the game
		local gamepasses = {
			1121687, -- Starter Gamepass
			-- Add more gamepass IDs here
		}

		for _, id in ipairs(gamepasses) do
			remote:FireServer(id)
		end
	end
end

function Unlock:DisableUnlockGamepasses()
	if self.connections.gamepass_hook then
		-- Restore original (would need reference)
		self.connections.gamepass_hook = nil
	end
end

-- Unlock All (convenience)
function Unlock:UnlockAll()
	self:UnlockSkins({enabled = true, all = true})
	self:UnlockKillers({enabled = true, all = true})
	self:UnlockWeapons({enabled = true, all = true})
	self:UnlockGamepasses({enabled = true, all = true})
end

function Unlock:LockAll()
	self:DisableUnlockWeapons()
	self:DisableUnlockGamepasses()
end

function Unlock:Cleanup()
	self:LockAll()
	for _, conn in pairs(self.connections) do
		if conn and conn.Disconnect then conn:Disconnect() end
	end
	self.connections = {}
	print("[skat/unlock] Cleaned up")
end

return Unlock