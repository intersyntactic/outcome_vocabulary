import 'package:checked_json/checked_json.dart';
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:test/test.dart';

Object? _textToJson(String output) => output;

String _textFromJson(JsonValue output) => output.asString();

/// An output that is itself an object, so a refusal inside it can be seen
/// named from the outcome.
String _quoteFromJson(JsonValue output) =>
    output.asObject().strictly((r) => r.string('text'));

Outcome<String> _read(Object? json) =>
    Outcome<String>.fromJson(JsonValue.parse(json), _textFromJson);

Matcher _refusing(String path) =>
    throwsA(isA<JsonFieldException>().having((e) => '${e.path}', 'path', path));

/// Refused at [path] for a field nothing read, without naming [key], which
/// the sender chose.
Matcher _refusingUnread(String path, String key) => throwsA(
  isA<JsonFieldException>()
      .having((e) => '${e.path}', 'path', path)
      .having((e) => e.toString(), 'text', isNot(contains(key))),
);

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

    test('a misspelt field, without naming it', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'whyy': 'x'}),
        _refusingUnread('', 'whyy'),
      );
    });

    test('a field another kind has', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'done': null}),
        _refusingUnread('', 'done'),
      );
      expect(
        () => _read({'kind': 'ran', 'output': 'x', 'why': 'denied'}),
        _refusingUnread('', 'why'),
      );
    });

    test('a missing why', () {
      expect(() => _read({'kind': 'nothingRan'}), _refusing('why'));
    });

    test('a missing output, before its decoder sees a null', () {
      expect(
        () => Outcome<Object?>.fromJson(
          JsonValue.parse({'kind': 'ran'}),
          (output) => output.toJson(),
        ),
        _refusing('output'),
      );
    });

    test('a value that is not an object, without repeating it', () {
      expect(
        () => _read('a secret held in a log'),
        throwsA(
          isA<JsonFieldException>()
              .having((e) => '${e.path}', 'path', '')
              .having((e) => e.toString(), 'text', isNot(contains('secret'))),
        ),
      );
    });

    test('a bad output, named from the outcome', () {
      expect(
        () => Outcome<String>.fromJson(
          JsonValue.parse({
            'kind': 'ran',
            'output': {'text': 'hi', 'txt': 'hi'},
          }),
          _quoteFromJson,
        ),
        _refusingUnread('output', 'txt'),
      );
      expect(
        () => Outcome<String>.fromJson(
          JsonValue.parse({
            'kind': 'stoppedPartway',
            'why': 'reset',
            'done': {'text': 3},
          }),
          _quoteFromJson,
        ),
        _refusing('done.text'),
      );
    });

    test('inside a bigger record, named from where it was reached', () {
      final record = JsonValue.parse({
        'result': {
          'kind': 'ran',
          'output': {'text': 3},
        },
      }).asObject();
      expect(
        () => Outcome<String>.fromJson(record.value('result'), _quoteFromJson),
        _refusing('result.output.text'),
      );
    });
  });
}
