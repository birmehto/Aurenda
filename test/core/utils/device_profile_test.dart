import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/utils/device_profile.dart';

void main() {
  test('profiles with the same hardware class compare equal', () {
    const a = DeviceProfile(isTelevision: true, platform: 'android');
    const b = DeviceProfile(isTelevision: true, platform: 'android');
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a == const DeviceProfile(platform: 'android'), isFalse);
  });

  test('isMobile is true only for phone platforms', () {
    expect(const DeviceProfile(platform: 'android').isMobile, isTrue);
    expect(const DeviceProfile(platform: 'ios').isMobile, isTrue);
    expect(const DeviceProfile(platform: 'linux').isMobile, isFalse);
    expect(const DeviceProfile().isMobile, isFalse);
  });

  test('the default profile is a safe unknown device', () {
    const profile = DeviceProfile();
    expect(profile.isTelevision, isFalse);
    expect(profile.isTablet, isFalse);
    expect(profile.platform, 'unknown');
  });
}
