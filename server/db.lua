-- Database tables are created on start.
DB = {}

function DB.init()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `crackers_data` (
            `k` VARCHAR(32) NOT NULL, `v` LONGTEXT NOT NULL, PRIMARY KEY (`k`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `crackers_placed` (
            `id` VARCHAR(32) NOT NULL, `data` LONGTEXT NOT NULL, PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    -- prizes and expired crackers a player had no room for
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `crackers_owed` (
            `id` INT NOT NULL AUTO_INCREMENT, `owner` VARCHAR(80) NOT NULL, `kind` VARCHAR(8) NOT NULL,
            `name` VARCHAR(64) NOT NULL, `amount` INT NOT NULL, PRIMARY KEY (`id`), KEY `owner` (`owner`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    -- added later: the metadata of an owed item
    local has = MySQL.scalar.await([[SELECT COUNT(*) FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'crackers_owed' AND COLUMN_NAME = 'meta']])
    if tonumber(has) == 0 then MySQL.query.await('ALTER TABLE `crackers_owed` ADD COLUMN `meta` TEXT NULL') end
    -- one row per opened door; 25 is the bonus, 100 the free calendar
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_advent` (
            `owner` VARCHAR(80) NOT NULL, `year` SMALLINT NOT NULL, `day` TINYINT UNSIGNED NOT NULL,
            `opened_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`owner`, `year`, `day`), KEY `year_day` (`year`, `day`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    -- the community tree: one row per tree (round), who gave how much, rewards collected and the baubles on it
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_tree` (
            `round` INT NOT NULL, `total` BIGINT NOT NULL DEFAULT 0, `stage` TINYINT UNSIGNED NOT NULL DEFAULT 0,
            `started_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, `finished_at` TIMESTAMP NULL, PRIMARY KEY (`round`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_tree_givers` (
            `owner` VARCHAR(80) NOT NULL, `round` INT NOT NULL, `name` VARCHAR(64) NOT NULL, `points` BIGINT NOT NULL DEFAULT 0,
            `day` CHAR(10) NOT NULL, `day_points` BIGINT NOT NULL DEFAULT 0, PRIMARY KEY (`owner`, `round`), KEY `round_points` (`round`, `points`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_tree_claims` (
            `owner` VARCHAR(80) NOT NULL, `round` INT NOT NULL, `stage` TINYINT UNSIGNED NOT NULL, PRIMARY KEY (`owner`, `round`, `stage`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_tree_baubles` (
            `round` INT NOT NULL, `slot` SMALLINT UNSIGNED NOT NULL, `colour` VARCHAR(16) NOT NULL, `owner` VARCHAR(80) NOT NULL,
            `name` VARCHAR(64) NOT NULL, PRIMARY KEY (`round`, `slot`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    -- snowmen, who liked them, and the rewards each character has had today
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_snowmen` (
            `id` VARCHAR(32) NOT NULL, `data` LONGTEXT NOT NULL, PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_snow_likes` (
            `id` VARCHAR(32) NOT NULL, `owner` VARCHAR(80) NOT NULL, PRIMARY KEY (`id`, `owner`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `christmas_snow_claims` (
            `owner` VARCHAR(80) NOT NULL, `day` CHAR(10) NOT NULL, `n` TINYINT UNSIGNED NOT NULL, PRIMARY KEY (`owner`, `day`, `n`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end

-- ---------- snowmen ----------

function DB.snowmen() return MySQL.query.await('SELECT id, data FROM christmas_snowmen') or {} end

function DB.snowSave(id, data)
    MySQL.query.await('INSERT INTO christmas_snowmen (id, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)', { id, json.encode(data) })
end

function DB.snowDelete(id)
    MySQL.query.await('DELETE FROM christmas_snowmen WHERE id = ?', { id })
    MySQL.query.await('DELETE FROM christmas_snow_likes WHERE id = ?', { id })
end

function DB.snowLikes(id) return tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM christmas_snow_likes WHERE id = ?', { id })) or 0 end

-- True only for the call that added the row.
function DB.snowLike(id, owner)
    return (MySQL.update.await('INSERT IGNORE INTO christmas_snow_likes (id, owner) VALUES (?, ?)', { id, owner }) or 0) > 0
end

-- True only for the call that took the day's nth reward.
function DB.snowClaim(owner, day, n)
    return (MySQL.update.await('INSERT IGNORE INTO christmas_snow_claims (owner, day, n) VALUES (?, ?, ?)', { owner, day, n }) or 0) > 0
end

-- ---------- community tree ----------

-- The newest tree, made when there's none.
function DB.treeLatest()
    local r = MySQL.single.await('SELECT `round`, total, stage, finished_at FROM christmas_tree ORDER BY `round` DESC LIMIT 1')
    if r then return { round = tonumber(r.round), total = tonumber(r.total) or 0, stage = tonumber(r.stage) or 0, ended = r.finished_at ~= nil } end
    MySQL.insert.await('INSERT IGNORE INTO christmas_tree (`round`) VALUES (1)')
    return { round = 1, total = 0, stage = 0, ended = false }
end

function DB.treeNew(round)
    MySQL.insert.await('INSERT IGNORE INTO christmas_tree (`round`) VALUES (?)', { round })
end

-- Adds points to a character and to the tree in one go. today counts towards the daily limit. True when it was saved.
function DB.treeAdd(round, owner, name, points, day, today)
    return MySQL.transaction.await({
        { query = [[INSERT INTO christmas_tree_givers (owner, `round`, name, points, day, day_points) VALUES (?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE name = VALUES(name), points = points + VALUES(points),
            day_points = IF(day = VALUES(day), day_points + VALUES(day_points), VALUES(day_points)), day = VALUES(day)]],
          values = { owner, round, name, points, day, today } },
        { query = 'UPDATE christmas_tree SET total = total + ? WHERE `round` = ?', values = { points, round } },
    }) == true
end

function DB.treeGiver(round, owner)
    local r = MySQL.single.await('SELECT points, day, day_points FROM christmas_tree_givers WHERE owner = ? AND `round` = ?', { owner, round })
    return r and { points = tonumber(r.points) or 0, day = r.day, today = tonumber(r.day_points) or 0 } or { points = 0, today = 0 }
end

-- { owner, name, points } best first. Owners stay on the server.
function DB.treeTop(round, n)
    return MySQL.query.await('SELECT owner, name, points FROM christmas_tree_givers WHERE `round` = ? AND points > 0 ORDER BY points DESC, owner LIMIT ?', { round, n }) or {}
end

function DB.treeGivers(round)
    return tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM christmas_tree_givers WHERE `round` = ? AND points > 0', { round })) or 0
end

-- Moves the tree on, only ever forwards. finished: it was the last goal.
function DB.treeStage(round, stage, finished)
    MySQL.update.await('UPDATE christmas_tree SET stage = ?, finished_at = IF(?, NOW(), NULL) WHERE `round` = ?', { stage, finished and 1 or 0, round })
end

-- Debug and admin: sets the total outright.
function DB.treeTotal(round, total)
    MySQL.update.await('UPDATE christmas_tree SET total = ? WHERE `round` = ?', { total, round })
end

-- True only for the call that wrote the row: a reward is collected once.
function DB.treeClaim(owner, round, stage)
    return (MySQL.update.await('INSERT IGNORE INTO christmas_tree_claims (owner, `round`, stage) VALUES (?, ?, ?)', { owner, round, stage }) or 0) > 0
end

function DB.treeUnclaim(owner, round, stage)
    MySQL.query.await('DELETE FROM christmas_tree_claims WHERE owner = ? AND `round` = ? AND stage = ?', { owner, round, stage })
end

function DB.treeClaims(owner, round)
    local out = {}
    for _, r in ipairs(MySQL.query.await('SELECT stage FROM christmas_tree_claims WHERE owner = ? AND `round` = ?', { owner, round }) or {}) do
        out[tonumber(r.stage)] = true
    end
    return out
end

function DB.treeBaubles(round)
    return MySQL.query.await('SELECT slot, colour, name FROM christmas_tree_baubles WHERE `round` = ?', { round }) or {}
end

-- True only for the call that took the slot.
function DB.treeHang(round, slot, colour, owner, name)
    return (MySQL.update.await('INSERT IGNORE INTO christmas_tree_baubles (`round`, slot, colour, owner, name) VALUES (?, ?, ?, ?, ?)', { round, slot, colour, owner, name }) or 0) > 0
end

function DB.treeUnhang(round, slot)
    MySQL.query.await('DELETE FROM christmas_tree_baubles WHERE `round` = ? AND slot = ?', { round, slot })
end

-- { [day] = true }
function DB.advent(owner, year)
    local out = {}
    for _, r in ipairs(MySQL.query.await('SELECT day FROM christmas_advent WHERE owner = ? AND year = ?', { owner, year }) or {}) do
        out[tonumber(r.day)] = true
    end
    return out
end

-- True only for the call that added the row.
function DB.adventMark(owner, year, day)
    return (MySQL.update.await('INSERT IGNORE INTO christmas_advent (owner, year, day) VALUES (?, ?, ?)', { owner, year, day }) or 0) > 0
end

function DB.adventUnmark(owner, year, day)
    MySQL.query.await('DELETE FROM christmas_advent WHERE owner = ? AND year = ? AND day = ?', { owner, year, day })
end

function DB.adventClear(owner, year)
    MySQL.query.await('DELETE FROM christmas_advent WHERE owner = ? AND year = ? AND day <= 25', { owner, year })
end

function DB.adventStats(year, today)
    local doors = {}
    for day = 1, 24 do doors[day] = 0 end
    local finished = 0
    for _, r in ipairs(MySQL.query.await('SELECT day, COUNT(*) AS n FROM christmas_advent WHERE year = ? AND day <= 25 GROUP BY day', { year }) or {}) do
        local day = tonumber(r.day)
        if day == 25 then finished = tonumber(r.n) elseif doors[day] then doors[day] = tonumber(r.n) end
    end
    local players = tonumber(MySQL.scalar.await('SELECT COUNT(DISTINCT owner) FROM christmas_advent WHERE year = ? AND day <= 24', { year })) or 0
    return { doors = doors, finished = finished, players = players, today = doors[today] or 0 }
end

function DB.loadData(k)
    local v = MySQL.scalar.await('SELECT v FROM crackers_data WHERE k = ?', { k })
    if not v then return nil end
    local ok, decoded = pcall(json.decode, v)
    return ok and decoded or nil
end

function DB.saveData(k, value)
    MySQL.query.await('INSERT INTO crackers_data (k, v) VALUES (?, ?) ON DUPLICATE KEY UPDATE v = VALUES(v)', { k, json.encode(value) })
end

function DB.loadPlaced()
    local out = {}
    for _, r in ipairs(MySQL.query.await('SELECT id, data FROM crackers_placed') or {}) do
        local ok, d = pcall(json.decode, r.data)
        if ok and type(d) == 'table' then
            d.id = r.id
            out[#out + 1] = d
        end
    end
    return out
end

function DB.savePlaced(p)
    MySQL.query.await('INSERT INTO crackers_placed (id, data) VALUES (?, ?)', { p.id,
        json.encode({ cracker = p.cracker, x = p.x, y = p.y, z = p.z, h = p.h, bucket = p.bucket, owner = p.owner, at = p.at }) })
end

function DB.deletePlaced(id)
    MySQL.query.await('DELETE FROM crackers_placed WHERE id = ?', { id })
end

function DB.addOwed(owner, kind, name, amount, meta)
    MySQL.insert.await('INSERT INTO crackers_owed (owner, kind, name, amount, meta) VALUES (?, ?, ?, ?, ?)', { owner, kind, name, amount, meta and json.encode(meta) or '' })
end

function DB.owed(owner)
    local rows = MySQL.query.await('SELECT id, kind, name, amount, meta FROM crackers_owed WHERE owner = ? LIMIT 50', { owner }) or {}
    for _, r in ipairs(rows) do
        local ok, meta = pcall(json.decode, r.meta and r.meta ~= '' and r.meta or 'null')
        r.meta = ok and type(meta) == 'table' and meta or nil
    end
    return rows
end

-- True only for the caller that really deleted the row, so a prize can't be collected twice.
function DB.takeOwed(id)
    return (MySQL.update.await('DELETE FROM crackers_owed WHERE id = ?', { id }) or 0) > 0
end
