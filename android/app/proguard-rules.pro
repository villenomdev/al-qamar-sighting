# flutter_local_notifications serializes scheduled notifications with
# Gson (TypeToken<ArrayList<NotificationDetails>>). The Flutter
# Gradle plugin enables R8 minification for release builds, and
# without these rules R8 strips the generic Signature, so every
# zonedSchedule call throws "Missing type parameter" on device
# (seen in v1.0.5 diagnostic, Redmi Note 14 / Android 16).
# The plugin ships no consumer ProGuard rules; its README requires
# the app to add the Gson rules. Keep this file in the repo and
# recreated by CI if the generated scaffold drops it.

# Keep generic signatures; needed for Gson type resolution.
-keepattributes Signature
-keepattributes *Annotation*

# Keep TypeToken and its (anonymous) subclasses with their
# generic signatures under R8 full mode.
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# Gson adapters used by the plugin's RuntimeTypeAdapterFactory.
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-dontwarn sun.misc.**

# Plugin classes and models are (de)serialized by Gson into
# SharedPreferences and alarm intents, and receivers are created
# by the system; keep names and fields stable across updates so
# previously scheduled notifications still deserialize.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
