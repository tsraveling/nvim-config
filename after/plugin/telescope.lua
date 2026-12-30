vim.g.dictionary_api_key = "d92b14a9-d927-4334-9c0f-8b6e67360bab"


local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>pf", builtin.find_files, {})

-- returns project _spec dir if it exists, else nil (notifies)
local function spec_dir()
  local dir = vim.fn.getcwd() .. "/_spec"
  if vim.fn.isdirectory(dir) == 0 then
    vim.notify("No /_spec folder in this project", vim.log.levels.WARN)
    return nil
  end
  return dir
end

-- find markdown files in _spec (never git committed, so search all)
vim.keymap.set("n", "<leader>ps", function()
  local dir = spec_dir()
  if not dir then return end
  builtin.find_files({
    cwd = dir,
    find_command = { "rg", "--files", "--no-ignore", "--glob", "*.md" },
  })
end)

-- prompt for filename, auto-append .md, open (creating if needed)
vim.keymap.set("n", "<leader>pS", function()
  local dir = spec_dir()
  if not dir then return end
  vim.ui.input({ prompt = "Spec file >" }, function(name)
    if not name or name == "" then return end
    if not name:match("%.md$") then
      name = name .. ".md"
    end
    vim.cmd.edit(vim.fn.fnameescape(dir .. "/" .. name))
  end)
end)
vim.keymap.set("n", "<leader>ss", function()
  vim.ui.input({ prompt = "Grep >" }, function(search)
    builtin.grep_string({
      search = search,
      -- godot scene/resource files are noise here; <leader>sa still sees them
      additional_args = {
        "--smart-case",
        "--glob=!*.tres",
        "--glob=!*.tscn",
        "--glob=!*.import",
        "--glob=!*.uid",
      },
    });
  end)
end)
vim.keymap.set("n", "<leader>si", function()
  vim.ui.input({ prompt = "Grep in current folder >" }, function(search)
    builtin.grep_string({
      search = search,
      additional_args = { "--smart-case" },
      cwd = vim.fn.expand("%:p:h")
    })
  end)
end)
vim.keymap.set("n", "<leader>pr", function()
  require 'telescope.builtin'.registers {}
end)
vim.keymap.set("n", "<leader>sa", function()
  vim.ui.input({ prompt = "Grep >" }, function(search)
    builtin.grep_string({
      search = search,
      additional_args = { "--no-ignore" } -- This will include .gitignore'd files
    });
  end)
end)
vim.keymap.set("n", "<leader>sS", builtin.resume, { desc = "Resume last telescope search" })

vim.keymap.set("n", "<leader>*", function()
  builtin.grep_string()
end)

require("telescope").setup({
  extensions = {
    ["ui-select"] = {
      require("telescope.themes").get_dropdown({}),
    },
  },
})
require("telescope").load_extension("ui-select")
