-- clipboard image -> file on disk -> markup at cursor

local M = {}

local IMAGE_EXTS = {
  png = true, jpg = true, jpeg = true, gif = true, webp = true,
  svg = true, avif = true, bmp = true, tif = true, tiff = true, pdf = true,
}

-- img-clip only appends its extension when fnamemodify(":e") is empty, and any
-- dot in the name defeats that ("v1.2-diagram" parses as ext "2-diagram").
-- A trailing dot makes ":e" empty again while ":r" keeps the whole name.
local function allow_auto_ext(name)
  local ext = vim.fn.fnamemodify(name, ":e"):lower()
  if IMAGE_EXTS[ext] or name:sub(-1) == "." then
    return name
  end
  return name .. "."
end

-- "![caption](path)" for markdown-ish, else plain path
local function template_for(ft, caption)
  if caption == "" then
    return nil
  end
  if ft == "markdown" or ft == "vimwiki" or ft == "quarto" then
    return "![" .. caption .. "]($FILE_PATH)"
  elseif ft == "html" then
    return '<img src="$FILE_PATH" alt="' .. caption .. '">'
  end
  return nil
end

local function do_paste(path, caption)
  local dir = vim.fn.fnamemodify(path, ":h")
  local name = vim.fn.fnamemodify(path, ":t")
  if dir == "." then dir = "" end
  if name == "" then name = os.date("%Y-%m-%d-%H-%M-%S") end
  name = allow_auto_ext(name)

  local opts = {
    dir_path = dir,
    file_name = name,
    relative_to_current_file = true,
    prompt_for_file_name = false,
    use_cursor_in_template = false,
    insert_mode_after_paste = false,
  }

  local template = template_for(vim.bo.filetype, caption)
  if template then
    opts.template = template
  end

  -- img-clip always puts the markup linewise below the cursor line; if the
  -- cursor sat on a blank line, drop it so the image lands where it was
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local blank = vim.api.nvim_get_current_line():match("^%s*$") ~= nil

  local ok, res = pcall(require("img-clip").paste_image, opts)
  if not ok then
    vim.notify("img paste failed: " .. tostring(res), vim.log.levels.ERROR)
    return
  elseif res == false then
    vim.notify("No image in clipboard", vim.log.levels.WARN)
    return
  end

  if blank then
    vim.api.nvim_buf_set_lines(0, row - 1, row, false, {})
  end
end

-- prompt for path, then caption, then paste
M.paste = function()
  vim.ui.input({
    prompt = "Image path (relative to this file): ",
    default = "assets/",
    completion = "file",
  }, function(path)
    if not path or path == "" then return end
    vim.ui.input({ prompt = "Caption: " }, function(caption)
      if caption == nil then return end
      do_paste(path, caption)
    end)
  end)
end

return M
