-- <leader>gw: fuzzy-pick a worktree of the current repo and point every pane at
-- the same file in it. Uses tcd, not cd: auto-session only reacts to *global*
-- dir changes (a global cd would save + wipe the session). :mksession saves tcd.
local function toplevel(dir)
    local out = vim.fn.systemlist({ 'git', '-C', dir, 'rev-parse', '--show-toplevel' })[1]
    return vim.v.shell_error == 0 and out or nil
end

-- tcd to `to`, and point every pane whose file is under `from` at the same path under `to`
local function repoint(from, to)
    vim.cmd.tcd(vim.fn.fnameescape(to))
    local missing = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
        if vim.startswith(name, from .. '/') then
            local rel = name:sub(#from + 2)
            vim.api.nvim_win_call(win, function()
                if vim.fn.filereadable(to .. '/' .. rel) == 1 then
                    vim.cmd.edit(vim.fn.fnameescape(to .. '/' .. rel))
                else
                    table.insert(missing, rel)
                end
                vim.cmd.clearjumps() -- so <C-o> doesn't hop back into the old checkout
            end)
        end
    end
    if #missing > 0 then
        vim.notify('Not in ' .. vim.fs.basename(to) .. ': ' .. table.concat(missing, ', '), vim.log.levels.WARN)
    end
end

local function switch_worktree()
    local root = toplevel(vim.fn.getcwd())
    if not root then return vim.notify('Not in a git repo', vim.log.levels.WARN) end

    local wts = {}
    for _, line in ipairs(vim.fn.systemlist({ 'git', 'worktree', 'list', '--porcelain' })) do
        local path = line:match('^worktree (.+)')
        -- first entry is always the main checkout
        if path then table.insert(wts, { path = path, name = #wts == 0 and '[main checkout]' or vim.fs.basename(path), branch = '(detached)' }) end
        local branch = line:match('^branch refs/heads/(.+)')
        if branch then wts[#wts].branch = branch end
    end
    local width = 0
    for _, wt in ipairs(wts) do width = math.max(width, #wt.name) end

    vim.ui.select(wts, {
        prompt = 'Worktree',
        format_item = function(wt) return ('%-' .. width .. 's │ %s'):format(wt.name, wt.branch) end,
    }, function(wt)
        if wt and wt.path ~= root then repoint(root, wt.path) end
    end)
end

-- Worktree deleted under us (or a session saved in one): fall back to the main checkout
local function rescue()
    local gone
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local wt = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)):match('^(.*/git%-worktrees/[^/]+/[^/]+)/')
        if wt and vim.fn.isdirectory(wt) == 0 then gone = wt end
    end
    if not gone and vim.fn.isdirectory(vim.fn.getcwd()) == 1 then return end
    local main = toplevel(vim.fn.getcwd(-1, -1))
    -- only this session's repo (worktrees live in git-worktrees/<main checkout dir>/)
    if not main or (gone and not gone:find('/git-worktrees/' .. vim.fs.basename(main) .. '/', 1, true)) then return end
    vim.notify((gone and vim.fs.basename(gone) or 'Worktree') .. ' is gone, back to the main checkout', vim.log.levels.WARN)
    if not gone then return vim.cmd.tcd(vim.fn.fnameescape(main)) end
    repoint(gone, main)
    -- wipe the rest of the dead worktree's buffers (panes on them get an empty buffer)
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.startswith(vim.api.nvim_buf_get_name(buf), gone .. '/') and not vim.bo[buf].modified then
            for _, win in ipairs(vim.fn.win_findbuf(buf)) do vim.api.nvim_win_call(win, vim.cmd.enew) end
            vim.api.nvim_buf_delete(buf, {})
        end
    end
end

vim.keymap.set('n', '<leader>gw', switch_worktree, { desc = 'Switch to worktree' })
vim.api.nvim_create_autocmd({ 'SessionLoadPost', 'FocusGained' }, { callback = function() vim.schedule(rescue) end }) -- after the session's silent! source
