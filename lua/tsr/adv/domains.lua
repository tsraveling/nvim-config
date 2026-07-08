-- H/T @umurgdk@mastodon.social <3

-- Region tags: `@region domain:subject`, e.g. `@region gameplay:movement`.
-- Vim regex for in-buffer matching; rg regex for the telescope search.
local VIM_PATTERN = [[@region\s\+[[:alnum:]._-]\+:[[:alnum:]._-]\+]]
local RG_PATTERN = [[@region\s+[.\w_-]+:[.\w_-]+]]

-- @region adv:domains

-- Warm mauve background wherever a region tag appears; fg-only variant for lists.
local function set_hl()
  vim.api.nvim_set_hl(0, 'RegionTag', { bg = '#cba6f7', fg = '#1e1e2e', bold = true })
  vim.api.nvim_set_hl(0, 'RegionTagList', { fg = '#cba6f7', bold = true })
end
set_hl()

local function highlight_window()
  for _, m in ipairs(vim.fn.getmatches()) do
    if m.group == 'RegionTag' then return end -- already applied in this window
  end
  vim.fn.matchadd('RegionTag', VIM_PATTERN)
end

local group = vim.api.nvim_create_augroup('RegionTags', { clear = true })
vim.api.nvim_create_autocmd({ 'BufWinEnter', 'WinEnter' }, {
  group = group,
  callback = highlight_window,
})
vim.api.nvim_create_autocmd('ColorScheme', {
  group = group,
  callback = set_hl,
})

-- Apply to any windows already open at load time.
for _, win in ipairs(vim.api.nvim_list_wins()) do
  vim.api.nvim_win_call(win, highlight_window)
end

-- Telescope through every region tag in the project. Custom picker so results
-- show only `domain:subject` (left) with the file:line in gray on the right,
-- sorted alphabetically so a domain's tags group together.
local function browse_regions()
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local entry_display = require('telescope.pickers.entry_display')

  -- --only-matching narrows each hit to just the tag text.
  local raw = vim.fn.systemlist({
    'rg', '--vimgrep', '--no-heading', '--only-matching', '-e', RG_PATTERN, '.',
  })

  local entries = {}
  for _, line in ipairs(raw) do
    local file, lnum, col, matched = line:match('^(.-):(%d+):(%d+):(.*)$')
    if file then
      local tag = matched:gsub('^@region%s+', '')
      table.insert(entries, {
        tag = tag,
        loc = string.format('%s:%s', file, lnum),
        filename = file,
        lnum = tonumber(lnum),
        col = tonumber(col),
      })
    end
  end

  if #entries == 0 then
    vim.notify('No region tags found', vim.log.levels.INFO)
    return
  end

  table.sort(entries, function(a, b)
    if a.tag == b.tag then
      if a.filename == b.filename then return a.lnum > b.lnum end
      return a.filename > b.filename
    end
    return a.tag > b.tag
  end)

  local displayer = entry_display.create({
    separator = '  ',
    items = {
      { width = 40 },
      { remaining = true },
    },
  })

  pickers.new({}, {
    prompt_title = 'Region Tags',
    finder = finders.new_table({
      results = entries,
      entry_maker = function(e)
        return {
          value = e,
          ordinal = e.tag,
          filename = e.filename,
          lnum = e.lnum,
          col = e.col,
          display = function()
            return displayer({
              { e.tag, 'RegionTagList' },
              { e.loc, 'Comment' },
            })
          end,
        }
      end,
    }),
    sorter = conf.generic_sorter({}),
    previewer = conf.grep_previewer({}),
    layout_strategy = 'vertical', -- preview on top, results + prompt below
    layout_config = {
      preview_height = 0.5,
    },
  }):find()
end

vim.api.nvim_create_user_command('BrowseRegions', browse_regions, {})
vim.keymap.set('n', '<leader>jj', browse_regions, { desc = 'Browse region tags' })
