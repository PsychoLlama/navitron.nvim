describe('actions', function()
  local actions = require('navitron.actions')
  local navitron = require('navitron')
  local original_confirm = vim.fn.confirm
  local original_notify = vim.notify
  local dir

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
  end)

  after_each(function()
    rawset(vim.fn, 'confirm', original_confirm)
    rawset(vim, 'notify', original_notify)
    vim.cmd('silent! %bwipeout!')
    vim.fn.delete(dir, 'rf')
  end)

  describe('delete', function()
    it('removes directories and refreshes the listing', function()
      actions.delete()

      assert.is_true(vim.wait(5000, function()
        return vim.fn.getline(1) == 'file.txt'
      end, 5))
      assert.is_nil(vim.uv.fs_stat(dir .. '/sub'))
    end)

    it('removes links without touching their target', function()
      vim.uv.fs_symlink(dir .. '/sub', dir .. '/link')
      require('navitron.render').render()
      vim.fn.cursor(3, 1)
      actions.delete()

      assert.is_true(vim.wait(5000, function()
        return vim.fn.line('$') == 2
      end, 5))
      assert.is_nil(vim.uv.fs_lstat(dir .. '/link'))
      assert.is_not_nil(vim.uv.fs_stat(dir .. '/sub/nested/file'))
    end)

    it('refreshes the right buffer after navigating away', function()
      local buffer = vim.api.nvim_get_current_buf()
      actions.delete()
      vim.cmd.enew()

      assert.is_true(vim.wait(5000, function()
        return vim.fn.getbufline(buffer, 1)[1] == 'file.txt'
      end, 5))
      assert.equal('', vim.fn.getline(1))
    end)

    it('reports failures', function()
      local message
      rawset(vim, 'notify', function(text)
        message = text
      end)

      vim.uv.fs_chmod(dir, tonumber('555', 8))
      vim.fn.cursor(2, 1)
      actions.delete()
      vim.wait(5000, function()
        return message ~= nil
      end, 5)
      vim.uv.fs_chmod(dir, tonumber('755', 8))

      assert.is_not_nil(message)
      assert.equal('file.txt', vim.fn.getline(2))
    end)
  end)
end)
