--[[
	skat/esp.luau - ESP for players, killers, items, doors, perks, mystery boxes, power, teleporter, traps
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Camera = workspace.CurrentCamera

local ESP = {}
ESP.__index = ESP

ESP.drawings = {}
ESP.connections = {}

-- Drawing cache
local drawingCache = {}

local function getDrawing(type, properties)
	local key = type
	local drawing = drawingCache[key]
	if not drawing then
		drawing = Drawing.new(type)
		drawingCache[key] = drawing
	end
	for prop, value in pairs(properties) do
		drawing[prop] = value
	end
	return drawing
end

local function createESPObject()
	return {
		box = getDrawing("Square", {Visible = false, Thickness = 1, Filled = false}),
		boxOutline = getDrawing("Square", {Visible = false, Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0)}),
		healthBar = getDrawing("Square", {Visible = false, Thickness = 1, Filled = true}),
		healthBarOutline = getDrawing("Square", {Visible = false, Thickness = 3, Filled = true, Color = Color3.new(0, 0, 0)}),
		nameText = getDrawing("Text", {Visible = false, Size = 14, Center = true, Outline = true, Font = 2}),
		distanceText = getDrawing("Text", {Visible = false, Size = 12, Center = true, Outline = true, Font = 2}),
		healthText = getDrawing("Text", {Visible = false, Size = 12, Center = true, Outline = true, Font = 2}),
		tracer = getDrawing("Line", {Visible = false, Thickness = 1}),
		skeleton = {},
	}
end

-- Skeleton connections (R15)
local SKELETON_CONNECTIONS = {
	{"Head", "UpperTorso"},
	{"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"},
	{"LeftUpperArm", "LeftLowerArm"},
	{"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"},
	{"RightUpperArm", "RightLowerArm"},
	{"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"},
	{"LeftUpperLeg", "LeftLowerLeg"},
	{"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"},
	{"RightUpperLeg", "RightLowerLeg"},
	{"RightLowerLeg", "RightFoot"},
}

function ESP:Initialize()
	self.drawings.players = {}
	self.drawings.killers = {}
	self.drawings.items = {}
	self.drawings.doors = {}
	self.drawings.perks = {}
	self.drawings.mystery_boxes = {}
	self.drawings.power = {}
	self.drawings.teleporter = {}
	self.drawings.traps = {}

	print("[skat/esp] Initialized")
end

function ESP:GetConfig(category, key)
	return _G.skat_config and _G.skat_config.esp and _G.skat_config.esp[category] and _G.skat_config.esp[category][key]
end

function ESP:Update(deltaTime)
	if not _G.skat_config or not _G.skat_config.esp.enabled then
		self:HideAll()
		return
	end

	self:UpdatePlayers()
	self:UpdateKillers()
	self:UpdateItems()
	self:UpdateDoors()
	self:UpdatePerks()
	self:UpdateMysteryBoxes()
	self:UpdatePower()
	self:UpdateTeleporter()
	self:UpdateTraps()
end

function ESP:HideAll()
	for _, category in pairs(self.drawings) do
		for _, obj in pairs(category) do
			self:HideObject(obj)
		end
	end
end

function ESP:HideObject(obj)
	if obj.box then obj.box.Visible = false end
	if obj.boxOutline then obj.boxOutline.Visible = false end
	if obj.healthBar then obj.healthBar.Visible = false end
	if obj.healthBarOutline then obj.healthBarOutline.Visible = false end
	if obj.nameText then obj.nameText.Visible = false end
	if obj.distanceText then obj.distanceText.Visible = false end
	if obj.healthText then obj.healthText.Visible = false end
	if obj.tracer then obj.tracer.Visible = false end
	if obj.skeleton then
		for _, line in pairs(obj.skeleton) do
			line.Visible = false
		end
	end
end

-- Players ESP
function ESP:UpdatePlayers()
	local config = _G.skat_config.esp.players
	if not config.enabled then
		for _, obj in pairs(self.drawings.players) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local localTeam = Players.LocalPlayer.Team

	for _, player in ipairs(Players:GetPlayers()) do
		if player == Players.LocalPlayer then continue end

		local char = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(player.Name)
		if not char then
			self:HidePlayer(player.Name)
			continue
		end

		local humanoid = char:FindFirstChildOfClass("Humanoid")
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		local head = char:FindFirstChild("Head")

		if not humanoid or not rootPart or not head then
			self:HidePlayer(player.Name)
			continue
		end

		if humanoid.Health <= 0 then
			self:HidePlayer(player.Name)
			continue
		end

		local distance = localRoot and (localRoot.Position - rootPart.Position).Magnitude or math.huge
		if distance > config.max_distance then
			self:HidePlayer(player.Name)
			continue
		end

		local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
		if not onScreen then
			self:HidePlayer(player.Name)
			continue
		end

		local headScreenPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
		local legScreenPos = Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))

		local height = math.abs(headScreenPos.Y - legScreenPos.Y)
		local width = height * 0.5

		local obj = self.drawings.players[player.Name]
		if not obj then
			obj = createESPObject()
			self.drawings.players[player.Name] = obj
		end

		-- Color
		local isFriend = player:IsFriendsWith(Players.LocalPlayer.UserId)
		local color = isFriend and Color3.new(unpack(config.color_friendly)) or Color3.new(unpack(config.color_enemy))

		-- Box
		if config.boxes then
			obj.box.Visible = true
			obj.box.Position = Vector2.new(screenPos.X - width/2, screenPos.Y - height/2)
			obj.box.Size = Vector2.new(width, height)
			obj.box.Color = color

			obj.boxOutline.Visible = true
			obj.boxOutline.Position = obj.box.Position
			obj.boxOutline.Size = obj.box.Size
		else
			obj.box.Visible = false
			obj.boxOutline.Visible = false
		end

		-- Health bar
		if config.health then
			local healthPercent = humanoid.Health / humanoid.MaxHealth
			local barHeight = height * healthPercent
			local barX = screenPos.X - width/2 - 6

			obj.healthBarOutline.Visible = true
			obj.healthBarOutline.Position = Vector2.new(barX, screenPos.Y - height/2)
			obj.healthBarOutline.Size = Vector2.new(4, height)

			obj.healthBar.Visible = true
			obj.healthBar.Position = Vector2.new(barX + 1, screenPos.Y + height/2 - barHeight)
			obj.healthBar.Size = Vector2.new(2, barHeight)
			obj.healthBar.Color = Color3.new(1 - healthPercent, healthPercent, 0)
		else
			obj.healthBar.Visible = false
			obj.healthBarOutline.Visible = false
		end

		-- Name
		if config.names then
			obj.nameText.Visible = true
			obj.nameText.Text = player.DisplayName
			obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y - height/2 - 18)
			obj.nameText.Color = color
		else
			obj.nameText.Visible = false
		end

		-- Distance
		if config.distance then
			obj.distanceText.Visible = true
			obj.distanceText.Text = string.format("%.0fm", distance)
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 2)
			obj.distanceText.Color = Color3.new(1, 1, 1)
		else
			obj.distanceText.Visible = false
		end

		-- Health text
		if config.health then
			obj.healthText.Visible = true
			obj.healthText.Text = string.format("%.0f/%.0f", humanoid.Health, humanoid.MaxHealth)
			obj.healthText.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 16)
			obj.healthText.Color = Color3.new(1, 1, 1)
		else
			obj.healthText.Visible = false
		end

		-- Tracer
		if config.tracers then
			local viewportCenter = Camera.ViewportSize / 2
			obj.tracer.Visible = true
			obj.tracer.From = Vector2.new(viewportCenter.X, viewportCenter.Y)
			obj.tracer.To = Vector2.new(screenPos.X, screenPos.Y + height/2)
			obj.tracer.Color = color
		else
			obj.tracer.Visible = false
		end

		-- Skeleton
		if config.skeletons then
			self:DrawSkeleton(obj, char, color)
		else
			for _, line in pairs(obj.skeleton) do line.Visible = false end
		end
	end

	-- Cleanup disconnected players
	for name, obj in pairs(self.drawings.players) do
		local player = Players:FindFirstChild(name)
		if not player then
			self:HideObject(obj)
			self.drawings.players[name] = nil
		end
	end
