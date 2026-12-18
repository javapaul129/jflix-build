import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel/features/addons/data/stremio_addon_service.dart';
import 'package:pixel/features/details/data/tmdb_repository.dart';
import 'package:pixel/features/home/data/repositories/cinemeta_catalog.dart';

void main() {
  final requests = <String>[];
  final dio = Dio();
  final service = StremioAddonService(dio);
  final public = CinemetaCatalog(service);
  final repo = TmdbRepository(dio, publicCatalog: public);
  var offline = false;
  setUpAll(() {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r, h) {
      requests.add(r.uri.toString());
      if (offline) {
        h.reject(DioException(
            requestOptions: r, type: DioExceptionType.connectionError));
        return;
      }
      final row = {
        'id': 'tt0123456',
        'name': 'Out at sea',
        'type': r.path.contains('/series/') ? 'series' : 'movie',
        'poster': 'https://example.org/poster.jpg'
      };
      h.resolve(Response(
          requestOptions: r,
          statusCode: 200,
          data: r.path.contains('/meta/')
              ? {
                  'meta': {
                    ...row,
                    'moviedb_id': '42',
                    'videos': [
                      {
                        'id': 'tt0123456:2:4',
                        'season': 2,
                        'episode': 4,
                        'title': 'Signals'
                      }
                    ]
                  }
                }
              : {
                  'metas': [
                    row,
                    row,
                    null,
                    {'id': ''}
                  ]
                }));
    }));
  });
  setUp(() {
    offline = false;
    requests.clear();
  });
  tearDownAll(() => dio.close(force: true));

  test(
      'guest home, genre and search requests route to the public catalog and deduplicate titles',
      () async {
    expect(repo.getStandardCatalogs().length, 6);
    final items =
        await repo.fetchStandardCatalog(repo.getStandardCatalogs().first);
    expect(items.single.name, 'Out at sea');
    await repo.fetchCategoryCatalog(public.categories
        .firstWhere((c) => c.name == 'Drama' && c.type == 'series'));
    final results = await repo.searchMedia('Sun & sea', type: 'movie');
    expect(results.single.id, 'tt0123456');
    expect(requests, [
      '${CinemetaCatalog.origin}/catalog/movie/top.json',
      '${CinemetaCatalog.origin}/catalog/series/top/genre=Drama.json',
      '${CinemetaCatalog.origin}/catalog/movie/top/search=Sun%20%26%20sea.json'
    ]);
  });

  test('public series metadata keeps the episode number, season and lookup IDs',
      () async {
    final payload =
        await service.fetchMeta(CinemetaCatalog.origin, 'series', 'tt0123456');
    expect(payload!.tmdbId, 42);
    expect(payload.imdbId, 'tt0123456');
    expect(payload.videos.single.season, 2);
    expect(payload.videos.single.episode, 4);
    expect(payload.videos.single.id, 'tt0123456:2:4');
  });

  test(
      'a connection failure reaches the UI layer and a retry can load the shelf',
      () async {
    offline = true;
    await expectLater(repo.fetchStandardCatalog(public.home.first),
        throwsA(isA<DioException>()));
    offline = false;
    expect(await repo.fetchStandardCatalog(public.home.first), isNotEmpty);
    expect(requests.length, 2);
  });
}
