import 'package:dio/dio.dart';
import '../../../addons/data/stremio_addon_service.dart';
import '../models/manifest_model.dart';
import '../models/meta_model.dart';

/// Public metadata for builds without TMDB credentials. This catalog never
/// registers a stream provider or receives TMDB account information.
class CinemetaCatalog {
  CinemetaCatalog(this.service);
  final StremioAddonService service;
  static const origin = 'https://v3-cinemeta.strem.io';
  static const genres = [
    'Action',
    'Comedy',
    'Drama',
    'Thriller',
    'Sci-Fi',
    'Animation',
    'Documentary',
    'Fantasy',
    'Horror',
    'Romance',
    'Mystery',
    'Crime',
    'Adventure',
    'Family'
  ];

  List<CatalogItemModel> get home => [
        for (final item in {
          'top': 'Popular now',
          'year': 'New releases',
          'imdbRating': 'Highly rated'
        }.entries)
          for (final type in ['movie', 'series'])
            CatalogItemModel(
                id: 'tmdb.standard.${item.key}', type: type, name: item.value),
      ];
  List<CatalogItemModel> get categories => [
        for (final genre in genres)
          for (final type in ['movie', 'series'])
            CatalogItemModel(
                id: 'tmdb.category.$genre', type: type, name: genre),
      ];

  Future<List<MetaModel>> fetch(CatalogItemModel row,
      {String? query, CancelToken? cancelToken}) async {
    final genre = row.id.startsWith('tmdb.category.') ? row.name : null;
    final kind =
        genre == null && query == null ? row.id.split('.').last : 'top';
    final result = await service.fetchCatalog(
        origin, CatalogItemModel(id: kind, type: row.type, name: row.name),
        genre: genre, search: query, cancelToken: cancelToken);
    return result.take(36).toList(growable: false);
  }
}
