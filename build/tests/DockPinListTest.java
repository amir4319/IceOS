import com.iceos.dock.DockPinList;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public final class DockPinListTest {
    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    public static void main(String[] args) {
        List<String> parsed = DockPinList.parse(" a.b, c.d, a.b, ,e.f ");
        check(parsed.equals(Arrays.asList("a.b", "c.d", "e.f")),
                "parse must trim and deduplicate without changing order");
        check(DockPinList.serialize(parsed).equals("a.b,c.d,e.f"),
                "serialize must preserve order");

        check(DockPinList.move(parsed, "e.f", -1), "move left should succeed");
        check(parsed.equals(Arrays.asList("a.b", "e.f", "c.d")),
                "move left must preserve the other items");
        check(DockPinList.move(parsed, "a.b", 1), "move right should succeed");
        check(parsed.equals(Arrays.asList("e.f", "a.b", "c.d")),
                "move right must preserve order");
        check(!DockPinList.move(parsed, "e.f", -1), "move beyond first slot must fail");
        check(!DockPinList.move(parsed, "missing.pkg", 1), "unknown package must not move");
        check(!DockPinList.move(parsed, "a.b", 0), "zero direction must be rejected");

        check(DockPinList.remove(parsed, "a.b"), "remove should succeed");
        check(!DockPinList.remove(parsed, "a.b"), "second remove should be false");

        List<String> full = new ArrayList<>();
        for (int i = 0; i < DockPinList.MAX_PINS; i++) {
            check(DockPinList.add(full, "pkg.app" + i), "slot should accept package " + i);
        }
        check(full.size() == 9, "dock must have nine slots");
        check(!DockPinList.add(full, "pkg.extra"), "tenth pin must be rejected");
        check(!DockPinList.add(full, "pkg.app0"), "duplicate pin must be rejected");
        check(!DockPinList.add(full, " "), "blank package must be rejected");
        check(DockPinList.parse(null).isEmpty(), "null preferences must be empty");
        List<String> oversized = DockPinList.parse(
                "a.a,b.b,c.c,d.d,e.e,f.f,g.g,h.h,i.i,j.j,k.k");
        check(oversized.size() == DockPinList.MAX_PINS,
                "stored preferences must be capped at nine entries");

        System.out.println("PASS DockPinList ordering, capacity, and serialization");
    }
}
