/// Warning shown before logging out while runs are still waiting to sync.
/// Returns an empty string when nothing is pending.
String pendingRunsMessage(int count) {
  if (count <= 0) return '';
  final runs = count == 1
      ? '1 run has not been synced yet.'
      : '$count runs have not been synced yet.';
  final it = count == 1 ? 'it' : 'them';
  return '$runs If you log out now you will lose $it. '
      'Connect to the internet, wait a moment, then try again.';
}
