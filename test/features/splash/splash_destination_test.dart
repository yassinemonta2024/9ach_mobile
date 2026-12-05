import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/features/splash/splash_destination.dart';

void main() {
  test('splash opens the marketplace for an authenticated session', () {
    expect(
      resolveSplashDestination(onboardingDone: false, signedIn: true),
      SplashDestination.marketplace,
    );
  });

  test('splash opens onboarding only for a first unauthenticated launch', () {
    expect(
      resolveSplashDestination(onboardingDone: false, signedIn: false),
      SplashDestination.onboarding,
    );
    expect(
      resolveSplashDestination(onboardingDone: true, signedIn: false),
      SplashDestination.login,
    );
  });
}
