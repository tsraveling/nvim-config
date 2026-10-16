local M = {}

-- Configuration for the floating window
local function create_float_config()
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

-- Pattern to match markdown checkbox
local checkbox_pattern = "^(%s*[-*+]%s*%[)[%s*xX]?(])"

local function is_checkbox(line)
  local prefix, suffix = line:match(checkbox_pattern)
  return prefix ~= nil and suffix ~= nil
end

local function is_checked(line)
  return line:match("^%s*[-*+]%s*%[[xX]%]") ~= nil
end

-- Returns line with its checkbox set to `checked`, or unchanged if not a checkbox
local function set_checkbox(line, checked)
  if not is_checkbox(line) then
    return line
  end
  if checked then
    return (line:gsub("%[%s*%]", "[x]", 1))
  end
  return (line:gsub("%[[xX]%]", "[ ]", 1))
end

-- Function to toggle markdown checkbox state
local function toggle_checkbox()
  local line = vim.api.nvim_get_current_line()
  if is_checkbox(line) then
    vim.api.nvim_set_current_line(set_checkbox(line, not is_checked(line)))
  end
end

-- Toggles every checkbox in the visual selection together: check all unless
-- they are already all checked, in which case uncheck all.
local function toggle_checkbox_range()
  local start_line = math.min(vim.fn.line('v'), vim.fn.line('.'))
  local end_line = math.max(vim.fn.line('v'), vim.fn.line('.'))

  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'n', false)

  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

  local found, all_checked = false, true
  for _, line in ipairs(lines) do
    if is_checkbox(line) then
      found = true
      if not is_checked(line) then
        all_checked = false
      end
    end
  end
  if not found then
    return
  end

  local target = not all_checked
  for i, line in ipairs(lines) do
    lines[i] = set_checkbox(line, target)
  end

  vim.api.nvim_buf_set_lines(0, start_line - 1, end_line, false, lines)
end

local function find_project_todo()
  -- Try to find git root first
  local git_root = vim.fn.system('git rev-parse --show-toplevel 2>/dev/null'):gsub('\n', '')

  -- If we're in a git repo, use that path
  if vim.v.shell_error == 0 then
    return git_root .. '/TODO.md'
  end

  -- Fallback to current working directory
  return vim.fn.getcwd() .. '/TODO.md'
end

local function open_todo_window(todo_path)
  local buf = vim.api.nvim_create_buf(false, false)
  local win = vim.api.nvim_open_win(buf, true, create_float_config())

  vim.cmd('edit ' .. vim.fn.fnameescape(todo_path))

  -- Set window options
  vim.wo[win].winblend = 10
  vim.wo[win].wrap = true
  vim.wo[win].number = true
  vim.wo[win].relativenumber = true
  vim.wo[win].signcolumn = 'yes'

  -- Set markdown filetype
  vim.cmd('setlocal filetype=markdown')

  -- Add keymaps
  local loaded_buf = vim.api.nvim_get_current_buf()
  vim.keymap.set('n', 'q', function()
    vim.cmd('write')
    vim.cmd('quit')
  end, { buffer = loaded_buf })

  vim.keymap.set('n', '<CR>', toggle_checkbox, {
    desc = "Toggle markdown checkbox",
    buffer = true
  })

  vim.keymap.set('x', '<CR>', toggle_checkbox_range, {
    desc = "Toggle markdown checkboxes in selection",
    buffer = true
  })
end

-- Opens path in the float, prompting to create it with `template` if missing
local function open_or_create(path, template)
  if vim.fn.filereadable(path) == 1 then
    open_todo_window(path)
    return
  end

  vim.ui.select({ 'Yes', 'No' }, {
    prompt = 'Create new file at ' .. path .. '?',
  }, function(choice)
    if choice ~= 'Yes' then
      return
    end

    vim.fn.mkdir(vim.fn.fnamemodify(path, ':h'), 'p')

    local file = io.open(path, 'w')
    if file then
      file:write(template)
      file:close()
      open_todo_window(path)
    end
  end)
end

function M.setup()
  vim.keymap.set('n', '<leader>td', function()
    open_or_create(find_project_todo(), '# Project TODO\n\n')
  end, { desc = "Open project TODO.md" })

  vim.keymap.set('n', '<leader>tw', function()
    open_or_create(vim.fn.expand('~/notes/DECK.md'), '# Admin\n\n')
  end, { desc = "Open global DECK.md" })

  vim.keymap.set('n', '<leader>tD', function()
    open_or_create(vim.fn.expand('~/notes/TODAY.md'))
  end, { desc = "Open global TODAY.md" })

  -- Create autocommand for ALL markdown files, not just the TODO buffer
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function()
      vim.keymap.set('n', '<CR>', toggle_checkbox, {
        desc = "Toggle markdown checkbox",
        buffer = true
      })
      vim.keymap.set('x', '<CR>', toggle_checkbox_range, {
        desc = "Toggle markdown checkboxes in selection",
        buffer = true
      })
    end,
  })
end

return M
