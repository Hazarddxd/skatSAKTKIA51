--[[
	skat/killer.luau - Killer-specific features: ESP, aimbot, ability spam, instant kill
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local Killer = {}
Killer.__index = Killer

Killer.connections = {}
Killer.killer_object = nil
Killer.target = nil

function Killer:Initialize()
	print("[skat/killer] Initialized")
end

function Killer:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.killer
	if not config or not config.enabled then
		self:DisableAll()
		return
	end

	-- Check if we're a killer
	self:DetectKiller()

	if self.killer_object then
		self:KillerESP(config.esp)
		self:KillerAimbot(config.aimbot)
		self:InstantKill(config.instant_kill)
		self:AbilitySpam(config.ability_spam)
		self:NoAttackCooldown(config.no_attack_cooldown)
		self:InfiniteSecondary(config.infinite_secondary)
		self:TeleportToTarget(config.teleport_to_target)
	end
end

function Killer:DetectKiller()
	-- Check if local player is a killer (in Killers folder)
	local killerChar = Workspace:FindFirstChild("Killers") and Workspace.Killers:FindFirstChild(Players.LocalPlayer.Name)
	if killerChar and killerChar:IsA("Model") then
		self.killer_object = killerChar
		return true
	end

	-- Also check Characters to kill for killer models
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if char then
		-- Check if this character is a killer (has killer-specific attributes)
		if char:GetAttribute("IsKiller") or char:FindFirstChild("KillerType") then
			self.killer_object = char
			return true
		end
	end

	self.killer_object = nil
	return false
end

function Killer:DisableAll()
	self.killer_object = nil
	self.target = nil

	for _, conn in pairs(self.connections) do
		if conn then conn:Disconnect() end
	end
	self.connections = {}
end

-- Killer ESP (survivors only)
function Killer:KillerESP(config)
	if not config or not config.enabled then return end

	local localRoot = self.killer_object and self.killer_object:FindFirstChild("HumanoidRootPart")
	if not localRoot then return end

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then continue end

		local humanoid = char:FindFirstChildOfClass("Humanoid")
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		local head = char:FindFirstChild("Head")

		if not humanoid or not rootPart or not head then continue end
		if humanoid.Health <= 0 then continue end

		-- Survivors only filter
		if config.survivors_only then
			-- In killer mode, everyone in Characters to kill is a survivor
		end

		local distance = (localRoot.Position - rootPart.Position).Magnitude
		if distance > config.max_distance then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
		if not onScreen then continue end

		-- Draw ESP (similar to esp.luau but for killer perspective)
		-- This would create drawings for survivors
	end
end

-- Killer Aimbot
function Killer:KillerAimbot(config)
	if not config or not config.enabled then return end

	local key = config.key
	local isHolding = false
	if key == "MouseButton2" then
		isHolding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	else
		local keyCode = Enum.KeyCode[key]
		if keyCode then isHolding = UserInputService:IsKeyDown(keyCode) end
	end

	if not isHolding then
		self.target = nil
		return
	end

	-- Find closest survivor
	local localRoot = self.killer_object and self.killer_object:FindFirstChild("HumanoidRootPart")
	if not localRoot then return end

	local bestTarget = nil
	local bestScore = math.huge

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then continue end

		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then continue end

		local targetPart = char:FindFirstChild(config.target_part) or char:FindFirstChild("HumanoidRootPart")
		if not targetPart then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
		if not onScreen then continue end

		local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - Camera.ViewportSize / 2).Magnitude
		if distFromCenter > config.fov then continue end

		if config.wall_check then
			if not self:IsVisible(targetPart.Position) then continue end
		end

		local distance = (localRoot.Position - targetPart.Position).Magnitude
		if distance > 5000 then continue end

		if distFromCenter < bestScore then
			bestScore = distFromCenter
			bestTarget = targetPart
		end
	end

	self.target = bestTarget

	if self.target then
		-- Aim at target
		local targetPos = self.target.Position

		if config.prediction then
			local velocity = self.target.AssemblyLinearVelocity
			local distance = (targetPos - Camera.CFrame.Position).Magnitude
			local timeToTarget = distance / 1000 -- Assume fast projectile
			targetPos = targetPos + velocity * timeToTarget
		end

		local currentCFrame = Camera.CFrame
		local targetCFrame = CFrame.lookAt(currentCFrame.Position, targetPos)
		Camera.CFrame = currentCFrame:Lerp(targetCFrame, config.smoothing)
	end
end

function Killer:IsVisible(worldPos)
	local camera = workspace.CurrentCamera
	local origin = camera.CFrame.Position
	local direction = (worldPos - origin).Unit * (worldPos - origin).Magnitude

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {self.killer_object, Workspace:FindFirstChild("Characters to kill")}

	local result = workspace:Raycast(origin, direction, params)
	return result == nil
end

-- Instant Kill
function Killer:InstantKill(config)
	if not config or not config.enabled then return end

	-- This would hook the killer attack to do instant damage
	-- Could modify the killer module's attack function
	local killerModule = ReplicatedStorage:FindFirstChild("Killer")
	if killerModule then
		-- Hook the attack function
	end
end

-- Ability Spam (Juggernaut)
function Killer:AbilitySpam(config)
	if not config or not config.enabled then return end

	local constants = ReplicatedStorage:FindFirstChild("Constants")
	if not constants then return end

	local ok, constantsData = pcall(function() return require(constants) end)
	if not ok or not constantsData.JUGGERNAUT_ABILITIES then return end

	-- Check if we're Juggernaut
	if not self.killer_object or self.killer_object.Name ~= "Juggernaut" then return end

	local abilities = constantsData.JUGGERNAUT_ABILITIES

	-- LockDoor
	if config.lockdoor then
		self:SpamAbility("LockDoor", abilities.LockDoor.Cooldown or 42)
	end

	-- RageMode
	if config.ragemode then
		self:SpamAbility("RageMode", abilities.RageMode.Cooldown or 60)
	end

	-- Blackout
	if config.blackout then
		self:SpamAbility("Blackout", abilities.Blackout.Cooldown or 90)
	end
end

function Killer:SpamAbility(abilityName, cooldown)
	local key = "ability_" .. abilityName
	local now = tick()
	if self.connections[key] and now - self.connections[key] < cooldown then return end

	-- Fire ability remote
	local remote = ReplicatedStorage:FindFirstChild("Remote Events") and ReplicatedStorage["Remote Events"]:FindFirstChild("KillerAbility")
	if remote then
		remote:FireServer(abilityName)
		self.connections[key] = now
	end
end

-- No Attack Cooldown
function Killer:NoAttackCooldown(config)
	if not config or not config.enabled then return end

	-- Hook killer module attack_wait
	local killerModule = ReplicatedStorage:FindFirstChild("Killer")
	if killerModule then
		local ok, mod = pcall(function() return require(killerModule) end)
		if ok and mod then
			if not self.original_attack_wait then
				self.original_attack_wait = mod.attack_wait
			end
			mod.attack_wait = 0
			mod.double_attack_wait = 0
		end
	end
end

function Killer:DisableNoAttackCooldown()
	if self.original_attack_wait then
		local killerModule = ReplicatedStorage:FindFirstChild("Killer")
		if killerModule then
			local ok, mod = pcall(function() return require(killerModule) end)
			if ok and mod then
				mod.attack_wait = self.original_attack_wait
				mod.double_attack_wait = self.original_attack_wait
			end
		end
	end
end

-- Infinite Secondary
function Killer:InfiniteSecondary(config)
	if not config or not config.enabled then return end

	-- Would hook secondary ability cooldowns
end

-- Teleport to Target
function Killer:TeleportToTarget(config)
	if not config or not config.enabled then return end

	local key = config.key
	local keyCode = Enum.KeyCode[key]
	if not keyCode or not UserInputService:IsKeyDown(keyCode) then return end

	if not self.target then return end

	local localRoot = self.killer_object and self.killer_object:FindFirstChild("HumanoidRootPart")
	if not localRoot then return end

	-- Teleport behind target
	local targetCFrame = self.target.CFrame
	local behindPos = targetCFrame.Position - targetCFrame.LookVector * 5
	localRoot.CFrame = CFrame.new(behindPos, targetCFrame.Position)
end

function Killer:Cleanup()
	self:DisableAll()
	self:DisableNoAttackCooldown()
	print("[skat/killer] Cleaned up")
end

return Killer