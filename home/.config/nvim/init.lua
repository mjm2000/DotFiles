require('plugins')
-- Mason is configured in `lua/lsp.lua` with NixOS-friendly settings
-- to avoid using prebuilt binaries. Do not call setup here.
-- require("mason").setup()
require('lsp')
local copilot_enabled = true

function ToggleCopilot()
  if copilot_enabled then
    vim.cmd("Copilot disable")
    copilot_enabled = false
  else
    vim.cmd("Copilot enable")
    copilot_enabled = true
  end
end
vim.api.nvim_set_keymap('n', 'cp', ':lua ToggleCopilot()<CR>', { noremap = true, silent = true })


vim.cmd(
[[
function! CopyMatches(reg)
  let hits = []
  %s//\=len(add(hits, submatch(0))) ? submatch(0) : ''/gne
  let reg = empty(a:reg) ? '+' : a:reg
  execute 'let @'.reg.' = join(hits, "\n") . "\n"'
endfunction
command! -register CopyMatches call CopyMatches(<q-reg>)

function! CheckBackspace() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1]  =~# '\s'
endfunction

inoremap <silent><expr> <Tab>
      \ coc#pum#visible() ? coc#pum#next(1) :
      \ CheckBackspace() ? "\<Tab>" :
      \ coc#refresh()
inoremap <expr> <S-Tab> coc#pum#visible() ? coc#pum#prev(1) : "\<S-Tab>"
]]
)
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function()
    vim.opt_local.spell = true
  end,
})
-- NERDTree settings
vim.g.NERDTreeConfirmDelete = 0

-- Autocommand for NERDTree mirroring and refreshing
vim.api.nvim_create_autocmd('BufEnter', {
  pattern = '*',
  callback = function()
    if vim.fn.exists('t:NERDTreeBufName') == 1 then
      vim.cmd('silent NERDTreeMirror')
      vim.cmd('silent NERDTreeRefreshRoot')
    end
  end,
})

-- Keybinding for dd in NERDTree
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'nerdtree',
  callback = function()
    vim.keymap.set('n', 'dd', ':call NERDTreeDelete()<CR>', { buffer = true })
  end,
})



function EditRunScript(script_value, num)
  -- Check if script_value is provided
  if script_value == nil or script_value == "" then
    print("Error: Script content is missing")
    return
  end

  -- Check if num is a valid file or directory
  local stat = vim.loop.fs_stat(num)
  if stat then
    print("Error: The second argument should not be a valid file or directory")
    return
  end

  -- Proceed with script creation
  local curdir = vim.fn.getcwd()
  local filename = vim.fn.expand("%:t:r")
  local script_dir = curdir .. "/.vim"
  local scriptpath = script_dir .. "/" .. filename .. "_run_" .. num .. ".sh"

  -- Create the .vim directory if it doesn't exist
  if vim.fn.isdirectory(script_dir) == 0 then
    vim.fn.mkdir(script_dir, "p")
  end

  -- Write script_value to the file
  --vim.fn.system("echo '" .. script_value .. "' > " .. scriptpath)
   local file = io.open(scriptpath, "w")
   local formatted_scriptvalue = script_value:gsub("^['\"](.-)['\"]$", "%1")
   file:write(formatted_scriptvalue)
   file:close()

  -- Make the script executable
  vim.fn.system("chmod +x " .. scriptpath)

  print("Script created/updated at: " .. scriptpath)
end

vim.api.nvim_create_user_command('EditRunScript', function(opts)
  local args = vim.split(opts.args, ' ', true)
  if #args < 1 then
    print("Error: Not enough arguments. Provide at least script content and a number.")
    return
  elseif #args == 1 then
    local absolute_path = vim.fn.expand('%:p')
    local extension = vim.fn.expand('%:e')
    
    if extension == "sh" then
      local script_value = "sh " .. absolute_path
      EditRunScript(script_value, args[1])
    elseif extension == "lua" then
      local script_value = "lua " .. absolute_path
      EditRunScript(script_value, args[1])
    elseif extension == "py" then
      local script_value = "python " .. absolute_path
      EditRunScript(script_value, args[1])
    end
    return
    elseif #args > 2 then
        print("Error: Too many arguments. Provide only script content and a number.")
  end

  local num = table.remove(args)
  local script_value = table.concat(args, ' ')
  
  EditRunScript(script_value, num)
end, { nargs = '*' })



local function run_script_real_time(script)
    -- Start the job and handle output line by line
    vim.fn.jobstart({'sh', script}, {
        stdout_buffered = false,  -- Don't buffer the stdout output
        on_stdout = function(_, data)
            -- Print each line as it comes
            for _, line in ipairs(data) do
                if line ~= "" then
                    print(line)
                end
            end
        end,
        on_stderr = function(_, data)
            -- Print each error line as it comes
            for _, line in ipairs(data) do
                if line ~= "" then
                    vim.api.nvim_err_writeln(line)
                end
            end
        end,
        on_exit = function(_, exit_code)
            -- Print exit code when the script finishes
            print("Script exited with code:", exit_code)
        end,
    })
end


local function execute_and_display_command(command)
    vim.cmd("w|!sh " .. command)
