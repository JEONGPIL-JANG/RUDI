import 'package:flutter_test/flutter_test.dart';
import 'package:rudi/runtime_service.dart';

void main() {
  test('audio ducking is acquired once and released after all cues', () async {
    final calls = <String>[];
    final ducking = AudioDuckingController(
      invokeForTesting: (method) async => calls.add(method),
    );

    await ducking.acquire();
    await ducking.acquire();
    expect(calls, <String>['requestDuck']);

    await ducking.release();
    expect(calls, <String>['requestDuck']);

    await ducking.release();
    expect(calls, <String>['requestDuck', 'abandonDuck']);
  });

  test('audio ducking reset restores other app audio', () async {
    final calls = <String>[];
    final ducking = AudioDuckingController(
      invokeForTesting: (method) async => calls.add(method),
    );

    await ducking.acquire();
    await ducking.acquire();
    await ducking.reset();
    await ducking.release();

    expect(calls, <String>['requestDuck', 'abandonDuck']);
  });
}
