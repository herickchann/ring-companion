# flutter_local_notifications 18 uses Gson 2.8.9 to restore saved reminders.
# R8 must retain generic type information even for anonymous TypeToken classes.
# https://google.github.io/gson/Troubleshooting.html#typetoken-raw
-keepattributes Signature,*Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken { *; }

# Preserve adapter interfaces and annotated fields used by Gson reflection.
# Matches the configuration recommended by the installed notification plugin.
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
