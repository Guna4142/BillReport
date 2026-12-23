import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../measure.dart';
import '../theme.dart';
import '../voice.dart';

/// Returns a measurement expression the user has confirmed, or null.
Future<String?> showVoiceSheet(BuildContext context, Unit unit) =>
    _show(context, unit);

/// Returns a spoken group name, or null.
Future<String?> showNameVoiceSheet(BuildContext context) =>
    _show(context, null);

Future<String?> _show(BuildContext context, Unit? unit) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _VoiceSheet(unit: unit),
    );

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({required this.unit});

  /// Null means we are listening for a name, not a measurement.
  final Unit? unit;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  static String? _lastLocale;

  final _speech = SpeechToText();
  late String _locale =
      _lastLocale ?? (widget.unit == null ? 'en_IN' : 'ta_IN');
  String _heard = '';
  String _message = 'Starting the microphone…';
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  void _onStatus(String status) {
    if (!mounted) return;
    setState(() {
      _listening = status == SpeechToText.listeningStatus;
      if (!_listening && _heard.isEmpty) {
        _message = 'Nothing heard. Tap "Try again".';
      }
    });
  }

  void _onError(String code) {
    if (!mounted) return;
    setState(() {
      _listening = false;
      _message =
          'Could not listen ($code). '
          'Check the internet, or type instead.';
    });
  }

  Future<void> _start() async {
    setState(() {
      _heard = '';
      _message = 'Starting the microphone…';
    });
    try {
      final ok = await _speech.initialize(
        onStatus: _onStatus,
        onError: (error) => _onError(error.errorMsg),
      );
      // initialize() keeps the listeners of the first call only.
      _speech.statusListener = _onStatus;
      _speech.errorListener = (error) => _onError(error.errorMsg);
      if (!mounted) return;
      if (!ok) {
        setState(
          () => _message =
              'Voice is not available. Allow the microphone, or type instead.',
        );
        return;
      }
      await _speech.cancel();
      if (!mounted) return;
      setState(() => _message = 'Speak now');
      await _speech.listen(
        localeId: _locale,
        onResult: (result) {
          if (mounted) setState(() => _heard = result.recognizedWords);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Voice did not start. Type instead.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    String? result;
    String? preview;
    if (_heard.isNotEmpty) {
      if (unit == null) {
        result = _heard;
      } else {
        final expression = speechToExpression(_heard);
        final value = expression == null
            ? null
            : parseMeasurement(expression, unit).value;
        if (value != null) {
          result = value.expression;
          preview = '= ${value.quantity.toStringAsFixed(2)} ${unit.short}';
        }
      }
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ta_IN', label: Text('தமிழ்')),
                ButtonSegment(value: 'en_IN', label: Text('English')),
              ],
              selected: {_locale},
              onSelectionChanged: (s) {
                _locale = _lastLocale = s.first;
                _start();
              },
            ),
            const SizedBox(height: 16),
            Text(
              _heard.isNotEmpty ? _heard : _message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19),
            ),
            if (unit != null && result != null) ...[
              const SizedBox(height: 10),
              Text(
                result,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                preview!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: muted),
              ),
            ],
            if (unit != null &&
                _heard.isNotEmpty &&
                !_listening &&
                result == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'That is not a full measurement. Say for example '
                  '"10 feet into 12 feet".',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: danger),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              // Wait until listening ends so a half sentence is not added.
              onPressed: result == null || _listening
                  ? null
                  : () => Navigator.pop(context, result),
              child: Text(unit == null ? 'Use this name' : 'Add this'),
            ),
            TextButton(
              onPressed: _listening ? _speech.stop : _start,
              child: Text(_listening ? 'Done speaking' : 'Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
