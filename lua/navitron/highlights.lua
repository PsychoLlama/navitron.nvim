local M = {}

--- Highlight groups for each entry type, keyed by `getftype()`.
--- @type table<string, string>
local ENTRY_GROUPS = {
  dir = 'navitronDirectoryEntry',
  file = 'navitronFileEntry',
  link = 'navitronSymlinkEntry',
  socket = 'navitronSocketEntry',
  fifo = 'navitronFifoEntry',
  cdev = 'navitronCharacterDeviceEntry',
  bdev = 'navitronBlockDeviceEntry',
  other = 'navitronUnknownEntry',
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
--- @return string? group Nil if the type is unknown, e.g. it was just deleted.
function M.for_entry(entry)
  local hideable = entry.type == 'dir' or entry.type == 'file'

  if hideable and vim.startswith(entry.name, '.') then
    return 'navitronHiddenEntry'
  end

  return ENTRY_GROUPS[entry.type]
end

return M
