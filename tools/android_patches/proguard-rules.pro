# Experimental R8 rules for Snake Shift (Godot engine glue, plugin, native methods).
-keep class org.godotengine.** { *; }
-keep class com.godot.game.** { *; }
-keep class com.poingstudios.** { *; }
-keepclassmembers class * { native <methods>; }
-keepclassmembers class * { @org.godotengine.godot.plugin.UsedByGodot *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-dontwarn **
