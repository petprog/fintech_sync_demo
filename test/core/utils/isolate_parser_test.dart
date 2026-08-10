import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/core/utils/isolate_parser.dart';

void main() {
  group('IsolateParser', () {
    const jsonString = '''
    [
      {
        "id": "tx-1",
        "amount": 5000.0,
        "status": "completed",
        "type": "credit"
      },
      {
        "id": "tx-2",
        "amount": 1500.0,
        "status": "completed",
        "type": "debit"
      },
      {
        "id": "tx-3",
        "amount": 2000.0,
        "status": "pending",
        "type": "credit"
      }
    ]
    ''';

    test('parseTransactionJson on main thread (useIsolate: false)', () async {
      final list = await IsolateParser.parseTransactionJson(
        jsonString,
        useIsolate: false,
      );
      expect(list, hasLength(3));
      expect(list[0]['id'], 'tx-1');
      expect(list[0]['amount'], 5000.0);
    });

    test('parseTransactionJson using Isolate (useIsolate: true)', () async {
      final list = await IsolateParser.parseTransactionJson(
        jsonString,
        useIsolate: true,
      );
      expect(list, hasLength(3));
      expect(list[1]['id'], 'tx-2');
    });

    test(
      'computeBalance correctly sums completed credits minus debits',
      () async {
        final list = await IsolateParser.parseTransactionJson(
          jsonString,
          useIsolate: false,
        );
        final balance = await IsolateParser.computeBalance(
          list,
          useIsolate: false,
        );

        // tx-1 (+5000) - tx-2 (-1500) = 3500.0 (tx-3 is pending so ignored)
        expect(balance, 3500.0);
      },
    );

    test('computeBalance using Isolate', () async {
      final list = await IsolateParser.parseTransactionJson(
        jsonString,
        useIsolate: true,
      );
      final balance = await IsolateParser.computeBalance(
        list,
        useIsolate: true,
      );
      expect(balance, 3500.0);
    });
  });
}
