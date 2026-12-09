--[[
	skat/math.luau - Math utilities: vectors, world-to-screen, prediction
]]

local Math = {}
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera

-- Vector3 helpers
function Math.Lerp(a, b, t)
	return a + (b - a) * t
end

function Math.LerpVector3(a, b, t)
	return Vector3.new(
		Math.Lerp(a.X, b.X, t),
		Math.Lerp(a.Y, b.Y, t),
		Math.Lerp(a.Z, b.Z, t)
	)
end

function Math.Distance(a, b)
	return (a - b).Magnitude
end

function Math.Distance2D(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y).Magnitude
end

function Math.Clamp(value, min, max)
	return math.max(min, math.min(max, value))
end

function Math.RandomVector3(radius)
	local theta = math.random() * math.pi * 2
	local phi = math.acos(1 - 2 * math.random())
	local r = radius * math.cbrt(math.random())
	return Vector3.new(
		r * math.sin(phi) * math.cos(theta),
		r * math.cos(phi),
		r * math.sin(phi) * math.sin(theta)
	)
end

-- World to screen
function Math.WorldToScreen(worldPos)
	local viewportPoint, onScreen = Camera:WorldToViewportPoint(worldPos)
	return Vector2.new(viewportPoint.X, viewportPoint.Y), onScreen, viewportPoint.Z
end

function Math.WorldToScreenVector3(worldPos)
	local viewportPoint, onScreen = Camera:WorldToViewportPoint(worldPos)
	return viewportPoint, onScreen
end

function Math.ScreenToWorld(screenPos, depth)
	local ray = Camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	return ray.Origin + ray.Direction * depth
end

-- Get viewport size
function Math.GetViewportSize()
	return Camera.ViewportSize
end

function Math.GetViewportCenter()
	local vs = Camera.ViewportSize
	return Vector2.new(vs.X / 2, vs.Y / 2)
end

-- FOV calculations
function Math.GetFOV()
	return Camera.FieldOfView
end

function Math.SetFOV(fov)
	Camera.FieldOfView = fov
end

function Math.IsInFOV(screenPos, fovRadius)
	local center = Math.GetViewportCenter()
	return Math.Distance2D(screenPos, center) <= fovRadius
end

-- Prediction
function Math.PredictPosition(targetPart, bulletSpeed, method)
	method = method or "linear"
	local currentPos = targetPart.Position
	local velocity = targetPart.AssemblyLinearVelocity

	if method == "linear" then
		local distance = (currentPos - Camera.CFrame.Position).Magnitude
		local timeToTarget = distance / bulletSpeed
		return currentPos + velocity * timeToTarget
	elseif method == "gravity" then
		local distance = (currentPos - Camera.CFrame.Position).Magnitude
		local timeToTarget = distance / bulletSpeed
		local gravity = workspace.Gravity
		return currentPos + velocity * timeToTarget + Vector3.new(0, -gravity * 0.5 * timeToTarget * timeToTarget, 0)
	end

	return currentPos
end

function Math.PredictPositionAdvanced(targetPart, bulletSpeed, gravity)
	local currentPos = targetPart.Position
	local velocity = targetPart.AssemblyLinearVelocity
	local distance = (currentPos - Camera.CFrame.Position).Magnitude
	local timeToTarget = distance / bulletSpeed

	-- Iterative prediction for better accuracy
	for i = 1, 3 do
		local predictedPos = currentPos + velocity * timeToTarget + Vector3.new(0, -gravity * 0.5 * timeToTarget * timeToTarget, 0)
		distance = (predictedPos - Camera.CFrame.Position).Magnitude
		timeToTarget = distance / bulletSpeed
	end

	return currentPos + velocity * timeToTarget + Vector3.new(0, -gravity * 0.5 * timeToTarget * timeToTarget, 0)
end

-- Angle calculations
function Math.GetAngleTo(targetPos)
	local direction = (targetPos - Camera.CFrame.Position).Unit
	local cameraLook = Camera.CFrame.LookVector
	return math.acos(Math.Clamp(direction:Dot(cameraLook), -1, 1))
end

function Math.GetAngleBetween(v1, v2)
	return math.acos(Math.Clamp(v1.Unit:Dot(v2.Unit), -1, 1))
end

-- Smoothing
function Math.SmoothAngle(current, target, smoothing)
	local diff = target - current
	-- Normalize to [-pi, pi]
	while diff > math.pi do diff = diff - 2 * math.pi end
	while diff < -math.pi do diff = diff + 2 * math.pi end
	return current + diff * smoothing
end

function Math.ExponentialSmooth(current, target, smoothing, deltaTime)
	local factor = 1 - math.exp(-smoothing * deltaTime * 60)
	return current + (target - current) * factor
end

-- CFrame helpers
function Math.CFrameToOrientation(cf)
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	local x = math.atan2(-r12, r22)
	local y = math.atan2(r02, math.sqrt(r12 * r12 + r22 * r22))
	local z = math.atan2(-r01, r00)
	return Vector3.new(x, y, z)
