local M = {}

--- Set keymaps for the current buffer.
--- TODO: Support keymap descriptions.
function M.init()
  local config = require('navitron.config').get()

  -- Define keymaps. Both keymaps and handlers can be overridden independently
  -- through `setup(...)`.
  for id, bindings in pairs(config.keymaps) do
    vim.keymap.set('n', bindings, config.actions[id], {
      buffer = 0,
      silent = true,
    })
  end
end

return M
