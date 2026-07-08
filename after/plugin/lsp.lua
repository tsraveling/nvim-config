-- Reserve a space in the gutter
-- This will avoid an annoying layout shift in the screen
vim.opt.signcolumn = 'yes'

-- This is where you enable features that only work
-- if there is a language server active in the file
vim.api.nvim_create_autocmd('LspAttach', {
  desc = 'LSP actions',
  callback = function(event)
    local opts = { buffer = event.buf }

    vim.keymap.set('n', '<leader>ci', '<cmd>Telescope lsp_implementations<cr>', opts)
    vim.keymap.set('n', '<leader>cd', '<cmd>Telescope lsp_definitions<cr>', opts)
    vim.keymap.set('n', '<leader>cD', '<cmd>Telescope lsp_declarations<cr>', opts) -- Note: only available in newer versions
    vim.keymap.set('n', '<leader>co', '<cmd>Telescope lsp_type_definitions<cr>', opts)
    vim.keymap.set("n", "[d", function() vim.diagnostic.goto_prev() end, opts)     -- Keep diagnostic navigation as-is
    vim.keymap.set("n", "]d", function() vim.diagnostic.goto_next() end, opts)
    vim.keymap.set('n', '<leader>cr', '<cmd>Telescope lsp_references<cr>', opts)
    vim.keymap.set('n', '<leader>cs', '<cmd>lua vim.lsp.buf.signature_help()<cr>', opts)
    vim.keymap.set('n', '<F2>', '<cmd>lua vim.lsp.buf.rename()<cr>', opts)
    vim.keymap.set('n', '<F4>', '<cmd>lua vim.lsp.buf.code_action()<cr>', opts)
  end,
})

-- Xcodebuild plugin keybindings
vim.keymap.set('n', '<leader>xb', '<cmd>XcodebuildBuild<cr>', opts)
vim.keymap.set('n', '<leader>xi', '<cmd>XcodebuildSetup<cr>', opts)
vim.keymap.set('n', '<leader>xr', '<cmd>XcodebuildBuildRun<cr>', opts)
vim.keymap.set('n', '<leader>xt', '<cmd>XcodebuildTest<cr>', opts)
vim.keymap.set('n', '<leader>xd', '<cmd>XcodebuildSelectDevice<cr>', opts)
vim.keymap.set('n', '<leader>xs', '<cmd>XcodebuildSelectScheme<cr>', opts)
vim.keymap.set('n', '<leader>xl', '<cmd>XcodebuildToggleLogs<cr>', opts)
vim.keymap.set('n', '<leader>xc', '<cmd>lua vim.diagnostic.reset()<cr>')

require("mason").setup()

local capabilities = require('cmp_nvim_lsp').default_capabilities()
require("mason-lspconfig").setup({
  handlers = {
    -- Default handler for most servers
    function(server_name)
      vim.lsp.config(server_name, {
        capabilities = capabilities,
      })
    end,

    -- Custom handler for clangd with your specific configuration
    clangd = function()
      vim.lsp.config('clangd', {
        filetypes = { "c", "cpp", "objc", "objcpp" },
        cmd = {
          'clangd',
          '--background-index',
          '--clang-tidy',
          '--log=verbose',
          '--suggest-missing-includes',
          '--completion-style=detailed',
          '--header-insertion=iwyu',
          '--function-arg-placeholders',
          '--std=c++20'
        },
        settings = {
          fallbackFlags = { '-std=c++20' },
        },
      })
    end,
  }
})

-- TypeScript/JavaScript LSP
vim.lsp.config('ts_ls', {
  root_markers = { 'package.json', 'tsconfig.json', 'jsconfig.json', '.git' },
  capabilities = capabilities,
})

