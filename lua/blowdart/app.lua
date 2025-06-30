local constants = require('blowdart.constants')

local M = {}

--- Defines how to uniquely key this marks list.
---
--- Should return a tuple where the first item is the filepath for the project
--- root. Relative filepaths in the marks list will be interpreted relative to
--- this directory.
---
--- The second item in the tuple is an optional slug to allow for multiple
--- lists in a project, e.g. for making a list specific to a git branch.
---
--- In theory, you could monkey patch this for custom settings.
---
--- @return string, string|nil
function M.key_by()
	-- -- This is a possible alternative approach to help keep the marks list
	-- -- file unique per project instead of per dir. Right now M.nav() does not support this
	-- -- though, since nav is always relative to cwd. I've updated it so that M.nav() has the project dir available, but not entirely sure how to handle it.
	-- return vim.fs.root(0, {'.git'}) or vim.uv.cwd()
	return vim.uv.cwd()
end

--- Get the filepath where the marks list should be stored.
function M.marks_file(dir, slug)
	dir = dir:gsub("/", "%%")
	local suffix = slug and ("-" .. slug) or ""
	return vim.fs.joinpath(vim.fn.stdpath('state'), constants.STATE_DIR, dir .. suffix)
end

--- Find the marks list buffer id if it is already open.
function M.find_buf(dir, slug)
	local file = M.marks_file(dir, slug)
	--- @type integer
	return vim.tbl_filter(function(b)
		return vim.api.nvim_buf_get_name(b) == file
	end, vim.api.nvim_list_bufs())[1]
end

--- Create the marks list buffer.
function M.create_buf(dir, slug)
	local b = vim.api.nvim_create_buf(false, true)
	-- local b = vim.api.nvim_create_buf(true, false) -- For debugging

	local file = M.marks_file(dir, slug)
	-- TODO not sure this is the best way set the file for the buf, but oh well.
	vim.api.nvim_buf_call(b, function()
		vim.cmd("e " .. file:gsub("%%", "\\%%"))
	end)
	vim.api.nvim_set_option_value('filetype', constants.FILETYPE, {buf = b})
	vim.api.nvim_set_option_value('swapfile', false, {buf = b})

	-- Map enter in the marks list to open the file.
	vim.keymap.set('n', '<enter>', function()
		local linenum = vim.api.nvim_win_get_cursor(0)[1]
		M.nav(linenum)()
	end, { buffer = b })
	-- Esc closes the marks list.
	vim.keymap.set('n', '<esc>', function() vim.cmd('silent x') end, { buffer = b })

	vim.api.nvim_create_autocmd({"BufWritePost"}, {
		callback = M.track_bufs,
		buffer = b,
		group = constants.AUGROUP_MAIN,
	})

	return b
end

--- Gets the marks list buffer number (or creates one if it doesn't exist) and the project dir.
--- @return number, string {marks_buf, project_dir}
function M.get_meta()
	local dir, slug = M.key_by()
	dir = vim.fs.normalize(dir)
	local b = M.find_buf(dir, slug) or M.create_buf(dir, slug)
	-- TODO I need to think through how to do this. Files can be pathed in so many ways it's tricky to get right.
	--
	-- Observation: the first time you edit a file, the display name will be the path you typed in. E.g. if you're in ~/.config/nvim/ you might run :e ../../.config/nvim/init.lua and that's the display name. As soon as you :cd anywhere, the file becomes A) the relative path from cwd if the file is under cwd or B) a path starting at ~
	--
	-- The base case is cwd == dir, so nav() should edit the relative path directly from the marks list.
	-- If you're not in the dir, we could either... use an absolute path (not preferred)
	-- dir = (dir == vim.uv.cwd()) and "" or dir
	return b, dir
end

