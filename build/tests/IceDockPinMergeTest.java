import com.android.launcher3.iceos.IceDockPinMerge;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public final class IceDockPinMergeTest {
    public static void main(String[] args) {
        assertEquals(Arrays.asList("hotseat.one", "shared", "hotseat.two",
                        "dock.one", "dock.two"),
                IceDockPinMerge.merge(
                        Arrays.asList(" hotseat.one ", "shared", "hotseat.two", "shared"),
                        Arrays.asList("dock.one", "shared", "dock.two"), 8));
        assertEquals(Arrays.asList("hotseat.one", "hotseat.two"),
                IceDockPinMerge.merge(
                        Arrays.asList("hotseat.one", "hotseat.two"),
                        Arrays.asList("dock.one"), 2));
        assertEquals(Collections.emptyList(),
                IceDockPinMerge.merge(Arrays.asList("a"), Arrays.asList("b"), 0));
        assertEquals(Arrays.asList("dock.one"),
                IceDockPinMerge.merge(null, Arrays.asList(null, "", " dock.one "), 5));
        assertEquals(Collections.emptyList(),
                IceDockPinMerge.merge(null, null, 5));
        List<String> result = IceDockPinMerge.merge(
                Collections.emptyList(), Arrays.asList("dock.one"), 5);
        try {
            result.add("dock.two");
            throw new AssertionError("merged list must be immutable");
        } catch (UnsupportedOperationException expected) {
            // Expected.
        }
        System.out.println("IceDock pin merge tests passed.");
    }

    private static void assertEquals(List<String> expected, List<String> actual) {
        if (!expected.equals(actual)) {
            throw new AssertionError("Expected " + expected + " but got " + actual);
        }
    }
}