end

function Math.LookAt(from, to)
	return CFrame.lookAt(from, to)
end

-- Raycasting
function Math.Raycast(origin, direction, params)
	return workspace:Raycast(origin, direction, params)
end

function Math.CastRay(origin, direction, distance, filterList, filterType)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = filterList or {}
	params.FilterType = filterType or Enum.RaycastFilterType.Exclude
	return workspace:Raycast(origin, direction * distance, params)
end

-- Bounding box calculations
function Math.GetBoundingBox(model)
	local parts = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end

	if #parts == 0 then return nil end

	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge

	for _, part in ipairs(parts) do
		local cframe, size = part:GetBoundingBox()
		local corners = {
			cframe * CFrame.new(size.X/2, size.Y/2, size.Z/2),
			cframe * CFrame.new(size.X/2, size.Y/2, -size.Z/2),
			cframe * CFrame.new(size.X/2, -size.Y/2, size.Z/2),
			cframe * CFrame.new(size.X/2, -size.Y/2, -size.Z/2),
			cframe * CFrame.new(-size.X/2, size.Y/2, size.Z/2),
			cframe * CFrame.new(-size.X/2, size.Y/2, -size.Z/2),
			cframe * CFrame.new(-size.X/2, -size.Y/2, size.Z/2),
			cframe * CFrame.new(-size.X/2, -size.Y/2, -size.Z/2),
		}

		for _, corner in ipairs(corners) do
			minX = math.min(minX, corner.X)
			minY = math.min(minY, corner.Y)
			minZ = math.min(minZ, corner.Z)
			maxX = math.max(maxX, corner.X)
			maxY = math.max(maxY, corner.Y)
			maxZ = math.max(maxZ, corner.Z)
		end
	end

	local center = Vector3.new((minX + maxX) / 2, (minY + maxY) / 2, (minZ + maxZ) / 2)
	local size = Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)

	return CFrame.new(center), size
end

function Math.GetScreenBoundingBox(model)
	local cframe, size = Math.GetBoundingBox(model)
	if not cframe then return nil end

	local corners = {
		cframe * CFrame.new(size.X/2, size.Y/2, size.Z/2),
		cframe * CFrame.new(size.X/2, size.Y/2, -size.Z/2),
		cframe * CFrame.new(size.X/2, -size.Y/2, size.Z/2),
		cframe * CFrame.new(size.X/2, -size.Y/2, -size.Z/2),
		cframe * CFrame.new(-size.X/2, size.Y/2, size.Z/2),
		cframe * CFrame.new(-size.X/2, size.Y/2, -size.Z/2),
		cframe * CFrame.new(-size.X/2, -size.Y/2, size.Z/2),
		cframe * CFrame.new(-size.X/2, -size.Y/2, -size.Z/2),
	}

	local minX, minY = math.huge, math.huge
	local maxX, maxY = -math.huge, -math.huge
	local anyOnScreen = false

	for _, corner in ipairs(corners) do
		local screenPos, onScreen = Math.WorldToScreen(corner)
		if onScreen then
			anyOnScreen = true
			minX = math.min(minX, screenPos.X)
			minY = math.min(minY, screenPos.Y)
			maxX = math.max(maxX, screenPos.X)
			maxY = math.max(maxY, screenPos.Y)
		end
	end

	if not anyOnScreen then return nil end

	return {
		Position = Vector2.new(minX, minY),
		Size = Vector2.new(maxX - minX, maxY - minY),
		Center = Vector2.new((minX + maxX) / 2, (minY + maxY) / 2),
	}
end

-- Color helpers
function Math.Color3ToVector4(color)
	return Vector4.new(color.R, color.G, color.B, 1)
end

function Math.Vector4ToColor3(vec)
	return Color3.new(vec.X, vec.Y, vec.Z)
end

function Math.LerpColor(a, b, t)
	return Color3.new(
		Math.Lerp(a.R, b.R, t),
		Math.Lerp(a.G, b.G, t),
		Math.Lerp(a.B, b.B, t)
	)
end

-- Health bar color (green to red)
function Math.GetHealthColor(health, maxHealth)
	local ratio = Math.Clamp(health / maxHealth, 0, 1)
	return Color3.new(1 - ratio, ratio, 0)
end

-- Distance formatting
function Math.FormatDistance(dist)
	if dist < 1000 then
		return string.format("%.0fm", dist)
	else
		return string.format("%.1fkm", dist / 1000)
	end
end

-- Time formatting
function Math.FormatTime(seconds)
	if seconds < 60 then
		return string.format("%.0fs", seconds)
	elseif seconds < 3600 then
		return string.format("%.0fm %.0fs", seconds / 60, seconds % 60)
	else
		return string.format("%.0fh %.0fm", seconds / 3600, (seconds % 3600) / 60)
	end
end

return Math