-- Config: every weapon, armor, morph, monster and boss in Bone Hunters.
-- Shared by the server and the client (the shop windows read it too).

local Config = {}

Config.GameName = "Bone Hunters"

-- Rounds a price to a friendly number (95, 240, 1,500, 62,000 ...)
local function nice(n)
	if n < 100 then
		return math.floor(n / 5 + 0.5) * 5
	elseif n < 1000 then
		return math.floor(n / 10 + 0.5) * 10
	elseif n < 10000 then
		return math.floor(n / 100 + 0.5) * 100
	else
		return math.floor(n / 1000 + 0.5) * 1000
	end
end
Config.nice = nice

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------------------
-- WEAPON KINDS: how each kind of weapon swings. Every melee weapon uses
-- the same 3-hit combo: an overhead chop, a side slice, then a big
-- diagonal slice, and then it starts again.
--   dmg     damage multiplier
--   speed   swings per second multiplier (bigger = faster)
--   range   how far it reaches (studs)
--   arc     how wide the swing hits (dot product limit, -1 = all around)
--   moves   the combo, in order. Each move: anim name, damage mult, wide
---------------------------------------------------------------------------
Config.Kinds = {
	sword = { label = "Sword", dmg = 1.0, speed = 1.0, range = 8, arc = 0.25,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	dagger = { label = "Dagger", dmg = 0.75, speed = 1.45, range = 6.5, arc = 0.3,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	axe = { label = "Axe", dmg = 1.2, speed = 0.85, range = 8, arc = 0.2,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	hammer = { label = "Hammer", dmg = 1.5, speed = 0.7, range = 8.5, arc = 0.15,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	spear = { label = "Spear", dmg = 0.85, speed = 0.95, range = 12, arc = 0.6,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	katana = { label = "Katana", dmg = 0.9, speed = 1.2, range = 8.5, arc = 0.25,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	scythe = { label = "Scythe", dmg = 1.25, speed = 0.8, range = 10, arc = 0.1,
		moves = { { anim = "chop", mult = 1.1 }, { anim = "slashSide", mult = 1.0 }, { anim = "slashDiag", mult = 1.5 } } },
	staff = { label = "Magic Staff", dmg = 1.15, speed = 0.9, range = 90, arc = 0, ranged = true,
		moves = { { anim = "cast", mult = 1.0 }, { anim = "cast", mult = 1.0 }, { anim = "cast3", mult = 1.0 } } },
}

-- Animation timing (seconds at speed 1). Shared so client and server agree.
Config.MoveTime = {
	chop = 0.6, slashSide = 0.52, slashDiag = 0.58, cast = 0.45, cast3 = 0.6,
}

---------------------------------------------------------------------------
-- WEAPONS (50). color = blade, grip = handle, glow = neon + light
---------------------------------------------------------------------------
local weaponList = {
	{ "Wooden Sword", "sword", rgb(160, 115, 70), rgb(110, 75, 45) },
	{ "Rusty Dagger", "dagger", rgb(150, 95, 60), rgb(80, 60, 45) },
	{ "Stone Axe", "axe", rgb(130, 130, 135), rgb(110, 75, 45) },
	{ "Bronze Sword", "sword", rgb(205, 127, 50), rgb(90, 60, 40) },
	{ "Hunter's Spear", "spear", rgb(170, 170, 175), rgb(120, 85, 50) },
	{ "Iron Mace", "hammer", rgb(140, 145, 150), rgb(70, 55, 45) },
	{ "Iron Sword", "sword", rgb(175, 180, 185), rgb(70, 55, 45) },
	{ "Twin Fang Dagger", "dagger", rgb(235, 235, 220), rgb(60, 40, 35) },
	{ "Oak Staff", "staff", rgb(120, 220, 120), rgb(120, 85, 50), true },
	{ "Steel Axe", "axe", rgb(200, 205, 210), rgb(60, 50, 45) },
	{ "Steel Longsword", "sword", rgb(205, 210, 215), rgb(40, 40, 60) },
	{ "Silver Spear", "spear", rgb(225, 228, 235), rgb(60, 60, 80) },
	{ "War Hammer", "hammer", rgb(110, 110, 120), rgb(60, 40, 30) },
	{ "Silver Katana", "katana", rgb(230, 232, 240), rgb(30, 30, 40) },
	{ "Reaper Scythe", "scythe", rgb(190, 195, 200), rgb(45, 35, 35) },
	{ "Gold Sword", "sword", rgb(255, 200, 60), rgb(120, 40, 40) },
	{ "Ember Staff", "staff", rgb(255, 120, 40), rgb(80, 40, 30), true },
	{ "Gold Battle Axe", "axe", rgb(255, 195, 50), rgb(70, 40, 30) },
	{ "Emerald Dagger", "dagger", rgb(60, 220, 120), rgb(40, 60, 40) },
	{ "Emerald Blade", "sword", rgb(50, 210, 110), rgb(40, 50, 40) },
	{ "Thunder Spear", "spear", rgb(255, 240, 90), rgb(40, 50, 90), true },
	{ "Sapphire Katana", "katana", rgb(60, 120, 255), rgb(20, 30, 70) },
	{ "Frost Hammer", "hammer", rgb(160, 230, 255), rgb(60, 80, 110), true },
	{ "Ruby Sword", "sword", rgb(230, 40, 60), rgb(50, 20, 25) },
	{ "Bone Cleaver", "axe", rgb(240, 235, 215), rgb(90, 70, 60) },
	{ "Moon Scythe", "scythe", rgb(200, 210, 255), rgb(40, 40, 80), true },
	{ "Crystal Staff", "staff", rgb(180, 120, 255), rgb(60, 50, 90), true },
	{ "Obsidian Blade", "sword", rgb(45, 35, 60), rgb(120, 60, 160) },
	{ "Venom Dagger", "dagger", rgb(140, 255, 60), rgb(40, 60, 20), true },
	{ "Storm Hammer", "hammer", rgb(120, 200, 255), rgb(50, 50, 70), true },
	{ "Flame Katana", "katana", rgb(255, 110, 30), rgb(60, 20, 10), true },
	{ "Glacier Spear", "spear", rgb(170, 240, 255), rgb(200, 230, 255), true },
	{ "Shadow Axe", "axe", rgb(90, 40, 140), rgb(20, 15, 30), true },
	{ "Sunfire Sword", "sword", rgb(255, 220, 90), rgb(200, 90, 20), true },
	{ "Starfall Staff", "staff", rgb(255, 255, 200), rgb(30, 30, 80), true },
	{ "Night Reaper", "scythe", rgb(60, 20, 90), rgb(20, 10, 30), true },
	{ "Titan Hammer", "hammer", rgb(160, 140, 110), rgb(90, 60, 30) },
	{ "Phantom Katana", "katana", rgb(160, 255, 230), rgb(40, 60, 60), true },
	{ "Dragonbone Spear", "spear", rgb(245, 240, 220), rgb(140, 30, 30) },
	{ "Inferno Axe", "axe", rgb(255, 80, 20), rgb(50, 20, 10), true },
	{ "Celestial Sword", "sword", rgb(150, 220, 255), rgb(240, 240, 255), true },
	{ "Void Dagger", "dagger", rgb(130, 0, 255), rgb(10, 0, 20), true },
	{ "Galaxy Staff", "staff", rgb(200, 90, 255), rgb(20, 10, 50), true },
	{ "Thunder God Hammer", "hammer", rgb(255, 255, 120), rgb(70, 60, 110), true },
	{ "Soul Scythe", "scythe", rgb(90, 255, 200), rgb(20, 40, 40), true },
	{ "Rainbow Katana", "katana", rgb(255, 120, 220), rgb(80, 40, 120), true },
	{ "Tidebreaker Spear", "spear", rgb(40, 200, 255), rgb(20, 60, 100), true },
	{ "Doom Axe", "axe", rgb(200, 0, 30), rgb(15, 5, 5), true },
	{ "Eternal Flame Staff", "staff", rgb(255, 160, 40), rgb(120, 10, 10), true },
	{ "Dragonslayer Greatsword", "sword", rgb(255, 60, 40), rgb(40, 20, 20), true },
}

Config.Weapons = {}
for i, w in ipairs(weaponList) do
	local kind = Config.Kinds[w[2]]
	local base = 10 * 1.085 ^ (i - 1)
	-- prices climb steeply; glowing weapons and a few specials cost extra
	local price = 0
	if i > 1 then
		local mult = 1
		if w[5] == true then
			mult = mult * 1.35
		end
		if i % 7 == 3 then
			mult = mult * 1.5
		end
		if i == 50 then
			mult = mult * 1.5
		end
		price = nice(70 * 1.17 ^ (i - 2) * mult)
	end
	Config.Weapons[i] = {
		id = i,
		name = w[1],
		kind = w[2],
		color = w[3],
		grip = w[4],
		glow = w[5] == true,
		damage = math.max(1, math.floor(base * kind.dmg + 0.5)),
		price = price,
		big = (i == 50),
	}
end

---------------------------------------------------------------------------
-- ARMOR (10). Adds max health.
---------------------------------------------------------------------------
local armorList = {
	{ "Leather Armor", rgb(140, 95, 60), rgb(90, 60, 40) },
	{ "Chainmail", rgb(160, 165, 170), rgb(110, 110, 115) },
	{ "Iron Plate", rgb(130, 135, 145), rgb(90, 60, 40) },
	{ "Knight's Steel", rgb(205, 210, 220), rgb(40, 60, 140) },
	{ "Golden Armor", rgb(255, 200, 60), rgb(200, 50, 50) },
	{ "Emerald Guard", rgb(50, 200, 110), rgb(230, 230, 230) },
	{ "Frost Plate", rgb(170, 235, 255), rgb(70, 130, 200), true },
	{ "Dragonscale Armor", rgb(170, 30, 30), rgb(255, 190, 60) },
	{ "Shadow Plate", rgb(45, 30, 70), rgb(150, 60, 255), true },
	{ "Eternal Armor", rgb(255, 235, 170), rgb(255, 120, 30), true },
}

Config.Armors = {}
for j, a in ipairs(armorList) do
	Config.Armors[j] = {
		id = j,
		name = a[1],
		color = a[2],
		trim = a[3],
		glow = a[4] == true,
		health = 100 + math.floor(60 * j ^ 1.35 / 10 + 0.5) * 10,
		price = nice(1.6 * 70 * 1.17 ^ (5 * j - 2) * (a[4] == true and 1.3 or 1)),
	}
end

---------------------------------------------------------------------------
-- MORPHS (15). Change how you look, plus a small bonus. Every morph is
-- also a creature you can fight somewhere on the island.
-- All except the Eternal Dragon are bought with Robux as Game Passes. After publishing,
-- make one Game Pass per morph on the Creator Dashboard and paste its
-- number into passId below (see README). passId = 0 means "not for sale yet".
-- The real Robux price is whatever you set on the Game Pass; the game
-- reads it from Roblox. The Eternal Dragon morph is free for beating
-- the Eternal Dragon.
---------------------------------------------------------------------------
Config.Morphs = {
	{ id = 1, name = "Goblin", passId = 0, perk = "+2 speed", speed = 2, health = 0, jump = 0, scale = 0.8,
		skin = rgb(110, 170, 70), body = rgb(120, 85, 50), limbs = rgb(110, 170, 70), eye = rgb(255, 230, 40) },
	{ id = 2, name = "Skeleton", passId = 0, perk = "Jump higher", speed = 0, health = 0, jump = 4, scale = 1,
		skin = rgb(235, 232, 215), body = rgb(235, 232, 215), limbs = rgb(225, 222, 205), eye = rgb(40, 40, 40) },
	{ id = 3, name = "Skeleton Knight", passId = 0, perk = "+80 health, jump higher", speed = 0, health = 80, jump = 3, scale = 1,
		skin = rgb(235, 232, 215), body = rgb(150, 155, 165), limbs = rgb(225, 222, 205), eye = rgb(255, 60, 50) },
	{ id = 4, name = "Werewolf", passId = 0, perk = "+5 speed", speed = 5, health = 0, jump = 2, scale = 1.1,
		skin = rgb(110, 100, 95), body = rgb(90, 80, 75), limbs = rgb(100, 90, 85), eye = rgb(255, 220, 40) },
	{ id = 5, name = "Ghost", passId = 0, perk = "+4 speed, +120 health", speed = 4, health = 120, jump = 3, scale = 1,
		skin = rgb(235, 245, 255), body = rgb(220, 235, 250), limbs = rgb(225, 238, 252), eye = rgb(60, 60, 90), ghost = true },
	{ id = 6, name = "Tree Jumper", passId = 0, perk = "Huge jumps", speed = 3, health = 0, jump = 10, scale = 0.9,
		skin = rgb(80, 140, 60), body = rgb(60, 110, 50), limbs = rgb(80, 140, 60), eye = rgb(255, 40, 40) },
	{ id = 7, name = "Troll", passId = 0, perk = "+300 health", speed = 0, health = 300, jump = 0, scale = 1.35,
		skin = rgb(120, 140, 110), body = rgb(100, 80, 60), limbs = rgb(120, 140, 110), eye = rgb(255, 120, 40) },
	{ id = 8, name = "Frost Golem", passId = 0, perk = "+500 health", speed = 0, health = 500, jump = 0, scale = 1.25,
		skin = rgb(190, 235, 255), body = rgb(140, 200, 240), limbs = rgb(170, 225, 250), eye = rgb(40, 140, 255) },
	{ id = 9, name = "Dark Ninja", passId = 0, perk = "+7 speed, big jumps", speed = 7, health = 100, jump = 8, scale = 1,
		skin = rgb(30, 25, 40), body = rgb(25, 20, 35), limbs = rgb(30, 25, 40), eye = rgb(180, 80, 255) },
	{ id = 10, name = "Eternal Dragon", passId = 0, reward = true, perk = "+8 speed, +800 health (free for beating the Eternal Dragon)", speed = 8, health = 800, jump = 8, scale = 1.3,
		skin = rgb(150, 20, 20), body = rgb(120, 15, 15), limbs = rgb(150, 20, 20), eye = rgb(255, 200, 40) },
	{ id = 11, name = "Mummy", passId = 0, perk = "+150 health", speed = 1, health = 150, jump = 0, scale = 1,
		skin = rgb(225, 210, 170), body = rgb(215, 200, 160), limbs = rgb(220, 205, 165), eye = rgb(120, 255, 120) },
	{ id = 12, name = "Yeti", passId = 0, perk = "+350 health, jump higher", speed = 0, health = 350, jump = 3, scale = 1.3,
		skin = rgb(120, 170, 220), body = rgb(240, 245, 250), limbs = rgb(235, 240, 248), eye = rgb(40, 60, 120) },
	{ id = 13, name = "Lava Imp", passId = 0, perk = "+5 speed, big jumps", speed = 5, health = 50, jump = 5, scale = 0.85,
		skin = rgb(200, 50, 30), body = rgb(170, 35, 25), limbs = rgb(190, 45, 30), eye = rgb(255, 230, 60) },
	{ id = 14, name = "Bog Slime", passId = 0, perk = "+250 health", speed = 1, health = 250, jump = 2, scale = 1,
		skin = rgb(110, 200, 80), body = rgb(100, 190, 70), limbs = rgb(105, 195, 75), eye = rgb(20, 40, 20), slime = true },
	{ id = 15, name = "Pumpkin Head", passId = 0, perk = "+3 speed, +100 health", speed = 3, health = 100, jump = 2, scale = 1,
		skin = rgb(240, 130, 30), body = rgb(60, 45, 70), limbs = rgb(70, 110, 50), eye = rgb(255, 230, 80) },
}

---------------------------------------------------------------------------
-- SPELLS (the spell book in the MAGIC shop). Bought with gold. Put up to 3
-- on your spell bar and cast them with Q, R and F (D-pad on a controller).
-- power = damage as a multiple of your weapon's damage, so spells get
-- stronger as your weapons do. cooldown = seconds before you can cast again.
---------------------------------------------------------------------------
Config.Spells = {
	{ id = 1, name = "Fireball", price = 150, cooldown = 4, power = 2.5, color = rgb(255, 120, 40), desc = "Shoots a fireball that explodes" },
	{ id = 2, name = "Healing Light", price = 400, cooldown = 15, power = 0, color = rgb(120, 255, 140), desc = "Heals 40% of your health" },
	{ id = 3, name = "Wind Dash", price = 800, cooldown = 5, power = 0, color = rgb(200, 240, 255), desc = "Dash forward super fast" },
	{ id = 4, name = "Super Jump", price = 1200, cooldown = 6, power = 0, color = rgb(170, 220, 255), desc = "Jump way up high" },
	{ id = 5, name = "Ice Blast", price = 2000, cooldown = 10, power = 1.0, color = rgb(150, 220, 255), desc = "Freezes monsters around you" },
	{ id = 6, name = "Lightning Strike", price = 5000, cooldown = 8, power = 2.0, color = rgb(255, 255, 120), desc = "Zaps up to 4 monsters near you" },
	{ id = 7, name = "Speed Boost", price = 9000, cooldown = 18, power = 0, color = rgb(255, 220, 90), desc = "Run 50% faster for 8 seconds" },
	{ id = 8, name = "Stone Shield", price = 18000, cooldown = 20, power = 0, color = rgb(170, 160, 140), desc = "Take 70% less damage for 6 seconds" },
	{ id = 9, name = "Poison Cloud", price = 35000, cooldown = 14, power = 0.6, color = rgb(140, 230, 80), desc = "A cloud that hurts monsters inside it" },
	{ id = 10, name = "Meteor", price = 70000, cooldown = 16, power = 5, color = rgb(255, 90, 30), desc = "Calls down a giant meteor" },
	{ id = 11, name = "Dragon's Breath", price = 150000, cooldown = 20, power = 0.9, color = rgb(255, 60, 20), desc = "Breathe fire in front of you" },
}
Config.SpellSlots = 3
Config.SpellKeys = { "Q", "R", "F" }

-- People who get every morph free (the game's owner always does).
-- Add Roblox user ID numbers here, for example { 12345678, 87654321 }.
Config.FreeMorphUsers = {}

---------------------------------------------------------------------------
-- MONSTERS. Stats are for level 1. Level goes up the farther you are
-- from camp (1 near camp, 10 at the edge of the island).
---------------------------------------------------------------------------
-- minLevel: only shows up that far from camp. nightOnly: vanishes at sunrise.
-- (Everything walks a little slower than you, so you can always run away.)
Config.Monsters = {
	goblin = { name = "Goblin", hp = 40, dmg = 6, speed = 15, range = 4.5, cooldown = 1.2, gold = 15, aggro = 55, look = "goblin" },
	troll = { name = "Troll", hp = 220, dmg = 20, speed = 10, range = 7.5, cooldown = 2.0, gold = 45, aggro = 50, look = "troll", minLevel = 2 },
	werewolf = { name = "Werewolf", hp = 90, dmg = 12, speed = 15, range = 5, cooldown = 1.0, gold = 30, aggro = 75, look = "werewolf", nightOnly = true },
	jumper = { name = "Tree Jumper", hp = 30, dmg = 18, speed = 18, range = 4.5, cooldown = 1.0, gold = 20, aggro = 60, look = "jumper" },
	skeleton = { name = "Skeleton", hp = 55, dmg = 9, speed = 14, range = 4.5, cooldown = 1.1, gold = 20, aggro = 60, look = "skeleton" },
	knight = { name = "Skeleton Knight", hp = 150, dmg = 16, speed = 12, range = 5.5, cooldown = 1.4, gold = 40, aggro = 55, look = "knight", minLevel = 2 },
	ghost = { name = "Ghost", hp = 60, dmg = 10, speed = 13, range = 4.5, cooldown = 1.2, gold = 25, aggro = 70, look = "ghost", nightOnly = true },
	frostgolem = { name = "Frost Golem", hp = 260, dmg = 22, speed = 9, range = 7.5, cooldown = 2.0, gold = 55, aggro = 50, look = "frostgolem", minLevel = 2 },
	ninja = { name = "Dark Ninja", hp = 70, dmg = 14, speed = 15, range = 5, cooldown = 0.9, gold = 35, aggro = 70, look = "ninja" },
	mummy = { name = "Mummy", hp = 110, dmg = 11, speed = 10, range = 5, cooldown = 1.3, gold = 30, aggro = 50, look = "mummy" },
	yeti = { name = "Yeti", hp = 240, dmg = 20, speed = 13, range = 7, cooldown = 1.8, gold = 50, aggro = 60, look = "yeti", minLevel = 2 },
	lavaimp = { name = "Lava Imp", hp = 80, dmg = 14, speed = 15, range = 4.5, cooldown = 1.0, gold = 35, aggro = 65, look = "lavaimp" },
	slime = { name = "Bog Slime", hp = 90, dmg = 9, speed = 10, range = 5, cooldown = 1.3, gold = 25, aggro = 45, look = "slime" },
	pumpkin = { name = "Pumpkin Head", hp = 70, dmg = 10, speed = 13, range = 4.5, cooldown = 1.1, gold = 25, aggro = 65, look = "pumpkin", nightOnly = true },
}

-- Which monsters live where. Numbers are how common each one is.
-- (Tree jumpers aren't here: they leap out of trees.)
local plains = {
	day = { { "goblin", 6 }, { "troll", 2 }, { "knight", 1 } },
	night = { { "werewolf", 5 }, { "ghost", 3 }, { "pumpkin", 3 }, { "goblin", 2 } },
}
local rocky = {
	day = { { "troll", 3 }, { "knight", 3 }, { "skeleton", 2 }, { "goblin", 1 } },
	night = { { "werewolf", 4 }, { "skeleton", 3 }, { "ghost", 2 } },
}
Config.Spawns = {
	plains = plains,
	camp = plains,
	sea = plains,
	forest = {
		day = { { "goblin", 5 }, { "troll", 2 }, { "skeleton", 1 } },
		night = { { "werewolf", 5 }, { "pumpkin", 3 }, { "ghost", 2 } },
	},
	rock = rocky,
	storm = rocky,
	dark = {
		day = { { "skeleton", 4 }, { "ninja", 3 }, { "knight", 1 } },
		night = { { "ghost", 4 }, { "ninja", 3 }, { "werewolf", 3 } },
	},
	swamp = {
		day = { { "slime", 5 }, { "goblin", 2 } },
		night = { { "slime", 3 }, { "ghost", 3 }, { "werewolf", 2 } },
	},
	desert = {
		day = { { "mummy", 5 }, { "skeleton", 2 } },
		night = { { "mummy", 4 }, { "skeleton", 3 }, { "werewolf", 2 } },
	},
	snow = {
		day = { { "yeti", 4 }, { "frostgolem", 3 }, { "skeleton", 1 } },
		night = { { "yeti", 3 }, { "frostgolem", 3 }, { "werewolf", 2 } },
	},
	volcano = {
		day = { { "lavaimp", 6 } },
		night = { { "lavaimp", 5 }, { "werewolf", 2 } },
	},
}
Config.LevelHP = 1.3
Config.LevelDmg = 1.28
Config.LevelGold = 1.45

---------------------------------------------------------------------------
-- BOSSES. r/ang = where the lair is (distance from camp, angle in degrees).
-- attacks: slam (ring around it), charge, volley (rocks/fireballs land
-- on red circles), summon (calls helpers), leap (jumps onto you),
-- breath (cone of fire in front).
---------------------------------------------------------------------------
Config.Bosses = {
	{ id = 1, name = "Goblin King", look = "goblinking", theme = "forest", r = 312, ang = 10, scale = 2.4,
		attacks = { "slam", "summon" }, minion = "goblin", speed = 13, bone = rgb(240, 220, 150) },
	{ id = 2, name = "Mossback Troll", look = "trollboss", theme = "rock", r = 376, ang = 80, scale = 2.4,
		attacks = { "slam", "volley" }, speed = 11, bone = rgb(200, 230, 160) },
	{ id = 3, name = "Jawsnapper Queen", look = "jumperqueen", theme = "forest", r = 440, ang = 150, scale = 3.2,
		attacks = { "leap", "summon" }, minion = "jumper", speed = 16, bone = rgb(150, 230, 120) },
	{ id = 4, name = "Moonfang", look = "moonfang", theme = "dark", r = 512, ang = 215, scale = 2.4,
		attacks = { "charge", "leap", "summon" }, minion = "werewolf", speed = 18, bone = rgb(220, 225, 255) },
	{ id = 5, name = "Bog Horror", look = "bog", theme = "swamp", r = 584, ang = 325, scale = 2.8,
		attacks = { "slam", "volley", "summon" }, minion = "goblin", speed = 10, bone = rgb(150, 160, 90) },
	{ id = 6, name = "Stone Warden", look = "warden", theme = "rock", r = 648, ang = 30, scale = 3.0,
		attacks = { "slam", "volley", "charge" }, speed = 11, bone = rgb(170, 170, 180) },
	{ id = 7, name = "Ember Scorpion", look = "scorpion", theme = "desert", r = 744, ang = 110, scale = 3.0,
		attacks = { "charge", "volley", "slam" }, speed = 15, bone = rgb(255, 140, 60) },
	{ id = 8, name = "Frostclaw", look = "frostclaw", theme = "snow", r = 840, ang = 180, scale = 3.2,
		attacks = { "charge", "slam", "volley" }, speed = 15, bone = rgb(170, 235, 255) },
	{ id = 9, name = "Storm Giant", look = "stormgiant", theme = "storm", r = 920, ang = 235, scale = 4.0,
		attacks = { "slam", "volley", "leap" }, speed = 12, bone = rgb(120, 200, 255) },
	{ id = 10, name = "Shadow Knight", look = "shadowknight", theme = "dark", r = 944, ang = 320, scale = 2.6,
		attacks = { "charge", "slam", "leap", "volley" }, speed = 17, bone = rgb(170, 90, 255) },
}

for b, boss in ipairs(Config.Bosses) do
	-- bosses are tough: lots of health and big hits (and big rewards)
	boss.hp = nice(2300 * 1.5 ^ (b - 1))
	boss.dmg = math.floor(25 * 1.32 ^ (b - 1) + 0.5)
	boss.gold = nice(600 * 1.65 ^ (b - 1))
	boss.recommended = math.min(50, 5 * b) -- weapon number to bring
	boss.level = b
end

Config.Dragon = {
	id = 11, name = "Eternal Dragon", look = "dragon", theme = "volcano", r = 1050, ang = 270, scale = 5.5,
	attacks = { "breath", "volley", "slam", "leap" }, speed = 16, hp = 290000, dmg = 390, gold = 300000,
	recommended = 50, level = 11, bone = rgb(255, 80, 40),
}

---------------------------------------------------------------------------
-- SOUNDS. The ones starting with rbxasset:// come built into Roblox.
-- The empty ones ("") are slots for free sounds from Roblox's Creator
-- Store: in Studio open the Toolbox, pick Audio, find a sound you like,
-- right-click it, Copy Asset ID, and paste it here as "rbxassetid://12345".
---------------------------------------------------------------------------
Config.Sounds = {
	swing = "rbxasset://sounds/swordslash.wav", -- weapon swoosh
	swingBig = "rbxasset://sounds/swordlunge.wav", -- combo finisher
	equip = "rbxasset://sounds/unsheath.wav", -- drawing your weapon
	hit = "rbxasset://sounds/collide.wav", -- hitting a monster
	coin = "rbxasset://sounds/electronicpingshort.wav", -- gold, chests
	knockout = "", -- you got knocked out (Roblox already plays its own sound)
	growl = "", -- a monster spots you
	roar = "", -- a boss spots you
	thunder = "", -- lightning in a storm
	rain = "", -- rain (loops)
	wind = "", -- wind high in the mountains (loops)
	crickets = "", -- night time (loops)
	birds = "", -- day time (loops)
	music = "", -- background music (loops)
}

-- Day and night lengths (seconds)
Config.DayLength = 300
Config.NightLength = 200

Config.CampRadius = 72
-- No monsters show up this close to camp (the "safe lands" around the fence)
Config.SafeRadius = 200

-- Monster level for a spot: 1 just past the safe lands, up to 10 far away
function Config.levelAt(pos)
	local d = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
	return math.clamp(math.ceil((d - Config.SafeRadius) / 85), 1, 10)
end

return Config
