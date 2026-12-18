import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/responsive.dart';
import '../controllers/home_controller.dart';
import 'pixel_brand.dart';

class TopNav extends StatelessWidget {
  const TopNav(
      {super.key,
      required this.filter,
      required this.onFilter,
      required this.onOpenLink});
  final HomeFilter filter;
  final ValueChanged<HomeFilter> onFilter;
  final VoidCallback onOpenLink;

  static double heightFor(BuildContext context) {
    Responsive.init(context);
    return AppDimens.topNavHeight + MediaQuery.paddingOf(context).top;
  }

  static const _labels = {
    HomeFilter.home: 'All',
    HomeFilter.movies: 'Movies',
    HomeFilter.tvShows: 'TV shows',
    HomeFilter.anime: 'Anime',
    HomeFilter.categories: 'Genres',
  };
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: AppColors.background,
      child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Column(children: [
            SizedBox(
                height: 55,
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                    child: Row(children: [
                      const PixelMark(height: 30),
                      const Spacer(),
                      TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          onPressed: onOpenLink,
                          icon: const Icon(Icons.link_rounded, size: 21),
                          label: const Text('Open link')),
                    ]))),
            SizedBox(
                height: 43,
                child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: _labels.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, i) {
                      final key = _labels.keys.elementAt(i);
                      final active = key == filter;
                      return Semantics(
                          button: true,
                          selected: active,
                          child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onFilter(key);
                              },
                              child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  decoration: BoxDecoration(
                                      color: active
                                          ? Colors.white
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                          color: active
                                              ? Colors.white
                                              : Colors.white12)),
                                  child: Text(_labels[key]!,
                                      style: TextStyle(
                                          color: active
                                              ? AppColors.background
                                              : Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)))));
                    })),
          ])));
}
