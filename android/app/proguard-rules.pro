# flutter_local_notifications stores scheduled notifications with Gson;
# keep its model classes and generic signatures for R8 (release builds).
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
