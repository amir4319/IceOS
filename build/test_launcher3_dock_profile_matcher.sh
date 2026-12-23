#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/src/android/os" "$TMP/src/com/android/launcher3/model/data" "$TMP/classes"
cat > "$TMP/src/android/os/UserHandle.java" <<'JAVA'
package android.os;
public final class UserHandle {
    public final int id;
    public UserHandle(int id) { this.id = id; }
    @Override public boolean equals(Object other) {
        return other instanceof UserHandle && ((UserHandle) other).id == id;
    }
    @Override public int hashCode() { return id; }
}
JAVA
cat > "$TMP/src/com/android/launcher3/model/data/ItemInfo.java" <<'JAVA'
package com.android.launcher3.model.data;
import android.os.UserHandle;
public class ItemInfo {
    public UserHandle user;
    private final String targetPackage;
    public ItemInfo(String targetPackage, UserHandle user) {
        this.targetPackage = targetPackage;
        this.user = user;
    }
    public String getTargetPackage() { return targetPackage; }
}
JAVA
cat > "$TMP/src/ProfileMatcherTest.java" <<'JAVA'
import android.os.UserHandle;
import com.android.launcher3.model.data.ItemInfo;
import com.android.launcher3.iceos.IceDockHotseatMatcher;

public final class ProfileMatcherTest {
    public static void main(String[] args) {
        UserHandle personal = new UserHandle(0);
        UserHandle work = new UserHandle(10);
        ItemInfo personalA = new ItemInfo("com.example.app", personal);
        ItemInfo personalB = new ItemInfo("com.example.app", new UserHandle(0));
        ItemInfo workCopy = new ItemInfo("com.example.app", work);
        ItemInfo otherApp = new ItemInfo("com.example.other", personal);
        check(IceDockHotseatMatcher.isDuplicateForSameUser(personalA, personalB),
                "same package and same profile must be duplicate");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(personalA, workCopy),
                "same package in different profiles must remain distinct");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(personalA, otherApp),
                "different packages must remain distinct");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(
                new ItemInfo(null, personal), personalB),
                "missing package must not match");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(null, personalB),
                "null candidate must not match");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(
                new ItemInfo("com.example.app", null), personalA),
                "unknown candidate profile must not be deduplicated");
        check(!IceDockHotseatMatcher.isDuplicateForSameUser(
                personalA, new ItemInfo("com.example.app", null)),
                "unknown existing profile must not be deduplicated");
        System.out.println("IceDock profile-aware hotseat matcher tests passed.");
    }
    private static void check(boolean value, String message) {
        if (!value) throw new AssertionError(message);
    }
}
JAVA
javac -d "$TMP/classes" \
  "$TMP/src/android/os/UserHandle.java" \
  "$TMP/src/com/android/launcher3/model/data/ItemInfo.java" \
  "$ROOT/platform/launcher3/IceDockHotseatMatcher.java" \
  "$TMP/src/ProfileMatcherTest.java"
java -cp "$TMP/classes" ProfileMatcherTest
