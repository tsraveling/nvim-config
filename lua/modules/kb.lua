-- Knowledgebase (~/process/kb) and self-authored cheatsheets
-- (~/process/cheatsheets), both opened in the shared markdown float.
local float = require('modules.float')

local M = {}

local KB = vim.fn.expand('~/process/kb')
local CHEATS = vim.fn.expand('~/process/cheatsheets')

local function ensure_dir(dir)
  if vim.fn.isdirectory(dir) == 0 then
    vim.fn.mkdir(dir, 'p')
  end
end

-- "LSP setup" -> "LSPSetup.md", "godot/signals" -> "Godot/Signals.md".
-- Upper-cases each word's first character and never lower-cases the rest, so
-- acronyms survive. Returns nil if nothing usable is left.
local function sanitize_title(title)
  local segments = {}

  for segment in title:gmatch('[^/]+') do
    local words = {}
    for word in segment:gsub('[^%w ]', ''):gmatch('%S+') do
      words[#words + 1] = word:sub(1, 1):upper() .. word:sub(2)
    end
    local joined = table.concat(words)
    if joined ~= '' then
      segments[#segments + 1] = joined
    end
  end

  if #segments == 0 then
    return nil
  end
  return table.concat(segments, '/') .. '.md'
end

-- Telescope's default select is replaced so the picker closes before the float
-- opens, otherwise the two fight over the current window.
local function open_selected(root)
  return function(prompt_bufnr)
    local actions = require('telescope.actions')
    local entry = require('telescope.actions.state').get_selected_entry()
    actions.close(prompt_bufnr)
    if not entry then return end

    -- find_files with a cwd does not reliably populate entry.path
    local path = entry.path or entry.filename or (root .. '/' .. entry.value)
    float.open(path, { confirm_dirty = true, line = entry.lnum })
  end
end

local function attach(root)
  return function()
    require('telescope.actions').select_default:replace(open_selected(root))
    return true
  end
end

local function find_in(root, title)
  ensure_dir(root)
  require('telescope.builtin').find_files({
    prompt_title = title,
    cwd = root,
    find_command = { 'rg', '--files', '--no-ignore', '--iglob', '*.md' },
    attach_mappings = attach(root),
  })
end

local function grep_in(root, title)
  ensure_dir(root)
  require('telescope.builtin').live_grep({
    prompt_title = title,
    cwd = root,
    additional_args = { '--ignore-case' },
    attach_mappings = attach(root),
  })
end

local function new_note()
  vim.ui.input({ prompt = 'KB note title >' }, function(title)
    if not title or title == '' then return end

    local rel = sanitize_title(title)
    if not rel then
      vim.notify('Title has no usable characters', vim.log.levels.WARN)
      return
    end

    local path = KB .. '/' .. rel
    local existed = vim.fn.filereadable(path) == 1
    ensure_dir(vim.fn.fnamemodify(path, ':h'))

    float.open_or_create(path, {
      confirm_dirty = true,
      template = '# ' .. title .. '\n\n',
    })

    vim.notify((existed and 'Opened ' or 'Created ') .. path, vim.log.levels.INFO)
  end)
end

local function open_cheatsheet()
  local ft = vim.bo.filetype
  if ft == '' then
    vim.notify('No filetype — no cheatsheet', vim.log.levels.WARN)
    return
  end

  ensure_dir(CHEATS)
  float.open_or_create(CHEATS .. '/' .. ft .. '.md', {
    confirm_dirty = true,
    template = '# ' .. ft .. '\n\n',
  })
end

M.sanitize_title = sanitize_title

function M.setup()
  vim.keymap.set('n', '<leader>kb', function()
    find_in(KB, 'Knowledgebase')
  end, { desc = 'Knowledgebase: find note' })

  vim.keymap.set('n', '<leader>ks', function()
    grep_in(KB, 'Knowledgebase grep')
  end, { desc = 'Knowledgebase: grep notes' })

  vim.keymap.set('n', '<leader>kB', new_note, { desc = 'Knowledgebase: new note' })

  vim.keymap.set('n', '<leader>kc', open_cheatsheet, { desc = 'Cheatsheet for current filetype' })

  vim.keymap.set('n', '<leader>kC', function()
    find_in(CHEATS, 'Cheatsheets')
  end, { desc = 'Cheatsheet picker' })
end

return M
