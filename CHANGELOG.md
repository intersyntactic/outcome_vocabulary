# Changelog

## 0.6.0

- **Breaking:** `WhatWouldFixIt` has a fourth case, `getApproval`: the
  action needs a person's approval it doesn't have, so get it, then propose
  the action again. A switch over the enum must handle it, and a 0.5 reader
  refuses an outcome that has it.

## 0.5.1

- Adds `outcomeOfTake`: what a driver's take reads as. Its recorded
  outcome when there is one; with none, a `StoppedPartway` with what was
  done unknown once its trajectory has closed (it may have run), and null
  while the trajectory is open.

## 0.5.0

- **Breaking:** depends on `checked_json` ^0.7.1. `Outcome.toJson` returns
  a `JsonObject` whose keys are sorted, and it now refuses, with a
  `JsonFieldException` at the field's path, a why or an output holding a
  lone surrogate, a noncharacter, or a whole number from 2^53 to 1e21.
  It refuses rather than replaces: whoever turned a program's text into
  the outcome knows whether replacing is safe.
- **Breaking:** `readOutcomeOfProposedAction` reads a body `checked_json`
  0.7 refuses to decode as no answer to a proposal (null).
- Depends on `is_node_vocabulary` ^0.1.0 for `EntryId`, in place of
  `is_shapes`.

## 0.4.1

- Adds `outcomeOfProposedActionToJson` and `readOutcomeOfProposedAction`,
  the body of an outcome-of-proposed-action logbook entry:
  `{"proposed": <entry id hex>, "result": <outcome JSON>}`, moved
  unchanged from `is_airlock_api` 0.43.0. Its kind is `is_logbook_format`'s
  `Kind.outcomeOfProposedAction`.
- Depends on `is_shapes` ^0.8.0, for `EntryId`.

## 0.4.0

- **Breaking:** `NothingRan` and `StoppedPartway` carry an optional
  `whatWouldFixIt`: `wait`, `changeSetup` or `changeRequest`, or null when
  the program didn't say. It is written under `whatWouldFixIt` only when
  it isn't null, so an outcome that has one is refused by a 0.3 reader,
  which refuses a field it doesn't know: readers move before writers.
  A `whatWouldFixIt` of null, or a value it doesn't know, is refused.

## 0.3.0

- **Breaking:** an outcome whose `kind` is `refused` no longer reads; it
  is refused on `kind` like any other unknown kind.
- **Breaking:** a `ran` with no `output` key is refused on `output`. It
  used to reach the output decoder as null, so a decoder that accepts null
  read it as a finished run with a null output.
- **Breaking:** depends on `checked_json` ^0.6.0. `Outcome.fromJson` takes
  a `JsonValue` and hands `outputFromJson` a `JsonValue`, each on its path,
  so every refusal names the whole path from where the outcome was reached
  (`result.output.text`). Wrap a plain decoded value with
  `JsonValue.parse`; read an output with its `as` readers
  (`output.asString()`).
- **Breaking:** `Outcome`, `Ran` and `StoppedPartway` take only a
  non-null output type (`O extends Object`), so a `StoppedPartway` whose
  `done` is null always means which steps finished isn't known, never a
  finished step whose output was null. Making one with a nullable output
  type no longer compiles: `Ran<String?>(…)`, or
  `Outcome<Object?>.fromJson(…)`; read an output kept unread as
  `Outcome<JsonValue>`. `Outcome<Object?>` still works as the type of an
  outcome of any program, as a parameter, field or stream element.
- **Breaking:** a `StoppedPartway` whose `done` is unknown is written with
  no `done` key. A `done` that is there, even as null, is the finished
  steps' output and goes to `outputFromJson`, as `Ran`'s `output` does.
  It used to be written as `done: null`, which an output written as null
  also produced, so a finished step could read back as unknown.
- Given something that is not a JSON object, `Outcome.fromJson` throws a
  `JsonFieldException` ("the value is not an object") that does not carry
  the value. A field this kind does not have is refused at the object
  holding it, without its key.

## 0.2.0

- **Breaking:** `encodeOutcome` / `decodeOutcome` are gone. An `Outcome`
  turns into JSON with its own `toJson(outputToJson)` and back with
  `Outcome.fromJson(json, outputFromJson)`. The JSON it writes is the same
  as 0.1.0's, so anything recorded still reads back.
- **Breaking:** the decoder refuses a key that kind of outcome does not
  have, such as a misspelt `whyy` or a `done` on a `nothingRan`, with a
  `JsonFieldException` naming it. 0.1.0 ignored such keys. An error inside
  the output names its path from the outcome: `output.text`.
- **Breaking:** `ProgramMessage` (`Reported`, `Finished`) and
  `encodeProgramMessage` / `decodeProgramMessage` are gone, with the driver
  sockets they framed. The airlock still uses them, and every dependent
  shares the airlock's build directly or through a vocabulary it uses, so
  each stays on 0.1 until the airlock is off sockets.
- `NothingRan`'s doc says when a driver may answer it: only if nothing it
  did before stopping is still in the world; otherwise it undoes that
  first or answers `StoppedPartway`.
- Depends on `checked_json` ^0.5.0.

## 0.1.0

- `Outcome` (`Ran`, `NothingRan`, `StoppedPartway`), with
  `encodeOutcome` / `decodeOutcome`, moved unchanged from `is_effects`
  0.20.0. Its JSON is the same, so anything recorded still reads back.
- `ProgramMessage` (`Reported`, `Finished`), moved from `is_effects` and
  now generic over what is reported as well as the outcome:
  `ProgramMessage<P, O>`. Each action's own vocabulary names its report,
  such as a program's `Printed` line or a model's `ReplyArriving` piece, so
  a driver can only report the kind its action has. `encodeProgramMessage`
  / `decodeProgramMessage` take the report's codec too. The JSON is the
  same as long as each report keeps its own `kind`.
