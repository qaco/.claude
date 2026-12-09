# Rejected comments and their accepted rewrites

Most sections pair a comment as first written with the version kept and the trait that was wrong; the last one lists accepted comments of each kind. The traits come from real critiques; the code is neutral. Transfer the trait, not the wording.

## A comment earns its place

Python, a method of a class describing a command-line program:
```
# Whether option takes the next word as its value.
def takes_value(self, option: str) -> bool:
```
```
def takes_value(self, option: str) -> bool:
```
Trait: the comment restated the name and the return type; nothing was left for it to say.

## Intent over paraphrase

C, a branch converting a value:
```
// A timestamp is a string in the cache.
```
```
// The API returns a timestamp as epoch seconds, the cache stores an ISO string.
```
Trait: only one side of the conversion was named, so the reader saw no reason to convert.

Python, a table ordered by severity:
```
# The alert rules, the most severe first, each with the message it sends for
# the events it covers.
```
```
# Most severe first: the first one found wins.
```
Trait: it described what the table holds instead of why its order matters.

C, converting an offset:
```
// The offset is not converted to the device's unit, so it may be in bytes;
// scale it before the read.
```
```
// read_block counts in 512-byte blocks, but callers pass a byte offset;
// divide it by the block size.
```
Trait: it stated a mismatch without the constraint that makes it a problem.

## Words the maintainer knows: a sense borrowed from elsewhere, or a paraphrase of the domain's term

C, adding complex numbers:
```
// Complex addition is elementwise.
```
```
// Complex addition adds the real parts and the imaginary parts separately.
```
Trait: "elementwise", a vector term, for a pair the code handles as a real part and an imaginary part.

YAML, a test fixture:
```
# Tag v1 has a release; draft is a tag without one.
```
```
# Fake repository: tag v1 has a release, tag draft has none.
```
Trait: nothing said these facts describe a fake repository, so "draft" read as a keyword.

Python, a field of a class describing how a command-line program behaves:
```
# Whether it may write the files its words name.
```
```
# Whether it may write the files its operands name.
```
Trait: "its words name" avoided "operands", a term of the command lines the code parses, and blurred operands with options.

## Readable where it stands: start from the lines, sentences that follow

Python, a value saved when a test module is imported:
```
# The test runner replaces HOME before each test, so the value set by the
# config module is saved when this file is imported.
```
```
# Save HOME as the config module set it: by the time the tests run, the test
# runner has replaced it with a temporary directory.
```
Trait: it started from a side effect elsewhere and reached what the code does only at the end, without naming the variable.

C, counting pages:
```
// Division rounds up: since page_size is positive, the count is zero when
// total is zero.
```
```
// The page count is (total + page_size - 1) / page_size, which rounds up, so
// an empty list has no page.
```
Trait: it argued a property of the division without the formula a reader needs to check that property.

## One home per fact, at its altitude

C, a declaration:
```
// Parse a duration used in a config value (timeout, retry delay, cache TTL)
// into seconds. A bare number is seconds; every other form goes through
// parse_unit_suffix.
```
```
// Parse a duration such as `90`, `5m` or `2h` into seconds; a bare number
// is seconds.
```
Trait: it described the callers and the dispatch instead of the contract.

Python test, file header:
```
# A user record is serialized to a dict whose datetime fields are carried as
# ISO strings under the _meta key, because JSON cannot hold a datetime; the
# loader parses those strings back.
```
```
# A user record keeps its datetimes through a JSON round trip.
```
Trait: it narrated the implementation instead of the behavior the test checks.

## Shorter by saying less, in the file's format

Python test case, in a file of one-line case comments:
```
# 7 days before the 3rd of March in a leap year: 3 - 7 goes below 1, so the
# month rolls back to February, which has 29 days, giving the 25th.
```
```
# Leap year: 7 days before March 3 is February 25.
```
Trait: a derivation where the file's other cases state the input and the outcome in one line.

## Every claim checked, every verb exact

Python, decoding before parsing:
```
# The parser requires UTF-8, so decode the bytes first.
```
```
# The parser accepts only str, so decode the bytes first.
```
Trait: "requires UTF-8" misstated the constraint, which is on the type of the input, not on its encoding.

## An example earns its place

C, a compound assignment:
```
// A compound assignment computes in the common type of both operands, which
// can differ from the destination's (n += 0.5 computes in double).
```
```
// A compound assignment can compute in a wider type than its destination:
// with `int n` and `double d`, `n += d` adds in double, then converts back.
```
Trait: the example never said what n is, nor that 0.5 is a double.

## One intent per step

C, one comment above an if/else:
```
// A local path is opened directly; a URL has no file handle, so it is
// downloaded first.
```
```
  (if branch)
// A URL has no file handle, so download it first.
  (else branch)
```
Trait: one block described both branches; the branch that needs a reason gets its own line above it, the obvious one none.

## Readable where it stands: no history

C, a TODO:
```
/// TODO: Retries, which fail like uploads in the same way, are still sent at
/// once; delay them only when the server is reachable.
```
```
/// TODO: Hold a retry or an upload until the server answers a ping: sending to
/// an unreachable server fails and counts against the rate limit.
```
Trait: it described the code's history ("are still sent", "in the same way") instead of the work and its reason.

## Kinds, as written once accepted

Steps of one case analysis, one line each:
```
// A resize keeps the source's aspect ratio, so fit the width first.
// Taller result: crop the top and bottom, which hold the least detail.
// Shorter result: pad with bars, since there is nothing left to crop.
```

Rewrite:
```
// Rewrite `x * 2` into `x << 1` when x is an unsigned integer.
```

Choice, naming what it gives up and the alternative it rejects:
```
// Keep the helper out of line, at the cost of a call per iteration:
// inlining it would move this loop into the caller, which the profiler
// then attributes to the caller's module.
```

Test case, with what would break:
```
# A config that includes itself: the loader stops at the second visit and
# reports the cycle, instead of recursing until the stack overflows.
```
