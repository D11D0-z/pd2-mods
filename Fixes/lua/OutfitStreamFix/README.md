# OutfitStreamFix

Fixes a family of vanilla PAYDAY 2 bugs around asynchronous resource streaming.

They all share one root: `DynamicResourceManager` hands out load callbacks but
has no way to cancel one. When the thing that asked for a resource disappears
before the load completes — a peer's outfit being replaced, a weapon being
swapped in the lobby — the late callback still fires, or is silently thrown
away. Depending on which side it lands on you get a multiplayer loading screen
that never opens, or an access violation.

Diagnosed against build `1.0.0-159028`.

## The multiplayer hang

This is the one worth having the mod for.

`NetworkPeer:_reload_outfit` requests every unit of a peer's outfit and marks
each one `is_streaming`. Two vanilla defects can make a request disappear
without ever calling back:

**`unload()` drops the waiting list.** When the reference count of a resource
that is *still loading* reaches zero:

```lua
entry.ref_c = entry.ref_c - 1
if entry.ref_c ~= 0 then return end
self._to_unload[key] = entry
entry.callbacks = nil            -- waiting list gone
```

`clbk_resource_loaded()` then bails on `if not entry.callbacks`, so nobody is
ever told the resource arrived.

**`load()` revives a dead entry.** An entry pulled back out of `_to_unload`
that never finished loading only gets the new callback queued:

```lua
elseif complete_clbk then
    table.insert(entry.callbacks, complete_clbk)
    return                       -- no new load_temp_resource
```

It now waits on a request that `_to_unload` processing already cancelled, so it
can never become ready. Every later reference inherits that dead entry.

Either way `asset_data.is_streaming` stays true forever,
`_chk_outfit_loading_complete` never finishes, and the peer is stuck in
`_loading_outfit_assets`. That has two visible effects:

- **In the lobby**, `update_character_visual_state()` is never reached, so other
  players keep showing their previous weapon. Metadata is fine — a crew loadout
  panel reads the outfit string and shows the correct weapon while the 3D model
  in their hands is wrong.
- **On level start**, `BaseNetworkSession:is_ready_to_close()` returns false on
  `peer:is_loading_outfit_assets()` — the only branch in that function with no
  log output at all. `Setup:block_exec()` therefore never releases and the
  loading screen stays up forever, on one side only, randomly host or client.

**Fix:** hold a protective reference for every unload that would hit zero while
a load is in flight, released once the waiting list has been served. The
caller's unload still runs, it just cannot reach zero. And drop a stale
`_to_unload` entry on load so the original allocates a fresh one and actually
requests the resource again.

## The access violations

Same cause, other end: the callback arrives and touches units that were deleted
meanwhile. In each case vanilla already does the right thing somewhere nearby,
so the fixes copy the existing pattern rather than inventing one.

| Part | Where | Missing |
| --- | --- | --- |
| 2a | `WeaponFactoryManager:clbk_part_unit_loaded` | no `alive(part.link_to_unit)` before spawning and linking, although the same function uses `if alive(part.unit)` further down |
| 2b | `WeaponFactoryManager:disassemble` | ends with `parts = {}`, which only rebinds the local parameter — the caller's `self._parts` keeps pointing at units that were just deleted |
| 3a | `NewRaycastWeaponBase:_update_materials` | no `alive(part.unit)` while calling `part.unit:material_config()` and friends |
| 3b | `NewRaycastWeaponBase:_apply_cosmetics` | no `alive(self._unit)`, although `_cosmetics_applied` — the callback it hands out — opens with exactly that check |
| 4 | `MenuSceneManager:clbk_mask_loaded` | only checks `if mask_unit then`, unlike its siblings `clbk_mask_unit_loaded`, `clbk_weapon_base_unit_loaded` and `clbk_weapon_assembly_complete`, which all start with `alive()` |

