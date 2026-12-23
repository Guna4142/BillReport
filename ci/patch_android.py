"""Adds the microphone permission, app name and your signing key to the
Android project that `flutter create` generates during the build."""
import pathlib
import re

manifest = pathlib.Path('android/app/src/main/AndroidManifest.xml')
text = manifest.read_text()
assert '<application' in text, 'unexpected AndroidManifest.xml'
extra = '''<uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.INTERNET"/>
    <queries>
        <intent>
            <action android:name="android.speech.RecognitionService"/>
        </intent>
    </queries>
    '''
text = text.replace('<application', extra + '<application', 1)
text, count = re.subn(r'android:label="[^"]*"', 'android:label="Bill Report"', text, count=1)
assert count == 1, 'app label not found'
manifest.write_text(text)

gradle = pathlib.Path('android/app/build.gradle.kts')
assert gradle.exists(), 'build.gradle.kts not found'
gradle.write_text(gradle.read_text() + '''
android {
    signingConfigs {
        create("ownKey") {
            storeFile = file(System.getenv("KEYSTORE_PATH"))
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = "billreport"
            keyPassword = System.getenv("KEYSTORE_PASSWORD")
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("ownKey")
        }
    }
}
''')
