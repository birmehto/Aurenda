import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Hardware class resolved once at startup. Knowing that we are on a real
/// television (rather than a phone in landscape) lets the layout use
/// ten-foot spacing, larger type and TV-first focus behaviour.
@immutable
class DeviceProfile {
  const DeviceProfile({
    this.isTelevision = false,
    this.isTablet = false,
    this.platform = 'unknown',
  });

  final bool isTelevision;
  final bool isTablet;
  final String platform;

  bool get isMobile => platform == 'android' || platform == 'ios';

  @override
  bool operator ==(Object other) =>
      other is DeviceProfile &&
      other.isTelevision == isTelevision &&
      other.isTablet == isTablet &&
      other.platform == platform;

  @override
  int get hashCode => Object.hash(isTelevision, isTablet, platform);

  static Future<DeviceProfile> detect() async {
    try {
      if (Platform.isAndroid) {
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
          platform: 'android',
        );
      }
      if (Platform.isIOS) {
        final info = await DeviceInfoPlugin().iosInfo;
        return DeviceProfile(
          isTablet: info.model.toLowerCase().contains('ipad'),
          platform: 'ios',
        );
      }
      if (Platform.isLinux) return const DeviceProfile(platform: 'linux');
      if (Platform.isMacOS) return const DeviceProfile(platform: 'macos');
      if (Platform.isWindows) return const DeviceProfile(platform: 'windows');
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
