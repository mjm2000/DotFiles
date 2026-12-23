require('mason').setup({
    -- On NixOS avoid prepending Mason's bin dir to PATH so we can use
    -- system-provided language servers instead of Mason's prebuilt ones.
    PATH = "skip",
    ui = {
        icons = {
            package_installed = "✓",
            package_pending = "➜",
            package_uninstalled = "✗"
        }
    }
})
require('mason-lspconfig').setup({
    -- Do not auto-install servers on NixOS; prefer Nix packages.
    ensure_installed = {},
    automatic_installation = false,
})

local lspconfig = require('lspconfig')
lspconfig['ocamllsp'].setup({
  capabilities = capabilities,
  on_attach = on_attach,
  -- settings = utils.servers["ocamllsp"],
  handlers = handlers,
})
lspconfig.lua_ls.setup {
  -- Use the system-provided binary from NixOS
  cmd = { "lua-language-server" },
}
lspconfig.nil_ls.setup({})
lspconfig.pyright.setup({
  settings = {
    python = {
      analysis = {
        autoSearchPaths = true,
        diagnosticMode = "workspace",
        useLibraryCodeForTypes = true,
        inlayHints = {
          variableTypes = false,
          functionReturnTypes = true,
          callArgumentNames = true,
        },
      },
    },
  },
})