end

function ESP:HidePlayer(name)
	local obj = self.drawings.players[name]
	if obj then self:HideObject(obj) end
end

function ESP:DrawSkeleton(obj, character, color)
	local parts = {}
	for _, conn in ipairs(SKELETON_CONNECTIONS) do
		local part1 = character:FindFirstChild(conn[1])
		local part2 = character:FindFirstChild(conn[2])
		if part1 and part2 then
			local pos1, onScreen1 = Camera:WorldToViewportPoint(part1.Position)
			local pos2, onScreen2 = Camera:WorldToViewportPoint(part2.Position)

			if onScreen1 and onScreen2 then
				local line = obj.skeleton[conn[1] .. "-" .. conn[2]]
				if not line then
					line = getDrawing("Line", {Visible = true, Thickness = 1, Color = color})
					obj.skeleton[conn[1] .. "-" .. conn[2]] = line
				end
				line.Visible = true
				line.From = Vector2.new(pos1.X, pos1.Y)
				line.To = Vector2.new(pos2.X, pos2.Y)
				line.Color = color
			else
				local line = obj.skeleton[conn[1] .. "-" .. conn[2]]
				if line then line.Visible = false end
			end
		end
	end
end

-- Killers ESP
function ESP:UpdateKillers()
	local config = _G.skat_config.esp.killers
	if not config.enabled then
		for _, obj in pairs(self.drawings.killers) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local color = Color3.new(unpack(config.color))

	for _, killer in ipairs(Workspace:FindFirstChild("Killers") and Workspace.Killers:GetChildren() or {}) do
		if not killer:IsA("Model") then continue end
		if killer:GetAttribute("IsSoldier") then continue end

		local humanoid = killer:FindFirstChildOfClass("Humanoid")
		local rootPart = killer:FindFirstChild("HumanoidRootPart")
		local head = killer:FindFirstChild("Head")

		if not humanoid or not rootPart or not head then continue end
		if humanoid.Health <= 0 then continue end

		local distance = localRoot and (localRoot.Position - rootPart.Position).Magnitude or math.huge
		if distance > config.max_distance then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
		if not onScreen then continue end

		local headScreenPos = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
		local legScreenPos = Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0))

		local height = math.abs(headScreenPos.Y - legScreenPos.Y)
		local width = height * 0.5

		local obj = self.drawings.killers[killer.Name]
		if not obj then
			obj = createESPObject()
			self.drawings.killers[killer.Name] = obj
		end

		if config.boxes then
			obj.box.Visible = true
			obj.box.Position = Vector2.new(screenPos.X - width/2, screenPos.Y - height/2)
			obj.box.Size = Vector2.new(width, height)
			obj.box.Color = color
			obj.boxOutline.Visible = true
			obj.boxOutline.Position = obj.box.Position
			obj.boxOutline.Size = obj.box.Size
		else
			obj.box.Visible = false
			obj.boxOutline.Visible = false
		end

		if config.health then
			local healthPercent = humanoid.Health / humanoid.MaxHealth
			local barHeight = height * healthPercent
			local barX = screenPos.X - width/2 - 6

			obj.healthBarOutline.Visible = true
			obj.healthBarOutline.Position = Vector2.new(barX, screenPos.Y - height/2)
			obj.healthBarOutline.Size = Vector2.new(4, height)

			obj.healthBar.Visible = true
			obj.healthBar.Position = Vector2.new(barX + 1, screenPos.Y + height/2 - barHeight)
			obj.healthBar.Size = Vector2.new(2, barHeight)
			obj.healthBar.Color = Color3.new(1 - healthPercent, healthPercent, 0)
		else
			obj.healthBar.Visible = false
			obj.healthBarOutline.Visible = false
		end

		if config.names then
			obj.nameText.Visible = true
			obj.nameText.Text = killer.Name
			obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y - height/2 - 18)
			obj.nameText.Color = color
		else
			obj.nameText.Visible = false
		end

		if config.distance then
			obj.distanceText.Visible = true
			obj.distanceText.Text = string.format("%.0fm", distance)
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + height/2 + 2)
			obj.distanceText.Color = Color3.new(1, 1, 1)
		else
			obj.distanceText.Visible = false
		end

		if config.skeletons then
			self:DrawSkeleton(obj, killer, color)
		else
			for _, line in pairs(obj.skeleton) do line.Visible = false end
		end
	end

	for name, obj in pairs(self.drawings.killers) do
		local killer = Workspace.Killers and Workspace.Killers:FindFirstChild(name)
		if not killer then
			self:HideObject(obj)
			self.drawings.killers[name] = nil
		end
	end
