-- 07 - presets
local lfs = require('lfs')
local dataPath = lfs.writedir() .. 'Data\\mdc\\'
local modPath = lfs.writedir() .. 'Mods\\tech\\mdc\\'

dofile(modPath..'mdc.lua')
dofile(dataPath..'mdc.lua')

-- Sky Commander sends the presets of every radio fitted to the airframe in
-- radio_presets. This page shows radios 1 and 2, page 07b radios 3 and 4.
-- A card without radio_presets, or an airframe without radios, keeps the
-- single "Standard" list of before.
if mdc.radio_presets ~= nil and #mdc.radio_presets > 0 then
	radiopresets(0, 1, 2)
else
	headline(0, "PRESETS")

	columns = 6
	head(1, 0, "#")
	head(1, 1, "FREQ")
	multihead(1, 2, 1, 5, "NAME")

	for i, preset in ipairs(mdc.presets) do
		cell(1 + i, 0, i)
		cell(1 + i, 1, preset.freq)
		multicell(1 + i, 2, 1 + i, 5, preset.name)
	end
end
