#!/bin/bash
set -e

# ============================
# 🧠 Input Parameters
# ============================
PWA_URL=$1
APP_NAME=$2
ONESIGNAL_APP_ID=$3

if [ -z "$PWA_URL" ]; then
  echo "Usage: ./create_flutter_pwa.sh <PWA_URL> [APP_NAME] [ONESIGNAL_APP_ID]"
  echo "Example: ./create_flutter_pwa.sh https://example.com"
  echo "         ./create_flutter_pwa.sh https://example.com MyApp"
  echo "         ./create_flutter_pwa.sh https://example.com MyApp onesignal-app-id"
  exit 1
fi

# ============================
# 🌐 Fetch metadata from website
# ============================
echo "🔍 Fetching metadata from $PWA_URL..."

# Download the HTML
HTML_CONTENT=$(curl -sL "$PWA_URL")

# Extract apple-mobile-web-app-title
META_TITLE=$(echo "$HTML_CONTENT" | grep -o '<meta name="apple-mobile-web-app-title" content="[^"]*"' | sed -E 's/.*content="([^"]*)".*/\1/' | head -1)

# If no apple-mobile-web-app-title, try og:title or regular title
if [ -z "$META_TITLE" ]; then
  META_TITLE=$(echo "$HTML_CONTENT" | grep -o '<meta property="og:title" content="[^"]*"' | sed -E 's/.*content="([^"]*)".*/\1/' | head -1)
fi

if [ -z "$META_TITLE" ]; then
  META_TITLE=$(echo "$HTML_CONTENT" | grep -o '<title>[^<]*</title>' | sed -E 's/<\/?title>//g' | head -1)
fi

# Use META_TITLE if found, otherwise use provided APP_NAME
if [ -n "$META_TITLE" ]; then
  DISPLAY_NAME="$META_TITLE"
  echo "✅ Found app title: $DISPLAY_NAME"
else
  DISPLAY_NAME="$APP_NAME"
  echo "⚠️  No meta title found, using: $DISPLAY_NAME"
fi

# Extract apple-touch-icon
APPLE_ICON_URL=$(echo "$HTML_CONTENT" | grep -o '<link rel="apple-touch-icon"[^>]*href="[^"]*"' | sed -E 's/.*href="([^"]*)".*/\1/' | head -1)

if [ -z "$APPLE_ICON_URL" ]; then
  APPLE_ICON_URL=$(echo "$HTML_CONTENT" | grep -o '<link rel="apple-touch-icon-precomposed"[^>]*href="[^"]*"' | sed -E 's/.*href="([^"]*)".*/\1/' | head -1)
fi

# Extract domain for constructing full URLs
DOMAIN=$(echo "$PWA_URL" | sed -E 's~(https?://[^/]+).*~\1~')

