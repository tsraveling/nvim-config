-- Shared 80% centered markdown float. Used by slate (TODOs) and kb
-- (knowledgebase, cheatsheets).
local M = {}

local function float_config()
  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)

  return {
    relative = 'editor',
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = 'minimal',
    border = 'rounded',
  }
end

-- Writing/discarding has to target buf and win explicitly: vim.ui.select hands
-- focus to the picker, so the callback can't rely on the float still being current.
local function finish(action, win, buf)
  if action == 'save' then
    vim.api.nvim_buf_call(buf, function() vim.cmd('write') end)
  elseif action == 'discard' then
    vim.api.nvim_buf_call(buf, function() vim.cmd('edit!') end)
  end
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_close(win, true)
  end
end

local function close_handler(win, buf, confirm_dirty)
  return function()
    if not vim.bo[buf].modified then
      finish('none', win, buf)
      return
    end

    if not confirm_dirty then
      finish('save', win, buf)
      return
    end

    vim.ui.select({ 'Save', 'Discard', 'Cancel' }, { prompt = 'Save changes?' }, function(choice)
      if choice == 'Save' then
        finish('save', win, buf)
      elseif choice == 'Discard' then
        finish('discard', win, buf)
      end
    end)
  end
end

-- Moves the float's buffer into a split, preserving cursor, then drops the
-- float-only keymaps.
local function to_split(win, buf, split_cmd)
  return function()
    local cursor = vim.api.nvim_win_get_cursor(win)

    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end

    vim.cmd(split_cmd)
    local new_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(new_win, buf)
    pcall(vim.api.nvim_win_set_cursor, new_win, cursor)

    vim.wo[new_win].wrap = true
    vim.wo[new_win].number = true
    vim.wo[new_win].relativenumber = true
    vim.wo[new_win].signcolumn = 'yes'

    pcall(vim.keymap.del, 'n', 'q', { buffer = buf })
    pcall(vim.keymap.del, 'n', '<leader>/v', { buffer = buf })
    pcall(vim.keymap.del, 'n', '<leader>/h', { buffer = buf })
  end
end

-- opts: confirm_dirty, line
function M.open(path, opts)
  opts = opts or {}

  local placeholder = vim.api.nvim_create_buf(false, false)
  local win = vim.api.nvim_open_win(placeholder, true, float_config())

  vim.cmd('edit ' .. vim.fn.fnameescape(path))

  -- after :edit, since the load resets window-local options
  vim.wo[win].winblend = 10
  vim.wo[win].wrap = true
  vim.wo[win].number = true
  vim.wo[win].relativenumber = true
  vim.wo[win].signcolumn = 'yes'

  vim.cmd('setlocal filetype=markdown')

  local buf = vim.api.nvim_get_current_buf()
  vim.keymap.set('n', 'q', close_handler(win, buf, opts.confirm_dirty),
    { buffer = buf, nowait = true, desc = 'Close float' })

  -- same-length buffer-local maps shadow the global <leader>/v, /h
  vim.keymap.set('n', '<leader>/v', to_split(win, buf, 'botright vsplit'),
    { buffer = buf, desc = 'Move float into vertical split' })
  vim.keymap.set('n', '<leader>/h', to_split(win, buf, 'botright split'),
    { buffer = buf, desc = 'Move float into horizontal split' })

  -- lazy require: slate requires this module at load time
  local ok, slate = pcall(require, 'modules.slate')
  if ok and slate.attach_checkboxes then
    slate.attach_checkboxes(buf)
  end

  if opts.line then
    pcall(vim.api.nvim_win_set_cursor, win, { opts.line, 0 })
    vim.cmd('normal! zz')
  end

  return win, buf
end

-- opts: confirm_dirty, line, template, prompt_create
function M.open_or_create(path, opts)
  opts = opts or {}

  if vim.fn.filereadable(path) == 1 then
    return M.open(path, opts)
  end

  local function create()
    vim.fn.mkdir(vim.fn.fnamemodify(path, ':h'), 'p')
    local file = io.open(path, 'w')
    if not file then
      vim.notify('Could not create ' .. path, vim.log.levels.ERROR)
      return
    end
    file:write(opts.template or '')
    file:close()
    M.open(path, opts)
  end

  if not opts.prompt_create then
    create()
    return
  end

  vim.ui.select({ 'Yes', 'No' }, {
    prompt = 'Create new file at ' .. path .. '?',
  }, function(choice)
    if choice == 'Yes' then create() end
  end)
end

return M
