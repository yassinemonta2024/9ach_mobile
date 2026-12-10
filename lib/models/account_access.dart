/// Server-managed account capabilities read from `users/{uid}`.
///
/// The client may consume these values to adapt the interface, but Firestore
/// Rules remain the authority. Missing fields intentionally map to an active
/// member so the existing seeded/demo profiles remain usable during migration.
enum AccountRole { member, moderator }

enum AccountStatus { active, suspended }

class AccountAccess {
  const AccountAccess({required this.role, required this.status});

  final AccountRole role;
  final AccountStatus status;

  bool get canUseMarketplace => status == AccountStatus.active;

  bool get isModerator => canUseMarketplace && role == AccountRole.moderator;

  /// Chapitre 5 §4: the `users/{uid}` JSON map -> Dart object.
  factory AccountAccess.fromJson(Map<String, dynamic>? data) {
    final role = data?['role'];
    final status = data?['accountStatus'];
    return AccountAccess(
      role: role == 'moderator' ? AccountRole.moderator : AccountRole.member,
      status: status == 'suspended'
          ? AccountStatus.suspended
          : AccountStatus.active,
    );
  }
}
