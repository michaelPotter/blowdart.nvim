# Blowdart

Like harpoon but less fancy.

Harpoon's UI is a simulated file built from persisted state. Blowdart's UI is
its actual state file. How is that better? Not sure it is, but it was simpler
to implement and becomes simpler to integrate with.

Here's my config:
``` lua
vim.keymap.set('n', '<leader>ha', require('blowdart').window)
vim.keymap.set('n', '<leader>ma', require('blowdart').mark)

vim.keymap.set('n', '<space>j', require('blowdart').nav(1))
vim.keymap.set('n', '<space>k', require('blowdart').nav(2))
vim.keymap.set('n', '<space>l', require('blowdart').nav(3))
vim.keymap.set('n', '<space>;', require('blowdart').nav(4))
vim.keymap.set('n', '<space>u', require('blowdart').nav(5))
vim.keymap.set('n', '<space>i', require('blowdart').nav(6))
vim.keymap.set('n', '<space>o', require('blowdart').nav(7))
vim.keymap.set('n', '<space>p', require('blowdart').nav(8))
```
