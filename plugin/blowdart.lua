
-- WARNING: duplicated from constants.lua
local constants = {
	AUGROUP_MAIN = "blowdart",
	AUGROUP_BUFS = "blowdart_bufs",
	FILETYPE = "blowdart",
	STATE_DIR = "blowdart",
}

vim.api.nvim_create_augroup(constants.AUGROUP_MAIN, { clear = true })
vim.api.nvim_create_augroup(constants.AUGROUP_BUFS, { clear = true })

local function setup()
	local d = vim.fs.joinpath(vim.fn.stdpath('state'), constants.STATE_DIR)
	local exists = vim.uv.fs_stat(d)
	if not exists then vim.fn.mkdir(d, "p") end
	require('blowdart.app').track_bufs()
end

-- I've way over optimized the startup here, but here's how it works...
-- Setting up buffer tracking is a bit expensive so we'll wait until after
-- the first buffer has been entered. Pretty straight forward in the normal
-- case.
-- However for development, since my dev plugin will reload this file whenever
-- I'm devving, I DON'T want to wait for a BufEnter event to do tracking.
-- Instead I'll have my devhook function do it, and since that overwrites the
-- bufs augroup, this won't run again.
vim.api.nvim_create_autocmd({"BufEnter"}, {
	group = constants.AUGROUP_BUFS,
	callback = setup,
	once = true,
})
