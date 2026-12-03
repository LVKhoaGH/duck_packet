DuckPacket v25 - Cap nhat Android mot cham + khoa ky co dinh (CHUA BIEN DICH)

MOI:  lib/update_service.dart
      android/app/src/main/kotlin/com/example/duck_packet/UpdateFileProvider.kt
      android/app/src/main/res/xml/update_paths.xml
DE:   lib/settings_screen.dart (them hang "App update")
      android/app/build.gradle.kts (ky bang release.jks neu co, khong thi debug)
      android/app/src/main/AndroidManifest.xml (CRLF; them REQUEST_INSTALL_PACKAGES + provider)
      android/app/src/main/kotlin/com/example/duck_packet/MainActivity.kt (CRLF; them kenh duckpacket/update)
      .github/workflows/build-apk.yml (khoi phuc khoa, build-number, tao Release build-N moi lan push main)
XOA:  khong

LUU Y: bo trigger tag v* trong workflow; moi lan push main se tao Release "build-N".
Phai tao 4 GitHub Secrets (KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD)
TRUOC khi push, neu khong ban build dau se ky bang khoa debug.
