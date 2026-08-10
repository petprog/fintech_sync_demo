import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/data/sync/sync_engine.dart';
import 'package:fintech_sync_demo/data/sync/sync_state.dart';
import 'package:fintech_sync_demo/presentation/bloc/sync/sync_bloc.dart';

class MockSyncEngine extends Mock implements SyncEngine {}

void main() {
  late MockSyncEngine mockSyncEngine;

  setUp(() {
    mockSyncEngine = MockSyncEngine();
    when(() => mockSyncEngine.start()).thenAnswer((_) {});
    when(() => mockSyncEngine.stop()).thenAnswer((_) {});
    when(() => mockSyncEngine.stateStream)
        .thenAnswer((_) => Stream.value(const SyncState.idle(queueDepth: 0)));
    when(() => mockSyncEngine.drainQueue()).thenAnswer((_) async {});
    when(() => mockSyncEngine.dispose()).thenAnswer((_) {});
  });

  group('SyncBloc', () {
    test('initial state is SyncBlocIdle', () {
      final syncBloc = SyncBloc(mockSyncEngine);
      expect(syncBloc.state, const SyncBlocIdle());
      syncBloc.close();
    });

    blocTest<SyncBloc, SyncBlocState>(
      'emits [SyncBlocIdle] when SyncStarted is added and stateStream emits idle',
      build: () => SyncBloc(mockSyncEngine),
      act: (bloc) => bloc.add(SyncStarted()),
      expect: () => [
        const SyncBlocIdle(queueDepth: 0),
      ],
      verify: (_) {
        verify(() => mockSyncEngine.start()).called(1);
      },
    );

    blocTest<SyncBloc, SyncBlocState>(
      'triggers drainQueue when SyncManualTrigger is added',
      build: () => SyncBloc(mockSyncEngine),
      act: (bloc) => bloc.add(SyncManualTrigger()),
      verify: (_) {
        verify(() => mockSyncEngine.drainQueue()).called(1);
      },
    );
  });
}