end

-- Items ESP (weapons, tools, collectibles)
function ESP:UpdateItems()
	local config = _G.skat_config.esp.items
	if not config.enabled then
		for _, obj in pairs(self.drawings.items) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local color = Color3.new(unpack(config.color))

	-- World weapons
	if config.weapons then
		for _, weapon in ipairs(Workspace:FindFirstChild("Weapons") and Workspace.Weapons:GetChildren() or {}) do
			if not weapon:IsA("Model") then continue end
			local hitbox = weapon:FindFirstChild("Hitbox")
			if not hitbox then continue end

			local distance = localRoot and (localRoot.Position - hitbox.Position).Magnitude or math.huge
			if distance > config.max_distance then continue end

			local screenPos, onScreen = Camera:WorldToViewportPoint(hitbox.Position)
			if not onScreen then continue end

			local obj = self.drawings.items[weapon.Name]
			if not obj then obj = createESPObject(); self.drawings.items[weapon.Name] = obj end

			obj.nameText.Visible = true
			obj.nameText.Text = weapon.Name
			obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
			obj.nameText.Color = color
			obj.nameText.Size = config.font_size or 14

			obj.distanceText.Visible = true
			obj.distanceText.Text = string.format("%.0fm", distance)
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
			obj.distanceText.Color = Color3.new(1, 1, 1)
			obj.distanceText.Size = (config.font_size or 14) - 2

			-- Cost
			local cost = weapon:FindFirstChild("Cost")
			if cost then
				obj.healthText.Visible = true
				obj.healthText.Text = "Cost: " .. cost.Value
				obj.healthText.Position = Vector2.new(screenPos.X, screenPos.Y + 32)
				obj.healthText.Color = Color3.new(1, 1, 0)
			end
		end
	end

	-- Mystery boxes handled separately
