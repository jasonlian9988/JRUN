import 'package:JRun/utils/sync_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nothing pending gives no message', () {
    expect(pendingRunsMessage(0), '');
    expect(pendingRunsMessage(-1), '');
  });

  test('one run uses singular wording', () {
    final m = pendingRunsMessage(1);
    expect(m, startsWith('1 run has not been synced yet.'));
    expect(m, contains('lose it'));
  });

  test('several runs use plural wording', () {
    final m = pendingRunsMessage(3);
    expect(m, startsWith('3 runs have not been synced yet.'));
    expect(m, contains('lose them'));
  });
}
