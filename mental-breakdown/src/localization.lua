local function init_pshk(self)
  MB.locale.done = true

  self:add_localized_strings(MB.locale)
end

Hooks:PostHook(LocalizationManager, 'init', '@mental/LocalizationManager/init/post', init_pshk)
