local float = require('modules.float')

local M = {}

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

function M.attach_checkboxes(buf)
  vim.keymap.set('n', '<CR>', toggle_checkbox, {
    desc = "Toggle markdown checkbox",
    buffer = buf,
  })
  vim.keymap.set('x', '<CR>', toggle_checkbox_range, {
    desc = "Toggle markdown checkboxes in selection",
    buffer = buf,
  })
end

local function find_project_todo()
  local git_root = vim.fn.system('git rev-parse --show-toplevel 2>/dev/null'):gsub('\n', '')

  if vim.v.shell_error == 0 then
    return git_root .. '/TODO.md'
  end

  return vim.fn.getcwd() .. '/TODO.md'
end

function M.setup()
  vim.keymap.set('n', '<leader>td', function()
    float.open_or_create(find_project_todo(), {
      template = '# Project TODO\n\n',
      prompt_create = true,
    })
  end, { desc = "Open project TODO.md" })

  vim.keymap.set('n', '<leader>tw', function()
    float.open_or_create(vim.fn.expand('~/notes/DECK.md'), {
      template = '# Admin\n\n',
      prompt_create = true,
    })
  end, { desc = "Open global DECK.md" })

  vim.keymap.set('n', '<leader>tD', function()
    float.open_or_create(vim.fn.expand('~/notes/TODAY.md'), { prompt_create = true })
  end, { desc = "Open global TODAY.md" })

  vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function(args)
      M.attach_checkboxes(args.buf)
    end,
  })
end

return M
