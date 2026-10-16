"""Ajusta el proyecto Android generado por `flutter create .` (permisos y desugaring)."""
import pathlib, re

root = pathlib.Path('android/app')
man = root / 'src/main/AndroidManifest.xml'
t = man.read_text()
for perm in ('POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED', 'VIBRATE'):
    line = f'<uses-permission android:name="android.permission.{perm}"/>'
    if perm not in t:
        t = t.replace('<application', line + '\n    <application', 1)
man.write_text(t)

kts = root / 'build.gradle.kts'
groovy = root / 'build.gradle'
if kts.exists():
    g = kts.read_text()
    if 'isCoreLibraryDesugaringEnabled' not in g:
        g = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', g, count=1)
    if 'desugar_jdk_libs' not in g:
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
    kts.write_text(g)
elif groovy.exists():
    g = groovy.read_text()
    if 'coreLibraryDesugaringEnabled' not in g:
        g = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        coreLibraryDesugaringEnabled true', g, count=1)
    if 'desugar_jdk_libs' not in g:
        g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
    groovy.write_text(g)

# Plugins con JVM target distinto (Java 11 vs Kotlin 1.8): no fallar por eso
gp = pathlib.Path('android/gradle.properties')
gt = gp.read_text() if gp.exists() else ''
if 'kotlin.jvm.target.validation.mode' not in gt:
    gt += '\nkotlin.jvm.target.validation.mode=ignore\n'
gp.write_text(gt)
print('Android parcheado')
