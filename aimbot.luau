--[[
	skat/aimbot.luau - Aimbot with FOV, smoothing, prediction, silent aim
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local Aimbot = {}
Aimbot.__index = Aimbot

Aimbot.target = nil
Aimbot.fov_circle = nil
Aimbot.is_aiming = false

function Aimbot:Initialize()
	self:CreateFOVCircle()
	print("[skat/aimbot] Initialized")
end

function Aimbot:CreateFOVCircle()
	self.fov_circle = Drawing.new("Circle")
	self.fov_circle.Visible = false
	self.fov_circle.Filled = false
	self.fov_circle.Thickness = 2
	self.fov_circle.NumSides = 64
	self.fov_circle.ZIndex = 10
end

function Aimbot:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.aimbot
	if not config or not config.enabled then
		self.fov_circle.Visible = false
		self.target = nil
		return
	end

	-- Update FOV circle
	if config.fov_circle then
		self.fov_circle.Visible = true
		self.fov_circle.Position = Camera.ViewportSize / 2
		self.fov_circle.Radius = config.fov
		self.fov_circle.Color = Color3.new(unpack(config.fov_color))
		self.fov_circle.Transparency = 1 - (config.fov_color[4] or 0.5)
	else
		self.fov_circle.Visible = false
	end

	-- Check aim key
	local aimKey = config.key
	local isHolding = false

	if aimKey == "MouseButton2" then
		isHolding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	elseif aimKey == "MouseButton1" then
		isHolding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
	else
		local keyCode = Enum.KeyCode[aimKey]
		if keyCode then
			isHolding = UserInputService:IsKeyDown(keyCode)
		end
	end

	if config.hold_key then
		self.is_aiming = isHolding
	else
		if isHolding and not self._was_holding then
			self.is_aiming = not self.is_aiming
		end
		self._was_holding = isHolding
	end

	if self.is_aiming then
		self:FindTarget()
		if self.target then
			self:AimAtTarget(deltaTime)
		end
	else
		self.target = nil
	end
end

function Aimbot:FindTarget()
	local config = _G.skat_config.aimbot
	local bestTarget = nil
	local bestScore = math.huge
	local localRoot = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRootPart = localRoot and localRoot:FindFirstChild("HumanoidRootPart")
	local cameraPos = Camera.CFrame.Position

	if not localRootPart then return end

	-- Check players
	if config.target_players then
		for _, player in ipairs(Players:GetPlayers()) do
			if player == Players.LocalPlayer then continue end
			if config.ignore_friends and player:IsFriendsWith(Players.LocalPlayer.UserId) then continue end

			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
			if not char then continue end

			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then continue end
			if config.ignore_forcefield and char:FindFirstChildOfClass("ForceField") then continue end

			local targetPart = char:FindFirstChild(config.target_part)
			if not targetPart and config.target_part == "Closest" then
				-- Find closest part
				local closestDist = math.huge
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen then
							local dist = (screenPos - Camera.ViewportSize / 2).Magnitude
							if dist < closestDist then
								closestDist = dist
								targetPart = part
							end
						end
					end
				end
			elseif not targetPart then
				targetPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
			end

			if not targetPart then continue end

			local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
			if not onScreen then continue end

			-- FOV check
			local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - Camera.ViewportSize / 2).Magnitude
			if distFromCenter > config.fov then continue end

			-- Wall check
			if config.wall_check then
				if not self:IsVisible(targetPart.Position) then continue end
			end

			-- Visibility check
			if config.visibility_check then
				if not self:IsVisible(targetPart.Position) then continue end
			end

			-- Distance check
			local distance = (localRootPart.Position - targetPart.Position).Magnitude
			if distance > config.max_distance then continue end

			-- Score (prioritize closer to crosshair)
			local score = distFromCenter
			if score < bestScore then
				bestScore = score
				bestTarget = {part = targetPart, character = char, player = player, distance = distance}
			end
		end
	end

	-- Check killers
	if config.target_killers then
		for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
			if not killer:IsA("Model") then continue end
			if killer:GetAttribute("IsSoldier") then continue end

			local humanoid = killer:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then continue end
			if config.ignore_forcefield and killer:FindFirstChildOfClass("ForceField") then continue end

			local targetPart = killer:FindFirstChild(config.target_part)
			if not targetPart and config.target_part == "Closest" then
				local closestDist = math.huge
				for _, part in ipairs(killer:GetDescendants()) do
					if part:IsA("BasePart") then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen then
							local dist = (screenPos - Camera.ViewportSize / 2).Magnitude
							if dist < closestDist then
								closestDist = dist
								targetPart = part
							end
						end
					end
				end
			elseif not targetPart then
				targetPart = killer:FindFirstChild("Head") or killer:FindFirstChild("HumanoidRootPart")
			end

			if not targetPart then continue end

			local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
			if not onScreen then continue end

			local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - Camera.ViewportSize / 2).Magnitude
			if distFromCenter > config.fov then continue end

			if config.wall_check then
				if not self:IsVisible(targetPart.Position) then continue end
			end

			if config.visibility_check then
				if not self:IsVisible(targetPart.Position) then continue end
			end

			local distance = (localRootPart.Position - targetPart.Position).Magnitude
			if distance > config.max_distance then continue end

			local score = distFromCenter
			if score < bestScore then
				bestScore = score
				bestTarget = {part = targetPart, character = killer, killer = killer, distance = distance}
			end
		end
	end

	self.target = bestTarget
