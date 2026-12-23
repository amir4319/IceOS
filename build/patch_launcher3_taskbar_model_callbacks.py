#!/usr/bin/env python3
"""Apply a guarded IceDock integration to BlissOS Launcher3 TaskbarModelCallbacks."""
from pathlib import Path
import sys

target = Path(sys.argv[1])
source = target.read_text(encoding="utf-8")
original = source

# Refuse partially patched or drifted sources before changing any bytes.
integration_markers = (
    "mIceDockController",
    "mIceDockController.start();",
    "dockNextIndex",
    "hotseatItemInfos[i].cellX = i;",
    "pinnedInIceDock",
)
present = [marker in source for marker in integration_markers]
if any(present) and not all(present):
    raise SystemExit("Partially integrated TaskbarModelCallbacks; refusing unsafe repair")
if not any(present):
    required_anchors = (
        "    private List<ItemInfo> mPredictedItems = Collections.emptyList();",
        """    public void init(TaskbarControllers controllers) {
        mControllers = controllers;
    }""",
        """            if (hotseatItemInfos[i] == null && predictionNextIndex < predictionSize) {
                hotseatItemInfos[i] = mPredictedItems.get(predictionNextIndex);
                hotseatItemInfos[i].screenId = i;
                predictionNextIndex++;
            }""",
        "        int predictionNextIndex = 0;\n",
    )
    missing = [anchor for anchor in required_anchors if anchor not in source]
    if missing:
        raise SystemExit("Unsupported TaskbarModelCallbacks: required source anchors missing")

field_anchor = "    private List<ItemInfo> mPredictedItems = Collections.emptyList();"
field_insert = field_anchor + """
    // IceDock pins are kept separate from Launcher3's persisted hotseat model.
    private List<ItemInfo> mIceDockItems = Collections.emptyList();
    private com.android.launcher3.iceos.IceDockTaskbarPinController mIceDockController;
"""
if "mIceDockController" not in source:
    if field_anchor not in source:
        raise SystemExit("Unsupported TaskbarModelCallbacks: field anchor not found")
    source = source.replace(field_anchor, field_insert, 1)

init_anchor = """    public void init(TaskbarControllers controllers) {
        mControllers = controllers;
    }"""
init_replacement = """    public void init(TaskbarControllers controllers) {
        mControllers = controllers;
        if (mIceDockController == null) {
            mIceDockController = new com.android.launcher3.iceos.IceDockTaskbarPinController(
                    mContext, android.os.UserHandle.getUserHandleForUid(android.os.Process.myUid()),
                    mContext.getTaskbarSpecsEvaluator().getMaxPinnableCount(),
                    items -> {
                        mIceDockItems = new java.util.ArrayList<>(items);
                        commitItemsToUI();
                    });
            mContext.closeOnDestroy(mIceDockController);
            mIceDockController.start();
        }
    }"""
if "mIceDockController.start();" not in source:
    if init_anchor not in source:
        raise SystemExit("Unsupported TaskbarModelCallbacks: init anchor not found")
    source = source.replace(init_anchor, init_replacement, 1)

loop_anchor = """            if (hotseatItemInfos[i] == null && predictionNextIndex < predictionSize) {
                hotseatItemInfos[i] = mPredictedItems.get(predictionNextIndex);
                hotseatItemInfos[i].screenId = i;
                predictionNextIndex++;
            }"""
loop_replacement = """            if (hotseatItemInfos[i] == null && dockNextIndex < mIceDockItems.size()) {
                ItemInfo dockItem = mIceDockItems.get(dockNextIndex++);
                boolean alreadyInHotseat = false;
                for (int existingIndex = 0;
                        existingIndex < mHotseatItems.size(); existingIndex++) {
                    ItemInfo existingItem = mHotseatItems.valueAt(existingIndex);
                    if (existingItem != null
                            && com.android.launcher3.iceos.IceDockHotseatMatcher
                                    .isDuplicateForSameUser(dockItem, existingItem)) {
                        alreadyInHotseat = true;
                        break;
                    }
                }
                if (!alreadyInHotseat) {
                    hotseatItemInfos[i] = dockItem;
                    hotseatItemInfos[i].container = Favorites.CONTAINER_HOTSEAT;
                    hotseatItemInfos[i].screenId = i;
                    hotseatItemInfos[i].rank = i;
                    hotseatItemInfos[i].cellX = i;
                }
            }
            if (hotseatItemInfos[i] == null && predictionNextIndex < predictionSize) {
                while (predictionNextIndex < predictionSize) {
                    ItemInfo predictedItem = mPredictedItems.get(predictionNextIndex++);
                    boolean pinnedInIceDock = false;
                    for (ItemInfo dockItem : mIceDockItems) {
                        if (com.android.launcher3.iceos.IceDockHotseatMatcher
                                .isDuplicateForSameUser(dockItem, predictedItem)) {
                            pinnedInIceDock = true;
                            break;
                        }
                    }
                    if (!pinnedInIceDock) {
                        hotseatItemInfos[i] = predictedItem;
                        hotseatItemInfos[i].screenId = i;
                        break;
                    }
                }
            }"""
if "dockNextIndex" not in source:
    if loop_anchor not in source:
        raise SystemExit("Unsupported TaskbarModelCallbacks: hotseat loop anchor not found")
    source = source.replace(
        "        int predictionNextIndex = 0;\n",
        "        int predictionNextIndex = 0;\n        int dockNextIndex = 0;\n", 1)
    source = source.replace(loop_anchor, loop_replacement, 1)

if source != original:
    target.write_text(source, encoding="utf-8")
    print("Patched TaskbarModelCallbacks with IceDock lifecycle and slot binding.")
else:
    print("TaskbarModelCallbacks IceDock integration already present.")
