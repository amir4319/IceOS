import com.android.launcher3.iceos.IceDockPinOrder;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public final class IceDockPinOrderTest {
    public static void main(String[] args) {
        assertEquals(Collections.emptyList(), IceDockPinOrder.normalize(null));
        assertEquals(Collections.emptyList(), IceDockPinOrder.normalize(
                Arrays.asList(null, "", "   ")));
        assertEquals(Arrays.asList("com.example.one", "com.example.two"),
                IceDockPinOrder.normalize(Arrays.asList(
                        " com.example.one ", "com.example.two",
                        "com.example.one", null, "")));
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
