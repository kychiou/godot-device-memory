@tool
extends EditorPlugin
## Bundles the native AAR (addon/bin/) into Android exports. The addon folder must
## keep the name "DeviceMemoryPlugin" — the export hook resolves the AAR relative
## to res://addons/.
##
## No autoload is registered: DeviceMemory is a static class, so it needs no node
## and no lifecycle, and it can be called before any autoload exists.

const PLUGIN_NAME := "DeviceMemoryPlugin"

var android_export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	android_export_plugin = AndroidExportPlugin.new()
	add_export_plugin(android_export_plugin)


func _exit_tree() -> void:
	if android_export_plugin:
		remove_export_plugin(android_export_plugin)
		android_export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	func _get_name() -> String:
		return PLUGIN_NAME


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid


	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var build_type: String = "debug" if debug else "release"
		# Path is relative to res://addons/ (same convention as the export docs).
		var aar_path: String = "%s/bin/%s/%s-%s.aar" % [PLUGIN_NAME, build_type, PLUGIN_NAME, build_type]
		if not FileAccess.file_exists("res://addons/" + aar_path):
			push_warning("[%s] AAR not found: res://addons/%s" % [PLUGIN_NAME, aar_path])
			return PackedStringArray()
		return PackedStringArray([aar_path])
