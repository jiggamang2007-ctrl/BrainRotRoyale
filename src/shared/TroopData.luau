-- BrainRot Royale: Troop definitions
-- Each troop has balanced stats for fair gameplay

local TroopData = {
	-- COMMON TROOPS (low cost, basic units)
	SkibidiToilet = {
		name = "Skibidi Toilet",
		cost = 3,
		hp = 400,
		damage = 60,
		attackSpeed = 1.0, -- attacks per second
		moveSpeed = 16,
		range = 4, -- studs
		attackType = "melee",
		targetType = "ground",
		description = "A toilet with legs. Charges at enemies with surprising speed.",
		color = Color3.fromRGB(200, 200, 220),
		size = Vector3.new(3, 4, 3),
	},

	BabyGronk = {
		name = "Baby Gronk",
		cost = 2,
		hp = 250,
		damage = 45,
		attackSpeed = 1.2,
		moveSpeed = 20,
		range = 3,
		attackType = "melee",
		targetType = "ground",
		description = "Small but fast. Rushes the enemy towers.",
		color = Color3.fromRGB(255, 180, 100),
		size = Vector3.new(2, 3, 2),
	},

	Grimace = {
		name = "Grimace Shake",
		cost = 4,
		hp = 800,
		damage = 40,
		attackSpeed = 0.7,
		moveSpeed = 10,
		range = 4,
		attackType = "melee",
		targetType = "ground",
		description = "Thicc purple tank. Absorbs damage for the team.",
		color = Color3.fromRGB(120, 40, 180),
		size = Vector3.new(4, 5, 4),
	},

	-- RARE TROOPS (medium cost, specialized)
	SigmaRizzler = {
		name = "Sigma Rizzler",
		cost = 5,
		hp = 500,
		damage = 90,
		attackSpeed = 0.8,
		moveSpeed = 14,
		range = 20,
		attackType = "ranged",
		targetType = "ground",
		description = "Hits hard from a distance with pure sigma energy.",
		color = Color3.fromRGB(30, 30, 30),
		size = Vector3.new(3, 5, 3),
	},

	QuandaleDingle = {
		name = "Quandale Dingle",
		cost = 4,
		hp = 550,
		damage = 75,
		attackSpeed = 1.0,
		moveSpeed = 16,
		range = 5,
		attackType = "melee",
		targetType = "ground",
		description = "A menace. Deals solid damage with each bonk.",
		color = Color3.fromRGB(139, 90, 43),
		size = Vector3.new(3, 5, 3),
	},

	FanumTax = {
		name = "Fanum Tax",
		cost = 3,
		hp = 350,
		damage = 30,
		attackSpeed = 1.5,
		moveSpeed = 18,
		range = 3,
		attackType = "melee",
		targetType = "ground",
		description = "Steals HP from enemies on hit. Each hit heals for 50% of damage dealt.",
		color = Color3.fromRGB(200, 50, 50),
		size = Vector3.new(3, 4, 3),
		special = "lifesteal",
		lifestealPercent = 0.5,
	},

	-- EPIC TROOPS (high cost, powerful)
	OhioFinalBoss = {
		name = "Ohio Final Boss",
		cost = 7,
		hp = 1200,
		damage = 120,
		attackSpeed = 0.6,
		moveSpeed = 8,
		range = 6,
		attackType = "melee",
		targetType = "ground",
		description = "Only in Ohio. Massive HP and devastating area damage.",
		color = Color3.fromRGB(255, 0, 0),
		size = Vector3.new(5, 7, 5),
		special = "splash",
		splashRadius = 8,
	},

	KaiCenat = {
		name = "Kai Cenat",
		cost = 6,
		hp = 600,
		damage = 50,
		attackSpeed = 1.0,
		moveSpeed = 14,
		range = 15,
		attackType = "ranged",
		targetType = "ground",
		description = "Hype man. Boosts nearby allies' attack speed by 30%.",
		color = Color3.fromRGB(255, 215, 0),
		size = Vector3.new(3, 5, 3),
		special = "buff",
		buffRadius = 12,
		buffAmount = 0.3,
	},

	IShowSpeed = {
		name = "IShowSpeed",
		cost = 5,
		hp = 450,
		damage = 150,
		attackSpeed = 0.5,
		moveSpeed = 24,
		range = 4,
		attackType = "melee",
		targetType = "ground",
		description = "SUIII! Extremely fast with burst damage. Glass cannon.",
		color = Color3.fromRGB(255, 50, 50),
		size = Vector3.new(3, 5, 3),
	},

	-- LEGENDARY TROOPS
	SkibidiCameraman = {
		name = "Skibidi Cameraman",
		cost = 8,
		hp = 1000,
		damage = 100,
		attackSpeed = 0.8,
		moveSpeed = 12,
		range = 25,
		attackType = "ranged",
		targetType = "ground",
		description = "Elite ranged unit. Long range devastation.",
		color = Color3.fromRGB(50, 50, 200),
		size = Vector3.new(4, 6, 4),
	},

	LivvyDunne = {
		name = "Livvy Dunne",
		cost = 4,
		hp = 300,
		damage = 20,
		attackSpeed = 2.0,
		moveSpeed = 22,
		range = 3,
		attackType = "melee",
		targetType = "ground",
		description = "Lightning fast attacks. Swarms enemies with rapid hits.",
		color = Color3.fromRGB(255, 150, 200),
		size = Vector3.new(2, 4, 2),
		special = "spawn",
		spawnCount = 3, -- deploys 3 at once
	},

	DukeDennis = {
		name = "Duke Dennis",
		cost = 6,
		hp = 700,
		damage = 85,
		attackSpeed = 0.9,
		moveSpeed = 14,
		range = 18,
		attackType = "ranged",
		targetType = "ground",
		description = "Consistent ranged DPS. Green beam energy.",
		color = Color3.fromRGB(0, 200, 0),
		size = Vector3.new(3, 5, 3),
	},
}

-- Deck configuration: each player picks 8 cards
TroopData.DEFAULT_DECK = {
	"SkibidiToilet",
	"BabyGronk",
	"Grimace",
	"SigmaRizzler",
	"FanumTax",
	"OhioFinalBoss",
	"IShowSpeed",
	"KaiCenat",
}

-- Tower stats
TroopData.TOWER = {
	Princess = {
		hp = 2000,
		damage = 60,
		attackSpeed = 0.8,
		range = 25,
	},
	King = {
		hp = 3200,
		damage = 80,
		attackSpeed = 0.7,
		range = 30,
	},
}

-- Game constants
TroopData.MAX_ELIXIR = 10
TroopData.ELIXIR_RATE = 1.0 -- elixir per second (base rate)
TroopData.ELIXIR_RATE_OVERTIME = 2.0 -- double elixir in overtime
TroopData.MATCH_DURATION = 180 -- 3 minutes
TroopData.OVERTIME_DURATION = 60 -- 1 minute overtime

return TroopData
