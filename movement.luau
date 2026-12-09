--[[
	skat/movement.luau - Speed, fly, noclip, infinite jump, godmode
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Movement = {}
Movement.__index = Movement

Movement.connections = {}
Movement.original_walkspeed = 16
Movement.original_jumppower = 50
Movement.fly_bodyvelocity = nil
Movement.noclip_parts = {}

function Movement:Initialize()
	print("[skat/movement] Initialized")
end

function Movement:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.movement
	if not config or not config.enabled then
		self:DisableAll()
		return
	end

	self:Speed(config.speed)
	self:Fly(config.fly)
	self:Noclip(config.noclip)
	self:InfiniteJump(config.infinite_jump)
	self:Godmode(config.godmode)
	self:NoFallDamage(config.no_fall_damage)
end

function Movement:DisableAll()
	self:DisableSpeed()
	self:DisableFly()
	self:DisableNoclip()
	self:DisableGodmode()

	for _, conn in pairs(self.connections) do
		if conn then conn:Disconnect() end
	end
	self.connections = {}
end

-- Speed
function Movement:Speed(config)
	if not config or not config.enabled then
		self:DisableSpeed()
		return
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	-- Check key
	local key = config.key
	local isHolding = false
	if key == "LeftShift" then
		isHolding = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	elseif key == "RightShift" then
		isHolding = UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	elseif key == "LeftControl" then
		isHolding = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
	else
		local keyCode = Enum.KeyCode[key]
		if keyCode then isHolding = UserInputService:IsKeyDown(keyCode) end
	end

	if config.method == "WalkSpeed" then
		if isHolding then
			humanoid.WalkSpeed = config.speed
		else
			humanoid.WalkSpeed = self.original_walkspeed
		end
	elseif config.method == "CFrame" then
		if isHolding then
			self:EnableCFrameSpeed(config.speed)
		else
			self:DisableCFrameSpeed()
		end
	elseif config.method == "Velocity" then
		if isHolding then
			self:EnableVelocitySpeed(config.speed)
		else
			self:DisableVelocitySpeed()
		end
	end
end

function Movement:EnableCFrameSpeed(speed)
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	self.connections.cframe_speed = RunService.RenderStepped:Connect(function(deltaTime)
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local moveDir = humanoid.MoveDirection
		if moveDir.Magnitude > 0 then
			rootPart.CFrame = rootPart.CFrame + moveDir.Unit * speed * deltaTime
		end
	end)
end

function Movement:DisableCFrameSpeed()
	if self.connections.cframe_speed then
		self.connections.cframe_speed:Disconnect()
		self.connections.cframe_speed = nil
	end
end

function Movement:EnableVelocitySpeed(speed)
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	self.connections.velocity_speed = RunService.RenderStepped:Connect(function()
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local moveDir = humanoid.MoveDirection
		if moveDir.Magnitude > 0 then
			rootPart.AssemblyLinearVelocity = Vector3.new(moveDir.X * speed, rootPart.AssemblyLinearVelocity.Y, moveDir.Z * speed)
		end
	end)
end

function Movement:DisableVelocitySpeed()
	if self.connections.velocity_speed then
		self.connections.velocity_speed:Disconnect()
		self.connections.velocity_speed = nil
	end
end

function Movement:DisableSpeed()
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if char then
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.WalkSpeed = self.original_walkspeed end
	end
	self:DisableCFrameSpeed()
	self:DisableVelocitySpeed()
end

-- Fly
function Movement:Fly(config)
	if not config or not config.enabled then
		self:DisableFly()
		return
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	local rootPart = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then return end

	-- Check key
	local key = config.key
	local isHolding = false
	local keyCode = Enum.KeyCode[key]
	if keyCode then isHolding = UserInputService:IsKeyDown(keyCode) end

	if isHolding then
		self:EnableFly(config)
	else
		self:DisableFly()
	end
end

function Movement:EnableFly(config)
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then return end

	if self.fly_bodyvelocity then
		self.fly_bodyvelocity:Destroy()
	end

	if config.method == "BodyVelocity" then
		self.fly_bodyvelocity = Instance.new("BodyVelocity")
		self.fly_bodyvelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		self.fly_bodyvelocity.Velocity = Vector3.new(0, 0, 0)
		self.fly_bodyvelocity.Parent = rootPart

		self.connections.fly = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			local moveDir = Vector3.new(0, 0, 0)

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end

			if moveDir.Magnitude > 0 then
				self.fly_bodyvelocity.Velocity = moveDir.Unit * config.speed
			else
				self.fly_bodyvelocity.Velocity = Vector3.new(0, 0, 0)
			end
		end)

	elseif config.method == "CFrame" then
		self.connections.fly = RunService.RenderStepped:Connect(function(deltaTime)
			local camera = workspace.CurrentCamera
			local moveDir = Vector3.new(0, 0, 0)

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end

			if moveDir.Magnitude > 0 then
				rootPart.CFrame = rootPart.CFrame + moveDir.Unit * config.speed * deltaTime
			end
		end)

	elseif config.method == "Velocity" then
		self.connections.fly = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			local moveDir = Vector3.new(0, 0, 0)

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveDir = moveDir - Vector3.new(0, 1, 0) end

			if moveDir.Magnitude > 0 then
				rootPart.AssemblyLinearVelocity = moveDir.Unit * config.speed
			else
				rootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			end
		end)
	end

	humanoid.PlatformStand = true
