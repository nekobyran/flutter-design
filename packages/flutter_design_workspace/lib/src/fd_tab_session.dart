import 'package:flutter/foundation.dart';

/// Durable state owned by a workspace tab rather than by one FlutterView.
///
/// A tab may be rebuilt when it moves between FlutterViews. Put state that must
/// survive tear-off/reattach here (or in another object referenced by this
/// session), not only inside a widget State object.
abstract class FdTabSession extends ChangeNotifier {
  FdTabSession({required this.id});

  final String id;

  /// Called after the session becomes hosted by a different workspace/window.
  @mustCallSuper
  void didMoveHost() {
    notifyListeners();
  }
}

/// Minimal session for tabs that only need stable identity.
class FdBasicTabSession extends FdTabSession {
  FdBasicTabSession({required super.id});
}
