# Preserve annotations, generics, and enclosing metadata for Gson and desugaring
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keepattributes SourceFile,LineNumberTable

# VetPocket native app classes (MainActivity, VetPocketWidgetProvider, MethodChannels)
-keep class com.vetpocket.vet_pocket.** { *; }

# Flutter engine, embedding, and plugins
-keep class io.flutter.** { *; }

# flutter_local_notifications (scheduled receivers and serialized models)
-keep class com.dexterous.** { *; }

# sqflite database plugin
-keep class com.tekartik.sqflite.** { *; }

# Gson reflection safety (used by flutter_local_notifications)
-keep class com.google.gson.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Suppress warnings for optional JDK/non-Android classes
-dontwarn javax.**
-dontwarn sun.**
-dontwarn java.lang.instrument.**
-dontwarn org.conscrypt.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn com.google.android.play.core.**
