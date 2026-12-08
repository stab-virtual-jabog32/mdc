-- Turns the downloaded mission data card into a data file.
--
-- The download is only ever data: one table named mdc. It is compiled in an
-- empty environment, so it reaches no global, and only the mdc table it
-- builds is kept. That table is then written out again by this file, as
-- strings, numbers, booleans and tables only. The kneeboard pages and the
-- export load Data\mdc\mdc.lua with dofile, so they only ever load text that
-- this file wrote.
--
-- Usage: local card = dofile(<mod path> .. "card.lua")
--        local text, reason = card.toDataFile(body)
--        text is the file content, or nil and the reason the body was refused.

local card = {}

local MAX_BYTES = 4 * 1024 * 1024
local MAX_DEPTH = 32
local MAX_VALUES = 200000
local MAX_INSTRUCTIONS = 10000000

local function isFinite(n)
	return n == n and n ~= math.huge and n ~= -math.huge
end

-- Runs the download in an empty environment and returns the mdc table it builds.
local function loadTable(body)
	if type(body) ~= "string" or body == "" then
		return nil, "the download is empty"
	end
	if #body > MAX_BYTES then
		return nil, "the download is too large"
	end
	-- Only Lua source text is accepted, never a precompiled chunk (it starts with byte 27).
	if body:byte(1) == 27 then
		return nil, "the download is not Lua source text"
	end
	local chunk, compileError = loadstring(body, "=mdc download")
	if not chunk then
		return nil, "the download is not valid Lua: " .. tostring(compileError)
	end
	local env = {}
	setfenv(chunk, env)
	-- Stop a download that runs for too long, where the debug library is available.
	local limited = type(debug) == "table" and type(debug.sethook) == "function"
	if limited then
		debug.sethook(function() error("the download took too long to load", 2) end, "", MAX_INSTRUCTIONS)
	end
	local ok, runError = pcall(chunk)
	if limited then
		debug.sethook()
	end
	if not ok then
		return nil, "the download failed to load: " .. tostring(runError)
	end
	if type(env.mdc) ~= "table" then
		return nil, "the download holds no mdc table"
	end
	return env.mdc
end

local function writeNumber(n)
	if not isFinite(n) then
		return nil, "the card holds a number that is not finite"
	end
	return string.format("%.17g", n)
end

local function writeValue(value, depth, state)
	local kind = type(value)
	if kind == "string" then
		return string.format("%q", value)
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "number" then
		return writeNumber(value)
	elseif kind ~= "table" then
		return nil, "the card holds a value of type " .. kind
	end

	if depth > MAX_DEPTH then
		return nil, "the card is nested too deeply"
	end
	if state.open[value] then
		return nil, "the card holds a table that contains itself"
	end
	state.open[value] = true

	local parts = {}
	for key, item in pairs(value) do
		state.count = state.count + 1
		if state.count > MAX_VALUES then
			return nil, "the card holds too many values"
		end
		local keyText, keyError
		if type(key) == "string" then
			keyText = string.format("%q", key)
		elseif type(key) == "number" then
			keyText, keyError = writeNumber(key)
		else
			keyError = "the card holds a key of type " .. type(key)
		end
		if not keyText then
			return nil, keyError
		end
		local itemText, itemError = writeValue(item, depth + 1, state)
		if not itemText then
			return nil, itemError
		end
		parts[#parts + 1] = "[" .. keyText .. "] = " .. itemText
	end

	state.open[value] = nil
	if #parts == 0 then
		return "{}"
	end
	return "{\n" .. table.concat(parts, ",\n") .. ",\n}"
end

-- The content of Data\mdc\mdc.lua for a downloaded body, or nil and the reason.
function card.toDataFile(body)
	local data, loadError = loadTable(body)
	if not data then
		return nil, loadError
	end
	local text, writeError = writeValue(data, 1, { open = {}, count = 0 })
	if not text then
		return nil, writeError
	end
	return "mdc = " .. text .. "\n"
end

-- The content of Data\mdc\mdc.lua when the download was refused: no card,
-- as before when the server answered with an error.
function card.placeholder()
	return "-- MDC: the last download was not a valid card, see the MDC lines in Logs\\dcs.log\nmdc = nil\n"
end

return card
