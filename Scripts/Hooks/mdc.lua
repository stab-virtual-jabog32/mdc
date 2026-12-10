net.log("MDC - loaded.")

local mdc = {}
mission = ""
unit = ""
lastchange = 0

local lfs = require('lfs')

package.path = package.path .. ";" .. lfs.writedir() .. "Mods\\tech\\mdc\\?.lua" .. ";.\\LuaSocket\\?.lua;"

dofile(lfs.writedir() .. "Config\\mdc.lua")

local http = require("socket.http")
local card = dofile(lfs.writedir() .. "Mods\\tech\\mdc\\card.lua")

-- The kneeboard pages in the order DCS shows them. 07b holds the presets of
-- radios 3 and 4; "2-07b" sorts between "2-07" and "2-08".
local pages = { "01", "02", "03", "04", "05", "06", "07", "07b", "08", "09", "10", "11", "12", "13", "14", "15" }

-- The file a page is installed as in Saved Games\DCS\KNEEBOARD. DCS uses the
-- file "1" as default page when opening KB for the first time. All kneeboard
-- files in the same folder are sorted alphabetically. To let the other pages
-- follow the first one, we have to prepend "2".
local kneeboardFile = function(i, page)
	if i == 1 then
		return lfs.writedir() .. "KNEEBOARD\\1.lua"
	end
	return lfs.writedir() .. "KNEEBOARD\\2-" .. page .. ".lua"
end

local copyScripts = function()
	net.log("MDC - Installing kneeboard scripts")
	for i, page in ipairs(pages) do
		local inFilePath = lfs.writedir() .. "Mods\\tech\\mdc\\kneeboard\\" .. page .. ".lua"
		local outFilePath = kneeboardFile(i, page)
		local inFile = io.open(inFilePath, "r")
		local outFile = io.open(outFilePath, "w")
		local content = inFile:read("*all")
		inFile:close()
		outFile:write(content)
		outFile:close()
	end
end

-- Removes exactly the files copyScripts writes, and no other kneeboard page
-- the pilot keeps in the same folder.
local deleteScripts = function()
	net.log("MDC - deleting kneeboard scripts")
	for i, page in ipairs(pages) do
		os.remove(kneeboardFile(i, page))
	end
end

-- The download is turned into a data file by card.lua before it is written,
-- so the kneeboard pages and the export only ever load plain data.
local downloadToFile = function(url, path)
	net.log("MDC - downloading " .. url .. " to " .. path)
	local body, code = http.request(url)
	local text, reason = nil, "the server answered with HTTP " .. tostring(code)
	if code == 200 then
		text, reason = card.toDataFile(body)
	end
	if not text then
		net.log("MDC - download refused: " .. tostring(reason))
		text = card.placeholder()
	end
	local outputFile = io.open(path, "w")
	outputFile:write(text)
	outputFile:close()
end

local downloadData = function()
	local dataPath = lfs.writedir() .. 'Data\\mdc\\'
	local dataFilePath = dataPath .. "mdc.lua"
	downloadToFile(config.url, dataFilePath)
	net.log("MDC - downloaded and installed")
end

mdc.onMissionLoadEnd = function()
	net.log("MDC - onMissionLoadEnd")

	if DCS.isMultiplayer() then
		copyScripts()
	else
		deleteScripts()
	end
end

mdc.onShowBriefing = function()
	net.log("MDC - onShowBriefing")
	unit = "*"
	lastchange = DCS.getRealTime()
end

mdc.onPlayerChangeSlot = function(id)
	net.log("MDC - onPlayerChangeSlot(id="..id..")")
	if id == net.get_my_player_id() then
		local slotid = net.get_player_info(id, "slot")
		net.log("MDC - Multiplayer id: " .. tostring(id))
		net.log("MDC - Slot id: "  .. tostring(slotid))
		unit = DCS.getUnitProperty(slotid, DCS.UNIT_TYPE)
		net.log("MDC - unit: "  .. tostring(unit))
		lastchange = DCS.getRealTime()
		downloadData()
	end
end

DCS.setUserCallbacks(mdc)
net.log("MDC - initialized.")