# Make icon URL absolute if it's relative
if [ -n "$APPLE_ICON_URL" ]; then
  if [[ "$APPLE_ICON_URL" == /* ]]; then
    APPLE_ICON_URL="${DOMAIN}${APPLE_ICON_URL}"
  elif [[ "$APPLE_ICON_URL" != http* ]]; then
    APPLE_ICON_URL="${DOMAIN}/${APPLE_ICON_URL}"
  fi
  echo "✅ Found apple-touch-icon: $APPLE_ICON_URL"
fi

# ============================
# 🏗️ Generate package name and sanitize app name
# ============================
# Extract store name from URL (e.g., /store/pibg-adis-azizan -> pibg-adis-azizan)
STORE_NAME=$(echo "$PWA_URL" | sed -E 's~.*/store/([^/?]+).*~\1~')

# If URL doesn't contain /store/, fall back to domain-based naming
if [[ "$STORE_NAME" == "$PWA_URL" ]]; then
  CLEAN_DOMAIN=$(echo "$PWA_URL" | sed -E 's~https?://~~; s~/.*~~; s~[^a-zA-Z0-9]~~g')
  PACKAGE_NAME="com.${CLEAN_DOMAIN}.app"
  # Default project name from domain if APP_NAME not provided
  DEFAULT_PROJECT_NAME=$(echo "$CLEAN_DOMAIN" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g')
else
  # Clean store name: replace hyphens/underscores with dots, remove invalid chars
  CLEAN_STORE=$(echo "$STORE_NAME" | sed -E 's/[-_]+/./g; s/[^a-zA-Z0-9.]//g; s/\.+/./g; s/^\.|\.$//')
  PACKAGE_NAME="org.herepay.store.${CLEAN_STORE}"
  # Default project name from store name if APP_NAME not provided
  DEFAULT_PROJECT_NAME=$(echo "$STORE_NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g')
fi

# Use provided APP_NAME or default from URL
if [ -n "$APP_NAME" ]; then
  # Convert APP_NAME to valid Dart package name (lowercase, underscores)
  DART_APP_NAME=$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g; s/^_+//; s/_+$//')
else
  DART_APP_NAME="$DEFAULT_PROJECT_NAME"
fi

# Ensure it doesn't start with a number
if [[ $DART_APP_NAME =~ ^[0-9] ]]; then
  DART_APP_NAME="app_${DART_APP_NAME}"
fi

echo "🚀 Creating Flutter PWA Wrapper"
echo "📦 App Name: $DISPLAY_NAME"
echo "📱 Project Name: $DART_APP_NAME"
echo "🌍 PWA URL: $PWA_URL"
echo "📱 Package: $PACKAGE_NAME"
if [ -n "$ONESIGNAL_APP_ID" ]; then
  echo "🔔 OneSignal: $ONESIGNAL_APP_ID"
fi
echo "--------------------------------------"

# ============================
# 🧰 Create Flutter project
# ============================
flutter create --org "$PACKAGE_NAME" "$DART_APP_NAME"
cd "$DART_APP_NAME"

# ============================
# 📝 Update pubspec.yaml with fetched metadata
# ============================
if [ -n "$DISPLAY_NAME" ]; then
  # Update the name field in pubspec.yaml to use display name (sanitized)
  PUBSPEC_NAME=$(echo "$DISPLAY_NAME" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g; s/^_+//; s/_+$//')
  sed -i "s/^name: .*/name: $PUBSPEC_NAME/" pubspec.yaml
  
  # Update description with meaningful content
  DESCRIPTION="A Progressive Web App wrapper for $DISPLAY_NAME - Built with Flutter"
  sed -i "s/^description: .*/description: \"$DESCRIPTION\"/" pubspec.yaml
  
  echo "✅ Updated pubspec.yaml with app name: $PUBSPEC_NAME"
fi

# ============================
# 📦 Add dependencies
# ============================
if [ -n "$ONESIGNAL_APP_ID" ]; then
  flutter pub add webview_flutter onesignal_flutter flutter_native_splash flutter_launcher_icons
else
  flutter pub add webview_flutter flutter_native_splash flutter_launcher_icons
fi

# ============================
# 🧾 pubspec configurations
# ============================
cat >> pubspec.yaml <<EOF

flutter_native_splash:
  color: "#ffffff"
  image: assets/splash.png

flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon.png"
EOF

# ============================
# 🖼️ Fetch website icon
# ============================
mkdir -p assets

echo "🔍 Fetching icon from website..."

# Try multiple favicon sources
ICON_DOWNLOADED=false

# Try apple-touch-icon first if we found it in meta
if [ -n "$APPLE_ICON_URL" ]; then
  if curl -sL -o /tmp/temp_icon "$APPLE_ICON_URL" 2>/dev/null && [ -s /tmp/temp_icon ]; then
    file_type=$(file -b --mime-type /tmp/temp_icon 2>/dev/null || echo "unknown")
    if [[ "$file_type" == image/* ]]; then
      if command -v convert &> /dev/null; then
        if convert /tmp/temp_icon -resize 512x512 assets/icon.png 2>/dev/null; then
          ICON_DOWNLOADED=true
          echo "✅ Downloaded apple-touch-icon from meta tag"
        fi
      else
        if [[ "$file_type" == "image/png" ]]; then
          cp /tmp/temp_icon assets/icon.png
          ICON_DOWNLOADED=true
          echo "✅ Downloaded apple-touch-icon from meta tag"
        fi
      fi
    fi
  fi
fi

# If apple-touch-icon didn't work, try other sources
if [ "$ICON_DOWNLOADED" = false ]; then
  for url in \
    "${DOMAIN}/apple-touch-icon.png" \
    "${DOMAIN}/android-chrome-512x512.png" \
    "${DOMAIN}/android-chrome-192x192.png" \
    "${DOMAIN}/favicon-96x96.png" \
    "${DOMAIN}/favicon.png" \
    "https://www.google.com/s2/favicons?domain=${DOMAIN}&sz=256"; do
    
    if curl -sL -o /tmp/temp_icon "$url" 2>/dev/null && [ -s /tmp/temp_icon ]; then
      # Check if it's a valid image by trying to identify it
      file_type=$(file -b --mime-type /tmp/temp_icon 2>/dev/null || echo "unknown")
      if [[ "$file_type" == image/* ]]; then
        # Try to convert to PNG using ImageMagick if available
        if command -v convert &> /dev/null; then
          if convert /tmp/temp_icon -resize 512x512 assets/icon.png 2>/dev/null; then
            ICON_DOWNLOADED=true
            echo "✅ Downloaded and converted icon from $url"
            break
          fi
        else
          # No ImageMagick, just copy if it's already PNG
          if [[ "$file_type" == "image/png" ]]; then
            cp /tmp/temp_icon assets/icon.png
            ICON_DOWNLOADED=true
            echo "✅ Downloaded icon from $url"
            break
          fi
        fi
      fi
    fi
  done
fi

# Fallback to placeholder if download failed
if [ "$ICON_DOWNLOADED" = false ]; then
  echo "⚠️  Could not fetch valid icon, using placeholder"
  # Create a simple colored placeholder using ImageMagick or base64
  if command -v convert &> /dev/null; then
    convert -size 512x512 xc:#4285F4 -pointsize 200 -fill white -gravity center -annotate +0+0 "PWA" assets/icon.png 2>/dev/null || \
    cat > assets/icon.png <<EOF
$(base64 -d <<< iVBORw0KGgoAAAANSUhEUgAAAMgAAADICAMAAACahl6sAAAAP1BMVEUAAAD////////////////////////////////////////////////////////////////////YWJNZAAAAFHRSTlMAAQIDBAUGBwgJCgsMDQ4PEBESExQVFhcY9vKQAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAhklEQVR4nO3PMQ0AIAwAsKC0/55xgTKiEr4zmZFMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOCvBQAAAABgvQE8IAAB3rWfPgAAAABJRU5ErkJggg==)
EOF
  else
    cat > assets/icon.png <<EOF
$(base64 -d <<< iVBORw0KGgoAAAANSUhEUgAAAMgAAADICAMAAACahl6sAAAAP1BMVEUAAAD////////////////////////////////////////////////////////////////////YWJNZAAAAFHRSTlMAAQIDBAUGBwgJCgsMDQ4PEBESExQVFhcY9vKQAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAhklEQVR4nO3PMQ0AIAwAsKC0/55xgTKiEr4zmZFMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOCvBQAAAABgvQE8IAAB3rWfPgAAAABJRU5ErkJggg==)
EOF
  fi
fi

rm -f /tmp/temp_icon
cp assets/icon.png assets/splash.png

# ============================
# ✏️ Create main.dart
# ============================
if [ -n "$ONESIGNAL_APP_ID" ]; then
  # Version with OneSignal
  cat > lib/main.dart <<EOF
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  
  // Enable edge-to-edge mode
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Initialize OneSignal
  OneSignal.initialize("$ONESIGNAL_APP_ID");
  OneSignal.Notifications.requestPermission(true);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '$DISPLAY_NAME',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const PwaWebView(),
    );
  }
}

class PwaWebView extends StatefulWidget {
  const PwaWebView({super.key});

  @override
  State<PwaWebView> createState() => _PwaWebViewState();
}

class _PwaWebViewState extends State<PwaWebView> {
  bool _loading = true;
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..loadRequest(Uri.parse('$PWA_URL'))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _loading = false),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              const Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}
EOF
else
  # Version without OneSignal
  cat > lib/main.dart <<EOF
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  
  // Enable edge-to-edge mode
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '$DISPLAY_NAME',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const PwaWebView(),
    );
  }
}

class PwaWebView extends StatefulWidget {
  const PwaWebView({super.key});

  @override
  State<PwaWebView> createState() => _PwaWebViewState();
}

class _PwaWebViewState extends State<PwaWebView> {
  bool _loading = true;
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..loadRequest(Uri.parse('$PWA_URL'))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _loading = false),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              const Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}
EOF
fi

# ============================
# ⚙️ Android Manifest
# ============================
MANIFEST="android/app/src/main/AndroidManifest.xml"

# Add Internet permission if not exists
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i '/<application/i\    <uses-permission android:name="android.permission.INTERNET" />' "$MANIFEST"
fi

# Update Android app label with fetched display name
if [ -n "$DISPLAY_NAME" ]; then
  sed -i "s/android:label=\"[^\"]*\"/android:label=\"$DISPLAY_NAME\"/" "$MANIFEST"
  echo "✅ Updated Android app label to: $DISPLAY_NAME"
fi

# ============================
# 🔧 Fix Android NDK version
# ============================
BUILD_GRADLE="android/app/build.gradle.kts"
if [ -f "$BUILD_GRADLE" ]; then
  sed -i 's/ndkVersion = flutter.ndkVersion/ndkVersion = "27.0.12077973"/' "$BUILD_GRADLE"
fi

# ============================
# 🍎 Update iOS app name
# ============================
IOS_INFO_PLIST="ios/Runner/Info.plist"
if [ -f "$IOS_INFO_PLIST" ] && [ -n "$DISPLAY_NAME" ]; then
  # Update CFBundleName and CFBundleDisplayName
  sed -i "s|<key>CFBundleName</key>[^<]*<string>[^<]*</string>|<key>CFBundleName</key><string>$DISPLAY_NAME</string>|" "$IOS_INFO_PLIST"
  
  # Add CFBundleDisplayName if not exists
  if ! grep -q "CFBundleDisplayName" "$IOS_INFO_PLIST"; then
    sed -i "/<key>CFBundleName<\/key>/a\\
\t<key>CFBundleDisplayName</key>\\
\t<string>$DISPLAY_NAME</string>" "$IOS_INFO_PLIST"
  else
    sed -i "s|<key>CFBundleDisplayName</key>[^<]*<string>[^<]*</string>|<key>CFBundleDisplayName</key><string>$DISPLAY_NAME</string>|" "$IOS_INFO_PLIST"
  fi
  
  echo "✅ Updated iOS app name to: $DISPLAY_NAME"
fi

# ============================
# 💡 Generate splash + icons
# ============================
flutter pub run flutter_launcher_icons:main
flutter pub run flutter_native_splash:create

# ============================
# ✅ Done
# ============================
echo "--------------------------------------"
echo "🎉 Flutter PWA Wrapper Created Successfully!"
echo "📁 Directory: $(pwd)"
echo "👉 Run your app: cd $DART_APP_NAME && flutter run"
