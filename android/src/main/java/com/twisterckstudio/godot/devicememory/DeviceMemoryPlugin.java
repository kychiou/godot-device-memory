package com.twisterckstudio.godot.devicememory;

import android.app.ActivityManager;
import android.content.Context;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * ActivityManager's memory facts, forwarded to GDScript as-is.
 *
 * The engine reports nothing useful here on Android: {@code OS.get_memory_info()}
 * resolves to the generic unix implementation, which reads {@code /proc/meminfo} —
 * a file the engine cannot open on Android, leaving every field at -1. Neither can
 * an app work around that itself; there is no manifest permission that grants /proc
 * access. ActivityManager takes the opposite route: the values are read by
 * system_server across binder and handed back, so they need no permission at all
 * and are available on every API level this plugin supports.
 *
 * This class is an adapter and nothing more: no caching, no rounding, no
 * interpretation of what the numbers mean about the device. Every call performs the
 * underlying Android call, and callers decide what (and whether) to cache.
 */
public class DeviceMemoryPlugin extends GodotPlugin {

    public DeviceMemoryPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "DeviceMemoryPlugin";
    }

    /**
     * One {@link ActivityManager#getMemoryInfo} call, all four fields:
     * {@code total_mem} / {@code avail_mem} / {@code threshold} in bytes and
     * {@code low_memory} as a boolean. Keys are the Android field names so they map
     * 1:1 onto the MemoryInfo reference.
     *
     * <p>Returned as one dictionary rather than four getters because the fields are
     * only meaningful together: {@code low_memory} is the system's verdict on
     * {@code avail_mem} against {@code threshold}, and reading them through separate
     * calls would sample three different moments.
     *
     * <p>Empty when no Context is available, which is the only way this can fail —
     * an empty result is distinguishable from a real reading, all-zero fields would
     * not be.
     */
    @UsedByGodot
    public Dictionary getMemoryInfo() {
        Dictionary result = new Dictionary();
        ActivityManager manager = getActivityManager();
        if (manager == null) {
            return result;
        }
        ActivityManager.MemoryInfo info = new ActivityManager.MemoryInfo();
        manager.getMemoryInfo(info);
        result.put("total_mem", info.totalMem);
        result.put("avail_mem", info.availMem);
        result.put("threshold", info.threshold);
        result.put("low_memory", info.lowMemory);
        return result;
    }

    /**
     * The OEM's own low-memory-device flag ({@code ro.config.low_ram}), baked in at
     * build time and constant for the life of the device. Note it is only set on
     * Android Go class hardware — most budget phones report false.
     */
    @UsedByGodot
    public boolean isLowRamDevice() {
        ActivityManager manager = getActivityManager();
        return manager != null && manager.isLowRamDevice();
    }

    /**
     * Heap limit granted to this app, in MB. Constant per device/OEM tier.
     * 0 when no Context is available.
     */
    @UsedByGodot
    public int getMemoryClass() {
        ActivityManager manager = getActivityManager();
        return manager == null ? 0 : manager.getMemoryClass();
    }

    /**
     * Heap limit this app would get with {@code android:largeHeap="true"} in its
     * manifest, in MB. Equal to {@link #getMemoryClass()} when largeHeap is not
     * declared, so the pair also reveals how much headroom declaring it would buy.
     * 0 when no Context is available.
     */
    @UsedByGodot
    public int getLargeMemoryClass() {
        ActivityManager manager = getActivityManager();
        return manager == null ? 0 : manager.getLargeMemoryClass();
    }

    /**
     * ActivityManager is a system service handle, cheap to fetch and safe to call
     * from any thread — it is fetched per call rather than held so that a plugin
     * instantiated without a Context never caches a null.
     */
    private ActivityManager getActivityManager() {
        Context context = getContext();
        if (context == null) {
            return null;
        }
        return (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
    }
}
