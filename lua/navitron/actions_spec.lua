describe('actions', function()
  local actions = require('navitron.actions')
  local navitron = require('navitron')
  local original_confirm = vim.fn.confirm
  local original_notify = vim.notify
  local original_input = vim.ui.input
  local dir, message

  --- Answer the next prompts with the given text.
  local function answer(text)
    rawset(vim.ui, 'input', function(_, callback)
      callback(text)
    end)
  end

  before_each(function()
    dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. '/sub/nested', 'p')
    vim.fn.writefile({}, dir .. '/sub/nested/file')
    vim.fn.writefile({}, dir .. '/file.txt')

    navitron.setup()
    navitron.open(dir)

    rawset(vim.fn, 'confirm', function()
      return 1
    end)

    message = nil
    rawset(vim, 'notify', function(text)
      message = text
    end)
  end)

  after_each(function()
    rawset(vim.fn, 'confirm', original_confirm)
    rawset(vim, 'notify', original_notify)
    rawset(vim.ui, 'input', original_input)
    vim.cmd('silent! %bwipeout!')
    vim.fn.delete(dir, 'rf')
  end)

  describe('delete', function()
    it('removes directories and refreshes the listing', function()
      actions.delete()

      assert.equal('file.txt', vim.fn.getline(1))
      assert.is_nil(vim.uv.fs_stat(dir .. '/sub'))
    end)

    it('removes links without touching their target', function()
      vim.uv.fs_symlink(dir .. '/sub', dir .. '/link')
      require('navitron.render').render()
      vim.fn.cursor(3, 1)
      actions.delete()

      assert.equal(2, vim.fn.line('$'))
      assert.is_nil(vim.uv.fs_lstat(dir .. '/link'))
      assert.is_not_nil(vim.uv.fs_stat(dir .. '/sub/nested/file'))
    end)

    it('takes names literally', function()
      vim.fn.mkdir(dir .. '/sub/$HOME')
      vim.fn.writefile({}, dir .. '/sub/$HOME/file')
      actions.delete()

      assert.is_nil(message)
      assert.is_nil(vim.uv.fs_stat(dir .. '/sub'))
    end)

    it('reports failures', function()
      vim.uv.fs_chmod(dir, tonumber('555', 8))
      vim.fn.cursor(2, 1)
      actions.delete()
      vim.uv.fs_chmod(dir, tonumber('755', 8))

      assert.is_not_nil(message)
      assert.equal('file.txt', vim.fn.getline(2))
    end)
  end)

  describe('without overwriting existing files', function()
    before_each(function()
      vim.fn.writefile({ 'precious' }, dir .. '/taken')
      require('navitron.render').render()
      vim.fn.cursor(2, 1)
      assert.equal('file.txt', vim.fn.getline('.'))
    end)

    after_each(function()
      assert.equal('Navitron: Already exists: ' .. dir .. '/taken', message)
      assert.same({ 'precious' }, vim.fn.readfile(dir .. '/taken'))
      assert.is_not_nil(vim.uv.fs_stat(dir .. '/file.txt'))
    end)

    it('creates files', function()
      answer('taken')
      actions.new_file()
    end)

    it('creates directories', function()
      answer('taken')
      actions.new_directory()
    end)

    it('renames', function()
      answer('taken')
      actions.rename()
    end)

    it('moves', function()
      answer(dir .. '/taken')
      actions.move()
    end)
  end)

  it('creates a new file', function()
    answer('fresh.txt')
    actions.new_file()

    assert.is_nil(message)
    assert.equal('fresh.txt', vim.fn.getline('.'))
  end)

  it('renames the entry and follows it', function()
    vim.fn.cursor(2, 1)
    answer('a.txt')
    actions.rename()

    assert.is_nil(message)
    assert.equal('a.txt', vim.fn.getline('.'))
    assert.is_nil(vim.uv.fs_stat(dir .. '/file.txt'))
  end)

  it('moves relative to the listing, creating directories', function()
    vim.fn.cursor(2, 1)
    answer('new/place/file.txt')
    actions.move()

    assert.is_nil(message)
    assert.is_not_nil(vim.uv.fs_stat(dir .. '/new/place/file.txt'))
  end)

  it('ignores empty names and names that did not change', function()
    vim.fn.cursor(2, 1)
    for _, name in ipairs({ '', 'file.txt' }) do
      answer(name)
      actions.rename()
    end

    assert.is_nil(message)
    assert.equal('file.txt', vim.fn.getline('.'))
  end)

  it('reports failed moves', function()
    vim.fn.cursor(2, 1)
    -- A file can't be a parent directory.
    vim.fn.writefile({}, dir .. '/blocker')
    answer(dir .. '/blocker/file.txt')
    actions.move()

    assert.is_truthy(message and message:find("Couldn't move", 1, true))
    assert.is_not_nil(vim.uv.fs_stat(dir .. '/file.txt'))
  end)
end)
