const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/// Parses a privileged action without performing it. Keeping this separate
/// from Firebase access makes the safety boundary testable.
export function normalizeAdminCommand(values) {
  const email = typeof values.email === 'string' ? values.email.trim().toLowerCase() : '';
  const uid = typeof values.uid === 'string' ? values.uid.trim() : '';
  if ((email && uid) || (!email && !uid)) {
    throw new Error('Provide exactly one target: --email or --uid.');
  }
  if (email && !emailPattern.test(email)) {
    throw new Error('Provide a valid email address.');
  }

  const actions = [
    values.promote && 'promote',
    values.suspend && 'suspend',
    values.reactivate && 'reactivate',
  ].filter(Boolean);
  if (actions.length !== 1) {
    throw new Error('Provide exactly one action: --promote, --suspend, or --reactivate.');
  }

  return {
    target: email ? { kind: 'email', value: email } : { kind: 'uid', value: uid },
    action: actions[0],
  };
}
