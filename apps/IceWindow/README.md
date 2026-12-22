# IceWindow

IceWindow is an Android application module that discovers launchable apps and offers two launch actions:
- Normal launch.
- Request launch adjacent to the current task using Android's `FLAG_ACTIVITY_LAUNCH_ADJACENT`.

Android's system window manager decides whether adjacent/split-screen placement is available. This app does not draw over other apps, inspect private task state, or claim to implement a privileged floating-window manager. A full IceOS desktop window manager requires platform-level integration with Android's WindowManager and task-management services.

The module is included in the generic x86_64 development package list. It has not yet been built inside AOSP or tested on T530 hardware.
