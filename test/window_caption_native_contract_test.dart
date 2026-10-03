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
      // The frame never takes the mouse capture: Windows runs the caption press
      // itself through DefWindowProc, and a hand-rolled SetCapture is silently
      // dropped whenever the message comes from a thread that does not own the
      // foreground window. That produced a latched press with no release -- the
      // dead click. The contract therefore asserts the absence of capture
      // management and the presence of the paint-only state machine instead.
      final moveBlock = between(
        source,
        'case WM_NCMOUSEMOVE:',
        'case WM_NCLBUTTONDOWN:',
      );
      expect(moveBlock, isNot(contains('GetCapture() == hwnd')), reason: label);
      expect(
        moveBlock,
        contains(
          'SetCaptionButtonVisualState(caption_button, '
          'caption_pressed_button_);',
        ),
        reason: label,
      );
      expect(
        moveBlock,
        isNot(contains('SetCaptionButtonVisualState(0, 0);')),
        reason: label,
      );

      // WM_NCLBUTTONDOWN guards the assignment behind a non-zero button id, so
      // a stray non-client press on the frame border never latches a highlight.
      // The press is swallowed (return 0) so DefWindowProc never starts its
      // modal non-client press loop -- that loop is what painted a second,
      // system-owned glyph over the Flutter cluster. The command itself is NOT
      // run here: it runs on release, so holding a button down does not fire it.
      final downBlock = between(
        source,
        'case WM_NCLBUTTONDOWN:',
        'case WM_NCLBUTTONUP:',
      );
      expect(downBlock, isNot(contains('SetCapture(hwnd);')), reason: label);
      expect(downBlock, contains('if (caption_button != 0) {'), reason: label);
      expect(
        downBlock,
        contains(
          'SetCaptionButtonVisualState(caption_button, caption_button);',
        ),
        reason: label,
      );
      expect(
        downBlock,
        contains('caption_pressed_button_ = caption_button;'),
        reason: label,
      );
      expect(downBlock, contains('return 0;'), reason: label);
      for (final notOnPress in <String>[
        'ShowWindow(hwnd, SW_MINIMIZE);',
        'ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);',
        'PostMessage(hwnd, WM_CLOSE, 0, 0);',
      ]) {
        expect(
          downBlock,
          isNot(contains(notOnPress)),
          reason: '$label must not fire $notOnPress on press',
        );
      }

      // The frame routes the action directly instead of synthesising a
      // WM_SYSCOMMAND, so its SC_* mapping stays gone. ShowSystemMenu is the
      // only remaining WM_SYSCOMMAND producer and it only relays the menu id
      // Windows already returned.
      expect(
        source,
        isNot(contains('CaptionSysCommandFromButton')),
        reason: label,
      );
      expect(
        source,
        isNot(contains('PerformCaptionButtonCommand')),
        reason: label,
      );
      expect(source, isNot(contains('SC_MINIMIZE')), reason: label);
      expect(source, isNot(contains('SC_MAXIMIZE')), reason: label);
      expect(source, isNot(contains('SC_RESTORE')), reason: label);
      expect(source, isNot(contains('SC_CLOSE')), reason: label);
      expect(
        source,
        contains('PostMessage(hwnd, WM_SYSCOMMAND, command, 0);'),
        reason: label,
      );

      final upBlock = between(
        source,
        'case WM_NCLBUTTONUP:',
        'case WM_NCMOUSELEAVE:',
      );
      expect(
        upBlock,
        contains('SetCaptionButtonVisualState(caption_button, 0);'),
        reason: label,
      );
      expect(upBlock, isNot(contains('SetCapture(hwnd);')), reason: label);
      // A release only counts when it lands on the button that was pressed.
      expect(
        upBlock,
        contains('if (pressed != 0 && pressed == caption_button) {'),
        reason: label,
      );
      for (final action in <String>[
        'ShowWindow(hwnd, SW_MINIMIZE);',
        'ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);',
        'PostMessage(hwnd, WM_CLOSE, 0, 0);',
        'return 0;',
      ]) {
        expect(upBlock, contains(action), reason: '$label missing $action');
      }

      // The client-area hover path was removed with the capture machinery: with
      // DefWindowProc owning the press loop there is no frame capture for a
      // WM_MOUSEMOVE twin to chase, so the frame only tracks WM_NCMOUSELEAVE.
      expect(
        source,
        isNot(contains('CaptionButtonIdFromClientPoint')),
        reason: label,
      );
      expect(source, isNot(contains('case WM_CAPTURECHANGED:')), reason: label);

      // DWMWA_CAPTION_COLOR must not be armed. v1.1.10 never touched it, and
      // setting it made DWM claim the caption band and paint its own classic
      // bevelled button over the Flutter-drawn cluster. Match the call form, not
      // a bare mention: the source documents the removal in a comment.
      expect(
        source,
        isNot(contains('DWMWA_CAPTION_COLOR,')),
        reason: '$label must not arm the DWM caption colour',
      );
      expect(
        source,
        isNot(contains('kDwmColorNone')),
        reason: '$label must not carry the caption-colour sentinel',
      );

      // DWM must get first refusal on the non-client messages. Putting
      // WM_NCCALCSIZE / WM_NCACTIVATE / WM_NCPAINT ahead of the
      // DwmDefWindowProc call is what let DWM paint the caption band itself.
      final dwmCallIndex = source.indexOf('DwmDefWindowProc(hwnd, message');
      expect(dwmCallIndex, greaterThanOrEqualTo(0), reason: label);
      for (final guarded in <String>[
        'case WM_NCCALCSIZE:',
        'case WM_NCACTIVATE:',
        'case WM_NCPAINT:',
        'case WM_NCUAHDRAWCAPTION:',
        'case WM_NCUAHDRAWFRAME:',
      ]) {
        final index = source.indexOf(guarded);
        expect(
          index,
          greaterThanOrEqualTo(0),
          reason: '$label missing $guarded',
        );
        expect(
          index,
          greaterThan(dwmCallIndex),
          reason:
              '$label must handle $guarded only after DwmDefWindowProc has '
              'declined the message',
        );
      }

      // WM_NCHITTEST stays ahead of the DWM call: it is what enables the Snap
      // Layouts flyout, and it must answer before anything else sees the point.
      final hitTestIndex = source.indexOf(
        'if (message == WM_NCHITTEST) {\n    return HitTestWindowFrame(hwnd, lparam);',
      );
      expect(hitTestIndex, greaterThanOrEqualTo(0), reason: label);
      expect(hitTestIndex, lessThan(dwmCallIndex), reason: label);
    }

    expectCaptionContract(runtime, 'runtime');
    expectCaptionContract(template, 'template');
  });
}
