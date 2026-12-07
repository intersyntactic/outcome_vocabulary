import 'package:checked_json/checked_json.dart';
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:test/test.dart';

Object? _textToJson(String output) => output;

String _textFromJson(Object? json) => switch (json) {
  final String s => s,
  _ => throw const FormatException('not a string'),
};

/// An output that is itself an object, so a refusal inside it can be seen
/// named from the outcome.
String _quoteFromJson(Object? json) =>
    JsonObject.parse(json)!.strictly((r) => r.string('text'));

Outcome<String> _read(Object? json) =>
    Outcome<String>.fromJson(json, _textFromJson);

Matcher _refusing(String field) =>
    throwsA(isA<JsonFieldException>().having((e) => e.field, 'field', field));

void main() {
  group('round-trips', () {
    test('Ran', () {
      final json = const Ran('done').toJson(_textToJson);
      expect(json, {'kind': 'ran', 'output': 'done'});
      expect((_read(json) as Ran<String>).output, 'done');
    });

    test('NothingRan', () {
      final json = const NothingRan('denied').toJson(_textToJson);
      expect(json, {'kind': 'nothingRan', 'why': 'denied'});
      expect((_read(json) as NothingRan).why, 'denied');
    });

    test('StoppedPartway with what it had done, typed', () {
      final json = const StoppedPartway<String>(
        why: 'connection reset',
        done: 'half',
      ).toJson(_textToJson);
      final stopped = _read(json) as StoppedPartway<String>;
      expect(stopped.why, 'connection reset');
      expect(stopped.done, 'half');
    });

    test('StoppedPartway with what it had done unknown, as null', () {
      final json = const StoppedPartway<String>(
        why: 'crashed',
        done: null,
      ).toJson(_textToJson);
      expect(json, {'kind': 'stoppedPartway', 'why': 'crashed', 'done': null});
      expect((_read(json) as StoppedPartway<String>).done, isNull);
    });
  });

  test('reads a StoppedPartway with no done as done unknown', () {
    final stopped = _read({
      'kind': 'stoppedPartway',
      'why': 'crashed',
    }) as StoppedPartway<String>;
    expect(stopped.done, isNull);
  });

  group('refuses', () {
    test('an unknown kind', () {
      expect(() => _read({'kind': 'skipped'}), _refusing('kind'));
    });

    test('a misspelt field', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'whyy': 'x'}),
        _refusing('whyy'),
      );
    });

    test('a field another kind has', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'done': null}),
        _refusing('done'),
      );
      expect(
        () => _read({'kind': 'ran', 'output': 'x', 'why': 'denied'}),
        _refusing('why'),
      );
    });

    test('a missing why', () {
      expect(() => _read({'kind': 'nothingRan'}), _refusing('why'));
    });

    test('a missing output, before its decoder sees a null', () {
      expect(
        () => Outcome<Object?>.fromJson({'kind': 'ran'}, (json) => json),
        _refusing('output'),
      );
    });

    test('a value that is not an object, without repeating it', () {
      expect(
        () => _read('a secret held in a log'),
        throwsA(
          isA<FormatException>()
              .having(
                (e) => e.message,
                'message',
                'an outcome is a JSON object',
              )
              .having((e) => e.toString(), 'text', isNot(contains('secret'))),
        ),
      );
    });

    test('a bad output, named from the outcome', () {
      expect(
        () => Outcome<String>.fromJson({
          'kind': 'ran',
          'output': {'text': 'hi', 'txt': 'hi'},
        }, _quoteFromJson),
        _refusing('output.txt'),
      );
      expect(
        () => Outcome<String>.fromJson({
          'kind': 'stoppedPartway',
          'why': 'reset',
          'done': {'text': 3},
        }, _quoteFromJson),
        _refusing('done.text'),
      );
    });
  });
}
