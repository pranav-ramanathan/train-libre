# Dependencies supply their own consumer rules. Preserve JNI entry points.
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
