package com.android.systemui.iceos;

import com.android.systemui.CoreStartable;

import dagger.Binds;
import dagger.Module;
import dagger.multibindings.ClassKey;
import dagger.multibindings.IntoMap;

/** Dagger binding for the IceOS dock-state observer CoreStartable. */
@Module
public abstract class IceDockStartableModule {
    @Binds
    @IntoMap
    @ClassKey(IceDockCoreStartable.class)
    public abstract CoreStartable bindIceDockCoreStartable(IceDockCoreStartable startable);
}
