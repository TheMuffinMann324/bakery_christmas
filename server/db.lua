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
