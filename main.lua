local drive_cache = {
	last_update = 0,
	drives = {},
}

local function parse_drives_from_fsutil(output_text)
	local drives = {}
	local body = output_text and output_text:match("Drives:%s*(.*)")
	if not body then
		return drives
	end
	for drive in body:gmatch("([A-Z]:\\)") do
		drives[#drives + 1] = drive
	end
	return drives
end

local function parse_drives_from_wmic(output_text)
	local drives = {}
	if not output_text then
		return drives
	end
	for line in output_text:gmatch("[^\r\n]+") do
		local trimmed = line:match("^%s*(.-)%s*$")
		if trimmed and trimmed ~= "" and trimmed ~= "Name" then
			drives[#drives + 1] = trimmed .. "\\"
		end
	end
	return drives
end

local function refresh_drive_cache()
	local detectors = {
		function()
			local child = Command("fsutil")
				:arg("fsinfo")
				:arg("drives")
				:stdout(Command.PIPED)
				:stderr(Command.PIPED)
				:spawn()
			if not child then
				return nil
			end
			local output, _ = child:wait_with_output()
			if not output or not output.status.success then
				return nil
			end
			local drives = parse_drives_from_fsutil(output.stdout)
			return (#drives > 0) and drives or nil
		end,
		function()
			local child = Command("wmic")
				:arg("logicaldisk")
				:arg("get")
				:arg("name")
				:stdout(Command.PIPED)
				:stderr(Command.PIPED)
				:spawn()
			if not child then
				return nil
			end
			local output, _ = child:wait_with_output()
			if not output or not output.status.success then
				return nil
			end
			local drives = parse_drives_from_wmic(output.stdout)
			return (#drives > 0) and drives or nil
		end,
	}
	for _, probe in ipairs(detectors) do
		local drives = probe()
		if drives then
			drive_cache.last_update = os.time()
			drive_cache.drives = drives
			return drives
		end
	end
	return nil
end

local function get_candidates()
	local drives = drive_cache.drives
	if #drives == 0 or os.time() - drive_cache.last_update > 60 then
		drives = refresh_drive_cache() or drives
	end
	if #drives == 0 then
		drives = refresh_drive_cache()
	end
	if not drives or #drives == 0 then
		return nil
	end
	local candidates = {}
	for _, drive in ipairs(drives) do
		local letter = drive:sub(1, 1)
		candidates[#candidates + 1] = {
			on = letter:lower(),
			desc = string.format("goto %s", drive),
			path = drive,
		}
	end
	return candidates
end

return {
	entry = function()
		local candidates = get_candidates()
		if not candidates then
			ya.notify {
				title = "Drive Selector",
				content = "can't list available drives",
				level = "warn",
				timeout = 3,
			}
			return
		end
		local idx = ya.which { cands = candidates }
		if not idx then
			return
		end
		local path = candidates[idx].path
		if path then
			ya.emit("cd", { path })
		end
	end,
}