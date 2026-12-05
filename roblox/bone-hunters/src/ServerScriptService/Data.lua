-- Data: each player's gold, gear, bones and settings, saved with DataStores.
-- Saving only works in a published game with "Enable Studio Access to API
-- Services" turned on (Game Settings > Security) when testing in Studio.
-- If saving is off, the game still runs; progress just resets.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Data = {}

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("BoneHunters_v1")
	end)
	if ok then
		store = result
	else
		warn("[Bone Hunters] Saving is off: " .. tostring(result))
	end
end

local profiles = {} -- [player] = data
local loaded = {} -- [player] = true once load finished (so we never save over good data with blanks)

local function fresh()
	return {
		gold = 0,
		weapons = { [1] = true },
		weapon = 1,
		armors = {},
		armor = 0,
		morph = 0,
		bones = {},
		dragon = 0,
		peaceful = false,
		kills = 0,
		chests = 0,
		spells = {},
		slots = { 0, 0, 0 },
	}
end

-- turn a saved list like {1, 4, 7} into a set {[1]=true, [4]=true, [7]=true},
-- keeping only whole numbers from 1 to max
local function toSet(list, max)
	local set = {}
	if type(list) == "table" then
		for _, v in pairs(list) do
			if type(v) == "number" and v == math.floor(v) and v >= 1 and v <= max then
				set[v] = true
			end
		end
	end
	return set
end

local function toList(set)
	local list = {}
	for k, v in pairs(set) do
		if v then
			table.insert(list, k)
		end
	end
	table.sort(list)
	return list
end

local function num(v, lo, hi, default)
	if type(v) ~= "number" or v ~= v then
		return default
	end
	return math.clamp(math.floor(v), lo, hi)
end

-- Checks every saved value and fixes anything broken.
local function clean(raw)
	local d = fresh()
	if type(raw) ~= "table" then
		return d
	end
	d.gold = num(raw.gold, 0, 1e12, 0)
	d.weapons = toSet(raw.weapons, #Config.Weapons)
	d.weapons[1] = true
	d.weapon = num(raw.weapon, 1, #Config.Weapons, 1)
	if not d.weapons[d.weapon] then
		d.weapon = 1
	end
	d.armors = toSet(raw.armors, #Config.Armors)
	d.armor = num(raw.armor, 0, #Config.Armors, 0)
	if d.armor > 0 and not d.armors[d.armor] then
		d.armor = 0
	end
	d.morph = num(raw.morph, 0, #Config.Morphs, 0) -- ownership is checked again on join
	d.bones = toSet(raw.bones, #Config.Bosses)
	d.dragon = num(raw.dragon, 0, 1e6, 0)
	d.peaceful = raw.peaceful == true
	d.kills = num(raw.kills, 0, 1e9, 0)
	d.chests = num(raw.chests, 0, 1e9, 0)
	d.spells = toSet(raw.spells, #Config.Spells)
	-- spell bar: only spells you own, each at most once
	d.slots = { 0, 0, 0 }
	if type(raw.slots) == "table" then
		local used = {}
		for i = 1, Config.SpellSlots do
			local id = num(raw.slots[i], 0, #Config.Spells, 0)
			if id > 0 and d.spells[id] and not used[id] then
				d.slots[i] = id
				used[id] = true
			end
		end
	end
	return d
end

local function serialize(d)
	return {
		gold = d.gold,
		weapons = toList(d.weapons),
		weapon = d.weapon,
		armors = toList(d.armors),
		armor = d.armor,
		morph = d.morph,
		bones = toList(d.bones),
		dragon = d.dragon,
		peaceful = d.peaceful,
		kills = d.kills,
		chests = d.chests,
		spells = toList(d.spells),
		slots = { d.slots[1], d.slots[2], d.slots[3] },
	}
end

function Data.load(player)
	local d
	if store then
		local ok, raw = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
		if ok then
			d = clean(raw)
			loaded[player] = true
		else
			warn("[Bone Hunters] Could not load save: " .. tostring(raw))
			d = fresh()
		end
	else
		d = fresh()
	end
	profiles[player] = d
	return d
end

function Data.get(player)
	return profiles[player]
end

function Data.save(player)
	local d = profiles[player]
	if not (store and d and loaded[player]) then
		return
	end
	local payload = serialize(d)
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, payload)
	end)
	if not ok then
		warn("[Bone Hunters] Could not save: " .. tostring(err))
	end
end

function Data.release(player)
	Data.save(player)
	profiles[player] = nil
	loaded[player] = nil
end

function Data.boneCount(d)
	local n = 0
	for i = 1, #Config.Bosses do
		if d.bones[i] then
			n = n + 1
		end
	end
	return n
end

-- What the client needs to draw the HUD and shops
function Data.snapshot(d)
	local s = serialize(d)
	s.boneCount = Data.boneCount(d)
	return s
end

-- autosave every 2 minutes
task.spawn(function()
	while true do
		task.wait(120)
		for player in pairs(profiles) do
			task.spawn(Data.save, player)
		end
	end
end)

return Data
