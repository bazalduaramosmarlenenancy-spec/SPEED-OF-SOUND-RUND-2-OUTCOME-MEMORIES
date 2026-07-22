-- al final cambié el id del modelo por otro que se parece bastante, creditos a yumy, supongo
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local ASSET_ID = 74637561687481
local isScriptActive = false
local currentMdl = nil
local syncConn = nil

-- === TU PALETA DE COLORES ===
local COLOR_PELAJE = Color3.fromRGB(0, 0, 255)  -- Azul fuerte para el pelaje
local COLOR_ZAPATOS = Color3.fromRGB(0, 213, 119, 0, 9, 255) -- Verde para la base de la suela y punta
local COLOR_BLANCO = Color3.fromRGB(255, 255, 255) -- Blanco para costados exteriores de los zapatos

-- Función avanzada para pintar pelaje y calcular los colores del zapato
local function aplicarPaletaFiltrada(modelo, hrp)
	if not modelo or not hrp then return end
	
	local shoeParts = {}

	-- Primera pasada: Procesar el cuerpo y pintar de azul, aislando los zapatos
	for _, part in ipairs(modelo:GetDescendants()) do
		if part:IsA("BasePart") or part:IsA("MeshPart") then
			local nombre = part.Name:lower()
			local relPos = hrp.CFrame:PointToObjectSpace(part.Position)

			local esPiel = string.find(nombre, "skin") or string.find(nombre, "mouth") or string.find(nombre, "muzzle") or string.find(nombre, "snout") or string.find(nombre, "belly") or string.find(nombre, "stomach") or string.find(nombre, "chest") or string.find(nombre, "peach") or string.find(nombre, "tan") or string.find(nombre, "jaw") or (string.find(nombre, "arm") and not string.find(nombre, "glove")) or string.find(nombre, "ear")
			local esBlancoOmitir = string.find(nombre, "eye") or string.find(nombre, "pupil") or string.find(nombre, "sclera") or string.find(nombre, "white")
			local esNegro = string.find(nombre, "nose") or string.find(nombre, "black")

			if relPos.Y < -1.0 then
				local esPierna = string.find(nombre, "leg") or string.find(nombre, "calf") or string.find(nombre, "thigh") or string.find(nombre, "limb") or string.find(nombre, "knee")
				
				if esPierna then
					pcall(function()
						part.TextureID = ""
						part.Material = Enum.Material.SmoothPlastic
						part.Color = COLOR_PELAJE
					end)
				elseif not esPiel and not esBlancoOmitir and not esNegro then
					table.insert(shoeParts, part)
				end
			else
				if not esPiel and not esBlancoOmitir and not esNegro then
					pcall(function()
						part.TextureID = ""
						part.Material = Enum.Material.SmoothPlastic
						part.Color = COLOR_PELAJE
					end)
				end
			end
		end
	end

	-- Segunda pasada: Los zapatos vuelven a tener sus costados blancos y detalles verdes
	if #shoeParts > 0 then
		local minX, maxX = math.huge, -math.huge
		local minY, maxY = math.huge, -math.huge
		local minZ, maxZ = math.huge, -math.huge
		
		for _, part in ipairs(shoeParts) do
			local relPos = hrp.CFrame:PointToObjectSpace(part.Position)
			if relPos.X < minX then minX = relPos.X end
			if relPos.X > maxX then maxX = relPos.X end
			if relPos.Y < minY then minY = relPos.Y end
			if relPos.Y > maxY then maxY = relPos.Y end
			if relPos.Z < minZ then minZ = relPos.Z end
			if relPos.Z > maxZ then maxZ = relPos.Z end
		end
		
		local centroX = (minX + maxX) / 2
		
		for _, part in ipairs(shoeParts) do
			pcall(function()
				part.TextureID = ""
				part.Material = Enum.Material.SmoothPlastic
				
				local nombre = part.Name:lower()
				local relPos = hrp.CFrame:PointToObjectSpace(part.Position)
				
				local esBlancoFijo = string.find(nombre, "cuff") or string.find(nombre, "sock") or string.find(nombre, "stripe") or string.find(nombre, "lace") or string.find(nombre, "heel") or string.find(nombre, "blanco") or string.find(nombre, "costado") or string.find(nombre, "atras")
				local esVerdeFijo = string.find(nombre, "toe") or string.find(nombre, "sole") or string.find(nombre, "puntera") or string.find(nombre, "suela")
				
				if esBlancoFijo then
					part.Color = COLOR_ZAPATOS
				elseif esVerdeFijo then
					part.Color = COLOR_ZAPATOS
				else
					local distanciaExt = math.abs(relPos.X - centroX)
					local anchoTotal = (maxX - minX) / 2
					local pctExterior = distanciaExt / anchoTotal 
					
					local pctY = (relPos.Y - minY) / (maxY - minY)
					local pctZ = (relPos.Z - minZ) / (maxZ - minZ)
					-- 1. La base de la suela abajo se queda verde
					if pctY <= 0.12 then
						part.Color = COLOR_ZAPATOS
					-- 2. Solo la punta delantera extrema baja se queda verde
					elseif pctZ <= 0.15 and pctY <= 0.45 and pctExterior <= 0.35 then
						part.Color = COLOR_ZAPATOS
					-- 3. Todo lo visible desde afuera vuelve a ser BLANCO
					elseif pctExterior >= 0.30 or pctZ > 0.18 or pctY > 0.38 then
						part.Color = COLOR_BLANCO
					else
                       part.Color = Color3.fromRGB(255, 255, 255)
					end
				end
			end)
		end
	end