end

-- Define a Lua function to create a run script
local function execute_script(number)
    local curdir = vim.fn.getcwd()
    local filename = vim.fn.expand("%:t:r")
    local script_dir = curdir .. "/.vim"
    local scriptpath = script_dir .. "/" .. filename .. "_run_" .. number .. ".sh"

    -- Check if the script exists and is executable
    if vim.fn.filereadable(scriptpath) == 1 then
        execute_and_display_command(scriptpath)
        --run_script_real_time(scriptpath)
    else
        print("Error: Script does not exist or is not executable")
    end
end
vim.api.nvim_create_user_command('RunScript', function(opts)
    local number = opts.fargs[1]
    if not number then
        print("Error: No number provided")
        return
    end
    execute_script(number)
end, { nargs = 1 })

-- Define a function to create key bindings for running scripts
local function set_keybindings()
    for i = 1, 9 do
        local key = "<A-" .. i .. ">"
        vim.api.nvim_set_keymap('n', key, ':RunScript ' .. i .. '<CR>', { noremap = true, silent = true })
    end
    
    vim.api.nvim_set_keymap('n', '<A-m>', ':RunScript'.. 1 .. '<CR>', { noremap = true, silent = true })
end

set_keybindings()
-- Key mapping
vim.api.nvim_set_keymap('n', '<A-p>', ':w<CR>:so $MYVIMRC<CR>:PlugInstall<CR>', { noremap = true, silent = true })

-- Set colorscheme on startup
vim.cmd('colorscheme retrobox')

-- Function for checking backspace
local function check_back_space()
  local col = vim.fn.col('.') - 1
  return col == 0 or vim.fn.getline('.'):sub(col, col):match('%s') ~= nil
end

-- Highlight comments in JSON files
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'json',
  callback = function()
    vim.cmd('syntax match Comment +\\/\\/.\\+$+')
  end,
})
-- File: ~/.config/nvim/init.lua

-- Indentation
vim.opt.tabstop = 4           -- Number of spaces a tab counts for
vim.opt.shiftwidth = 4        -- Number of spaces to use for autoindent
vim.opt.expandtab = true      -- Use spaces instead of tabs
vim.opt.autoindent = true     -- Copy indent from current line when starting a new line
vim.opt.cindent = true        -- Enable C-style indentation

-- Line Numbers
vim.opt.number = true         -- Show line numbers
vim.opt.relativenumber = false 

-- Completion
vim.opt.completeopt = { "menuone", "noselect", "noinsert" } -- Completion options

-- Clipboard
vim.opt.clipboard:append("unnamedplus") -- Use system clipboard

-- Colors
vim.opt.termguicolors = true  -- Enable true color support

-- Misc
vim.opt.mouse = "a"           -- Enable mouse support
-- lspconfig.nil_ls.setup({})
--require("mason").setup()

-- Automatically update terminal title with current file name
-- This ensures Alacritty windows show the file name in their title
local function update_terminal_title()
  local filename = vim.fn.expand('%:t')
  if filename == '' then
    filename = '[No Name]'
  end
  
  -- Set terminal title using escape sequence (works with Alacritty)
  -- Use vim's titlestring option and enable title setting
  vim.opt.titlestring = filename
  vim.opt.title = true
  
  -- Also send escape sequence directly to the terminal
  -- This ensures the title is updated even if titlestring doesn't work
  local escape_seq = '\027]0;' .. filename .. '\007'
  vim.api.nvim_out_write(escape_seq)
  vim.api.nvim_command('redraw')
end

-- Update title when buffer changes
vim.api.nvim_create_autocmd({'BufEnter', 'BufFilePost'}, {
  callback = update_terminal_title,
  desc = 'Update terminal title with current file name'
})

-- Update title when file is saved
vim.api.nvim_create_autocmd('BufWritePost', {
  callback = update_terminal_title,
  desc = 'Update terminal title after save'
})

-- Initial title update
update_terminal_title()




-- Paradox (Victoria 2) script files: ps.vim gives *.txt the filetype
-- paradoxscript; coc runs paradox-lsp on them inside the Victoria 2 folder
-- (see "languageserver.paradox" in coc-settings.json)
function _G.ParadoxTagFunc(pattern, flags, info)
  -- coc not started yet: use the tags file, if there is one
  if vim.g.coc_service_initialized ~= 1 then return vim.NIL end
  local tags = vim.fn.CocTagFunc(pattern, flags, info)
  if type(tags) ~= 'table' then return tags end
  -- coc's jump command loads a script, which isn't allowed while jumping to
  -- a tag (E48): move the cursor directly
  for _, tag in ipairs(tags) do
    local line, col = tag.cmd:match('move_to%((%d+), (%d+)%)')
    if line then tag.cmd = ('call cursor(%d, %d)'):format(line + 1, col + 1) end
  end
  return tags
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'paradoxscript',
  callback = function()
    vim.bo.commentstring = '# %s'
    -- <C-]> goes to where paradox-lsp cataloged the value (<C-t> goes back)
    vim.bo.tagfunc = 'v:lua.ParadoxTagFunc'
  end,
})
