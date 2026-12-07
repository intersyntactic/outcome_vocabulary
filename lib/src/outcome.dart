import 'package:checked_json/checked_json.dart';

/// What became of an action, split on one question: did the world change?
sealed class Outcome<O> {
  const Outcome();

  /// This outcome's JSON, its output as [outputToJson] makes it. The kind is
  /// under `kind`; a [StoppedPartway] whose [StoppedPartway.done] is unknown
  /// carries `done` as null.
  JsonObject toJson(Object? Function(O output) outputToJson) => switch (this) {
    Ran(:final output) => .of({
      'kind': _OutcomeKind.ran.wire,
      'output': outputToJson(output),
    }),
    NothingRan(:final why) => .of({
      'kind': _OutcomeKind.nothingRan.wire,
      'why': why,
    }),
    StoppedPartway(:final why, :final done) => .of({
      'kind': _OutcomeKind.stoppedPartway.wire,
      'why': why,
      'done': done == null ? null : outputToJson(done),
    }),
  };

  /// The outcome [json] holds, its output read by [outputFromJson]. A
  /// [FormatException] when [json] is not an object, and a
  /// [JsonFieldException] when a required field is missing, of the wrong
  /// type, one this kind does not have, not a JSON value, or nested too deep.
  /// Its field is a path of key names, which can include a key the input
  /// chose, but no value from it. A [JsonFieldException] from
  /// [outputFromJson] is rethrown with its field under `output` or `done`;
  /// anything else it throws passes through as thrown.
  factory Outcome.fromJson(
    Object? json,
    O Function(Object? json) outputFromJson,
  ) {
    final object =
        JsonObject.parse(json) ??
        (throw const FormatException('an outcome is a JSON object'));
    return object.strictly(
      (r) => switch (r.oneOf('kind', _OutcomeKind.values, (k) => k.wire)) {
        _OutcomeKind.ran => Ran(
          _output(
            'output',
            r.has('output')
                ? r.raw('output')
                : throw JsonFieldException('output', 'present'),
            outputFromJson,
          ),
        ),
        _OutcomeKind.nothingRan => NothingRan(r.string('why')),
        _OutcomeKind.stoppedPartway => StoppedPartway(
          why: r.string('why'),
          done: switch (r.raw('done')) {
            null => null,
            final done => _output('done', done, outputFromJson),
          },
        ),
      },
    );
  }

  /// [json] read by [outputFromJson], a [JsonFieldException] it throws
  /// named from [field]: `output.text`, not `text`.
  static O _output<O>(
    String field,
    Object? json,
    O Function(Object? json) outputFromJson,
  ) {
    try {
      return outputFromJson(json);
    } on JsonFieldException catch (e) {
      throw JsonFieldException('$field.${e.field}', e.wanted);
    }
  }
}

/// Which [Outcome] an outcome's JSON holds, as its `kind` names it.
enum _OutcomeKind {
  ran('ran'),
  nothingRan('nothingRan'),
  stoppedPartway('stoppedPartway');

  const _OutcomeKind(this.wire);

  final String wire;
}

/// It ran, and gave [output].
final class Ran<O> extends Outcome<O> {
  const Ran(this.output);

  final O output;
}

/// Nothing ran, so the world is as it was: the airlock denied it, the
/// trajectory was stopped, its inputs were bad or missing, or this machine
/// has no driver for its program. [why] says which. An [Outcome] of every
/// program, since [Never] is a subtype of every type.
///
/// A driver answers this only if nothing it did before stopping is still in
/// the world. If something is, such as a folder made for a write that then
/// failed, it undoes that first or answers [StoppedPartway].
final class NothingRan extends Outcome<Never> {
  const NothingRan(this.why);

  final String why;
}

/// It started and stopped before the end, for [why]. Never safe to retry as
/// if nothing ran.
final class StoppedPartway<O> extends Outcome<O> {
  const StoppedPartway({required this.why, required this.done});

  final String why;

  /// The output of the steps that finished before it stopped, such as the
  /// responses to the requests already answered. The step it stopped in,
  /// whose effect may be unknown, is [why]'s to describe, never left out by
  /// making this null. Null only when which steps finished isn't known.
  final O? done;
}
