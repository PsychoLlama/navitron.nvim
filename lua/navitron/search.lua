--- Display order for each entry type.
local TYPE_ORDER = {
  directory = 1,
  file = 2,
  link = 3,
  socket = 4,
  block = 5,
  char = 6,
  fifo = 7,
  unknown = 8,
}

--- A single filesystem entry within a directory listing.
--- @class navitron.Entry
--- @field type string The libuv type (e.g. 'directory', 'file', 'link').
--- @field path string Absolute path to the entry.
--- @field name string The entry's basename.
--- @field pretty_name string The basename, decorated for display.
--- @field target? string For links, the raw target as stored on disk.

--- @param entry1 navitron.Entry
--- @param entry2 navitron.Entry
local function comes_before(entry1, entry2)
  if entry1.type ~= entry2.type then
    return TYPE_ORDER[entry1.type] < TYPE_ORDER[entry2.type]
  end

  return entry1.pretty_name < entry2.pretty_name
end

--- Enumerate a directory and return a list of results.
--- @param directory string
--- @return navitron.Entry[]
return function(directory)
  local entries = {}
  local prefix = directory:gsub('/*$', '') .. '/'

  -- `plain` keeps directories named like `$HOME` or `~` from expanding.
  for name, type in vim.fs.dir(directory, { plain = true }) do
    --- @type navitron.Entry
    local entry = {
      type = TYPE_ORDER[type] and type or 'unknown',
      path = prefix .. name,
      name = name,
      pretty_name = name,
    }

    if type == 'directory' then
      entry.pretty_name = name .. '/'
    elseif type == 'link' then
      entry.target = vim.uv.fs_readlink(entry.path) or '?'
    end

    table.insert(entries, entry)
  end

  table.sort(entries, comes_before)

  return entries
end
