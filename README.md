# Flutter PWA Store Generator

🚀 Automatically generate Flutter mobile apps from Progressive Web Apps (PWAs) with a single command.

## Features

✨ **Automatic Metadata Extraction**
- Fetches app name from `apple-mobile-web-app-title` or `og:title` meta tags
- Downloads app icon from `apple-touch-icon` link tag
- Generates meaningful app descriptions

📱 **Smart Package Naming**
- HerePay stores: `org.herepay.store.<store-name>`
- Other domains: `com.<domain>.app`

🎨 **Complete App Setup**
- WebView integration with SafeArea (proper Android/iOS padding)
- Custom splash screen
- Launcher icons for Android & iOS
- Optional OneSignal push notifications
- Edge-to-edge display support

## Requirements

- Flutter SDK installed
- `curl` for fetching web content
- `ImageMagick` (optional, for icon conversion)
- Bash shell

## Installation

1. Clone this repository:
```bash
git clone https://github.com/Herepay/flutter-store-generator-app.git
cd flutter-store-generator-app
```

2. Make the script executable:
```bash
chmod +x create_flutter_pwa.sh
```

## Usage

### Basic Usage (URL only)
```bash
./create_flutter_pwa.sh https://uat.herepay.org/store/pibg-adis-azizan
```

The script will automatically:
- Extract app name from website meta tags
- Download the app icon
- Generate a Flutter project with the store name

### With Custom App Name
```bash
./create_flutter_pwa.sh https://example.com MyCustomApp
```

### With OneSignal Push Notifications
```bash
./create_flutter_pwa.sh https://example.com MyApp your-onesignal-app-id
```

## What Gets Generated

```
pibg_adis_azizan/
├── android/           # Android-specific configuration
├── ios/              # iOS-specific configuration
├── lib/
│   └── main.dart     # Main app with WebView
├── assets/
│   ├── icon.png      # App icon (512x512)
│   └── splash.png    # Splash screen image
└── pubspec.yaml      # App metadata and dependencies
```

## Generated App Features

- ✅ **WebView**: Full-screen web content display
- ✅ **SafeArea**: Proper padding for status bar and navigation
- ✅ **Loading Indicator**: Shows while page loads
- ✅ **JavaScript Enabled**: Full PWA functionality
- ✅ **Transparent System Bars**: Modern edge-to-edge design
- ✅ **Internet Permission**: Pre-configured for Android
- ✅ **NDK Version**: Fixed to avoid compatibility issues

## Example Output

```
🔍 Fetching metadata from https://uat.herepay.org/store/pibg-adis-azizan...
✅ Found app title: Adis Azizan Store
✅ Found apple-touch-icon: https://hp-assets-uat.herepay.org/...
🚀 Creating Flutter PWA Wrapper
📦 App Name: Adis Azizan Store
📱 Project Name: pibg_adis_azizan
🌍 PWA URL: https://uat.herepay.org/store/pibg-adis-azizan
📱 Package: org.herepay.store.pibg.adis.azizan
--------------------------------------
✅ Updated pubspec.yaml with app name: adis_azizan_store
✅ Downloaded apple-touch-icon from meta tag
✅ Updated Android app label to: Adis Azizan Store
✅ Updated iOS app name to: Adis Azizan Store
🎉 Flutter PWA Wrapper Created Successfully!
```

## Running the Generated App

```bash
cd pibg_adis_azizan
flutter run
```

## Building for Production

### Android APK
```bash
flutter build apk --release
```

### Android App Bundle (for Play Store)
```bash
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## Metadata Detection

The script automatically extracts metadata from your PWA:

1. **App Name** (in order of preference):
   - `<meta name="apple-mobile-web-app-title" content="...">`
   - `<meta property="og:title" content="...">`
   - `<title>...</title>`

2. **App Icon**:
   - `<link rel="apple-touch-icon" href="...">`
   - Falls back to common icon locations or placeholder

## Customization

### Package Name
- HerePay stores: Automatically uses `org.herepay.store.*`
- Other domains: Uses `com.<domain>.app`
- Override by modifying `PACKAGE_NAME` in the script

### Icon & Splash
Replace `assets/icon.png` and `assets/splash.png` before running:
```bash
flutter pub run flutter_launcher_icons:main
flutter pub run flutter_native_splash:create
```

## Troubleshooting

### ImageMagick not found
Install ImageMagick for automatic icon conversion:
```bash
# Ubuntu/Debian
sudo apt-get install imagemagick

# macOS
brew install imagemagick
```

### NDK Version Warning
The script automatically sets NDK version to `27.0.12077973`. If you see warnings, they can be safely ignored.

### Icon not downloading
Ensure your PWA has proper meta tags:
```html
<link rel="apple-touch-icon" sizes="180x180" href="/icon-180x180.png">
<meta property="og:title" content="Your App Name">
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - feel free to use this for your projects!

## Author

**Herepay**
- GitHub: [@Herepay](https://github.com/Herepay)

## Support

For issues and questions, please open an issue on GitHub.
