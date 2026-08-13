class_name DeviceMemory
## GDScript facade for the DeviceMemoryPlugin native Android plugin.
##
## A pass-through to ActivityManager: no caching, no rounding, no verdict on what
## the numbers say about the device — every call performs the underlying Android
## call, and callers cache whatever they want to cache. total_mem is constant for
## the life of the device; avail_mem / low_memory change from second to second.
##
## Off Android (and in the editor) the native singleton is absent: readings come
## back as 0 / false / an empty Dictionary, which is why 0 doubles as "unknown" —
## no real device reports zero bytes. Use is_available() to tell an absent plugin
## apart from a failed reading.

const _PLUGIN_SINGLETON_NAME := "DeviceMemoryPlugin"


## Whether the native plugin is present (Android export with the AAR bundled).
static func is_available() -> bool:
	return Engine.has_singleton(_PLUGIN_SINGLETON_NAME)


## One ActivityManager.getMemoryInfo() call, all four fields at the same instant:
## {total_mem: int, avail_mem: int, threshold: int, low_memory: bool}.
## Byte values; empty Dictionary when the plugin is absent or has no Context.
## Prefer this over the single-field readers when more than one field is used —
## they each perform their own call and would sample different moments.
static func get_memory_info() -> Dictionary:
	var plugin := _plugin()
	if plugin == null:
		return {}
	var info: Dictionary = plugin.getMemoryInfo()
	return info


## Total physical memory in bytes; 0 when unknown.
## Always below the advertised capacity (the kernel's own reservation is excluded),
## so a nominally 4GB device reports roughly 3.7GB.
static func total_mem() -> int:
	return _read_int("total_mem")


## Memory currently available to the system in bytes; 0 when unknown.
static func avail_mem() -> int:
	return _read_int("avail_mem")


## The avail_mem level below which the system starts killing background processes,
## in bytes; 0 when unknown.
static func threshold() -> int:
	return _read_int("threshold")


## Whether the system currently considers itself low on memory.
## False also when the reading is unavailable — see is_available().
static func low_memory() -> bool:
	var info := get_memory_info()
	return info.has("low_memory") and bool(info["low_memory"])


## The OEM's build-time low-memory-device flag (ro.config.low_ram), constant for
## the life of the device. Only set on Android Go class hardware, so most budget
## phones report false. False also when the plugin is absent.
static func is_low_ram_device() -> bool:
	var plugin := _plugin()
	if plugin == null:
		return false
	return bool(plugin.isLowRamDevice())


## Heap limit granted to this app in MB, constant per device/OEM tier; 0 when unknown.
static func memory_class_mb() -> int:
	var plugin := _plugin()
	if plugin == null:
		return 0
	return int(plugin.getMemoryClass())


## Heap limit this app would get with android:largeHeap="true" in its manifest, in MB.
## Equal to memory_class_mb() when largeHeap is not declared; 0 when unknown.
static func large_memory_class_mb() -> int:
	var plugin := _plugin()
	if plugin == null:
		return 0
	return int(plugin.getLargeMemoryClass())


static func _plugin() -> Object:
	if not Engine.has_singleton(_PLUGIN_SINGLETON_NAME):
		return null
	return Engine.get_singleton(_PLUGIN_SINGLETON_NAME)


## Missing key and absent plugin collapse to the same 0 on purpose: both mean
## "no reading", and no device reports zero bytes for any of these fields.
static func _read_int(key: String) -> int:
	var info := get_memory_info()
	if not info.has(key):
		return 0
	return int(info[key])
