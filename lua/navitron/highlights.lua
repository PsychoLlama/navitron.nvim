local M = {}

--- Highlight groups for each entry type, keyed by libuv type.
--- @type table<string, string>
local ENTRY_GROUPS = {
  directory = 'navitronDirectoryEntry',
  file = 'navitronFileEntry',
  link = 'navitronSymlinkEntry',
  socket = 'navitronSocketEntry',
  fifo = 'navitronFifoEntry',
  char = 'navitronCharacterDeviceEntry',
  block = 'navitronBlockDeviceEntry',
  unknown = 'navitronUnknownEntry',
}

--- Fallbacks for groups the user or colorscheme hasn't defined.
local DEFAULT_LINKS = {
  navitronDirectoryEntry = 'Directory',
  navitronFileEntry = 'Normal',
  navitronSymlinkEntry = 'Structure',
  navitronHiddenEntry = 'Comment',

  -- Unusual, but not too unusual.
  navitronSocketEntry = 'Constant',
  navitronFifoEntry = 'Constant',

  -- Likely to happen if you explore /dev
  navitronCharacterDeviceEntry = 'Substitute',
  navitronBlockDeviceEntry = 'Substitute',
  navitronUnknownEntry = 'Normal',
}

--- Define the default highlight groups. Never overrides existing ones.
function M.define()
  for group, target in pairs(DEFAULT_LINKS) do
    vim.api.nvim_set_hl(0, group, { default = true, link = target })
  end
end

--- Choose the highlight group for an entry.
--- @param entry navitron.Entry
--- @return string group
function M.for_entry(entry)
  local hideable = entry.type == 'directory' or entry.type == 'file'

  if hideable and vim.startswith(entry.name, '.') then
    return 'navitronHiddenEntry'
  end

  return ENTRY_GROUPS[entry.type]
end

return M
