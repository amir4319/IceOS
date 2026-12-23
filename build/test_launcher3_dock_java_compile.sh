#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_JAR="${ANDROID_JAR:-${ANDROID_HOME:-/usr/local/lib/android/sdk}/platforms/android-35/android.jar}"
[[ -f "$ANDROID_JAR" ]] || { echo "Android SDK android.jar not found: $ANDROID_JAR" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STUBS="$TMP/stubs"
OUT="$TMP/classes"
mkdir -p "$STUBS/com/android/launcher3/icons/cache" \
  "$STUBS/com/android/launcher3/icons" \
  "$STUBS/com/android/launcher3/model/data" \
  "$STUBS/com/android/launcher3/util" \
  "$STUBS/com/android/launcher3/taskbar" \
  "$OUT"

cat > "$STUBS/com/android/launcher3/LauncherSettings.java" <<'JAVA'
package com.android.launcher3;
public final class LauncherSettings {
    public static final class Favorites {
        public static final int CONTAINER_HOTSEAT = -101;
    }
}
JAVA

cat > "$STUBS/com/android/launcher3/icons/cache/CacheLookupFlag.java" <<'JAVA'
package com.android.launcher3.icons.cache;
public final class CacheLookupFlag {
    public static final CacheLookupFlag DEFAULT_LOOKUP_FLAG = new CacheLookupFlag();
}
JAVA

cat > "$STUBS/com/android/launcher3/model/data/ItemInfo.java" <<'JAVA'
package com.android.launcher3.model.data;
public class ItemInfo {
    public android.os.UserHandle user;
    public int container;
    public long screenId;
    public int rank;
    public int cellX;
    public int cellY;
    public String getTargetPackage() { return null; }
}
JAVA

cat > "$STUBS/com/android/launcher3/model/data/ItemInfoWithIcon.java" <<'JAVA'
package com.android.launcher3.model.data;
public class ItemInfoWithIcon extends ItemInfo {}
JAVA

cat > "$STUBS/com/android/launcher3/model/data/WorkspaceItemInfo.java" <<'JAVA'
package com.android.launcher3.model.data;
public class WorkspaceItemInfo extends ItemInfoWithIcon {}
JAVA

cat > "$STUBS/com/android/launcher3/model/data/AppInfo.java" <<'JAVA'
package com.android.launcher3.model.data;
import android.content.Context;
import android.content.pm.LauncherActivityInfo;
import android.os.UserHandle;
public class AppInfo extends ItemInfoWithIcon {
    public AppInfo(Context context, LauncherActivityInfo activity, UserHandle user) {}
    public WorkspaceItemInfo makeWorkspaceItem(Context context) {
        return new WorkspaceItemInfo();
    }
}
JAVA

cat > "$STUBS/com/android/launcher3/icons/IconCache.java" <<'JAVA'
package com.android.launcher3.icons;
import android.content.pm.LauncherActivityInfo;
import com.android.launcher3.icons.cache.CacheLookupFlag;
import com.android.launcher3.model.data.ItemInfoWithIcon;
public class IconCache {
    public void getTitleAndIcon(ItemInfoWithIcon info, LauncherActivityInfo activity,
            CacheLookupFlag lookupFlag) {}
}
JAVA

cat > "$STUBS/com/android/launcher3/LauncherAppState.java" <<'JAVA'
package com.android.launcher3;
import android.content.Context;
import com.android.launcher3.icons.IconCache;
public class LauncherAppState {
    public static LauncherAppState getInstance(Context context) { return new LauncherAppState(); }
    public IconCache getIconCache() { return new IconCache(); }
}
JAVA

cat > "$STUBS/com/android/launcher3/util/SafeCloseable.java" <<'JAVA'
package com.android.launcher3.util;
public interface SafeCloseable extends AutoCloseable {
    @Override void close();
}
JAVA

cat > "$STUBS/com/android/launcher3/util/Executors.java" <<'JAVA'
package com.android.launcher3.util;
import java.util.concurrent.Executor;
public final class Executors {
    public static final Executor MODEL_EXECUTOR = Runnable::run;
    public static Executor getTaskbarUiThread() { return Runnable::run; }
}
JAVA

cat > "$STUBS/com/android/launcher3/taskbar/TaskbarSpecsEvaluator.java" <<'JAVA'
package com.android.launcher3.taskbar;
public class TaskbarSpecsEvaluator {
    public int getMaxPinnableCount() { return 9; }
}
JAVA

cat > "$STUBS/com/android/launcher3/taskbar/TaskbarControllers.java" <<'JAVA'
package com.android.launcher3.taskbar;
public class TaskbarControllers {}
JAVA

cat > "$STUBS/com/android/launcher3/taskbar/TaskbarActivityContext.java" <<'JAVA'
package com.android.launcher3.taskbar;
import android.content.Context;
public abstract class TaskbarActivityContext extends Context {
    public TaskbarSpecsEvaluator getTaskbarSpecsEvaluator() {
        return new TaskbarSpecsEvaluator();
    }
    public void closeOnDestroy(com.android.launcher3.util.SafeCloseable closeable) {}
}
JAVA

find "$STUBS" -name '*.java' -print0 | xargs -0 javac -source 8 -target 8 \
  -classpath "$ANDROID_JAR" -d "$OUT"

javac -source 8 -target 8 -Xlint:all \
  -classpath "$ANDROID_JAR:$OUT" -d "$OUT" \
  "$ROOT/platform/launcher3/IceDockPinOrder.java" \
  "$ROOT/platform/launcher3/IceDockRepository.java" \
  "$ROOT/platform/launcher3/IceDockActivityResolver.java" \
  "$ROOT/platform/launcher3/IceDockWorkspaceItemFactory.java" \
  "$ROOT/platform/launcher3/IceDockTaskbarPinController.java" \
  "$ROOT/platform/launcher3/IceDockHotseatMatcher.java"

mkdir -p "$STUBS/com/android/launcher3/taskbar"
cat > "$STUBS/com/android/launcher3/taskbar/TaskbarModelCallbacks.java" <<'JAVA'
package com.android.launcher3.taskbar;
import java.util.Collections;
import java.util.List;
import com.android.launcher3.LauncherSettings.Favorites;
import com.android.launcher3.model.data.ItemInfo;
class TaskbarModelCallbacks {
    private List<ItemInfo> mPredictedItems = Collections.emptyList();
    private final TestItems mHotseatItems = new TestItems();
    private final TaskbarActivityContext mContext = null;
    protected TaskbarControllers mControllers;
    public void init(TaskbarControllers controllers) {
        mControllers = controllers;
    }
    void commitItemsToUI() {}
    private static final class TestItems {
        int size() { return 0; }
        ItemInfo valueAt(int index) { return null; }
    }
    void slots() {
        int predictionSize = mPredictedItems.size();
        int predictionNextIndex = 0;
        ItemInfo[] hotseatItemInfos = new ItemInfo[9];
        for (int i = 0; i < hotseatItemInfos.length; i++) {
            if (hotseatItemInfos[i] == null && predictionNextIndex < predictionSize) {
                hotseatItemInfos[i] = mPredictedItems.get(predictionNextIndex);
                hotseatItemInfos[i].screenId = i;
                predictionNextIndex++;
            }
        }
    }
}
JAVA
python3 "$ROOT/build/patch_launcher3_taskbar_model_callbacks.py" \
  "$STUBS/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"
javac -source 8 -target 8 -Xlint:all \
  -classpath "$ANDROID_JAR:$OUT" -d "$OUT" \
  "$STUBS/com/android/launcher3/taskbar/TaskbarModelCallbacks.java"

echo "PASS Launcher3 IceDock Java sources and patched TaskbarModelCallbacks compile against Android SDK and Launcher3 API stubs."