end
					
local function loadAsset(id)
	local ok, objects = pcall(game.GetObjects, game, "rbxassetid://" .. id)
	if not ok or not objects or #objects == 0 then return nil end
	return objects[1]:Clone()
end

local function getPlayerModel()
	local playersFolder = workspace:FindFirstChild("Players")
	return playersFolder and playersFolder:FindFirstChild(player.Name)
end

local function isSonic()
	local model = getPlayerModel()
	return model and model:GetAttribute("Character") == "Sonic" 
end

local function setupViewport()
	task.spawn(function()
		local viewportFrame = player.PlayerGui
			:WaitForChild("Round", 30)
			:WaitForChild("Game", 30)
			:WaitForChild("SurvivorHP", 30)
			:WaitForChild("ViewportFrame", 30)
		if not viewportFrame then return end
		local viewportModel = viewportFrame
			:WaitForChild("WorldModel", 30)
			:WaitForChild("Default", 30)
		if not viewportModel then return end

		local vpOverrideModel = nil
		local function replaceViewportModel()
			local ok, objects = pcall(game.GetObjects, game, "rbxassetid://" .. ASSET_ID)
			if not ok or #objects == 0 then return end
			if vpOverrideModel and vpOverrideModel.Parent then
				vpOverrideModel:Destroy()
				vpOverrideModel = nil
			end
			local newModel = objects[1]:Clone()
			vpOverrideModel = newModel
			
			local primaryPart = newModel.PrimaryPart or newModel:FindFirstChildWhichIsA("BasePart")
			local internalHrp = newModel:FindFirstChild("HumanoidRootPart") or primaryPart
			
			-- Aplicamos los colores exactos al Viewport
			if internalHrp then
				aplicarPaletaFiltrada(newModel, internalHrp)
			end
			
			for _, part in ipairs(viewportModel:GetDescendants()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					part.Transparency = 1
				end
			end
			local newHum = newModel:FindFirstChildOfClass("Humanoid")
			if newHum then newHum:Destroy() end
			for _, v in ipairs(newModel:GetDescendants()) do
				if v:IsA("BasePart") then v.CanCollide = false end
			end
			newModel.Parent = viewportModel
			local viewportHRP = viewportModel:FindFirstChild("HumanoidRootPart")
			
			if viewportHRP and primaryPart then
				newModel:PivotTo(viewportHRP.CFrame)
				primaryPart.Transparency = 1
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = viewportHRP
				weld.Part1 = primaryPart
				weld.Parent = viewportHRP
			end
		end

		replaceViewportModel()

		viewportModel.DescendantAdded:Connect(function()
			task.wait(0.1)
			if not vpOverrideModel or not vpOverrideModel.Parent then
				vpOverrideModel = nil
				replaceViewportModel()
			end
		end)
	end)
end

local function setupCharacter(char)
	if not isScriptActive then return end
	if syncConn then syncConn:Disconnect() syncConn = nil end
	if currentMdl and currentMdl.Parent then currentMdl:Destroy() currentMdl = nil end

	for _, v in ipairs(char:GetDescendants()) do
		if v:IsA("BasePart") then v.Transparency = 1 end
	end

	local playersFolder = workspace:FindFirstChild("Players")
	local oldVisual = playersFolder and playersFolder:FindFirstChild(player.Name)
	if oldVisual then
		for _, v in ipairs(oldVisual:GetDescendants()) do
			if v:IsA("BasePart") then v.Transparency = 1 end
		end
	end

	local mdl = loadAsset(ASSET_ID)
	if not mdl then return end

	local internalHrp = mdl:FindFirstChild("HumanoidRootPart")
	
	-- Aplicamos los colores exactos a tu personaje
	if internalHrp then
		aplicarPaletaFiltrada(mdl, internalHrp)
	end

	if oldVisual then mdl.Parent = oldVisual else mdl.Parent = char end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	local newHrp = mdl:FindFirstChild("HumanoidRootPart")
	if not hrp or not newHrp then mdl:Destroy() return end

	newHrp.Anchored = true
	newHrp.Transparency = 1

	local mdlHum = mdl:FindFirstChildOfClass("Humanoid")
	if mdlHum then mdlHum:Destroy() end
	local mdlAnim = mdl:FindFirstChildOfClass("Animator")
	if mdlAnim then mdlAnim:Destroy() end

	for _, v in ipairs(mdl:GetDescendants()) do
		if v:IsA("BasePart") then
			v.CanCollide = false
			if v.Name == "HumanoidRootPart" or v.Name == "Waist" then
				v.Transparency = 1
			end
		elseif v:IsA("Trail") or v:IsA("Beam") then
			v.Enabled = false
		end
	end

	newHrp.CFrame = hrp.CFrame
	currentMdl = mdl

	syncConn = RunService.Stepped:Connect(function()
		if not char.Parent or not hrp.Parent or not newHrp.Parent then
			if syncConn then syncConn:Disconnect() end
			return
		end
		newHrp.CFrame = hrp.CFrame
	end)

	task.spawn(function()
		while char and char.Parent and isScriptActive do
			if oldVisual and oldVisual.Parent then
				local defaultFolder = oldVisual:FindFirstChild("Default")
				if defaultFolder then
					local waist = defaultFolder:FindFirstChild("Waist")
					local hrpDef = defaultFolder:FindFirstChild("HumanoidRootPart")
					if waist and waist:IsA("BasePart") then waist.Transparency = 1 end
					if hrpDef and hrpDef:IsA("BasePart") then hrpDef.Transparency = 1 end
				end
			end
			task.wait(0.1)
		end
	end)

end

local function startScript()
	if isScriptActive then return end
	task.wait(3)
	isScriptActive = true
	setupViewport()
	if character then setupCharacter(character) end
end

local function stopScript()
	if not isScriptActive then return end
	isScriptActive = false
	if syncConn then syncConn:Disconnect() syncConn = nil end
	if currentMdl and currentMdl.Parent then currentMdl:Destroy() currentMdl = nil end
	if character then
		for _, v in ipairs(character:GetDescendants()) do
			if v:IsA("BasePart") then v.Transparency = 0 end
		end
	end
end

player.CharacterAdded:Connect(function(newChar)
	character = newChar
	if isScriptActive then
		task.wait(1)
		setupCharacter(newChar)
		setupViewport()
	end
end)

local isCurrentlySonic = false
RunService.Heartbeat:Connect(function()
	local check = isSonic()
	if check ~= isCurrentlySonic then
		isCurrentlySonic = check
		if isCurrentlySonic then startScript() else stopScript() end
	end
end)

if isSonic() then
	isCurrentlySonic = true
	startScript()
end

local function loadCustomAsset(url, filename)
	if not isfile(filename) then
		writefile(filename, game:HttpGet(url))
	end
	return getcustomasset(filename)
end

local CUSTOM_MUSIC = loadCustomAsset(
	"https://github.com/bazalduaramosmarlenenancy-spec/SPEED-OF-SOUND-RUND-2-OUTCOME-MEMORIES/raw/refs/heads/main/speed%20of%20sound%20rund%202.mp3",
	"speed of sound rund 2.mp3"
)

task.spawn(function()
	local theme = game:GetService("ReplicatedStorage")
		:FindFirstChild("ClientAssets")
		and game.ReplicatedStorage.ClientAssets:FindFirstChild("Sounds")
		and game.ReplicatedStorage.ClientAssets.Sounds:FindFirstChild("mus")
		and game.ReplicatedStorage.ClientAssets.Sounds.mus:FindFirstChild("Game")
		and game.ReplicatedStorage.ClientAssets.Sounds.mus.Game:FindFirstChild("Round")
		and game.ReplicatedStorage.ClientAssets.Sounds.mus.Game.Round:FindFirstChild("SoloTheme")
		and game.ReplicatedStorage.ClientAssets.Sounds.mus.Game.Round.SoloTheme:FindFirstChild("SonicSolo")
	if not theme then return end
	theme.SoundId = CUSTOM_MUSIC
	theme.Volume = 1.5
	theme.Looped = false
end)