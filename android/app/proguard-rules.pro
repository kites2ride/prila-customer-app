# flutter_local_notifications: keep the classes it (de)serialises with Gson so release (R8) builds
# do not break scheduled / displayed notifications.
-keep class com.dexterous.** { *; }
-keepattributes *Annotation*
-keepattributes Signature
