import 'dart:typed_data';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/data/final_repository.dart';
import 'package:commandvibe/features/final/ui/final_video_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Finals implements FinalRepository {
  Object? renderError;
  int renders = 0;
  final saved = <String>[];

  @override
  Future<FinalVideo> renderVideo(String groupId) async {
    renders++;
    if (renderError != null) {
      throw renderError!;
    }
    return const FinalVideo(seconds: 42, photos: 9);
  }

  @override
  Future<Uint8List> video(String groupId) async =>
      Uint8List.fromList([1, 2, 3]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('FinalVideoViewModel', () {
    test('should render the video, then hand its bytes to the saver', () async {
      final repository = _Finals();
      final saved = <int>[];
      final viewModel = FinalVideoViewModel(
        repository,
        groupId: 'g1',
        save: (bytes) async => saved.addAll(bytes),
      );
      expect(viewModel.state, FinalVideoState.idle);
      await viewModel.render();
      expect(viewModel.state, FinalVideoState.ready);
      expect(viewModel.video?.seconds, 42);
      await viewModel.download();
      expect(saved, [1, 2, 3]);
    });

    test('should tell a busy server from a failure', () async {
      final repository = _Finals()
        ..renderError = ApiException(429, code: 'video_busy');
      final viewModel = FinalVideoViewModel(
        repository,
        groupId: 'g1',
        save: (_) async {},
      );
      await viewModel.render();
      expect(viewModel.state, FinalVideoState.busy);
      repository.renderError = ApiException(500);
      await viewModel.render();
      expect(viewModel.state, FinalVideoState.failed);
    });
  });

  group('FinalVideoCardBody', () {
    testWidgets('should offer to make the video and then to download it', (
      tester,
    ) async {
      final viewModel = FinalVideoViewModel(
        _Finals(),
        groupId: 'g1',
        save: (_) async {},
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: FinalVideoCardBody(viewModel: viewModel)),
        ),
      );
      await tester.tap(find.byKey(const Key('make-video')));
      await tester.pumpAndSettle();
      expect(find.textContaining('42 с'), findsOneWidget);
      expect(find.byKey(const Key('download-video')), findsOneWidget);
    });
  });
}
