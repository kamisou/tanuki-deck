import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:japanese_learning_app/core/haptics/haptics_service.dart';

void main() {
  // Builds a service whose capability probe and vibrate sink are fakes, so we
  // can assert on the *intent* of each cue without a method channel.
  ({HapticsService service, List<HapticsType> fired}) makeService({
    bool enabled = true,
    bool capable = true,
  }) {
    final fired = <HapticsType>[];
    final service = HapticsService(
      enabled: enabled,
      canVibrate: () async => capable,
      vibrate: (type) async => fired.add(type),
    );
    return (service: service, fired: fired);
  }

  test('maps each cue to its system haptic type', () async {
    final (:service, :fired) = makeService();

    service.success();
    service.error();
    service.warning();
    service.selection();
    await pumpEventQueue();

    expect(fired, [
      HapticsType.success,
      HapticsType.error,
      HapticsType.warning,
      HapticsType.selection,
    ]);
  });

  test('celebrate plays a success then a light pop', () async {
    final (:service, :fired) = makeService();

    await service.celebrate();

    expect(fired, [HapticsType.success, HapticsType.light]);
  });

  test('does nothing when disabled', () async {
    final (:service, :fired) = makeService(enabled: false);

    service.success();
    await service.celebrate();
    await pumpEventQueue();

    expect(fired, isEmpty);
  });

  test('does nothing when the device cannot vibrate', () async {
    final (:service, :fired) = makeService(capable: false);

    service.success();
    await pumpEventQueue();

    expect(fired, isEmpty);
  });

  test('thinking pulse stays silent for fast grading', () {
    fakeAsync((async) {
      final (:service, :fired) = makeService();

      service.startThinking();
      // A deterministic grade resolves well before the first pulse is due.
      async.elapse(const Duration(milliseconds: 200));
      service.stopThinking();
      async.elapse(const Duration(seconds: 2));

      expect(fired, isEmpty, reason: 'no buzz for sub-350ms grading');
    });
  });

  test('thinking pulse beats while the grader keeps thinking', () {
    fakeAsync((async) {
      final (:service, :fired) = makeService();

      service.startThinking();
      // First pulse at 350ms, then one every 550ms.
      async.elapse(const Duration(milliseconds: 350 + 550 + 550));
      async.flushMicrotasks();
      service.stopThinking();

      expect(fired.length, 3);
      expect(fired, everyElement(HapticsType.soft));

      // Once stopped, the heartbeat goes quiet.
      async.elapse(const Duration(seconds: 2));
      expect(fired.length, 3);
    });
  });
}
