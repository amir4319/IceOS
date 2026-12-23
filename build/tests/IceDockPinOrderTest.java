import com.android.launcher3.iceos.IceDockPinOrder;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.LinkedHashMap;
import java.util.Map;

public final class IceDockPinOrderTest {
    public static void main(String[] args) {
        assertEquals(Collections.emptyList(), IceDockPinOrder.normalize(null));
        assertEquals(Collections.emptyList(), IceDockPinOrder.normalize(
                Arrays.asList(null, "", "   ")));
        assertEquals(Arrays.asList("com.example.one", "com.example.two"),
                IceDockPinOrder.normalize(Arrays.asList(
                        " com.example.one ", "com.example.two",
                        "com.example.one", null, "")));
        Map<Integer, List<String>> duplicatePositions = new LinkedHashMap<>();
        duplicatePositions.put(4, Arrays.asList("com.example.first", "com.example.second"));
        duplicatePositions.put(1, Arrays.asList("com.example.zero"));
        duplicatePositions.put(8, Arrays.asList("com.example.first"));
        assertEquals(Arrays.asList("com.example.zero", "com.example.first", "com.example.second"),
                IceDockPinOrder.normalizeByPosition(duplicatePositions));
        assertEquals(Collections.emptyList(), IceDockPinOrder.normalizeByPosition(null));
        List<String> result = IceDockPinOrder.normalize(
                Arrays.asList("com.example.one"));
        try {
            result.add("com.example.two");
            throw new AssertionError("normalized list must be immutable");
        } catch (UnsupportedOperationException expected) {
            // Expected.
        }
        System.out.println("IceDock pin ordering tests passed.");
    }

    private static void assertEquals(List<String> expected, List<String> actual) {
        if (!expected.equals(actual)) {
            throw new AssertionError("Expected " + expected + " but got " + actual);
        }
    }
}
