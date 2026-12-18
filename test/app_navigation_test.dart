import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel/core/network/dio_client.dart';
import 'package:pixel/features/collections/presentation/screens/genre_collections.dart';
import 'package:pixel/features/home/presentation/widgets/pixel_bottom_nav.dart';
import 'package:pixel/features/profile/presentation/screens/profile_screen.dart';
import 'package:pixel/features/my_list/presentation/screens/my_list_screen.dart';
import 'package:pixel/features/search/presentation/screens/search_screen.dart';
import 'package:pixel/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Guest launch, Open link validation and all main destinations',
      (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r, h) {
      final type = r.path.contains('/series/') ? 'series' : 'movie';
      h.resolve(Response(requestOptions: r, statusCode: 200, data: {
        'metas': [
          {
            'id': 'tt0123456',
            'name': 'Test title',
            'type': type,
            'genres': ['Drama']
          }
        ]
      }));
    }));
    addTearDown(() => dio.close(force: true));
    await tester.pumpWidget(ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: const JFlixApp()));
    Future<void> render() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    }

    await render();
    await tester.pump(const Duration(seconds: 2));
    await render();
    expect(find.byType(PixelBottomNav), findsOneWidget);
    await tester.tap(find.text('Open link'));
    await render();
    await tester.tap(find.text('Play').last);
    await render();
    expect(find.text('Enter an HTTP or HTTPS link'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await render();
    Future<void> visit(String label, Type screen) async {
      await tester.tap(find.descendant(
          of: find.byType(PixelBottomNav), matching: find.text(label)));
      await render();
      expect(find.byType(screen), findsOneWidget);
    }

    await visit('Collections', GenreCollections);
    await tester.tap(find.text('Drama').first);
    await render();
    expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Drama'))
            .selected,
        isTrue);
    await visit('My List', MyListScreen);
    await visit('Search', SearchScreen);
    await visit('My JFlix', ProfileScreen);
    expect(find.text('Connect TMDB'), findsOneWidget);
    await tester.tap(find.text('Connect TMDB'));
    await render();
    expect(find.text('API key'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await render();
    await tester.binding.handlePopRoute();
    await render();
    expect(find.text('Open link'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 7));
  });
}