--- Parse a line from the marks list.
--- @param line string
function M.parse_line(line)
	line = (line or vim.api.nvim_get_current_line()):gsub("#.*", "")
	local tokens = vim.split(line, " ")
	local last = tokens[#tokens]
	local pos = nil
	local file = line

	if last:match("^[0-9]+:[0-9]+$") then
		file = vim.iter(tokens):slice(1, #tokens - 1):join(" ")
		pos = vim.iter(vim.split(last, ":")):map(tonumber):totable()
	else
		pos = { 1 , 0 }
	end

	return {
		file = file,
		pos = pos,
	}

end

--- Navigate to a marks list entry.
function M.nav(i)
	return function()
		local b, d = M.get_meta()
		if not vim.api.nvim_buf_is_loaded(b) then
			vim.fn.bufload(b)
		end
		if b == 0 then
			return
		end
		local linetext = vim.api.nvim_buf_get_lines(b, i-1, i, false)[1]
		if (linetext == nil or linetext == "") then
			return
		end
		local x = M.parse_line(linetext)
		if x.file == '--' then
			return
		end
		if b == vim.api.nvim_get_current_buf() then
			vim.cmd('silent x')
		end
		vim.cmd.e(x.file)
		vim.api.nvim_win_set_cursor(0, x.pos)
	end
end

--- Set up the hooks that keep marks up to date.
function M.track_bufs()
	-- We keep them in a group to clear them all at once. When the marks list
	-- is modified, we rebuild them all.
	vim.api.nvim_clear_autocmds({ group = constants.AUGROUP_BUFS })

	local b, d = M.get_meta()
	vim.iter(vim.api.nvim_buf_get_lines(b, 0, -1, false))
		:map(function(l) return M.parse_line(l).file end)
		:enumerate()
		:filter(function(_, f) return f ~= "" end)
		:each(function(i, file)
			vim.api.nvim_create_autocmd({"BufLeave"}, {
				callback = function()
					local pos = vim.api.nvim_win_get_cursor(0)
					if not vim.api.nvim_buf_is_loaded(b) then
						vim.fn.bufload(b)
					end
					local updated = ("%s %d:%d"):format(file, pos[1], pos[2])
					vim.api.nvim_buf_call(b, function() vim.cmd('silent e') end)
					vim.api.nvim_buf_set_lines(b, i-1, i, false, { updated })
					vim.api.nvim_buf_call(b, function() vim.cmd('silent w') end)
				end,
				pattern = vim.startswith(file, '/') and file or vim.fs.joinpath(d, file),
				group = constants.AUGROUP_BUFS,
			})
		end)
end

--- Add the current location to the marks list
function M.mark()
	local b, d = M.get_meta()
	if not vim.api.nvim_buf_is_loaded(b) then
		vim.fn.bufload(b)
	end

	vim.api.nvim_buf_call(b, function() vim.cmd('silent e') end)
	local lines = vim.api.nvim_buf_get_lines(b, 0, -1, false)
	local fromto
	if (#lines == 1 and lines[1] == "") then
		-- The buffer is empty, overwite instead of appending.
		fromto = {0, 1}
	else
		-- Append before the first --, or the end of the buffer.
		local i = 0
		for k, l in pairs(lines) do
			if l == "--" then
				break
			end
			i = i + 1
		end
		fromto = {i, i}
	end

	local name = vim.api.nvim_buf_get_name(0):gsub(d:gsub("-", "%%-") .. "/", "")
	vim.api.nvim_buf_set_lines(b, fromto[1], fromto[2], false, { name })
	vim.api.nvim_buf_call(b, function() vim.cmd("silent w") end)
	M.track_bufs()
end

--- Open a window for the marks list.
function M.window()

	local height = 10;

	local b, d = M.get_meta()

	-- Close window if already open.
	if vim.api.nvim_get_current_buf() == b then
		vim.cmd('silent x')
		return
	end

	vim.fn.bufload(b)
	local width = vim.iter(vim.api.nvim_buf_get_lines(b, 0, -1, false))
		:fold(80, function(acc, line)
			return math.max(acc, #line)
		end) + 5

	local win = vim.api.nvim_open_win(b, true, {
		relative  = "editor",
		title     = {{" Blowdart ", "Normal"}},
		title_pos = "center",
		row       = math.floor(((vim.o.lines - height) / 2) - 1),
		col       = math.floor((vim.o.columns - width) / 2),
		width     = width,
		height    = height,
		style     = "minimal",
		border    = "rounded",
	})
	vim.api.nvim_set_option_value('number', true, { win = win })

	-- Close the window if it loses focus
	vim.api.nvim_create_autocmd({"BufLeave"}, {
		callback = function()
			vim.api.nvim_win_close(win, true)
		end,
		buffer = b,
		once = true,
	})
end

return M