end

-- Doors ESP
function ESP:UpdateDoors()
	local config = _G.skat_config.esp.doors
	if not config.enabled then
		for _, obj in pairs(self.drawings.doors) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")

	for _, doorData in ipairs(Workspace:FindFirstChild("Doors") and Workspace.Doors:GetDescendants() or {}) do
		if doorData.Name ~= "Open" or not doorData:IsA("BasePart") then continue end
		if doorData.Material ~= Enum.Material.Plastic then continue end

		local doorModel = doorData.Parent
		local costObj = doorModel and doorModel:FindFirstChild("Cost")
		local cost = costObj and costObj.Value or 0

		local distance = localRoot and (localRoot.Position - doorData.Position).Magnitude or math.huge
		if distance > config.max_distance then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(doorData.Position)
		if not onScreen then continue end

		local obj = self.drawings.doors[doorModel.Name]
		if not obj then obj = createESPObject(); self.drawings.doors[doorModel.Name] = obj end

		local isLocked = doorData.Material == Enum.Material.Plastic
		local color = isLocked and Color3.new(unpack(config.color_locked)) or Color3.new(unpack(config.color_unlocked))

		obj.nameText.Visible = true
		obj.nameText.Text = doorModel.Name .. (isLocked and " [LOCKED]" or " [OPEN]")
		obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
		obj.nameText.Color = color
		obj.nameText.Size = config.font_size or 14

		if config.show_cost and isLocked then
			obj.distanceText.Visible = true
			obj.distanceText.Text = "Cost: " .. cost
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
			obj.distanceText.Color = Color3.new(1, 1, 0)
		end
	end
end