end

function Movement:DisableFly()
	if self.fly_bodyvelocity then
		self.fly_bodyvelocity:Destroy()
		self.fly_bodyvelocity = nil
	end

	if self.connections.fly then
		self.connections.fly:Disconnect()
		self.connections.fly = nil
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if char then
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.PlatformStand = false end
	end
end

-- Noclip
function Movement:Noclip(config)
	if not config or not config.enabled then
		self:DisableNoclip()
		return
	end

	local key = config.key
	local isHolding = false
	local keyCode = Enum.KeyCode[key]
	if keyCode then isHolding = UserInputService:IsKeyDown(keyCode) end

	if isHolding then
		self:EnableNoclip()
	else
		self:DisableNoclip()
	end
end

function Movement:EnableNoclip()
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	self.connections.noclip = RunService.Stepped:Connect(function()
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end)
end

function Movement:DisableNoclip()
	if self.connections.noclip then
		self.connections.noclip:Disconnect()
		self.connections.noclip = nil
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = true
			end
		end
	end
end

-- Infinite Jump
function Movement:InfiniteJump(config)
	if not config or not config.enabled then
		self:DisableInfiniteJump()
		return
	end

	if not self.connections.infinite_jump then
		self.connections.infinite_jump = UserInputService.JumpRequest:Connect(function()
			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
			if char then
				local humanoid = char:FindFirstChildOfClass("Humanoid")
				if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
			end
		end)
	end
end

function Movement:DisableInfiniteJump()
	if self.connections.infinite_jump then
		self.connections.infinite_jump:Disconnect()
		self.connections.infinite_jump = nil
	end
end

-- Godmode
function Movement:Godmode(config)
	if not config or not config.enabled then
		self:DisableGodmode()
		return
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if config.method == "HealthChanged" then
		self:EnableGodmodeHealthChanged(humanoid)
	elseif config.method == "StateEnabled" then
		self:EnableGodmodeStateEnabled(humanoid)
	elseif config.method == "ForceField" then
		self:EnableGodmodeForceField(char)
	end
end

function Movement:EnableGodmodeHealthChanged(humanoid)
	self.connections.godmode = humanoid.HealthChanged:Connect(function(health)
		if health < humanoid.MaxHealth then
			humanoid.Health = humanoid.MaxHealth
		end
	end)
end

function Movement:EnableGodmodeStateEnabled(humanoid)
	for _, state in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
		if state ~= Enum.HumanoidStateType.Dead and state ~= Enum.HumanoidStateType.None then
			humanoid:SetStateEnabled(state, false)
		end
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid:ChangeState(Enum.HumanoidStateType.Running)
end

function Movement:EnableGodmodeForceField(char)
	if not char:FindFirstChildOfClass("ForceField") then
		local ff = Instance.new("ForceField")
		ff.Name = "skat_godmode_ff"
		ff.Visible = false
		ff.Parent = char
	end
end

function Movement:DisableGodmode()
	if self.connections.godmode then
		self.connections.godmode:Disconnect()
		self.connections.godmode = nil
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if char then
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			for _, state in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
				if state ~= Enum.HumanoidStateType.Dead and state ~= Enum.HumanoidStateType.None then
					humanoid:SetStateEnabled(state, true)
				end
			end
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		end

		local ff = char:FindFirstChild("skat_godmode_ff")
		if ff then ff:Destroy() end
	end
end

-- No Fall Damage
function Movement:NoFallDamage(config)
	if not config or not config.enabled then
		self:DisableNoFallDamage()
		return
	end

	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	self.connections.no_fall_damage = humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Freefall then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		elseif new == Enum.HumanoidStateType.Landed then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
		end
	end)
end

function Movement:DisableNoFallDamage()
	if self.connections.no_fall_damage then
		self.connections.no_fall_damage:Disconnect()
		self.connections.no_fall_damage = nil
	end
end

function Movement:Cleanup()
	self:DisableAll()
	print("[skat/movement] Cleaned up")
end

return Movement