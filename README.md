# godot-device-memory

Android device memory facts for Godot 4.2+, straight from `ActivityManager`.

Godot reports nothing usable here on Android. `OS.get_memory_info()` resolves to
the engine's generic unix implementation, which reads `/proc/meminfo` — a file the
engine cannot open on Android, so `physical` / `free` / `available` all come back
as `-1` (only `stack`, which comes from `getrlimit`, is real). No app can work
around that on its own either: there is no manifest permission that grants `/proc`
access. `ActivityManager` takes the opposite route — the values are read by
`system_server` across binder and handed back — so it needs **no permission at
all** and works on every API level this plugin supports.

This plugin is an adapter and nothing more: no caching, no rounding, no verdict on
what the numbers say about the device. Every call performs the underlying Android
call; callers decide what to cache and what it means.

## API (the `DeviceMemory` static class)

```gdscript
## One ActivityManager.getMemoryInfo() call, all four fields at the same instant.
## {total_mem: int, avail_mem: int, threshold: int, low_memory: bool}, bytes.
## Empty Dictionary when the plugin is absent.
static func get_memory_info() -> Dictionary

## Single-field readers. Each performs its own call, so prefer get_memory_info()
## when more than one field is used. 0 / false when unknown.
static func total_mem() -> int
static func avail_mem() -> int
static func threshold() -> int
static func low_memory() -> bool

## ActivityManager.isLowRamDevice() — the OEM's build-time ro.config.low_ram flag.
static func is_low_ram_device() -> bool

## Per-app heap limits in MB (ActivityManager.getMemoryClass / getLargeMemoryClass).
static func memory_class_mb() -> int
static func large_memory_class_mb() -> int

## Whether the native plugin is present (Android export with the AAR bundled).
static func is_available() -> bool
```

Typical use — one reading, then decide:

```gdscript
var total := DeviceMemory.total_mem()
if total > 0:
    print("physical RAM: %d MB" % (total / (1024 * 1024)))
```

No autoload is registered: `DeviceMemory` is a static class, so there is no node,
no lifecycle, and no autoload ordering to respect — it can be called from anywhere,
including before the first autoload exists.

## Install

1. Copy `addon/` into your project as `addons/DeviceMemoryPlugin/`
   (the folder name matters — the export hook resolves the AAR relative to
   `res://addons/`).
2. Enable **DeviceMemoryPlugin** in Project Settings → Plugins. This hooks the AAR
   into Android exports. No gradle edits, no maven dependencies.

## Design notes

- **Keys mirror the Android field names** (`total_mem`, `avail_mem`, `threshold`,
  `low_memory`) so they map 1:1 onto the
  [`ActivityManager.MemoryInfo`](https://developer.android.com/reference/android/app/ActivityManager.MemoryInfo)
  reference.
- **One dictionary, not four native calls**: the fields are only meaningful
  together — `low_memory` is the system's verdict on `avail_mem` against
  `threshold` — and separate calls would sample different moments. The single-field
  readers exist for convenience and each pay for their own call.
- **`total_mem` is constant** for the life of the device; `avail_mem` and
  `low_memory` change from second to second. The plugin does not cache either, so
  nothing here can go stale behind your back.
- **`total_mem` is always below the advertised capacity** — the kernel's own
  reservation is excluded — so a nominally 4GB device reports roughly 3.7GB.
- **`is_low_ram_device()` is only set on Android Go class hardware.** It is a true
  fact about the device, but most budget phones report `false`; it is not a
  substitute for looking at `total_mem`.
- **0 doubles as "unknown"**: no device reports zero bytes, so an absent plugin, a
  missing Context, and a missing field all collapse to 0 without ambiguity. Use
  `is_available()` when an absent plugin has to be told apart from a failed reading.

## Building the AAR

Prebuilt AARs are committed under `addon/bin/`. To rebuild after changing the Java
source:

```
ANDROID_HOME=$HOME/Library/Android/sdk \
GODOT_LIB_PATH=/path/to/godot-lib.template_release.aar \
script/build.sh
```

`godot-lib` ships inside the engine's Android build template
(`android/build/libs/` in a Godot project after installing the template) and in
official `godot-lib.*.aar` downloads. Toolchain: AGP 8.6.1 / compileSdk 36 /
minSdk 24 / Java 17, mirroring the Godot 4.7 Android build template.

## Structure

Layout follows [godot-plugin-template](https://github.com/godot-mobile-plugins/godot-plugin-template)
(Android-only subset): `addon/` is the installable Godot addon, `android/` the
native library, `script/build.sh` builds and vendors the AARs.