-- Perks ESP
function ESP:UpdatePerks()
	local config = _G.skat_config.esp.perks
	if not config.enabled then
		for _, obj in pairs(self.drawings.perks) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local ownedPerks = {}
	local perksFolder = Players.LocalPlayer:FindFirstChild("Perks")
	if perksFolder then
		for _, bv in ipairs(perksFolder:GetChildren()) do
			if bv:IsA("BoolValue") and bv.Value then ownedPerks[bv.Name] = true end
		end
	end

	for _, perk in ipairs(Workspace:FindFirstChild("Perks") and Workspace.Perks:GetChildren() or {}) do
		if not perk:IsA("Model") then continue end
		local range = perk:FindFirstChild("Range")
		if not range then continue end

		local distance = localRoot and (localRoot.Position - range.Position).Magnitude or math.huge
		if distance > config.max_distance then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(range.Position)
		if not onScreen then continue end

		local obj = self.drawings.perks[perk.Name]
		if not obj then obj = createESPObject(); self.drawings.perks[perk.Name] = obj end

		local isOwned = ownedPerks[perk.Name]
		local isPowerOn = game.ReplicatedStorage:FindFirstChild("PowerOn") and game.ReplicatedStorage.PowerOn.Value
		local canBuy = isPowerOn and not isOwned

		local color = isOwned and Color3.new(unpack(config.color_owned))
			or canBuy and Color3.new(unpack(config.color_available))
			or Color3.new(unpack(config.color_locked))

		obj.nameText.Visible = true
		obj.nameText.Text = perk.Name
		obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
		obj.nameText.Color = color
		obj.nameText.Size = config.font_size or 14

		if config.show_cost then
			local costObj = perk:FindFirstChild("Cost")
			local cost = costObj and costObj.Value or 0
			obj.distanceText.Visible = true
			obj.distanceText.Text = isOwned and "OWNED" or ("Cost: " .. cost)
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
			obj.distanceText.Color = isOwned and Color3.new(0, 1, 0) or Color3.new(1, 1, 0)
		end
	end
end

-- Mystery Boxes ESP
function ESP:UpdateMysteryBoxes()
	local config = _G.skat_config.esp.mystery_boxes
	if not config.enabled then
		for _, obj in pairs(self.drawings.mystery_boxes) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local color = Color3.new(unpack(config.color))

	for _, box in ipairs(Workspace:FindFirstChild("Mystery Box") and Workspace["Mystery Box"]:GetChildren() or {}) do
		if box.Name ~= "Box" then continue end
		local front = box:FindFirstChild("Front")
		if not front then continue end

		local distance = localRoot and (localRoot.Position - front.Position).Magnitude or math.huge
		if distance > config.max_distance then continue end

		local screenPos, onScreen = Camera:WorldToViewportPoint(front.Position)
		if not onScreen then continue end

		local obj = self.drawings.mystery_boxes[box.Name .. "_" .. tostring(box)]
		if not obj then obj = createESPObject(); self.drawings.mystery_boxes[box.Name .. "_" .. tostring(box)] = obj end

		obj.nameText.Visible = true
		obj.nameText.Text = "Mystery Box"
		obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
		obj.nameText.Color = color
		obj.nameText.Size = config.font_size or 14

		if config.show_cost then
			local costObj = box:FindFirstChild("Cost")
			local cost = costObj and costObj.Value or 0
			obj.distanceText.Visible = true
			obj.distanceText.Text = "Cost: " .. cost
			obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
			obj.distanceText.Color = Color3.new(1, 1, 0)
		end
	end
end

-- Power ESP
function ESP:UpdatePower()
	local config = _G.skat_config.esp.power
	if not config.enabled then
		for _, obj in pairs(self.drawings.power) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")

	local powerOn = game.ReplicatedStorage:FindFirstChild("PowerOn")
	if not powerOn then return end

	-- Find power switch
	local powerSwitch = Workspace.AREA51 and Workspace.AREA51:FindFirstChild("PowerRoom") and Workspace.AREA51.PowerRoom:FindFirstChild("PowerSwitch")
	if not powerSwitch then return end

	local distance = localRoot and (localRoot.Position - powerSwitch.Position).Magnitude or math.huge
	if distance > config.max_distance then return end

	local screenPos, onScreen = Camera:WorldToViewportPoint(powerSwitch.Position)
	if not onScreen then return end

	local obj = self.drawings.power.main
	if not obj then obj = createESPObject(); self.drawings.power.main = obj end

	local color = powerOn.Value and Color3.new(unpack(config.color_on)) or Color3.new(unpack(config.color_off))

	obj.nameText.Visible = true
	obj.nameText.Text = "POWER: " .. (powerOn.Value and "ON" or "OFF")
	obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
	obj.nameText.Color = color
	obj.nameText.Size = config.font_size or 14

	obj.distanceText.Visible = true
	obj.distanceText.Text = string.format("%.0fm", distance)
	obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
	obj.distanceText.Color = Color3.new(1, 1, 1)
end

