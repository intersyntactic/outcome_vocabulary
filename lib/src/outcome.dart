import 'package:checked_json/checked_json.dart';

/// What became of an action, split on one question: did the world change?
/// Its output type [O] is never nullable, so a null [StoppedPartway.done]
/// has only one meaning.
sealed class Outcome<O extends Object> {
  const Outcome();

  /// This outcome's JSON, its output as [outputToJson] makes it. The kind is
  /// under `kind`. A [StoppedPartway] whose [StoppedPartway.done] is unknown
  /// has no `done`, so a `done` that is there, even as null, is always the
  /// output of finished steps.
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
      if (done != null) 'done': outputToJson(done),
    }),
  };

  /// The outcome [json] holds, its output read by [outputFromJson]. A
  /// [JsonFieldException] when [json] is not an object, a required field is
  /// missing or of the wrong type, or a field is one this kind does not
  /// have. Its path starts where [json] was reached, so an outcome inside a
  /// bigger record refuses as `result.output.text`; it names fields, never
  /// what they held. The output reaches [outputFromJson] on its path, so a
  /// refusal there names it too; anything else it throws passes through.
  factory Outcome.fromJson(
    JsonValue json,
    O Function(JsonValue output) outputFromJson,
  ) => json.asObject().strictly(
    (r) => switch (r.oneOf('kind', _OutcomeKind.values, (k) => k.wire)) {
      _OutcomeKind.ran => Ran(outputFromJson(r.value('output'))),
      _OutcomeKind.nothingRan => NothingRan(r.string('why')),
      _OutcomeKind.stoppedPartway => StoppedPartway(
        why: r.string('why'),
        done: r.has('done') ? outputFromJson(r.value('done')) : null,
      ),
    },
  );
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
final class Ran<O extends Object> extends Outcome<O> {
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
final class StoppedPartway<O extends Object> extends Outcome<O> {
  const StoppedPartway({required this.why, required this.done});

  final String why;

  /// The output of the steps that finished before it stopped, such as the
  /// responses to the requests already answered. The step it stopped in,
  /// whose effect may be unknown, is [why]'s to describe, never left out by
  /// making this null. Null means only that which steps finished isn't
  /// known: since [O] is non-null, no output of finished steps is null, and
  /// in JSON it is the absence of `done`, never a `done` of null.
  final O? done;
}
