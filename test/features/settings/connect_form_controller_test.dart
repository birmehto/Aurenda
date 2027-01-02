import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/features/settings/application/connect_form_controller.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
  });

  ConnectFormController controller() =>
      container.read(connectFormProvider.notifier);
  ConnectFormState state() => container.read(connectFormProvider);

  test('starts on Xtream provider form', () {
    final current = state();
    expect(current.method, SourceMethod.xtream);
    expect(current.busy, isFalse);
    expect(current.actionLabel, 'Connect');
  });

  test('switching method clears the last error', () {
    controller().reportError('Connection failed');
    expect(state().error, isNotNull);

    controller().selectMethod(SourceMethod.m3u);
    expect(state().error, isNull);
    expect(state().method, SourceMethod.m3u);
    expect(state().actionLabel, 'Connect');
  });

  test('password visibility toggles', () {
    expect(state().obscurePassword, isTrue);
    controller().togglePasswordVisibility();
    expect(state().obscurePassword, isFalse);
  });

  group('validation', () {
    test('xtream needs a server, username and password', () async {
      final connected = await controller().connect(
        server: '  ',
        username: 'user',
        password: 'pass',
        playlist: '',
      );
      expect(connected, isFalse);
      expect(state().error, contains('server address'));
      expect(state().busy, isFalse);
    });

    test('an empty playlist URL is rejected', () async {
      controller().selectMethod(SourceMethod.m3u);
      final connected = await controller().connect(
        server: '',
        username: '',
        password: '',
        playlist: '   ',
      );
      expect(connected, isFalse);
      expect(state().error, contains('playlist URL'));
    });

    test('a playlist URL must be http or https', () async {
      controller().selectMethod(SourceMethod.m3u);
      final connected = await controller().connect(
        server: '',
        username: '',
        password: '',
        playlist: 'ftp://example.com/list.m3u',
      );
      expect(connected, isFalse);
      expect(state().error, contains('http://'));
    });
  });

  test('reportError stores a message and leaves the form idle', () {
    controller().reportError('Something broke');
    expect(state().error, 'Something broke');
    expect(state().busy, isFalse);
  });
}
