local quit_orig = Setup.quit
function Setup:quit(...)
    quit_orig(self, ...)
    if (not TheFixes or TheFixes.settings.instant_quit) then
        local current_os = BLT:GetOS()
        if current_os == "windows" then
            os.execute('taskkill /IM "PAYDAY2.exe" /F')
        elseif current_os == "linux" then
            os.execute('pkill --signal 9 PAYDAY2')
        end
    end
end
