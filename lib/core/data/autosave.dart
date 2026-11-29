// Saves a note's text after a pause in typing (website `data/autosave.js`). One save runs at a time;
// text typed meanwhile is saved next. Plain Dart, so it can be tested without widgets.
import 'dart:async';

const saveDelay = Duration(milliseconds: 1500);

enum SaveState { saved, dirty, saving, failed, conflict }

/// The text of a note and the revision it came from.
class NoteText {
  const NoteText(this.title, this.body, [this.revision = 1]);
  final String title;
  final String body;
  final int revision;
}

/// Thrown by `save` when the note changed somewhere else; carries the other version.
class NoteConflict implements Exception {
  const NoteConflict(this.current);
  final NoteText current;
}

class NoteAutosave {
  NoteAutosave({
    required NoteText initial,
    required this.save,
    this.report,
    this.delay = saveDelay,
  }) : _saved = initial,
       _title = initial.title,
       _body = initial.body;

  /// Stores the text based on `revision` and returns the new revision.
  final Future<int> Function(String title, String body, int revision) save;
  final void Function(SaveState state, Object? error)? report;
  final Duration delay;

  NoteText _saved;
  String _title;
  String _body;
  Timer? _timer;
  Future<bool>? _running;
  NoteText? _conflict;

  /// Texts sent whose answer never came: the server may be holding any one of them.
  final _unconfirmed = <NoteText>[];

  /// Whether [stored] is what the server would keep for the text [sent] (it tidies titles and line endings).
  static bool _isStored(NoteText sent, NoteText stored) {
    final title = sent.title.trim();
    return stored.title == (title.isEmpty ? 'Untitled note' : title) &&
        stored.body == sent.body.replaceAll(RegExp(r'\r\n?'), '\n');
  }

  bool get dirty => _title != _saved.title || _body != _saved.body;
  NoteText? get conflict => _conflict;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void change({String? title, String? body}) {
    _title = title ?? _title;
    _body = body ?? _body;
    if (_conflict != null) return;
    if (dirty) {
      report?.call(SaveState.dirty, null);
      _stop();
      _timer = Timer(delay, flush);
    } else {
      _stop();
      if (_running == null) report?.call(SaveState.saved, null);
    }
  }

  Future<bool> _run() async {
    while (dirty && _conflict == null) {
      final title = _title;
      final body = _body;
      report?.call(SaveState.saving, null);
      try {
        final revision = await save(title, body, _saved.revision);
        _saved = NoteText(title, body, revision);
        _unconfirmed.clear();
      } on NoteConflict catch (e) {
        // Not someone else's change: an earlier save of ours arrived although its answer was lost.
        if (_unconfirmed.any((sent) => _isStored(sent, e.current))) {
          _saved = e.current;
          _unconfirmed.clear();
          continue;
        }
        _conflict = e.current;
        report?.call(SaveState.conflict, e);
        return false;
      } catch (e) {
        _unconfirmed.add(NoteText(title, body));
        report?.call(SaveState.failed, e);
        return false;
      }
    }
    if (_conflict == null) report?.call(SaveState.saved, null);
    return _conflict == null;
  }

  /// Saves what is unsaved now. Completes true when everything is stored.
  Future<bool> flush() {
    _stop();
    if (_conflict != null) return Future.value(false);
    return _running ??= _run().whenComplete(() => _running = null);
  }

  /// Overwrites the other version with what is on screen.
  Future<bool> keepMine() {
    final other = _conflict;
    if (other == null) return flush();
    _saved = other;
    _conflict = null;
    report?.call(SaveState.dirty, null);
    return flush();
  }

  /// Drops what was typed and takes the other version. Returns it so the screen can show it.
  NoteText? useTheirs() {
    final other = _conflict;
    if (other == null) return null;
    _saved = other;
    _title = other.title;
    _body = other.body;
    _conflict = null;
    report?.call(SaveState.saved, null);
    return other;
  }

  void cancel() => _stop();
}
