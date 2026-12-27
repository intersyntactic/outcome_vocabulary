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

/// Refused at [path] without repeating [text], which the sender wrote there.
Matcher _refusingWithout(String path, String text) => throwsA(
  isA<JsonFieldException>()
      .having((e) => '${e.path}', 'path', path)
      .having((e) => e.toString(), 'text', isNot(contains(text))),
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

    test('Ran whose output writes as null, still a Ran', () {
      final json = Ran<JsonValue>(JsonValue.parse(null))
          .toJson((output) => output.toJson());
      expect(json, {'kind': 'ran', 'output': null});
      final ran = Outcome<JsonValue>.fromJson(
        JsonValue.parse(json),
        (output) => output,
      ) as Ran<JsonValue>;
      expect(ran.output, isA<JsonNull>());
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

    test('StoppedPartway with what it had done unknown, as no done', () {
      final json = const StoppedPartway<String>(
        why: 'crashed',
        done: null,
      ).toJson(_textToJson);
      expect(json, {'kind': 'stoppedPartway', 'why': 'crashed'});
      expect((_read(json) as StoppedPartway<String>).done, isNull);
    });

    test('StoppedPartway whose finished steps write as null, still known', () {
      final json = StoppedPartway<JsonValue>(
        why: 'reset',
        done: JsonValue.parse(null),
      ).toJson((done) => done.toJson());
      expect(json, {'kind': 'stoppedPartway', 'why': 'reset', 'done': null});
      final stopped = Outcome<JsonValue>.fromJson(
        JsonValue.parse(json),
        (done) => done,
      ) as StoppedPartway<JsonValue>;
      expect(stopped.done, isA<JsonNull>());
    });
  });

  group('whatWouldFixIt', () {
    test('each fix is written under the name readers know it by', () {
      expect(WhatWouldFixIt.values.map((fix) => fix.wire), [
        'wait',
        'changeSetup',
        'changeRequest',
        'getApproval',
      ]);
    });

    test('round-trips on NothingRan', () {
      final json = const NothingRan(
        'rate limited',
        whatWouldFixIt: WhatWouldFixIt.wait,
      ).toJson(_textToJson);
      expect(json, {
        'kind': 'nothingRan',
        'why': 'rate limited',
        'whatWouldFixIt': 'wait',
      });
      expect((_read(json) as NothingRan).whatWouldFixIt, WhatWouldFixIt.wait);
    });

    test('round-trips every case on StoppedPartway', () {
      for (final fix in WhatWouldFixIt.values) {
        final json = StoppedPartway<String>(
          why: 'api failed',
          done: null,
          whatWouldFixIt: fix,
        ).toJson(_textToJson);
        expect(json, {
          'kind': 'stoppedPartway',
          'why': 'api failed',
          'whatWouldFixIt': fix.wire,
        });
        expect((_read(json) as StoppedPartway<String>).whatWouldFixIt, fix);
      }
    });

    test('is left out when the program didn\'t say, and reads back null', () {
      final json = const NothingRan('denied').toJson(_textToJson);
      expect(json.has('whatWouldFixIt'), isFalse);
      expect((_read(json) as NothingRan).whatWouldFixIt, isNull);
    });

    test('refuses a value it doesn\'t know, without repeating it', () {
      expect(
        () => _read({
          'kind': 'nothingRan',
          'why': 'denied',
          'whatWouldFixIt': 'a secret fix',
        }),
        _refusingWithout('whatWouldFixIt', 'secret'),
      );
    });

    test('refuses a null, since an unsaid fix has no key', () {
      expect(
        () => _read({
          'kind': 'stoppedPartway',
          'why': 'reset',
          'whatWouldFixIt': null,
        }),
        _refusing('whatWouldFixIt'),
      );
    });

    test('refuses it on a ran, which has nothing to fix', () {
      expect(
        () => _read({'kind': 'ran', 'output': 'x', 'whatWouldFixIt': 'wait'}),
        _refusingWithout('', 'whatWouldFixIt'),
      );
    });
  });

  test('reads a done of null as an output, for its decoder to judge', () {
    expect(
      () => _read({'kind': 'stoppedPartway', 'why': 'crashed', 'done': null}),
      _refusing('done'),
    );
  });

  group('refuses', () {
    test('an unknown kind, without repeating it', () {
      expect(
        () => _read({'kind': 'a secret kind'}),
        _refusingWithout('kind', 'secret'),
      );
    });

    test('a field of the wrong type, without repeating it', () {
      expect(
        () => _read({
          'kind': 'nothingRan',
          'why': ['a secret why'],
        }),
        _refusingWithout('why', 'secret'),
      );
    });

    test('a misspelt field, without naming it', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'whyy': 'x'}),
        _refusingWithout('', 'whyy'),
      );
    });

    test('a field another kind has', () {
      expect(
        () => _read({'kind': 'nothingRan', 'why': 'denied', 'done': null}),
        _refusingWithout('', 'done'),
      );
      expect(
        () => _read({'kind': 'ran', 'output': 'x', 'why': 'denied'}),
        _refusingWithout('', 'why'),
      );
    });

    test('a missing why', () {
      expect(() => _read({'kind': 'nothingRan'}), _refusing('why'));
    });

    test('a missing output, before its decoder sees a null', () {
      expect(
        () => Outcome<JsonValue>.fromJson(
          JsonValue.parse({'kind': 'ran'}),
          (output) => output,
        ),
        _refusing('output'),
      );
    });

    test('a value that is not an object, without repeating it', () {
      expect(
        () => _read('a secret held in a log'),
        _refusingWithout('', 'secret'),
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
        _refusingWithout('output', 'txt'),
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

  test('refuses to write a why holding a noncharacter, at its path', () {
    expect(
      () => const NothingRan('bad \uFDD0').toJson(_textToJson),
      _refusing('why'),
    );
  });
}
