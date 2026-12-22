local M = {}

--- Entries drawn in each Navitron buffer, one per line, keyed by buffer.
---
--- Kept out of `vim.b` because every access there copies the whole list between
--- Lua and Vimscript, which adds up quickly in large directories.
--- @type table<integer, navitron.Entry[]>
local listings = {}

vim.api.nvim_create_autocmd('BufWipeout', {
  group = vim.api.nvim_create_augroup('navitron.listing', {}),
  callback = function(event)
    listings[event.buf] = nil
  end,
})

--- Get the entries shown in the current buffer.
--- @return navitron.Entry[]
function M.get()
  return listings[vim.api.nvim_get_current_buf()] or {}
end

--- Set the entries shown in the current buffer.
--- @param entries navitron.Entry[]
function M.set(entries)
  listings[vim.api.nvim_get_current_buf()] = entries
end

return M
