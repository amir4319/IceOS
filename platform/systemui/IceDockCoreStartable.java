package com.android.systemui.iceos;

import android.content.Context;
import android.util.Log;

import com.android.systemui.CoreStartable;
import com.android.systemui.dagger.SysUISingleton;
import com.android.systemui.dagger.qualifiers.Application;

import java.util.List;

import javax.inject.Inject;

/**
 * SystemUI process-lifetime observer for IceDock's pinned shortcut state.
 *
 * This startable intentionally does not draw UI or manipulate tasks. The
 * desktop taskbar host will consume this state in a later platform patch.
 */
@SysUISingleton
public final class IceDockCoreStartable implements CoreStartable {
    private static final String TAG = "IceDockCoreStartable";

    private final IceDockRepository repository;

    @Inject
    public IceDockCoreStartable(@Application Context context) {
        repository = new IceDockRepository(context, new IceDockRepository.Listener() {
            @Override
            public void onPinsChanged(List<String> packageNames) {
                Log.i(TAG, "Loaded " + packageNames.size() + " pinned packages");
            }

            @Override
            public void onUnavailable() {
                Log.w(TAG, "IceDock provider unavailable; taskbar pins will be retried on change");
            }
        });
    }

    @Override
    public void start() {
        repository.start();
    }
}
