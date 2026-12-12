# Flutter's own rules ship with the Flutter Gradle plugin; plugins ship
# consumer rules. These cover the gaps seen in practice.

# flutter_local_notifications serialises scheduled notifications with Gson.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*

# Keep file/line info so Crashlytics stack traces stay readable.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Play Core (deferred components) is referenced by Flutter but not shipped.
-dontwarn com.google.android.play.core.**
