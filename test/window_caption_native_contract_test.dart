import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native caption buttons never fall through to system painting', () {
    String readNative(String path) =>
        File(path).readAsStringSync().replaceAll('\r\n', '\n');

    final runtime = readNative('windows/runner/win32_window.cpp');
    final template = readNative(
      'skill-package/flutter-app-design/templates/'
      'initialized_blank_flutter/windows/runner/win32_window.cpp',
    );

    String between(String source, String start, String end) {
      final startIndex = source.indexOf(start);
      final endIndex = source.indexOf(end, startIndex + start.length);
      expect(startIndex, greaterThanOrEqualTo(0), reason: 'missing $start');
      expect(endIndex, greaterThan(startIndex), reason: 'missing $end');
      return source.substring(startIndex, endIndex);
    }

    void expectCaptionContract(String source, String label) {
      final moveBlock = between(
        source,
        'case WM_NCMOUSEMOVE:',
        'case WM_NCLBUTTONDOWN:',
      );
      expect(moveBlock, contains('GetCapture() == hwnd'), reason: label);
      expect(
        moveBlock,
        contains('CaptionButtonIdFromHit(HitTestWindowFrame(hwnd, lparam))'),
        reason: label,
      );
      expect(moveBlock, contains('return 0;'), reason: label);
      expect(
        moveBlock,
        isNot(
          contains(
            'SetCaptionButtonVisualState(caption_button, '
            'caption_pressed_button_);',
          ),
        ),
        reason: label,
      );

      final downBlock = between(
        source,
        'case WM_NCLBUTTONDOWN:',
        'case WM_NCLBUTTONDBLCLK:',
      );
      expect(downBlock, contains('SetCapture(hwnd);'), reason: label);
      expect(
        downBlock,
        contains(
          'SetCaptionButtonVisualState(caption_button, caption_button);',
        ),
        reason: label,
      );
      expect(downBlock, contains('return 0;'), reason: label);

      final doubleClickBlock = between(
        source,
        'case WM_NCLBUTTONDBLCLK:',
        'case WM_NCLBUTTONUP:',
      );
      expect(doubleClickBlock, contains('return 0;'), reason: label);

      final commandBlock = between(
        source,
        'void PerformCaptionButtonCommand(HWND hwnd, int button) {',
        'int CaptionButtonIdFromClientPoint(HWND hwnd, LPARAM lparam) {',
      );
      expect(
        commandBlock,
        contains('PostMessage(hwnd, WM_SYSCOMMAND, SC_MINIMIZE, 0);'),
        reason: label,
      );
      expect(
        commandBlock,
        contains(
          'PostMessage(hwnd, WM_SYSCOMMAND,\n'
          '                  IsZoomed(hwnd) ? SC_RESTORE : SC_MAXIMIZE, 0);',
        ),
        reason: label,
      );
      expect(
        commandBlock,
        contains('PostMessage(hwnd, WM_SYSCOMMAND, SC_CLOSE, 0);'),
        reason: label,
      );

      final upBlock = between(
        source,
        'case WM_NCLBUTTONUP: {',
        'case WM_NCMOUSELEAVE:',
      );
      expect(
        upBlock,
        contains('released == caption_pressed_button_'),
        reason: label,
      );
      expect(
        upBlock,
        contains('PerformCaptionButtonCommand(hwnd, released);'),
        reason: label,
      );
      expect(upBlock, contains('ReleaseCapture();'), reason: label);
      expect(upBlock, contains('return 0;'), reason: label);

      final capturedPointerBlock = between(
        source,
        'case WM_MOUSEMOVE:',
        'case WM_NCMOUSELEAVE:',
      );
      expect(
        capturedPointerBlock,
        contains('GetCapture() != hwnd'),
        reason: label,
      );
      expect(
        capturedPointerBlock,
        contains('CaptionButtonIdFromClientPoint(hwnd, lparam)'),
        reason: label,
      );
      expect(
        capturedPointerBlock,
        contains('case WM_LBUTTONUP:'),
        reason: label,
      );
      expect(
        capturedPointerBlock,
        contains('PerformCaptionButtonCommand(hwnd, pressed_button);'),
        reason: label,
      );
      expect(
        capturedPointerBlock,
        contains('ReleaseCapture();'),
        reason: label,
      );
      expect(capturedPointerBlock, contains('return 0;'), reason: label);
    }

    expectCaptionContract(runtime, 'runtime');
    expectCaptionContract(template, 'template');
  });
}
