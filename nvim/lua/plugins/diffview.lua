-- <leader>dv: toggle diffview (opens on uncommitted changes)
-- <leader>dd: pick what to diff (unpushed, since branching off origin/main or a picked branch, a commit, history)
-- Everything runs git in the cwd, so it follows <leader>gw worktree switches.
-- short name of a ref (e.g. @{u} -> origin/foo), or nil if it doesn't exist
local function ref_name(ref)
    local out = vim.fn.systemlist({ 'git', 'rev-parse', '--abbrev-ref', ref })[1]
    return vim.v.shell_error == 0 and out or nil
end

-- telescope git picker whose <CR> opens diffview instead of checking out
local function pick(builtin, rev)
    require('telescope.builtin')[builtin]({
        attach_mappings = function(bufnr)
            local actions = require('telescope.actions')
            actions.select_default:replace(function()
                local entry = require('telescope.actions.state').get_selected_entry()
                actions.close(bufnr)
                if entry then vim.cmd('DiffviewOpen ' .. rev(entry.value)) end
            end)
            return true
        end,
    })
end

local function diff_picker()
    local items = { { 'Uncommitted changes', 'DiffviewOpen' } }
    -- A...HEAD = everything this branch did since it split off A
    local upstream = ref_name('@{u}')
    if upstream then
        table.insert(items, { 'Unpushed commits (vs ' .. upstream .. ')', 'DiffviewOpen ' .. upstream .. '...HEAD' })
    end
    local default = ref_name('origin/HEAD') -- e.g. origin/main
    if default and default ~= upstream then -- on main they'd be the same diff
        table.insert(items, { 'Since branching off ' .. default, 'DiffviewOpen ' .. default .. '...HEAD' })
    end
    vim.list_extend(items, {
        { 'Since branching off… (pick a branch)', function() pick('git_branches', function(b) return b .. '...HEAD' end) end },
        { 'Last commit', 'DiffviewOpen HEAD^!' },
        { 'Pick a commit…', function() pick('git_commits', function(sha) return sha .. '^!' end) end },
        { 'File history (this file)', 'DiffviewFileHistory %' },
        { 'Repo history', 'DiffviewFileHistory' },
    })
    vim.ui.select(items, {
        prompt = 'Diff',
        format_item = function(item) return item[1] end,
    }, function(item)
        if not item then return end
        if type(item[2]) == 'function' then item[2]() else vim.cmd(item[2]) end
    end)
end

return {
    "dlyongemallo/diffview-plus.nvim",
    version = "*",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = {
        {
            "<leader>dv",
            function()
                vim.cmd(require('diffview.lib').get_current_view() and 'DiffviewClose' or 'DiffviewOpen')
            end,
            desc = "Diffview toggle",
        },
        { "<leader>dd", diff_picker, desc = "Diffview: pick what to diff" },
    },
    opts = {},
}
