# IceWindow

IceWindow is an Android application module that discovers launchable apps and offers two launch actions:
- Normal launch.
- Request launch adjacent to the current task using Android's `FLAG_ACTIVITY_LAUNCH_ADJACENT`.\n- Save a preferred launch mode (normal or adjacent request), with explicit per-app overrides.\n- Use Alt+1 through Alt+9 for the corresponding visible app in the preferred mode, and Alt+M to switch the preferred mode.\n- Persist a user-selectable preferred launch mode (normal or adjacent request); the per-app buttons still allow either choice.\n- Support Alt+1 through Alt+9 to launch the corresponding visible app in the preferred mode, and Alt+M to switch the preferred mode.

Android's system window manager decides whether adjacent/split-screen placement is available. This app does not draw over other apps, inspect private task state, or claim to implement a privileged floating-window manager. A full IceOS desktop window manager requires platform-level integration with Android's WindowManager and task-management services.

The module is included in the generic x86_64 development package list. It has not yet been built inside AOSP or tested on T530 hardware.
