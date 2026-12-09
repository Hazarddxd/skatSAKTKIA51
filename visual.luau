--[[
	skat/visual.luau - Visual modifications: fullbright, no fog, FOV, crosshair, hitbox viz, etc.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Camera = workspace.CurrentCamera
local UserInputService = game:GetService("UserInputService")

local Visual = {}
Visual.__index = Visual

Visual.connections = {}
Visual.original_lighting = {}
Visual.crosshair_drawings = {}
Visual.hitbox_drawings = {}

function Visual:Initialize()
	self:CacheOriginalLighting()
	print("[skat/visual] Initialized")
end

function Visual:CacheOriginalLighting()
	self.original_lighting = {
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
		FogColor = Lighting.FogColor,
		GlobalShadows = Lighting.GlobalShadows,
		ShadowSoftness = Lighting.ShadowSoftness,
	}
end

function Visual:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.visual
	if not config or not config.enabled then
		self:DisableAll()
		return
	end

	self:Fullbright(config.fullbright)
	self:NoFog(config.no_fog)
	self:NoShadows(config.no_shadows)
	self:FOVChanger(config.fov_changer)
	self:ThirdPerson(config.third_person)
	self:Freelook(config.freelook)
	self:Crosshair(config.crosshair)
	self:HitboxVisualizer(config.hitbox_visualizer)
	self:BulletTracers(config.bullet_tracers)
	self:ImpactEffects(config.impact_effects)
	self:RemoveBlur(config.remove_blur)
	self:ShowHiddenUI(config.show_hidden_ui)
	self:ViewmodelChams(config.viewmodel_chams)
end

function Visual:DisableAll()
	self:RestoreLighting()
	self:DisableFOVChanger()
	self:DisableThirdPerson()
	self:DisableFreelook()
	self:DisableCrosshair()
	self:DisableHitboxVisualizer()
	self:DisableBulletTracers()
	self:DisableImpactEffects()
	self:RestoreBlur()
	self:HideHiddenUI()
	self:DisableViewmodelChams()

	for _, conn in pairs(self.connections) do
		if conn then conn:Disconnect() end
	end
	self.connections = {}
end

-- Fullbright
function Visual:Fullbright(config)
	if not config or not config.enabled then
		-- Restore handled in DisableAll
		return
	end

	Lighting.Brightness = config.brightness or 2
	Lighting.Ambient = Color3.new(unpack(config.ambient or {1, 1, 1}))
	Lighting.OutdoorAmbient = Color3.new(unpack(config.ambient or {1, 1, 1}))
	Lighting.FogStart = 0
	Lighting.FogEnd = 100000
	Lighting.GlobalShadows = false
end

function Visual:RestoreLighting()
	for prop, value in pairs(self.original_lighting) do
		Lighting[prop] = value
	end
end

-- No Fog
function Visual:NoFog(config)
	if not config or not config.enabled then return end

	Lighting.FogStart = 0
	Lighting.FogEnd = 100000
	Lighting.FogColor = Color3.new(1, 1, 1)
end

-- No Shadows
function Visual:NoShadows(config)
	if not config or not config.enabled then return end

	Lighting.GlobalShadows = false
	Lighting.ShadowSoftness = 0
end

-- FOV Changer
function Visual:FOVChanger(config)
	if not config or not config.enabled then
		self:DisableFOVChanger()
		return
	end

	Camera.FieldOfView = config.fov or 120
end

function Visual:DisableFOVChanger()
	Camera.FieldOfView = 70 -- Default
end

-- Third Person
function Visual:ThirdPerson(config)
	if not config or not config.enabled then
		self:DisableThirdPerson()
		return
	end

	local key = config.key
	local keyCode = Enum.KeyCode[key]
	if keyCode and UserInputService:IsKeyDown(keyCode) then
		self.third_person_toggled = not self.third_person_toggled
		task.wait(0.2) -- Debounce
	end

	if self.third_person_toggled then
		Camera.CameraType = Enum.CameraType.Scriptable
		self.connections.third_person = RunService.RenderStepped:Connect(function()
			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
			if not char then return end
			local rootPart = char:FindFirstChild("HumanoidRootPart")
			if not rootPart then return end

			local distance = config.distance or 10
			Camera.CFrame = rootPart.CFrame * CFrame.new(0, 2, distance)
		end)
	else
		self:DisableThirdPerson()
	end
end

function Visual:DisableThirdPerson()
	if self.connections.third_person then
		self.connections.third_person:Disconnect()
		self.connections.third_person = nil
	end
	Camera.CameraType = Enum.CameraType.Custom
	self.third_person_toggled = false
end

-- Freelook
function Visual:Freelook(config)
	if not config or not config.enabled then
		self:DisableFreelook()
		return
	end

	local key = config.key
	local keyCode = Enum.KeyCode[key]
	if keyCode and UserInputService:IsKeyDown(keyCode) then
		Camera.CameraType = Enum.CameraType.Scriptable
	else
		if Camera.CameraType == Enum.CameraType.Scriptable and not self.third_person_toggled then
			Camera.CameraType = Enum.CameraType.Custom
		end
	end
end

function Visual:DisableFreelook()
	if not self.third_person_toggled then
		Camera.CameraType = Enum.CameraType.Custom
	end
end

-- Crosshair
function Visual:Crosshair(config)
	if not config or not config.enabled then
		self:DisableCrosshair()
		return
	end

	self:CreateCrosshair(config)

	if config.type == "dynamic" then
		self:UpdateDynamicCrosshair(config)
	end
end

function Visual:CreateCrosshair(config)
	-- Clear existing
	for _, drawing in pairs(self.crosshair_drawings) do
		drawing:Remove()
	end
	self.crosshair_drawings = {}

	local center = Camera.ViewportSize / 2
	local size = config.size or 5
	local gap = config.gap or 3
	local thickness = config.thickness or 2
	local color = Color3.new(unpack(config.color or {1, 1, 1, 1}))

	if config.type == "dot" then
		local dot = Drawing.new("Circle")
		dot.Radius = size / 2
		dot.Filled = true
		dot.Position = center
		dot.Color = color
		dot.Transparency = 1 - (config.color[4] or 1)
		dot.Visible = true
		dot.ZIndex = 10
		table.insert(self.crosshair_drawings, dot)

	elseif config.type == "cross" then
		-- Horizontal line
		local hLine = Drawing.new("Line")
		hLine.From = Vector2.new(center.X - size - gap, center.Y)
		hLine.To = Vector2.new(center.X - gap, center.Y)
		hLine.Thickness = thickness
		hLine.Color = color
		hLine.Visible = true
		hLine.ZIndex = 10
		table.insert(self.crosshair_drawings, hLine)

		local hLine2 = Drawing.new("Line")
		hLine2.From = Vector2.new(center.X + gap, center.Y)
		hLine2.To = Vector2.new(center.X + size + gap, center.Y)
		hLine2.Thickness = thickness
		hLine2.Color = color
		hLine2.Visible = true
		hLine2.ZIndex = 10
		table.insert(self.crosshair_drawings, hLine2)

		-- Vertical line
		local vLine = Drawing.new("Line")
		vLine.From = Vector2.new(center.X, center.Y - size - gap)
		vLine.To = Vector2.new(center.X, center.Y - gap)
		vLine.Thickness = thickness
		vLine.Color = color
		vLine.Visible = true
		vLine.ZIndex = 10
		table.insert(self.crosshair_drawings, vLine)

		local vLine2 = Drawing.new("Line")
		vLine2.From = Vector2.new(center.X, center.Y + gap)
		vLine2.To = Vector2.new(center.X, center.Y + size + gap)
		vLine2.Thickness = thickness
		vLine2.Color = color
		vLine2.Visible = true
		vLine2.ZIndex = 10
		table.insert(self.crosshair_drawings, vLine2)

	elseif config.type == "circle" then
		local circle = Drawing.new("Circle")
		circle.Radius = size
		circle.Filled = false
		circle.Thickness = thickness
		circle.Position = center
		circle.Color = color
		circle.Visible = true
		circle.ZIndex = 10
		table.insert(self.crosshair_drawings, circle)
	end
end

function Visual:UpdateDynamicCrosshair(config)
	-- Expand crosshair based on movement/shooting
	local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	if not char then return end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local isMoving = humanoid.MoveDirection.Magnitude > 0
	local isShooting = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)

	-- Update crosshair size/position based on state
	for _, drawing in pairs(self.crosshair_drawings) do
		if drawing:IsA("Line") then
			-- Adjust gap based on movement
			local baseGap = config.gap or 3
			local newGap = baseGap + (isMoving and 5 or 0) + (isShooting and 10 or 0)
			-- Would need to recreate lines
		end
	end
end

function Visual:DisableCrosshair()
	for _, drawing in pairs(self.crosshair_drawings) do
		drawing:Remove()
	end
	self.crosshair_drawings = {}
end

-- Hitbox Visualizer
function Visual:HitboxVisualizer(config)
	if not config or not config.enabled then
		self:DisableHitboxVisualizer()
		return
	end

	-- Clear old
	for _, drawing in pairs(self.hitbox_drawings) do
		drawing:Remove()
	end
	self.hitbox_drawings = {}

	local color = Color3.new(unpack(config.color or {1, 0, 0, 0.5}))

	-- Players
	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then continue end

		self:DrawHitboxes(char, config, color)
	end

	-- Killers
	for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
		if not killer:IsA("Model") then continue end
		if killer:GetAttribute("IsSoldier") then continue end

		self:DrawHitboxes(killer, config, color)
	end
end

function Visual:DrawHitboxes(model, config, color)
	local partsToDraw = {}

	if config.show_head then
		local head = model:FindFirstChild("Head")
		if head then table.insert(partsToDraw, head) end
	end

	if config.show_torso then
		local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
		if torso then table.insert(partsToDraw, torso) end
		local lowerTorso = model:FindFirstChild("LowerTorso")
		if lowerTorso then table.insert(partsToDraw, lowerTorso) end
	end

	if config.show_limbs then
		local limbs = {"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
			"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
			"LeftArm", "RightArm", "LeftLeg", "RightLeg"}
		for _, limbName in ipairs(limbs) do
			local limb = model:FindFirstChild(limbName)
			if limb then table.insert(partsToDraw, limb) end
		end
	end

	for _, part in ipairs(partsToDraw) do
		if part:IsA("BasePart") then
			if config.wireframe then
				-- Draw wireframe box
				local corners = self:GetPartCorners(part)
				for i = 1, #corners do
					local next = i % #corners + 1
					local line = Drawing.new("Line")
					line.From = Vector2.new(corners[i].X, corners[i].Y)
					line.To = Vector2.new(corners[next].X, corners[next].Y)
					line.Thickness = 1
					line.Color = color
					line.Visible = true
					line.ZIndex = 5
					table.insert(self.hitbox_drawings, line)
				end
			else
				-- Draw filled box (using highlight)
				local highlight = Instance.new("Highlight")
				highlight.Name = "skat_hitbox_viz"
				highlight.Adornee = part
				highlight.FillTransparency = 0.5
				highlight.OutlineTransparency = 0
				highlight.FillColor = color
				highlight.OutlineColor = color
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.Parent = part
				table.insert(self.hitbox_drawings, highlight)
			end
		end
	end
end

function Visual:GetPartCorners(part)
	local cframe, size = part:GetBoundingBox()
	local corners = {}

	local offsets = {
		Vector3.new(size.X/2, size.Y/2, size.Z/2),
		Vector3.new(size.X/2, size.Y/2, -size.Z/2),
		Vector3.new(size.X/2, -size.Y/2, size.Z/2),
		Vector3.new(size.X/2, -size.Y/2, -size.Z/2),
		Vector3.new(-size.X/2, size.Y/2, size.Z/2),
		Vector3.new(-size.X/2, size.Y/2, -size.Z/2),
		Vector3.new(-size.X/2, -size.Y/2, size.Z/2),
		Vector3.new(-size.X/2, -size.Y/2, -size.Z/2),
	}

	for _, offset in ipairs(offsets) do
		local worldPos = cframe:PointToWorldSpace(offset)
		local screenPos, onScreen = Camera:WorldToViewportPoint(worldPos)
		if onScreen then
			table.insert(corners, Vector2.new(screenPos.X, screenPos.Y))
		else
			table.insert(corners, Vector2.new(0, 0))
		end
	end

	return corners
end

function Visual:DisableHitboxVisualizer()
	for _, drawing in pairs(self.hitbox_drawings) do
		if drawing:IsA("Drawing") then
			drawing:Remove()
		else
			drawing:Destroy()
		end
	end
	self.hitbox_drawings = {}
end

-- Bullet Tracers
function Visual:BulletTracers(config)
	if not config or not config.enabled then return end
	-- Would hook weapon fire events
end

function Visual:DisableBulletTracers()
end

-- Impact Effects
function Visual:ImpactEffects(config)
	if not config or not config.enabled then return end
	-- Would hook hit detection
end

function Visual:DisableImpactEffects()
end

-- Remove Blur
function Visual:RemoveBlur(config)
	if not config or not config.enabled then return end

	for _, blur in ipairs(Lighting:GetChildren()) do
		if type(blur) == "string" then continue end
		if blur:IsA("BlurEffect") then
			if not self.original_lighting[blur] then
				self.original_lighting[blur] = blur.Enabled
			end
			blur.Enabled = false
		end
	end
end

function Visual:RestoreBlur()
	for obj, value in pairs(self.original_lighting) do
		if obj:IsA("BlurEffect") then
			obj.Enabled = value
		elseif type(obj) == "string" then
			-- stored name-only entry; skip
		end
	end
end

-- Show Hidden UI
function Visual:ShowHiddenUI(config)
	if not config or not config.enabled then return end

	-- Enable developer console
	StarterGui:SetCore("DevConsoleVisible", true)

	-- Show hidden GUIs
	for _, gui in ipairs(Players.LocalPlayer:FindFirstChild("PlayerGui"):GetDescendants()) do
		if gui:IsA("ScreenGui") and not gui.Enabled then
			gui.Enabled = true
		end
	end
end

function Visual:HideHiddenUI()
	StarterGui:SetCore("DevConsoleVisible", false)
end

-- Viewmodel Chams
function Visual:ViewmodelChams(config)
	if not config or not config.enabled then
		self:DisableViewmodelChams()
		return
	end

	local camera = workspace.CurrentCamera
	for _, obj in ipairs(camera:GetChildren()) do
		if obj:IsA("Model") or obj:IsA("BasePart") then
			for _, part in ipairs(obj:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Material = Enum.Material[config.material] or Enum.Material.ForceField
					part.Color = Color3.new(unpack(config.color))
					part.Transparency = 0.5
				end
			end
		end
	end
end

function Visual:DisableViewmodelChams()
	-- Restore would need original values
end

function Visual:Cleanup()
	self:DisableAll()
	print("[skat/visual] Cleaned up")
end

return Visual