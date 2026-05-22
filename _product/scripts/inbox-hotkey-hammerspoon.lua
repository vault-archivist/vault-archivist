-- inbox-hotkey-hammerspoon.lua
-- Cmd+Option+I: Save clipboard to Obsidian inbox (Mac)
--
-- Setup:
--   1. Install Hammerspoon: brew install --cask hammerspoon
--   2. Open Hammerspoon -> Preferences -> Enable Accessibility
--   3. Add the following lines to ~/.hammerspoon/init.lua
--      (or paste the whole file content there)
--   4. Click "Reload Config" in Hammerspoon menu bar icon
--
-- Usage: Copy any text, then press Cmd+Option+I

local VAULT = os.getenv("HOME") .. "/Obsidian-Top"
local SCRIPT = VAULT .. "/_product/scripts/clipboard-to-inbox.sh"

hs.hotkey.bind({"cmd", "alt"}, "i", function()
    hs.task.new("/bin/zsh", function(exitCode, stdOut, stdErr)
        if exitCode ~= 0 then
            hs.notify.new({
                title = "Obsidian Inbox",
                informativeText = "Error: " .. (stdErr or "unknown")
            }):send()
        end
    end, {SCRIPT}):start()
end)
