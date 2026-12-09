--[[
	skat/radar.luau - 2D minimap radar
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Radar = {}
Radar.__index = Radar

Radar.drawing = nil
Radar.background = nil
Radar.border = nil
Radar.localMarker = nil
Radar.markers = {}

function Radar:Initialize()
	self:CreateRadar()
	print("[skat/radar] Initialized")
end

function Radar:CreateRadar()
	local config = _G.skat_config and _G.skat_config.radar

	-- Background
	self.background = Drawing.new("Square")
	self.background.Visible = false
	self.background.Filled = true
	self.background.ZIndex = 1

	-- Border
	self.border = Drawing.new("Square")
	self.border.Visible = false
	self.border.Filled = false
	self.border.Thickness = 2
	self.border.ZIndex = 2

	-- Local player marker
	self.localMarker = Drawing.new("Triangle")
	self.localMarker.Visible = false
	self.localMarker.Filled = true
	self.localMarker.ZIndex = 3

	print("[skat/radar] Radar drawings created")
end

function Radar:Update(deltaTime)
	local config = _G.skat_config and _G.skat_config.radar
	if not config or not config.enabled then
		self:SetVisible(false)
		return
	end

	self:SetVisible(true)
	self:UpdatePosition(config)
	self:UpdateSize(config)
	self:UpdateColors(config)
	self:DrawMarkers(config)
end

function Radar:SetVisible(visible)
	self.background.Visible = visible
	self.border.Visible = visible
	self.localMarker.Visible = visible
	for _, marker in pairs(self.markers) do
		marker.Visible = visible
	end
end

function Radar:UpdatePosition(config)
	local pos = config.position or {20, 20}
	self.background.Position = Vector2.new(pos[1], pos[2])
	self.border.Position = Vector2.new(pos[1], pos[2])
end

function Radar:UpdateSize(config)
	local size = config.size or {200, 200}
	self.background.Size = Vector2.new(size[1], size[2])
	self.border.Size = Vector2.new(size[1], size[2])
end

function Radar:UpdateColors(config)
	self.background.Color = Color3.new(unpack(config.background_color or {0, 0, 0, 0.5}))
	self.background.Transparency = 1 - (config.background_color[4] or 0.5)
	self.border.Color = Color3.new(unpack(config.border_color or {1, 1, 1, 1}))
	self.localMarker.Color = Color3.new(unpack(config.local_color or {0, 0, 1, 1}))
end

function Radar:DrawMarkers(config)
	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	if not localRoot then return end

	local radarPos = self.background.Position
	local radarSize = self.background.Size
	local radarCenter = radarPos + radarSize / 2
	local range = config.range or 5000
	local scale = math.min(radarSize.X, radarSize.Y) / 2 / range

	-- Local player marker (center)
	self.localMarker.PointA = radarCenter + Vector2.new(0, -6)
	self.localMarker.PointB = radarCenter + Vector2.new(-5, 4)
	self.localMarker.PointC = radarCenter + Vector2.new(5, 4)

	-- Clear old markers
	for name, marker in pairs(self.markers) do
		marker.Visible = false
	end

	local markerIndex = 1

	-- Players
	if config.show_players then
		for _, player in ipairs(Players:GetPlayers()) do
			if player == Players.LocalPlayer then continue end

			local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
			if not char then continue end

			local rootPart = char:FindFirstChild("HumanoidRootPart")
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if not rootPart or not humanoid or humanoid.Health <= 0 then continue end

			markerIndex = self:DrawMarker(markerIndex, rootPart.Position, localRoot.Position, radarCenter, scale, config.player_color, config.rotation)
		end
	end

	-- Killers
	if config.show_killers then
		for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
			if not killer:IsA("Model") then continue end
			if killer:GetAttribute("IsSoldier") then continue end

			local rootPart = killer:FindFirstChild("HumanoidRootPart")
			local humanoid = killer:FindFirstChildOfClass("Humanoid")
			if not rootPart or not humanoid or humanoid.Health <= 0 then continue end

			markerIndex = self:DrawMarker(markerIndex, rootPart.Position, localRoot.Position, radarCenter, scale, config.killer_color, config.rotation)
		end
	end

	-- Items (weapons)
	if config.show_items then
		for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
			if not weapon:IsA("Model") then continue end
			local hitbox = weapon:FindFirstChild("Hitbox")
			if not hitbox then continue end

			markerIndex = self:DrawMarker(markerIndex, hitbox.Position, localRoot.Position, radarCenter, scale, config.item_color, config.rotation)
		end
	end
end

function Radar:DrawMarker(index, worldPos, localPos, radarCenter, scale, color, rotation)
	local relative = worldPos - localPos
	local distance = relative.Magnitude

	-- Check range
	if distance > (1 / scale) * math.min(200, 200) / 2 then
		-- Still draw but clamped
	end

	-- Rotate if enabled
	if rotation then
		local camera = workspace.CurrentCamera
		local cameraYaw = math.atan2(camera.CFrame.LookVector.X, camera.CFrame.LookVector.Z)
		local cos = math.cos(-cameraYaw)
		local sin = math.sin(-cameraYaw)
		local x = relative.X * cos - relative.Z * sin
		local z = relative.X * sin + relative.Z * cos
		relative = Vector3.new(x, relative.Y, z)
	end

	-- Scale to radar
	local markerPos = radarCenter + Vector2.new(relative.X * scale, relative.Z * scale)

	-- Clamp to radar bounds
	local halfSize = self.background.Size / 2
	markerPos = Vector2.new(
		math.clamp(markerPos.X, radarCenter.X - halfSize.X + 3, radarCenter.X + halfSize.X - 3),
		math.clamp(markerPos.Y, radarCenter.Y - halfSize.Y + 3, radarCenter.Y + halfSize.Y - 3)
	)

	local marker = self.markers[index]
	if not marker then
		marker = Drawing.new("Circle")
		marker.Radius = 3
		marker.Filled = true
		marker.ZIndex = 3
		self.markers[index] = marker
	end

	marker.Visible = true
	marker.Position = markerPos
	marker.Color = Color3.new(unpack(color))

	return index + 1
end

function Radar:Cleanup()
	if self.background then self.background:Remove() end
	if self.border then self.border:Remove() end
	if self.localMarker then self.localMarker:Remove() end
	for _, marker in pairs(self.markers) do
		marker:Remove()
	end
	self.markers = {}
	print("[skat/radar] Cleaned up")
end

return Radar