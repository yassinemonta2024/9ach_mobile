enum SplashDestination { onboarding, login, marketplace }

SplashDestination resolveSplashDestination({
  required bool onboardingDone,
  required bool signedIn,
}) {
  if (signedIn) return SplashDestination.marketplace;
  return onboardingDone
      ? SplashDestination.login
      : SplashDestination.onboarding;
}
