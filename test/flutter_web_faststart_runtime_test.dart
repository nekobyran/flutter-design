import 'package:flutter_design/web_faststart.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web_faststart exports the runtime startup helper', () {
    expect(runFlutterDesignFastStartApp, isA<Function>());
  });
}
