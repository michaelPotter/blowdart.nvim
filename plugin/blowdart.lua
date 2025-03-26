
-- WARNING: duplicated from constants.lua
local constants = {
	AUGROUP_MAIN = "blowdart",
	AUGROUP_BUFS = "blowdart_bufs",
	FILETYPE = "blowdart",
	STATE_DIR = "blowdart",
}

local function setup()
	vim.api.nvim_create_augroup(constants.AUGROUP_MAIN, { clear = true })
	vim.api.nvim_create_augroup(constants.AUGROUP_BUFS, { clear = true })
	local d = vim.fs.joinpath(vim.fn.stdpath('state'), constants.STATE_DIR)
	local exists = vim.uv.fs_stat(d)
	if not exists then vim.fn.mkdir(d, "p") end
	require('blowdart.app').track_bufs()
end

-- Only runs once on startup
vim.api.nvim_create_autocmd({"BufEnter"}, {
	callback = setup,
	once = true,
})
