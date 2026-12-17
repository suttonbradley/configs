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
    -- close the old checkout's background buffers (one copy of each file in the buffer list)
    local function old(path) return path == from or vim.startswith(path, from .. '/') end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if old(vim.api.nvim_buf_get_name(buf)) and not vim.bo[buf].modified and #vim.fn.win_findbuf(buf) == 0 then
            vim.api.nvim_buf_delete(buf, {})
        end
    end
    -- rustaceanvim shares one rust-analyzer across roots (as workspace folders) and never drops one:
    -- unload the old checkout once none of its buffers are attached
    for _, client in ipairs(vim.lsp.get_clients({ name = 'rust-analyzer' })) do
        local in_use = vim.iter(vim.tbl_keys(client.attached_buffers)):any(function(b) return old(vim.api.nvim_buf_get_name(b)) end)
        local removed = vim.tbl_filter(function(f) return old(f.name) end, client.workspace_folders or {})
        if not in_use and #removed > 0 then
            client:notify('workspace/didChangeWorkspaceFolders', { event = { added = {}, removed = removed } })
            client.workspace_folders = vim.tbl_filter(function(f) return not old(f.name) end, client.workspace_folders)
        end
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
    -- current first (highlighted via the 'worktree' kind in plugins/telescope.lua), then main, then the rest.
    -- Branch column only when it isn't just the dir name (gwn layout: task/sutton/foo-bar -> foo-bar).
    local ordered, width = {}, 0
    for _, wt in ipairs(wts) do
        wt.current = wt.path == root
        table.insert(ordered, wt.current and 1 or #ordered + 1, wt)
        if wt.branch:gsub('^task/sutton/', ''):gsub('/', '-') == wt.name then wt.branch = nil end
        if wt.branch then width = math.max(width, #wt.name) end
    end
    for _, wt in ipairs(ordered) do
        wt.label = wt.branch and ('%-' .. width .. 's │ %s'):format(wt.name, wt.branch) or wt.name
    end

    -- set per open: :colorscheme clears highlight groups. default = a colorscheme can override it
    vim.api.nvim_set_hl(0, 'WorktreeCurrent', { link = 'DiagnosticOk', default = true })
    vim.ui.select(ordered, {
        prompt = 'Worktree',
        kind = 'worktree',
        format_item = function(wt) return wt.label end,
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
