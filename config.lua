Config = {}

Config.Debug = false

-- Key in playerskin.clothes JSON that represents the bag
Config.BagKeys = { 'accessories', 'satchels' }

Config.PocketSlots = 5
Config.PocketWeight = 4000

-- Map bag clothing hashes to bag info (expand this list)
-- weight is optional; set to nil if you don't use it
Config.BagsByHash = {
    [3972147053] = { label = 'Bag (Default)', slots = 20, weight = 20000 },
    [3928436241] = { label = 'Large Satchel',  slots = 30, weight = 30000 },
    [987654321]  = { label = 'Small Pouch',    slots = 12, weight = 12000 },
}
