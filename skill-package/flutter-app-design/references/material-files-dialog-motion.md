# Material Files dialog motion source chain

Use this reference when implementing or reviewing `assets/widgets/app_material_dialog.dart`.

Pinned upstream state:

- Material Files commit: `fc1250038496ebf4d4c139f62d16f0071f2c995a`.
- `NameDialogFragment.kt` creates the dialog with `MaterialAlertDialogBuilder` and keeps validation-owned dismissal plus IME submission.
- `themes_material3.xml` inherits `Theme.Material3.DynamicColors.DayNight.NoActionBar`.
- `app/build.gradle` pins `com.google.android.material:material:1.13.0`.
- Material Components 1.13.0 resolves the Material 3 alert dialog window animation to `m3_motion_fade_enter` and `m3_motion_fade_exit`.

Exact Flutter mapping:

- Enter: `400ms`, `Cubic(0.1, 0.7, 0.1, 1)`, opacity `0 -> 1`, scale `0.8 -> 1`, pivot center.
- Exit: `150ms`, `Cubic(0.3, 0, 0.8, 0.2)`, opacity `1 -> 0`, no scale transform.
- Reduced motion: both durations become zero and the child is returned without transition wrappers.

Source URLs:

- `https://github.com/zhanghai/MaterialFiles/blob/fc1250038496ebf4d4c139f62d16f0071f2c995a/app/src/main/java/me/zhanghai/android/files/filelist/NameDialogFragment.kt`
- `https://github.com/zhanghai/MaterialFiles/blob/fc1250038496ebf4d4c139f62d16f0071f2c995a/app/src/main/res/values/themes_material3.xml`
- `https://github.com/zhanghai/MaterialFiles/blob/fc1250038496ebf4d4c139f62d16f0071f2c995a/app/build.gradle`
- `https://github.com/material-components/material-components-android/blob/1.13.0/lib/java/com/google/android/material/motion/res/anim/m3_motion_fade_enter.xml`
- `https://github.com/material-components/material-components-android/blob/1.13.0/lib/java/com/google/android/material/motion/res/anim/m3_motion_fade_exit.xml`