end

function Aimbot:AimAtTarget(deltaTime)
	if not self.target or not self.target.part then return end

	local config = _G.skat_config.aimbot
	local targetPos = self.target.part.Position

	-- Prediction
	if config.prediction then
		targetPos = self:PredictPosition(self.target.part, config.bullet_speed, config.prediction_method)
	end

	-- Humanize
	if config.humanize then
		targetPos = targetPos + Vector3.new(
			(math.random() - 0.5) * config.humanize_factor,
			(math.random() - 0.5) * config.humanize_factor,
			(math.random() - 0.5) * config.humanize_factor
		)
	end

	local currentCFrame = Camera.CFrame
	local targetCFrame = CFrame.lookAt(currentCFrame.Position, targetPos)

	if config.smoothing_method == "exponential" then
		Camera.CFrame = currentCFrame:Lerp(targetCFrame, 1 - math.exp(-config.smoothing * deltaTime * 60))
	else
		Camera.CFrame = currentCFrame:Lerp(targetCFrame, config.smoothing)
	end
end

function Aimbot:PredictPosition(targetPart, bulletSpeed, method)
	local currentPos = targetPart.Position
	local velocity = targetPart.AssemblyLinearVelocity
	local distance = (currentPos - Camera.CFrame.Position).Magnitude
	local timeToTarget = distance / bulletSpeed

	if method == "linear" then
		return currentPos + velocity * timeToTarget
	elseif method == "gravity" then
		local gravity = workspace.Gravity
		return currentPos + velocity * timeToTarget + Vector3.new(0, -gravity * 0.5 * timeToTarget * timeToTarget, 0)
	end

	return currentPos
end

function Aimbot:IsVisible(worldPos)
	local camera = workspace.CurrentCamera
	local origin = camera.CFrame.Position
	local direction = (worldPos - origin).Unit * (worldPos - origin).Magnitude

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	params.FilterDescendantsInstances = {localChar, Workspace:FindFirstChild("Killers")}

	local result = workspace:Raycast(origin, direction, params)
	return result == nil
end

-- Silent aim (modifies raycast results)
function Aimbot:SetupSilentAim()
	local config = _G.skat_config.aimbot
	if not config or not config.enabled then return end

	-- Hook Raycast for silent aim
	local oldRaycast = workspace.Raycast
	workspace.Raycast = function(self, origin, direction, params)
		if self.target and config.prediction then
			-- Modify direction to hit target
			local targetPos = self.target.part.Position
			if config.prediction then
				targetPos = self:PredictPosition(self.target.part, config.bullet_speed, config.prediction_method)
			end
			direction = (targetPos - origin).Unit * direction.Magnitude
		end
		return oldRaycast(self, origin, direction, params)
	end
end

function Aimbot:Cleanup()
	if self.fov_circle then self.fov_circle:Remove() end
	self.target = nil
	self.is_aiming = false
	print("[skat/aimbot] Cleaned up")
end

return Aimbot