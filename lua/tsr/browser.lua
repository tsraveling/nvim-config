-- route URLs (gx, vim.ui.open) to Zen, leave files to the system handler
local system_open = vim.ui.open

vim.ui.open = function(path, opt)
  if type(path) == "string" and path:match("^%a[%w+.-]*://") then
    return vim.system({ "open", "-a", "Zen", path }, { text = true })
  end
  return system_open(path, opt)
end
