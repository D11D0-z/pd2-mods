print = function(...) end
cat_print = function(...) end
reload_and_compile = function(...) end
out = function(...) end
watch = function(...) end
cat_debug = function(...) end
cat_error = function(...) end
cat_stack_dump = function(...) end
cat_print_inspect = function(...) end
cat_debug_inspect = function(...) end
catprint_save = function(...) end
catprint_load = function(...) end
print_console_result = function(...) end
trace_ref = function(...) end
trace_ref_add_destroy_all = function(...) end
debug_pause = function(...) end
debug_pause_unit = function(...) end
compile_and_reload = function(...) end
class_name = function(...) end
full_class_name = function(...) end

local App = getmetatable(Application)
App.error = function(...) end
App.debug = function(...) end

if managers and managers.user and managers.savefile then
	managers.user:set_setting("max_streaming_chunk", 16384)
	managers.savefile:save_setting(true)
end
