import 'package:checked_json/checked_json.dart';

/// What became of an action, split on one question: did the world change?
/// Its output type [O] is never nullable, so a null [StoppedPartway.done]
/// has only one meaning.
sealed class Outcome<O extends Object> {
  const Outcome();

  /// This outcome's JSON, its output as [outputToJson] makes it. The kind is
  /// under `kind`. A [StoppedPartway] whose [StoppedPartway.done] is unknown
  /// has no `done`, so a `done` that is there, even as null, is always the
  /// output of finished steps. A [JsonFieldException] when the why or the
  /// output holds what JSON here refuses, such as a noncharacter (U+FDD0) or
  /// a whole number from 2^53 up: whoever turned a program's text into this
  /// outcome decides whether to refuse it or replace those characters first.
  JsonObject toJson(Object? Function(O output) outputToJson) => switch (this) {
    Ran(:final output) => .of({
      'kind': _OutcomeKind.ran.wire,
      'output': outputToJson(output),
    }),
    NothingRan(:final why, :final whatWouldFixIt) => .of({
      'kind': _OutcomeKind.nothingRan.wire,
      'why': why,
      if (whatWouldFixIt != null) 'whatWouldFixIt': whatWouldFixIt.wire,
    }),
    StoppedPartway(:final why, :final done, :final whatWouldFixIt) => .of({
      'kind': _OutcomeKind.stoppedPartway.wire,
      'why': why,
      if (done != null) 'done': outputToJson(done),
      if (whatWouldFixIt != null) 'whatWouldFixIt': whatWouldFixIt.wire,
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
      _OutcomeKind.nothingRan => NothingRan(
        r.string('why'),
        whatWouldFixIt: _whatWouldFixIt(r),
      ),
      _OutcomeKind.stoppedPartway => StoppedPartway(
        why: r.string('why'),
        done: r.has('done') ? outputFromJson(r.value('done')) : null,
        whatWouldFixIt: _whatWouldFixIt(r),
      ),
    },
  );

  /// The `whatWouldFixIt` [r] holds, null when it has none.
  static WhatWouldFixIt? _whatWouldFixIt(RecordingJsonReader r) =>
      r.has('whatWouldFixIt')
      ? r.oneOf('whatWouldFixIt', WhatWouldFixIt.values, (w) => w.wire)
      : null;
}

/// What would fix the cause of an outcome that didn't run to the end, as
/// the program that answered it judged. It says what to change, never that
/// running it again is safe: a [StoppedPartway] stays one whatever this is.
enum WhatWouldFixIt {
  /// Nothing to change, only time: an overloaded service, a rate limit.
  wait('wait'),

  /// The setup it ran under: a key that is wrong or revoked, a missing
  /// permission.
  changeSetup('changeSetup'),

  /// The request itself, which would fail the same way however often it
  /// was sent.
  changeRequest('changeRequest'),

  /// A person's approval, which the action needs and doesn't have: get it,
  /// then propose the action again. Proposed again without one, it fails the
  /// same way.
  getApproval('getApproval');

  const WhatWouldFixIt(this.wire);

  final String wire;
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
  const NothingRan(this.why, {this.whatWouldFixIt});

  final String why;

  /// What would fix [why]'s cause, null when the program didn't say.
  final WhatWouldFixIt? whatWouldFixIt;
}

/// It started and stopped before the end, for [why]. Never safe to retry as
/// if nothing ran.
final class StoppedPartway<O extends Object> extends Outcome<O> {
  const StoppedPartway({
    required this.why,
    required this.done,
    this.whatWouldFixIt,
  });

  final String why;

  /// What would fix [why]'s cause, null when the program didn't say.
  final WhatWouldFixIt? whatWouldFixIt;

  /// The output of the steps that finished before it stopped, such as the
  /// responses to the requests already answered. The step it stopped in,
  /// whose effect may be unknown, is [why]'s to describe, never left out by
  /// making this null. Null means only that which steps finished isn't
  /// known: since [O] is non-null, no output of finished steps is null, and
  /// in JSON it is the absence of `done`, never a `done` of null.
  final O? done;
}
