import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';

enum PixelTab { home, collections, myList, search, profile }

final activeTabProvider = StateProvider<PixelTab>((ref) => PixelTab.home);

class PixelBottomNav extends StatelessWidget {
  const PixelBottomNav(
      {super.key, required this.current, required this.onChanged});
  final PixelTab current;
  final ValueChanged<PixelTab> onChanged;
  static const _names = [
    'Home',
    'Collections',
    'My List',
    'Search',
    'My JFlix'
  ];
  static String labelOf(PixelTab tab) => _names[tab.index];
  static const _icons = [
    Icons.home_rounded,
    Icons.grid_view_rounded,
    Icons.bookmarks_rounded,
    Icons.search_rounded,
    Icons.account_circle_rounded
  ];
  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: const BoxDecoration(
          color: Color(0xff101017),
          border: Border(top: BorderSide(color: Colors.white10))),
      child: SafeArea(
          top: false,
          child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (final t in PixelTab.values)
                    Expanded(
                        child: Semantics(
                            selected: current == t,
                            button: true,
                            child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                    onTap: () {
                                      if (current != t)
                                        HapticFeedback.selectionClick();
                                      onChanged(t);
                                    },
                                    child: Column(children: [
                                      AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 220),
                                          curve: Curves.easeOut,
                                          height: 3,
                                          width: current == t ? 27 : 0,
                                          decoration: BoxDecoration(
                                              color: AppColors.accent,
                                              borderRadius:
                                                  BorderRadius.circular(3))),
                                      const SizedBox(height: 9),
                                      Icon(_icons[t.index],
                                          size: 23,
                                          color: t == current
                                              ? AppColors.accent
                                              : AppColors.textMuted),
                                      const SizedBox(height: 4),
                                      Flexible(
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 4),
                                              child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(labelOf(t),
                                                      style: TextStyle(
                                                          color: current == t
                                                              ? Colors.white
                                                              : AppColors
                                                                  .textMuted,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight
                                                              .w600))))),
                                      const SizedBox(height: 6),
                                    ]))))),
                ],
              ))));
}
