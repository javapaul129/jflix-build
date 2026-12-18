import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../details/presentation/screens/detail_screen.dart';
import '../../../home/data/repositories/cinemeta_catalog.dart';
import '../../../home/presentation/controllers/home_controller.dart';
import '../../../home/presentation/widgets/catalog_shelf.dart';
import '../../../player/presentation/widgets/open_link.dart';

/// Genre collections reuse home shelves, including their cache and retry path.
class GenreCollections extends ConsumerStatefulWidget {
  const GenreCollections({super.key});
  @override
  ConsumerState<GenreCollections> createState() => _GenreCollectionsState();
}

class _GenreCollectionsState extends ConsumerState<GenreCollections> {
  String _genre = 'Action';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeControllerProvider);
    final controller = ref.read(homeControllerProvider.notifier);
    final rows = state is HomeReady
        ? state.catalogs
            .where((row) =>
                row.id.startsWith('tmdb.category.') && row.name == _genre)
            .toList()
        : null;
    return SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
              child: Row(children: [
                Expanded(child: Text('Collections', style: AppText.pageTitle)),
                IconButton(
                    tooltip: 'Open link',
                    icon: const Icon(Icons.link_rounded),
                    onPressed: () => openMediaLink(context)),
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Wrap(spacing: 7, runSpacing: 3, children: [
                for (final genre in CinemetaCatalog.genres)
                  ChoiceChip(
                      selected: genre == _genre,
                      showCheckmark: false,
                      label: Text(genre),
                      selectedColor: const Color(0xffbc1d40),
                      onSelected: (_) => setState(() => _genre = genre))
              ])),
          if (state is HomeError)
            Center(
                child: TextButton(
                    onPressed: controller.refresh,
                    child: const Text('Retry collections')))
          else if (rows == null)
            const Center(child: CircularProgressIndicator())
          else
            for (final row in rows)
              CatalogShelf(
                  key: ValueKey(row.key),
                  catalog: row,
                  onVisible: () =>
                      controller.ensureShelf(row.key, fallbackCatalog: row),
                  onRetry: () => controller.retryShelf(row.key),
                  onTapMeta: (meta) => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => DetailScreen(meta: meta)))),
        ]));
  }
}
