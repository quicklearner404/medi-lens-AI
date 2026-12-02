# ML Kit's text recognition plugin can load the Chinese, Devanagari, Japanese and
# Korean recognisers, but MediLens only bundles the Latin one.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
