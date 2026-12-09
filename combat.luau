--[[
	skat/combat.luau - Combat modifications: infinite ammo, no recoil, no spread, rapid fire, etc.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Combat = {}
Combat.__index = Combat

Combat.connections = {}
Combat.original_values = {}

function Combat:Initialize()
	print("[skat/combat] Initialized")
end

function Combat:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.combat
	if not config or not config.enabled then
		self:DisableAll()
		return
	end

	self:InfiniteAmmo(config.infinite_ammo)
	self:NoRecoil(config.no_recoil)
	self:NoSpread(config.no_spread)
	self:RapidFire(config.rapid_fire)
	self:InstantReload(config.instant_reload)
	self:AutoReload(config.auto_reload)
	self:AlwaysHeadshot(config.always_headshot)
	self:BulletTracers(config.bullet_tracers)
	self:HitSound(config.hit_sound)
	self:HitMarker(config.hit_marker)
end

function Combat:DisableAll()
	self:DisableInfiniteAmmo()
	self:DisableNoRecoil()
	self:DisableNoSpread()
	self:DisableRapidFire()
	self:DisableInstantReload()
	self:DisableAutoReload()
	self:DisableAlwaysHeadshot()
	self:DisableBulletTracers()

	for _, conn in pairs(self.connections) do
		if conn then conn:Disconnect() end
	end
	self.connections = {}
end

-- Get equipped tool
function Combat:GetEquippedTool()
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return nil end
	return char:FindFirstChildOfClass("Tool")
end

-- Get weapon module
function Combat:GetWeaponModule(tool)
	if not tool then return nil end
	local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(tool.Name)
	if weaponModule then
		return require(weaponModule)
	end
	return nil
end

-- Infinite Ammo
function Combat:InfiniteAmmo(config)
	if not config or not config.enabled then
		self:DisableInfiniteAmmo()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	-- Hook ammo values
	for _, obj in ipairs(tool:GetDescendants()) do
		if obj:IsA("IntValue") or obj:IsA("NumberValue") then
			if string.find(obj.Name:lower(), "ammo") or string.find(obj.Name:lower(), "clip") or string.find(obj.Name:lower(), "mag") then
				if not self.original_values[obj] then
					self.original_values[obj] = obj.Value
				end
				obj.Value = 9999
			end
		end
	end

	-- Also check for ammo in weapon module
	local weaponModule = self:GetWeaponModule(tool)
	if weaponModule and weaponModule.ammo then
		if not self.original_values[weaponModule] then
			self.original_values[weaponModule] = weaponModule.ammo
		end
		weaponModule.ammo = 9999
	end
end

function Combat:DisableInfiniteAmmo()
	for obj, value in pairs(self.original_values) do
		if obj and obj.Parent then
			if obj:IsA("IntValue") or obj:IsA("NumberValue") then
				obj.Value = value
			elseif type(obj) == "table" and obj.ammo then
				obj.ammo = value
			end
		end
	end
	self.original_values = {}
end

-- No Recoil
function Combat:NoRecoil(config)
	if not config or not config.enabled then
		self:DisableNoRecoil()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	local weaponModule = self:GetWeaponModule(tool)
	if not weaponModule then return end

	-- Method 1: Camera modification
	if config.method == "Camera" or config.method == "Both" then
		self.connections.no_recoil_camera = RunService.RenderStepped:Connect(function()
			-- Reset camera offset from recoil
			local camera = workspace.CurrentCamera
			if camera.CFrame ~= camera.CFrame * CFrame.Angles(0, 0, 0) then
				-- Counteract recoil
			end
		end)
	end

	-- Method 2: Viewmodel modification
	if config.method == "Viewmodel" or config.method == "Both" then
		-- Hook weapon module recoil values
		if weaponModule.recoil then
			if not self.original_values[weaponModule .. "_recoil"] then
				self.original_values[weaponModule .. "_recoil"] = weaponModule.recoil
			end
			weaponModule.recoil = 0
		end
		if weaponModule.recoil_x then
			if not self.original_values[weaponModule .. "_recoil_x"] then
				self.original_values[weaponModule .. "_recoil_x"] = weaponModule.recoil_x
			end
			weaponModule.recoil_x = 0
		end
		if weaponModule.recoil_y then
			if not self.original_values[weaponModule .. "_recoil_y"] then
				self.original_values[weaponModule .. "_recoil_y"] = weaponModule.recoil_y
			end
			weaponModule.recoil_y = 0
		end
	end
end

function Combat:DisableNoRecoil()
	if self.connections.no_recoil_camera then
		self.connections.no_recoil_camera:Disconnect()
		self.connections.no_recoil_camera = nil
	end
	-- Restore weapon module values
	for key, value in pairs(self.original_values) do
		if string.find(key, "_recoil") then
			local moduleName = string.gsub(key, "_recoil.*", "")
			local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(moduleName)
			if weaponModule then
				local mod = require(weaponModule)
				if string.find(key, "recoil_x") then mod.recoil_x = value
				elseif string.find(key, "recoil_y") then mod.recoil_y = value
				else mod.recoil = value end
			end
		end
	end
end

-- No Spread
function Combat:NoSpread(config)
	if not config or not config.enabled then
		self:DisableNoSpread()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	local weaponModule = self:GetWeaponModule(tool)
	if not weaponModule then return end

	-- Hook spread values
	local spreadProps = {"spread", "spread_max", "spread_min", "hip_spread", "ads_spread", "accuracy"}
	for _, prop in ipairs(spreadProps) do
		if weaponModule[prop] ~= nil then
			if not self.original_values[weaponModule .. "_" .. prop] then
				self.original_values[weaponModule .. "_" .. prop] = weaponModule[prop]
			end
			weaponModule[prop] = 0
		end
	end
end

function Combat:DisableNoSpread()
	for key, value in pairs(self.original_values) do
		if string.find(key, "_spread") or string.find(key, "_accuracy") then
			local moduleName = string.gsub(key, "_spread.*", ""):gsub("_accuracy.*", "")
			local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(moduleName)
			if weaponModule then
				local mod = require(weaponModule)
				local prop = string.gsub(key, moduleName .. "_", "")
				mod[prop] = value
			end
		end
	end
end

-- Rapid Fire
function Combat:RapidFire(config)
	if not config or not config.enabled then
		self:DisableRapidFire()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	local weaponModule = self:GetWeaponModule(tool)
	if not weaponModule then return end

	-- Hook fire rate
	local rateProps = {"fire_rate", "firerate", "rpm", "rate", "delay", "fire_delay"}
	for _, prop in ipairs(rateProps) do
		if weaponModule[prop] ~= nil then
			if not self.original_values[weaponModule .. "_" .. prop] then
				self.original_values[weaponModule .. "_" .. prop] = weaponModule[prop]
			end
			if string.find(prop:lower(), "delay") then
				weaponModule[prop] = weaponModule[prop] / (config.rate_multiplier or 3)
			else
				weaponModule[prop] = weaponModule[prop] * (config.rate_multiplier or 3)
			end
		end
	end
end

function Combat:DisableRapidFire()
	for key, value in pairs(self.original_values) do
		local rateProps = {"fire_rate", "firerate", "rpm", "rate", "delay", "fire_delay"}
		for _, prop in ipairs(rateProps) do
			if string.find(key, prop) then
				local moduleName = string.gsub(key, "_" .. prop, "")
				local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(moduleName)
				if weaponModule then
					local mod = require(weaponModule)
					mod[prop] = value
				end
			end
		end
	end
end

-- Instant Reload
function Combat:InstantReload(config)
	if not config or not config.enabled then
		self:DisableInstantReload()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	local weaponModule = self:GetWeaponModule(tool)
	if not weaponModule then return end

	-- Hook reload time
	local reloadProps = {"reload_time", "reload", "reload_speed"}
	for _, prop in ipairs(reloadProps) do
		if weaponModule[prop] ~= nil then
			if not self.original_values[weaponModule .. "_" .. prop] then
				self.original_values[weaponModule .. "_" .. prop] = weaponModule[prop]
			end
			weaponModule[prop] = 0.01
		end
	end
end

function Combat:DisableInstantReload()
	for key, value in pairs(self.original_values) do
		if string.find(key, "_reload") then
			local moduleName = string.gsub(key, "_reload.*", "")
			local weaponModule = ReplicatedStorage:FindFirstChild("Weapon") and ReplicatedStorage.Weapon:FindFirstChild(moduleName)
			if weaponModule then
				local mod = require(weaponModule)
				local prop = string.gsub(key, moduleName .. "_", "")
				mod[prop] = value
			end
		end
	end
end

-- Auto Reload
function Combat:AutoReload(config)
	if not config or not config.enabled then
		self:DisableAutoReload()
		return
	end

	local tool = self:GetEquippedTool()
	if not tool then return end

	-- Monitor ammo and auto-reload
	self.connections.auto_reload = RunService.RenderStepped:Connect(function()
		local tool = self:GetEquippedTool()
		if not tool then return end

		-- Check for ammo values
		for _, obj in ipairs(tool:GetDescendants()) do
			if (obj:IsA("IntValue") or obj:IsA("NumberValue")) and string.find(obj.Name:lower(), "ammo") then
				if obj.Value <= 0 then
					-- Trigger reload
					local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid:UnequipTools()
						task.wait(0.1)
						humanoid:EquipTool(tool)
					end
				end
			end
		end
	end)
end

function Combat:DisableAutoReload()
	if self.connections.auto_reload then
		self.connections.auto_reload:Disconnect()
		self.connections.auto_reload = nil
	end
end

-- Always Headshot (silent aim / hitbox expansion)
function Combat:AlwaysHeadshot(config)
	if not config or not config.enabled then
		self:DisableAlwaysHeadshot()
		return
	end

	if config.method == "SilentAim" then
		-- Hook weapon fire remote to redirect to head
		-- This avoids the invalid workspace.Raycast hook
		local remoteEvents = ReplicatedStorage:FindFirstChild("Remote Events")
		if remoteEvents then
			local fireRemote = remoteEvents:FindFirstChild("Fire") or remoteEvents:FindFirstChild("Shoot") or remoteEvents:FindFirstChild("WeaponFire")
			if fireRemote and fireRemote:IsA("RemoteEvent") then
				self.original_fire_hook = self.original_fire_hook or fireRemote.FireServer
				fireRemote.FireServer = function(self, ...)
					local args = {...}
					local target = Combat:GetClosestTargetHead()
					if target and #args > 0 then
						-- Redirect first argument (origin/direction) to target head
						-- Exact arg structure depends on game; adjust as needed
					end
					return Combat.original_fire_hook(self, ...)
				end
				self.connections.silent_aim = true
			end
		end
	elseif config.method == "HitboxExpansion" then
		-- Expand head hitboxes
		for _, player in ipairs(Players:GetPlayers()) do
			if player == Players.LocalPlayer then continue end
			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
			if char then
				local head = char:FindFirstChild("Head")
				if head then
					if not self.original_values[head] then
						self.original_values[head] = head.Size
					end
					head.Size = head.Size * 3
					head.Massless = true
					head.CanCollide = false
				end
			end
		end
	end
end

function Combat:GetClosestTargetHead()
	local camera = workspace.CurrentCamera
	local closestHead = nil
	local closestDist = math.huge

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end
		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if char then
			local head = char:FindFirstChild("Head")
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if head and humanoid and humanoid.Health > 0 then
				local screenPos, onScreen = camera:WorldToViewportPoint(head.Position)
				if onScreen then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - camera.ViewportSize / 2).Magnitude
					if dist < closestDist then
						closestDist = dist
						closestHead = head
					end
				end
			end
		end
	end

	return closestHead
end

function Combat:DisableAlwaysHeadshot()
	if self.connections.silent_aim then
		-- Restore original FireServer hook
		local remoteEvents = ReplicatedStorage:FindFirstChild("Remote Events")
		if remoteEvents then
			local fireRemote = remoteEvents:FindFirstChild("Fire") or remoteEvents:FindFirstChild("Shoot") or remoteEvents:FindFirstChild("WeaponFire")
			if fireRemote and fireRemote:IsA("RemoteEvent") and self.original_fire_hook then
				fireRemote.FireServer = self.original_fire_hook
			end
		end
		self.connections.silent_aim = nil
	end

	for obj, value in pairs(self.original_values) do
		if obj and obj:IsA("BasePart") and obj.Name == "Head" then
			obj.Size = value
			obj.Massless = false
			obj.CanCollide = true
		end
	end
end

-- Bullet Tracers
function Combat:BulletTracers(config)
	if not config or not config.enabled then
		self:DisableBulletTracers()
		return
	end

	-- Hook weapon fire to create tracers
	self.connections.bullet_tracers = RunService.RenderStepped:Connect(function()
		-- This would hook into the weapon fire event
		-- For now, placeholder
	end)
end

function Combat:DisableBulletTracers()
	if self.connections.bullet_tracers then
		self.connections.bullet_tracers:Disconnect()
		self.connections.bullet_tracers = nil
	end
end

-- Hit Sound
function Combat:HitSound(config)
	if not config or not config.enabled then return end
	-- Would hook into damage events
end

-- Hit Marker
function Combat:HitMarker(config)
	if not config or not config.enabled then return end
	-- Would hook into damage events
end

function Combat:Cleanup()
	self:DisableAll()
	print("[skat/combat] Cleaned up")
end

return Combat
