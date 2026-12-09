--[[
	skat/chams.luau - Chams/material overrides (visual only)
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Chams = {}
Chams.__index = Chams

Chams.original_materials = {}
Chams.original_colors = {}
Chams.original_transparencies = {}
Chams.highlights = {}

function Chams:Initialize()
	print("[skat/chams] Initialized")
end

function Chams:Update(deltaTime)
	if not _G.skat_config or not _G.skat_config.chams.enabled then
		self:DisableAll()
		return
	end

	self:UpdatePlayers()
	self:UpdateKillers()
	self:UpdateWeapons()
	self:UpdateViewmodel()
end

function Chams:DisableAll()
	self:RestoreAllMaterials()
	self:RemoveAllHighlights()
end

function Chams:ApplyChams(model, config, isVisible)
	if not model then return end

	local color = isVisible and config.visible_color or config.hidden_color
	local material = Enum.Material[config.material] or Enum.Material.ForceField
	local wireframe = config.wireframe

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			-- Store original
			if not self.original_materials[part] then
				self.original_materials[part] = part.Material
				self.original_colors[part] = part.Color
				self.original_transparencies[part] = part.Transparency
			end

			part.Material = material
			part.Color = Color3.new(unpack(color))
			part.Transparency = 0.5

			-- Wireframe via highlight
			if wireframe and not self.highlights[part] then
				local highlight = Instance.new("Highlight")
				highlight.Name = "skat_chams_highlight"
				highlight.Adornee = part
				highlight.FillTransparency = 1
				highlight.OutlineTransparency = 0
				highlight.OutlineColor = Color3.new(unpack(color))
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.Parent = part
				self.highlights[part] = highlight
			elseif not wireframe and self.highlights[part] then
				self.highlights[part]:Destroy()
				self.highlights[part] = nil
			end
		end
	end
end

function Chams:RestoreModel(model)
	if not model then return end

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			if self.original_materials[part] then
				part.Material = self.original_materials[part]
				self.original_materials[part] = nil
			end
			if self.original_colors[part] then
				part.Color = self.original_colors[part]
				self.original_colors[part] = nil
			end
			if self.original_transparencies[part] then
				part.Transparency = self.original_transparencies[part]
				self.original_transparencies[part] = nil
			end
			if self.highlights[part] then
				self.highlights[part]:Destroy()
				self.highlights[part] = nil
			end
		end
	end
end

function Chams:RestoreAllMaterials()
	for part, _ in pairs(self.original_materials) do
		if part and part.Parent then
			part.Material = self.original_materials[part]
			part.Color = self.original_colors[part] or part.Color
			part.Transparency = self.original_transparencies[part] or part.Transparency
		end
	end
	for part, highlight in pairs(self.highlights) do
		if highlight then highlight:Destroy() end
	end
	self.original_materials = {}
	self.original_colors = {}
	self.original_transparencies = {}
	self.highlights = {}
end

function Chams:RemoveAllHighlights()
	for _, highlight in pairs(self.highlights) do
		if highlight then highlight:Destroy() end
	end
	self.highlights = {}
end

function Chams:UpdatePlayers()
	local config = _G.skat_config.chams.players
	if not config.enabled then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= Players.LocalPlayer then
				local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
				if char then self:RestoreModel(char) end
			end
		end
		return
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then continue end

		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			self:RestoreModel(char)
			continue
		end

		-- Check visibility
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		local isVisible = rootPart and self:IsVisible(rootPart.Position)

		self:ApplyChams(char, config, isVisible)
	end
end

function Chams:UpdateKillers()
	local config = _G.skat_config.chams.killers
	if not config.enabled then
		for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
			self:RestoreModel(killer)
		end
		return
	end

	for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
		if not killer:IsA("Model") then continue end
		if killer:GetAttribute("IsSoldier") then continue end

		local humanoid = killer:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			self:RestoreModel(killer)
			continue
		end

		local rootPart = killer:FindFirstChild("HumanoidRootPart")
		local isVisible = rootPart and self:IsVisible(rootPart.Position)

		self:ApplyChams(killer, config, isVisible)
	end
end

function Chams:UpdateWeapons()
	local config = _G.skat_config.chams.weapons
	if not config.enabled then
		for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
			self:RestoreModel(weapon)
		end
		return
	end

	for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
		if not weapon:IsA("Model") then continue end
		local hitbox = weapon:FindFirstChild("Hitbox")
		if not hitbox then continue end

		local isVisible = self:IsVisible(hitbox.Position)
		self:ApplyChams(weapon, config, isVisible)
	end
end

function Chams:UpdateViewmodel()
	local config = _G.skat_config.chams.viewmodel
	if not config.enabled then
		-- Restore viewmodel
		local camera = workspace.CurrentCamera
		for _, obj in ipairs(camera:GetChildren()) do
			if obj:IsA("Model") or obj:IsA("BasePart") then
				self:RestoreModel(obj)
			end
		end
		return
	end

	-- Apply to viewmodel (camera children)
	local camera = workspace.CurrentCamera
	for _, obj in ipairs(camera:GetChildren()) do
		if obj:IsA("Model") or obj:IsA("BasePart") then
			self:ApplyChams(obj, config, true)
		end
	end
end

function Chams:IsVisible(worldPos)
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

function Chams:Cleanup()
	self:DisableAll()
	print("[skat/chams] Cleaned up")
end

return Chams