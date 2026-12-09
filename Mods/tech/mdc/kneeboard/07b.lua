-- 07b - presets of radios 3 and 4
local lfs = require('lfs')
local dataPath = lfs.writedir() .. 'Data\\mdc\\'
local modPath = lfs.writedir() .. 'Mods\\tech\\mdc\\'

dofile(modPath..'mdc.lua')
dofile(dataPath..'mdc.lua')

-- The kneeboard has a fixed set of pages, so this one is always there. It
-- shows radios 3 and 4 of radio_presets, and says so when there are none.
local count = mdc.radio_presets ~= nil and #mdc.radio_presets or 0
if count > 2 then
	local row = radiopresets(0, 3, 4)
	if count > 4 then
		multicell(row, 0, row, columns - 1, "Radios 5 to " .. count .. ": see Sky Commander")
	end
else
	headline(0, "PRESETS")
	multicell(1, 0, 1, columns - 1, "No further radios")
end
