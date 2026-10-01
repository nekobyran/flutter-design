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
      expect(
        moveBlock,
        isNot(contains('GetCapture() == hwnd')),
        reason: label,
      );
      expect(
        moveBlock,
        contains('SetCaptionButtonVisualState(caption_button, '
            'caption_pressed_button_);'),
        reason: label,
      );
      expect(
        moveBlock,
        isNot(contains('SetCaptionButtonVisualState(0, 0);')),
        reason: label,
      );

      // WM_NCLBUTTONDOWN guards the assignment behind a non-zero button id, so
      // a stray non-client press on the frame border never latches a highlight.
      // The press is mirrored only; DefWindowProc owns capture and the command,
      // and the case never closes with a hand-rolled release.
      final downBlock = between(
        source,
        'case WM_NCLBUTTONDOWN:',
        'case WM_NCLBUTTONUP:',
      );
      expect(downBlock, isNot(contains('SetCapture(hwnd);')), reason: label);
      expect(downBlock, contains('if (caption_button != 0) {'), reason: label);
      expect(
        downBlock,
        contains('caption_pressed_button_ = caption_button;'),
        reason: label,
      );
      expect(
        downBlock,
        contains(
          'SetCaptionButtonVisualState(caption_button, caption_button);',
        ),
        reason: label,
      );

      // The frame stopped synthesising the system command entirely. DefWindowProc
      // now runs the whole caption press loop, so the frame carries no
      // SC_* mapping and no WM_SYSCOMMAND post of its own; ShowSystemMenu is the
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
      expect(
        upBlock,
        isNot(contains('SetCapture(hwnd);')),
        reason: label,
      );

      // The client-area hover path was removed with the capture machinery: with
      // DefWindowProc owning the press loop there is no frame capture for a
      // WM_MOUSEMOVE twin to chase, so the frame only tracks WM_NCMOUSELEAVE.
      expect(
        source,
        isNot(contains('CaptionButtonIdFromClientPoint')),
        reason: label,
      );
      expect(
        source,
        isNot(contains('case WM_CAPTURECHANGED:')),
        reason: label,
      );
    }

    expectCaptionContract(runtime, 'runtime');
    expectCaptionContract(template, 'template');
  });
}