Part 2b is the root cause behind 3a: with the table properly emptied, dead part
units cannot survive in `self._parts` in the first place. 3a stays as a net and
logs a warning if it ever has to act, which would mean there is another path.

## Reproducing

Switch weapons repeatedly and quickly in the pre-lobby with at least one other
player connected. Before the fix this reliably produced both symptoms: the other
player's weapon stopped updating, and a heist started from there hung on the
loading screen for one of the two. Switching fast enough also crashed the game.

## Log output

Logging is on by default, set `OutfitStreamFix.LOG = false` to silence it.

```
Pinned resource: <hash> still loading, N receivers waiting
Dropped stale entry for <hash>, it never finished loading -- requesting it again
Dropped load task: carrier unit for '<part>' no longer exists
Skipped cosmetics, the weapon no longer exists
Skipped mask setup, the mask unit no longer exists
WARNING: pruned N dead part unit(s) before updating materials
```

`Pinned resource` is routine under heavy loadout churn and means the fix is
doing its job. The `WARNING` line is not — it means part 2b missed a path.

## The package unload crash

Not fully understood. An access violation at level teardown:

```
Script stack:
             _unload_package()  core/lib/utils/dev/editor/coreworlddefinition.lua:191
WorldDefinitionunload_packages()  core/lib/utils/dev/editor/coreworlddefinition.lua:178
```

`_unload_package` does nothing but `PackageManager:unload(package)`, so the
package still had something checked out of it. A candidate is a protective
reference from part 1: the pin defers the `unload_resource()` until the load
completes, and its callback is skipped when the entry is no longer the
registered one — that `+1` then never gets its `-1`. Vanilla `load()` resetting
`entry.callbacks = {}` and `unload()` setting it to `nil` can also throw the pin
away before it ever runs.

### Workaround: `SAFE_UNLOAD`

`OutfitStreamFix.SAFE_UNLOAD` (on by default) checks the streaming state right
before `WorldDefinition:unload_packages`. If any resource is
still loading, anything is still queued in `_to_unload`, or a pin is open or was
skipped, the level package unload is skipped for that teardown and
`WARNING: skipping level package unload, streaming not clean: ...` is logged.
Independently, each package is also skipped on its own if a dynamic resource
entry (ready or not), a queued unload or a pin still points at exactly that
package (`skipping unload of package X, still in use: ...`).
The package then stays loaded (a memory leak until the game exits) instead of
risking the access violation. Unverified: it is not known whether this state is
what triggers the crash.

## Diagnostics: silent hangs around a level load

Under investigation. The game can freeze while a level loads or restarts without
a single log line: the level load is one long synchronous call, and the waits
around it (`Setup:block_exec`, the level start in
`IngameWaitingForPlayersState`) never say what they are waiting for.

`OutfitStreamFix.LOADWATCH` (on by default) logs every load step when it starts,
so the last `[load]` line before a freeze names the step that never returned:

```
[load] init_game: level narratives/bain/cage
[load] world definition: loading world package
[load] world definition: loading continents
[load] world definition: ready
[load] world definition: create all
[load] world definition: loading nav graph
[load] world definition: creating statics #1
[load] world definition: creating statics #1001
...
[load] world definition: create all done, 2345 statics, 678 dynamics
[load] world definition: init_done, unloading init packages
[load] init_game done
[load] init_finalize
[load] init_finalize done
```

Between `create all done` and `init_done` the mission is parsed. If the log
ends after `init_finalize done`, the load went through and the hang is later.

While a wait blocks it reports the cause every `WATCH_INTERVAL` seconds (5),
and once more when it clears:

```
[load] state change blocked for 10s: network session: peer 2 Name: loading outfit assets, 1 streaming (<hash>)
[load] level start blocked for 5s: peer 3 Name: streaming 87%
[load] state change continues after 12s
```

Set `OutfitStreamFix.LOADWATCH = false` in `Core.lua` to turn it off.