-- Teleporter ESP
function ESP:UpdateTeleporter()
	local config = _G.skat_config.esp.teleporter
	if not config.enabled then
		for _, obj in pairs(self.drawings.teleporter) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")

	local teleporter = Workspace.AREA51 and Workspace.AREA51:FindFirstChild("TeleporterRoom") and Workspace.AREA51.TeleporterRoom:FindFirstChild("Teleporter")
	if not teleporter then return end

	local middle = teleporter:FindFirstChild("Control Panels") and teleporter["Control Panels"]:FindFirstChild("Middle")
	local teleportButton = middle and middle:FindFirstChild("Teleport")
	local prompt = teleportButton and teleportButton:FindFirstChild("ProximityPrompt")

	if not prompt then return end

	local distance = localRoot and (localRoot.Position - teleportButton.Position).Magnitude or math.huge
	if distance > config.max_distance then return end

	local screenPos, onScreen = Camera:WorldToViewportPoint(teleportButton.Position)
	if not onScreen then return end

	local obj = self.drawings.teleporter.main
	if not obj then obj = createESPObject(); self.drawings.teleporter.main = obj end

	local color = Color3.new(unpack(config.color))
	local powerOn = game.ReplicatedStorage:FindFirstChild("PowerOn") and game.ReplicatedStorage.PowerOn.Value
	local costObj = middle and middle:FindFirstChild("Cost")
	local cost = costObj and costObj.Value or 0

	obj.nameText.Visible = true
	obj.nameText.Text = "Teleporter" .. (powerOn and "" or " [NO POWER]")
	obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
	obj.nameText.Color = powerOn and color or Color3.new(1, 0, 0)
	obj.nameText.Size = config.font_size or 14

	if config.show_cost and powerOn then
		obj.distanceText.Visible = true
		obj.distanceText.Text = "Cost: " .. cost
		obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
		obj.distanceText.Color = Color3.new(1, 1, 0)
	end
end

-- Traps ESP
function ESP:UpdateTraps()
	local config = _G.skat_config.esp.traps
	if not config.enabled then
		for _, obj in pairs(self.drawings.traps) do self:HideObject(obj) end
		return
	end

	local localChar = Workspace:FindFirstChild("Characters to kill") and Workspace["Characters to kill"]:FindFirstChild(Players.LocalPlayer.Name)
	local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
	local color = Color3.new(unpack(config.color))
	local powerOn = game.ReplicatedStorage:FindFirstChild("PowerOn") and game.ReplicatedStorage.PowerOn.Value

	for _, trap in ipairs(Workspace:FindFirstChild("Traps") and Workspace.Traps:GetChildren() or {}) do
		if not trap:IsA("Model") then continue end
		local activators = trap:FindFirstChild("Activators")
		if not activators then continue end

		for _, activator in ipairs(activators:GetChildren()) do
			local click = activator:FindFirstChild("Click")
			local main = click and click:FindFirstChild("Main")
			local prompt = main and main:FindFirstChild("ProximityPrompt")
			if not prompt then continue end

			local distance = localRoot and (localRoot.Position - main.Position).Magnitude or math.huge
			if distance > config.max_distance then continue end

			local screenPos, onScreen = Camera:WorldToViewportPoint(main.Position)
			if not onScreen then continue end

			local obj = self.drawings.traps[trap.Name .. "_" .. activator.Name]
			if not obj then obj = createESPObject(); self.drawings.traps[trap.Name .. "_" .. activator.Name] = obj end

			local canUse = powerOn and not trap:FindFirstChild("Busy") or (trap.Busy and not trap.Busy.Value)

			obj.nameText.Visible = true
			obj.nameText.Text = trap.Name .. (canUse and "" or " [BUSY/NO POWER]")
			obj.nameText.Position = Vector2.new(screenPos.X, screenPos.Y)
			obj.nameText.Color = canUse and color or Color3.new(1, 0, 0)
			obj.nameText.Size = config.font_size or 14

			if config.show_cost then
				local costObj = trap:FindFirstChild("Cost")
				local cost = costObj and costObj.Value or 0
				obj.distanceText.Visible = true
				obj.distanceText.Text = "Cost: " .. cost
				obj.distanceText.Position = Vector2.new(screenPos.X, screenPos.Y + 16)
				obj.distanceText.Color = Color3.new(1, 1, 0)
			end
		end
	end
end

function ESP:Cleanup()
	for _, category in pairs(self.drawings) do
		for _, obj in pairs(category) do
			self:HideObject(obj)
		end
	end
	self.drawings = {}
	print("[skat/esp] Cleaned up")
end

return ESP