import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Hardware class resolved once at startup. Knowing that we are on a real
/// television (rather than a phone in landscape) lets the layout use
/// ten-foot spacing, larger type and TV-first focus behaviour.
@immutable
class DeviceProfile {
  const DeviceProfile({
    this.isTelevision = false,
    this.isTablet = false,
    this.isEmulator = false,
    this.platform = 'unknown',
  });

  final bool isTelevision;
  final bool isTablet;

  /// Virtual device (emulator/simulator). Their GL stacks cannot host libmpv's
  /// hardware video output, so playback uses the software surface there.
  final bool isEmulator;
  final String platform;

  bool get isMobile => platform == 'android' || platform == 'ios';

  /// Video output that will actually put frames on screen.
  bool get needsSoftwareVideo => isEmulator;

  @override
  bool operator ==(Object other) =>
      other is DeviceProfile &&
      other.isTelevision == isTelevision &&
      other.isTablet == isTablet &&
      other.isEmulator == isEmulator &&
      other.platform == platform;

  @override
  int get hashCode => Object.hash(isTelevision, isTablet, isEmulator, platform);

  static Future<DeviceProfile> detect() async {
    if (kIsWeb) return const DeviceProfile(platform: 'web');
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await DeviceInfoPlugin().androidInfo;
          final features = info.systemFeatures;
          final television = features.any(
            (feature) =>
                feature.contains('android.software.leanback') ||
                feature.contains('android.hardware.type.television'),
          );
          final tablet = features.contains('android.hardware.type.tablet');
          return DeviceProfile(
            isTelevision: television,
            isTablet: tablet,
            isEmulator: !info.isPhysicalDevice,
            platform: 'android',
          );
        case TargetPlatform.iOS:
          final info = await DeviceInfoPlugin().iosInfo;
          return DeviceProfile(
            isTablet: info.model.toLowerCase().contains('ipad'),
            isEmulator: !info.isPhysicalDevice,
            platform: 'ios',
          );
        case TargetPlatform.linux:
          return const DeviceProfile(platform: 'linux');
        case TargetPlatform.macOS:
          return const DeviceProfile(platform: 'macos');
        case TargetPlatform.windows:
          return const DeviceProfile(platform: 'windows');
        case TargetPlatform.fuchsia:
          return const DeviceProfile(platform: 'fuchsia');
      }
    } catch (_) {
      // Detection is a progressive enhancement; never block startup on it.
    }
    return const DeviceProfile();
  }
}

class DeviceProfileScope extends InheritedWidget {
  const DeviceProfileScope({
    super.key,
    required this.profile,
    required super.child,
  });

  final DeviceProfile profile;

  static DeviceProfile of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<DeviceProfileScope>()
          ?.profile ??
      const DeviceProfile();

  @override
  bool updateShouldNotify(DeviceProfileScope oldWidget) =>
      oldWidget.profile != profile;
}
