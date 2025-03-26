local app = require('blowdart.app')
local constants = require('blowdart.constants')

local M = {
	window = app.window,
	mark = app.mark,
	nav = app.nav,
}

function M.devhook()
	vim.keymap.set('n', '<leader>ha', require('blowdart.app').window)
	vim.keymap.set('n', '<leader>ma', require('blowdart.app').mark)

	local nav = require('blowdart.app').nav

	vim.keymap.set('n', '<space>j', nav(1))
	vim.keymap.set('n', '<space>k', nav(2))
	vim.keymap.set('n', '<space>l', nav(3))
	vim.keymap.set('n', '<space>;', nav(4))
	vim.keymap.set('n', '<space>u', nav(5))
	vim.keymap.set('n', '<space>i', nav(6))
	vim.keymap.set('n', '<space>o', nav(7))
	vim.keymap.set('n', '<space>p', nav(8))

	app.track_bufs()
end

function M.devhook_cleanup()
	-- Delete the buffer
	vim.iter(vim.api.nvim_list_bufs())
		:filter(function(b)
			return vim.api.nvim_get_option_value('filetype', {buf = b}) == constants.FILETYPE
		end)
		:each(function(b)
			vim.api.nvim_buf_delete(b, { force = true })
		end)

end

return M
