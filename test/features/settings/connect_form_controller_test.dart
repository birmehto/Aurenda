import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/features/settings/application/connect_form_controller.dart';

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

  test('starts on the public directory with India selected', () {
    final current = state();
    expect(current.method, SourceMethod.public);
    expect(current.country, 'in');
    expect(current.category, isNull);
    expect(current.busy, isFalse);
    expect(current.actionLabel, 'Browse public channels');
    expect(current.publicUrl, contains('countries/in.m3u'));
  });

  test('switching method clears the last error', () {
    controller().reportError('Connection failed');
    expect(state().error, isNotNull);

    controller().selectMethod(SourceMethod.xtream);
    expect(state().error, isNull);
    expect(state().method, SourceMethod.xtream);
    expect(state().actionLabel, 'Connect');
  });

  test('country and category feed the public playlist URL', () {
    controller().selectCountry('us');
    expect(state().publicUrl, contains('countries/us.m3u'));

    controller().selectCategory('news');
    expect(state().category, 'news');

    controller().selectCategory('');
    expect(state().category, isNull);
  });

  test('password visibility toggles', () {
    expect(state().obscurePassword, isTrue);
    controller().togglePasswordVisibility();
    expect(state().obscurePassword, isFalse);
  });

  group('validation', () {
    test('xtream needs a server, username and password', () async {
      controller().selectMethod(SourceMethod.xtream);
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
