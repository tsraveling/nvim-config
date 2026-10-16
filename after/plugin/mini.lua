local mini_files = require('mini.files')

mini_files.setup({
  auto_open = false,
  windows = {
    preview = true,
    width_focus = 30,
    width_preview = 60,
  },
  mappings = {
    synchronize = "w",
    go_in_plus = "<CR>",
  },
})

-- reveal entry under cursor in Finder
local finder_open = function()
  local fs_entry = mini_files.get_fs_entry()
  if not fs_entry then return end
  vim.fn.system({ "open", "-R", fs_entry.path })
end

-- open the directory currently being browsed in Finder
local finder_open_cwd = function()
  local fs_entry = mini_files.get_fs_entry()
  if not fs_entry then return end
  local dir = fs_entry.fs_type == "directory" and fs_entry.path or vim.fs.dirname(fs_entry.path)
  vim.fn.system({ "open", dir })
end

vim.keymap.set("n", "-", function()
  local buf_name = vim.api.nvim_buf_get_name(0)
  local path = vim.fn.filereadable(buf_name) == 1 and buf_name or vim.fn.getcwd()
  mini_files.open(path)
  mini_files.reveal_cwd()
end, { desc = "Open Mini Files" })

vim.api.nvim_create_autocmd("User", {
  pattern = "MiniFilesBufferCreate",
  callback = function(args)
    local buf_id = args.data.buf_id
    -- Tweak left-hand side of mapping to your liking
    vim.keymap.set("n", "-", mini_files.close, { buffer = buf_id })
    vim.keymap.set("n", "<leader>o", finder_open, { buffer = buf_id, desc = "Reveal in Finder" })
    vim.keymap.set("n", "<leader>O", finder_open_cwd, { buffer = buf_id, desc = "Open dir in Finder" })
  end,
})
