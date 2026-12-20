# R8 / ProGuard rules for the Prila customer release build.
# Flutter's Gradle plugin already adds the engine's consumer rules; these cover the plugins
# that use reflection / serialization. Re-test a release APK on device after changing plugins.

-keepattributes Signature,*Annotation*,InnerClasses,EnclosingMethod

# Flutter embedding + plugin registrant
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugin.** { *; }
-dontwarn io.flutter.embedding.**

# App entry points (MainActivity uses ShortcutManagerCompat + location settings)
-keep class com.prila.customer.** { *; }

# Firebase (core, messaging, crashlytics) + Google Play services (maps, location, tasks)
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class com.google.android.gms.maps.** { *; }
-keep class com.google.android.gms.location.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
# Crashlytics: keep line numbers + custom exceptions for readable native traces
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# flutter_secure_storage (+ androidx.security crypto / Tink)
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn javax.annotation.concurrent.**

# flutter_local_notifications (Gson-serialised scheduled notifications)
-keep class com.dexterous.** { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.reflect.TypeToken { *; }
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken

# geolocator, permission_handler, image_picker, url_launcher, shared_preferences,
# package_info_plus, quick_actions, in_app_update (Play Core / app-update)
-keep class com.baseflow.geolocator.** { *; }
-keep class com.baseflow.permissionhandler.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class dev.fluttercommunity.plus.packageinfo.** { *; }
-keep class io.flutter.plugins.quickactions.** { *; }
-keep class de.ffuf.in_app_update.** { *; }
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Flutter's deferred components reference Play Core split-install classes that are optional
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
