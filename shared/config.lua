Config = {}

Config.Debug = false

Config.Target = {
    enabled = true,
    distance = 2.5,
    optionName = 'rustys_wax_apply',
    label = 'Apply Wax Kit',
    icon = 'fa-solid fa-spray-can-sparkles'
}

Config.Command = {
    enabled = true,
    name = 'waxvehicle',
    restricted = false
}

Config.Apply = {
    maxDistance = 4.0,
    nearestVehicleDistance = 4.0,
    requestCooldown = 2,
    successCooldown = 8,
    pendingTimeout = 90,
    scenario = 'WORLD_HUMAN_MAID_CLEAN',
    requireGroup = false,
    groups = {
        mechanic = 0
    }
}

Config.Progress = {
    enabled = true,
    label = 'Polishing paint protection...',
    canCancel = true,
    disable = {
        move = true,
        car = true,
        combat = true
    }
}

Config.SkillCheck = {
    enabled = true,
    inputs = { 'w', 'a', 's', 'd' }
}

Config.Protection = {
    dirtLevel = 0.0,
    cleanInterval = 15,
    cleanupInterval = 60,
    decalWashStrength = 1.0
}

Config.Tiers = {
    basic = {
        label = 'Rusty Basic Wax Kit',
        item = 'car_wax_low',
        duration = 30 * 60,
        progressDuration = 8500,
        skillDifficulty = { 'easy', 'easy' },
        description = 'Keeps a vehicle clean for 30 minutes.'
    },
    premium = {
        label = 'Rusty Premium Wax Kit',
        item = 'car_wax_medium',
        duration = 60 * 60,
        progressDuration = 10500,
        skillDifficulty = { 'easy', 'medium', 'medium' },
        description = 'Keeps a vehicle clean for 1 hour.'
    },
    ceramic = {
        label = 'Rusty Ceramic Wax Kit',
        item = 'car_wax_high',
        duration = 2 * 60 * 60,
        progressDuration = 12500,
        skillDifficulty = { 'medium', 'medium', 'hard' },
        description = 'Keeps a vehicle clean for 2 hours.'
    }
}

Config.TierOrder = {
    'basic',
    'premium',
    'ceramic'
}

Config.Notifications = {
    noVehicle = {
        title = 'Rusty Wax',
        description = 'No vehicle is close enough.',
        type = 'error'
    },
    invalidVehicle = {
        title = 'Rusty Wax',
        description = 'You can only wax valid vehicles.',
        type = 'error'
    },
    noItem = {
        title = 'Rusty Wax',
        description = 'You do not have that wax kit.',
        type = 'error'
    },
    notAllowed = {
        title = 'Rusty Wax',
        description = 'You are not allowed to apply wax kits.',
        type = 'error'
    },
    cancelled = {
        title = 'Rusty Wax',
        description = 'Wax application cancelled.',
        type = 'error'
    },
    failed = {
        title = 'Rusty Wax',
        description = 'The wax was not applied evenly.',
        type = 'error'
    },
    success = {
        title = 'Rusty Wax',
        description = 'Vehicle wax applied.',
        type = 'success'
    }
}
