import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/config/app_info.dart';

void main() {
  test('lee la versión y publish_to del pubspec', () {
    final info = AppInfo.fromPubspec('''
name: man_power_app
publish_to: 'jairo.fpl'
version: 1.0.1+2
''');
    expect(info.version, '1.0.1');
    expect(info.versionVisible, 'v1.0.1');
    expect(info.publisher, 'jairo.fpl');
  });
}
