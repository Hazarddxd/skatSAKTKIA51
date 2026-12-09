--[[
	skat/triggerbot.luau - Triggerbot logic
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local Triggerbot = {}
Triggerbot.__index = Triggerbot

Triggerbot.last_shot = 0
Triggerbot.is_active = false

function Triggerbot:Initialize()
	print("[skat/triggerbot] Initialized")
end

function Triggerbot:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.triggerbot
	if not config or not config.enabled then
		self.is_active = false
		return
	end

	-- Check trigger key
	local triggerKey = config.key
	local isHolding = false

	if triggerKey == "MouseButton1" then
		isHolding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
	elseif triggerKey == "MouseButton2" then
		isHolding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	else
		local keyCode = Enum.KeyCode[triggerKey]
		if keyCode then
			isHolding = UserInputService:IsKeyDown(keyCode)
		end
	end

	if config.hold_key then
		self.is_active = isHolding
	else
		if isHolding and not self._was_holding then
			self.is_active = not self.is_active
		end
		self._was_holding = isHolding
	end

	if not self.is_active then return end

	-- Get mouse position
	local mousePos = UserInputService:GetMouseLocation()
	local ray = Camera:ViewportPointToRay(mousePos.X, mousePos.Y)

	-- Raycast
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	params.FilterDescendantsInstances = {localChar, Workspace:FindFirstChild("Killers")}

	local result = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not result then return end

	local hitPart = result.Instance
	local hitModel = hitPart:FindFirstAncestorOfClass("Model")
	if not hitModel then return end

	-- Check if it's a valid target
	local isValidTarget = false
	local targetType = nil

	-- Check players
	if config.target_players then
		for _, player in ipairs(Players:GetPlayers()) do
			if player == Players.LocalPlayer then continue end
			if config.ignore_friends and player:IsFriendsWith(Players.LocalPlayer.UserId) then continue end

			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
			if char and hitModel == char then
				local humanoid = char:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					if not config.ignore_forcefield or not char:FindFirstChildOfClass("ForceField") then
						isValidTarget = true
						targetType = "player"
					end
				end
			end
		end
	end

	-- Check killers
	if not isValidTarget and config.target_killers then
		for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
			if not killer:IsA("Model") then continue end
			if killer:GetAttribute("IsSoldier") then continue end

			if hitModel == killer then
				local humanoid = killer:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					if not config.ignore_forcefield or not killer:FindFirstChildOfClass("ForceField") then
						isValidTarget = true
						targetType = "killer"
					end
				end
			end
		end
	end

	if not isValidTarget then return end

	-- Wall check
	if config.wall_check then
		local origin = Camera.CFrame.Position
		local direction = (hitPart.Position - origin).Unit * (hitPart.Position - origin).Magnitude
		local wallParams = RaycastParams.new()
		wallParams.FilterType = Enum.RaycastFilterType.Exclude
		wallParams.FilterDescendantsInstances = {localChar}

		local wallResult = workspace:Raycast(origin, direction, wallParams)
		if wallResult and wallResult.Instance ~= hitPart and not wallResult.Instance:IsDescendantOf(hitModel) then
			return -- Wall in the way
		end
	end

	-- Fire with delay
	local now = tick()
	local delay = config.delay + math.random() * config.delay_random
	if now - self.last_shot >= delay then
		self:Fire()
		self.last_shot = now
	end
end

function Triggerbot:Fire()
	-- Simulate mouse click
	mouse1press()
	task.wait(0.01)
	mouse1release()
end

function Triggerbot:Cleanup()
	self.is_active = false
	print("[skat/triggerbot] Cleaned up")
end

return Triggerbot