// Typed text with its web addresses marked. The app opens no browser, so tapping an address copies it.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';

final _address = RegExp(r'''\bhttps?://[^\s<>"'`]+''', caseSensitive: false);
final _trailing = RegExp(r'''[.,;:!?'")\]}]+$''');

/// Splits [text] into pieces; those with `link` set are web addresses.
List<({String text, bool link})> linkPieces(String text) {
  final pieces = <({String text, bool link})>[];
  var last = 0;
  for (final m in _address.allMatches(text)) {
    final url = m[0]!.replaceFirst(_trailing, '');
    if (url.endsWith('//')) continue;
    if (m.start > last) {
      pieces.add((text: text.substring(last, m.start), link: false));
    }
    pieces.add((text: url, link: true));
    last = m.start + url.length;
  }
  if (last < text.length) {
    pieces.add((text: text.substring(last), link: false));
  }
  return pieces;
}

void showLinkCopied(BuildContext context) {
  ScaffoldMessenger.maybeOf(context)
    ?..clearSnackBars()
    ..showSnackBar(const SnackBar(content: Text('Link copied')));
}

class LinkedText extends StatefulWidget {
  const LinkedText(this.text, {super.key});
  final String text;

  @override
  State<LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<LinkedText> {
  final _taps = <TapGestureRecognizer>[];

  void _clear() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    _clear();
    return Text.rich(
      TextSpan(
        children: [
          for (final piece in linkPieces(widget.text))
            if (piece.link)
              TextSpan(
                text: piece.text,
                style: TextStyle(
                  color: t.pink,
                  decoration: TextDecoration.underline,
                ),
                recognizer: () {
                  final tap = TapGestureRecognizer()
                    ..onTap = () {
                      Clipboard.setData(ClipboardData(text: piece.text));
                      showLinkCopied(context);
                    };
                  _taps.add(tap);
                  return tap;
                }(),
              )
            else
              TextSpan(text: piece.text),
        ],
      ),
    );
  }
}