-- Skald LSP
vim.lsp.config("skald_lsp", {
  cmd = { vim.fn.expand("~/repos/skald/build/skald_lsp") },
  filetypes = { "skald" },
  root_markers = { ".git" },
  on_attach = function(client, bufnr)
    vim.notify(
      string.format("Skald LSP connected successfully (client: %s)", client.name),
      vim.log.levels.INFO,
      { title = "LSP" }
    )
  end,
})
vim.lsp.enable("skald_lsp")

-- Godot LSP
vim.lsp.config('gdscript', {
  name = "godot",
  cmd = vim.lsp.rpc.connect("127.0.0.1", 6005),
  capabilities = capabilities,
  on_attach = function(client, bufnr)
    vim.notify(
      string.format("Godot LSP connected successfully (client: %s)", client.name),
      vim.log.levels.INFO,
      { title = "LSP" }
    )
  end,
})

-- Godot advertises workspace/*Files filters with `scheme: null`, decoded by
-- Neovim as vim.NIL (userdata). mini.files' LSP hook does `scheme .. ':'` and
-- crashes. Normalize vim.NIL schemes to real nil — godot client only.
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then return end
    local file_ops = vim.tbl_get(client.server_capabilities or {}, "workspace", "fileOperations")
    if type(file_ops) ~= "table" then return end
    -- Only mutates clients that actually sent `scheme: null` (vim.NIL) — i.e.
    -- Godot. Every well-behaved server has no vim.NIL scheme, so this is a no-op
    -- for them and the LSP file-op hook keeps working.
    for _, op in pairs(file_ops) do
      if type(op) == "table" and type(op.filters) == "table" then
        for _, f in ipairs(op.filters) do
          if f.scheme == vim.NIL then f.scheme = nil end
        end
      end
    end
  end,
})

vim.lsp.config('gdshader_lsp', {})

-- Swift LSP configuration
vim.lsp.config('sourcekit', {
  cmd = { 'xcrun', 'sourcekit-lsp' },
  filetypes = { 'swift', 'objective-c', 'objective-cpp' },
  capabilities = capabilities,
})
vim.lsp.enable('sourcekit')

local cmp = require('cmp')

cmp.setup({
  sources = {
    { name = 'nvim_lsp' },
  },
  snippet = {
    expand = function(args)
      -- You need Neovim v0.10 to use vim.snippet
      vim.snippet.expand(args.body)
    end,
  },
  -- Disable completion in comments
  enabled = function()
    -- Disable completion in comments using treesitter
    local context = require('cmp.config.context')
    return not context.in_treesitter_capture('comment')
        and not context.in_syntax_group('Comment')
  end,
  window = {
    completion = cmp.config.window.bordered(),
    documentation = cmp.config.window.bordered(),
  },
  -- TODO: Figure out an abort command that works
  mapping = cmp.mapping.preset.insert({
    ['<C-b>'] = cmp.mapping.scroll_docs(-4),
    ['<C-f>'] = cmp.mapping.scroll_docs(4),
    ['<C-n>'] = cmp.mapping.complete(),
    ['<C-e>'] = cmp.mapping.abort(),
    ['<CR>'] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
    -- Add Tab functionality for jumping between placeholders
    ['<Tab>'] = cmp.mapping(function(fallback)
      if vim.snippet and vim.snippet.active() then
        vim.snippet.jump(1)
      else
        fallback()
      end
    end, { 'i', 's' }),

    -- Add Shift-Tab to jump backwards
    ['<S-Tab>'] = cmp.mapping(function(fallback)
      if vim.snippet and vim.snippet.active() then
        vim.snippet.jump(-1)
      else
        fallback()
      end
    end, { 'i', 's' }),
  }),
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "markdown", "gitcommit", "text" },
  callback = function()
    vim.opt_local.spell = true
    vim.opt_local.spelllang = "en_us"
  end,
})

-- Typescript organize imports
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.tsx", "*.ts", "*.jsx", "*.js" },
  callback = function()
    vim.lsp.buf.execute_command({
      command = "_typescript.organizeImports",
      arguments = { vim.api.nvim_buf_get_name(0) }
    })
  end
})
