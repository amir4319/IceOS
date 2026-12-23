package com.android.systemui.iceos;

import android.content.Context;
import android.util.Log;
import com.android.systemui.CoreStartable;
import com.android.systemui.dagger.SysUISingleton;
import com.android.systemui.dagger.qualifiers.Application;
import java.util.List;
import javax.inject.Inject;

/** Owns the IceDock pin model and reusable view for the SystemUI process. */
@SysUISingleton
public final class IceDockCoreStartable implements CoreStartable {
    private static final String TAG = "IceDockCoreStartable";
    private final IceDockRepository repository;
    private final IceDockTaskbarView taskbarView;

    @Inject
    public IceDockCoreStartable(@Application Context context) {
        taskbarView = new IceDockTaskbarView(context);
        repository = new IceDockRepository(context, new IceDockRepository.Listener() {
            @Override
            public void onPinsChanged(List<String> packageNames) {
                taskbarView.setPinnedPackages(packageNames);
                Log.i(TAG, "Updated taskbar model with " + packageNames.size() + " pinned apps");
            }
            @Override
            public void onUnavailable() {
                taskbarView.setPinnedPackages(java.util.Collections.emptyList());
                Log.w(TAG, "IceDock provider unavailable; taskbar model cleared");
            }
        });
    }

    @Override public void start() { repository.start(); }

    /** The branch-specific desktop host owns attaching and detaching this view. */
    public IceDockTaskbarView getTaskbarView() { return taskbarView; }
}
