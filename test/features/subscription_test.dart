import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/subscription/domain/subscription.dart';

void main() {
  final now = DateTime(2026, 6, 2, 12);

  group('SubscriptionStatus.isActiveAt', () {
    test('free plan is never active', () {
      expect(const SubscriptionStatus.free().isActiveAt(now), isFalse);
    });

    test('subscription with no known expiry is treated as active', () {
      const status = SubscriptionStatus(plan: SubscriptionPlan.monthly);
      expect(status.isActiveAt(now), isTrue);
    });

    test('plan with a future expiry is active', () {
      final status = SubscriptionStatus(
        plan: SubscriptionPlan.monthly,
        expiresAt: now.add(const Duration(days: 1)),
      );
      expect(status.isActiveAt(now), isTrue);
    });

    test('plan whose expiry has passed is lapsed', () {
      final status = SubscriptionStatus(
        plan: SubscriptionPlan.yearly,
        expiresAt: now.subtract(const Duration(seconds: 1)),
      );
      expect(status.isActiveAt(now), isFalse);
    });
  });

  group('maxAccessibleLevel', () {
    test('free tier is capped at the free max level', () {
      expect(const SubscriptionStatus.free().maxAccessibleLevel, kFreeMaxLevel);
    });

    test('an active subscription unlocks well past the free max level', () {
      final status = SubscriptionStatus(
        plan: SubscriptionPlan.yearly,
        expiresAt: now.add(const Duration(days: 365)),
      );
      expect(status.maxAccessibleLevel, greaterThan(kFreeMaxLevel));
    });
  });
}
