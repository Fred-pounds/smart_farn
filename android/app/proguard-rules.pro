# TensorFlow Lite ProGuard rules
-keep class org.tensorflow.lite.** { *; }
-keep class org.tensorflow.lite.gpu.** { *; }
-dontwarn org.tensorflow.lite.**

# Firebase ProGuard rules (optional but recommended)
-keep class com.google.firebase.** { *; }

# Avoid stripping shared libraries
-keep class com.google.android.gms.internal.** { *; }
-dontwarn com.google.android.gms.internal.**
