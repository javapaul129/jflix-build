import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/errors/user_error.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../addons/presentation/screens/addons_screen.dart';
import '../../../addons/presentation/widgets/addons_ui_kit.dart';
import '../../../preferences/domain/models/playback_preferences.dart';
import '../../domain/models/player_models.dart';
import '../../domain/models/ranked_stream.dart';
import '../controllers/player_controller.dart';
import '../controllers/stream_prefetch_controller.dart';
import 'player_icons.dart';
import 'caption_controls.dart';

TextStyle _inter({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? letterSpacing,
  double? height,
  List<FontFeature>? fontFeatures,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: fontSize?.sp,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: fontFeatures,
    );

abstract final class _ModalColors {
  static const sheetBg = Color(0xFF13161F);
  static const dragHandle = Color(0xFF363B47);
  static const closeBtn = Color(0xFF242A37);
  static const surfaceRow = Color(0xFF191D29);
  static const activeRow = Color(0x14FFFFFF);
  static const hairline = Color(0x14FFFFFF);
  static const columnDivider = Color(0x1FFFFFFF);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textMuted = Color(0xFFA1A1AA);
  static const textFaint = Color(0xFF71717A);
  static const live = Color(0xFF4ADE80);
  static const liveFill = Color(0x1A4ADE80);
  static const liveBorder = Color(0x334ADE80);
  static const caution = Color(0xFFFBBF24);
  static const cautionFill = Color(0x1AFBBF24);
  static const cautionBorder = Color(0x33FBBF24);
  static const stop = Color(0xFFFF4D6A);
  static const stopFill = Color(0x26FF3857);
  static const stopBorder = Color(0x66FF3857);
}

/// GPU-composited pulsing indicator dot used only while scanning is active
/// (unmounted when idle so it uses 0% CPU during normal playback).
class ModalScanPulseDot extends StatefulWidget {
  const ModalScanPulseDot({
    super.key,
    this.color = _ModalColors.live,
    this.size = 7,
  });

  final Color color;
  final double size;

  @override
  State<ModalScanPulseDot> createState() => _ModalScanPulseDotState();
}

class _ModalScanPulseDotState extends State<ModalScanPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat(reverse: true);
    final curved = CurvedAnimation(parent: _anim, curve: Curves.easeInOut);
    _scale = Tween<double>(begin: 0.78, end: 1.18).animate(curved);
    _opacity = Tween<double>(begin: 0.45, end: 1.0).animate(curved);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.55),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

Future<T?> _showLandscapePlayerSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext) builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      useSafeArea: true,
      builder: builder,
    );

class _PlayerModalFrame extends StatelessWidget {
  const _PlayerModalFrame({
    required this.width,
    required this.maxHeight,
    required this.header,
    required this.child,
  });

  final double width;
  final double maxHeight;
  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: _ModalColors.sheetBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          border: Border.all(color: _ModalColors.hairline),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88000000),
              blurRadius: 32,
              offset: Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 10.h),
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: _ModalColors.dragHandle,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              header,
              const Divider(height: 1, color: _ModalColors.hairline),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloseModalButton extends StatelessWidget {
  const _CloseModalButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 32.r,
          height: 32.r,
          decoration: const BoxDecoration(
            color: _ModalColors.closeBtn,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: PlayerSvgIcon(PlayerIcons.modalClose, size: 15.r),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Audio & Subtitles Two-Column Modal (Figma 50:179 — Corrected Ratio & Divider)
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showPlayerAudioSubtitlesModal(
  BuildContext context, {
  required PlayerSessionController controller,
}) =>
    _showLandscapePlayerSheet<void>(
      context,
      builder: (_) => _PlayerAudioSubtitlesSheet(controller: controller),
    );

class _PlayerAudioSubtitlesSheet extends StatelessWidget {
  const _PlayerAudioSubtitlesSheet({required this.controller});

  final PlayerSessionController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final modalWidth =
        (size.width * 0.72).clamp(340.0, 640.0).clamp(0.0, size.width - 24);
    final maxH = (size.height * 0.80).clamp(240.0, 440.0);
    final bodyHeight = (maxH - 68).clamp(160.0, 360.0);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final st = controller.state;
        final primaryLang =
            normalizeLanguageCode(controller.currentPrefs.primaryLanguage) ??
                'en';
        return _PlayerModalFrame(
          width: modalWidth,
          maxHeight: maxH,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Audio & Subtitles',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _ModalColors.textPrimary,
                      letterSpacing: -0.35,
                    ),
                  ),
                ),
                IconButton(
                    tooltip: 'Subtitle appearance',
                    icon: const Icon(Icons.format_size_rounded),
                    onPressed: () => showCaptionEditor(context)),
                _CloseModalButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          child: SizedBox(
            height: bodyHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left column: Audio Tracks
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ColumnHeader(
                        icon: Icons.volume_up_rounded,
                        title: 'Audio',
                        count: st.audioOptions.length,
                      ),
                      Expanded(
                        child: st.audioOptions.isEmpty
                            ? _EmptyTrackHint(
                                text: st.isInitializing
                                    ? 'Detecting audio tracks...'
                                    : 'Default stream audio',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  12,
                                  14,
                                ),
                                itemCount: st.audioOptions.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 4),
                                itemBuilder: (context, idx) {
                                  final opt = st.audioOptions[idx];
                                  final selected = opt.id == st.selectedAudioId;
                                  final isPreferred =
                                      opt.normalizedLang == primaryLang;
                                  return _TrackOptionRow(
                                    title: opt.displayLabel,
                                    detail: opt.codecDetail,
                                    selected: selected,
                                    preferredBadge: isPreferred,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      controller.selectAudioTrack(opt);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),

                // Crisp vertical column separator between Audio & Subtitles
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  indent: 8,
                  endIndent: 12,
                  color: _ModalColors.columnDivider,
                ),

                // Right column: Subtitles (Off + Embedded + Addon Subtitles)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ColumnHeader(
                        icon: Icons.closed_caption_rounded,
                        title: 'Subtitles',
                        count: (st.subtitleOptions.length - 1).clamp(0, 999),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                          itemCount: st.subtitleOptions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 4),
                          itemBuilder: (context, idx) {
                            final opt = st.subtitleOptions[idx];
                            final selected = opt.id == st.selectedSubtitleId;
                            final isPreferred = !opt.isOff &&
                                opt.normalizedLang == primaryLang;
                            return _TrackOptionRow(
                              title: opt.displayLabel,
                              detail: opt.detail,
                              selected: selected,
                              preferredBadge: isPreferred,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                controller.selectSubtitleOption(opt);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ColumnHeader extends StatelessWidget {
  const _ColumnHeader({
    required this.icon,
    required this.title,
    required this.count,
  });

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 14, 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: _ModalColors.textMuted),
          const SizedBox(width: 6),
          Text(
            title,
            style: _inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _ModalColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _ModalColors.surfaceRow,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _ModalColors.hairline),
              ),
              child: Text(
                '$count',
                style: _inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: _ModalColors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackOptionRow extends StatelessWidget {
  const _TrackOptionRow({
    required this.title,
    this.detail,
    required this.selected,
    this.preferredBadge = false,
    required this.onTap,
  });

  final String title;
  final String? detail;
  final bool selected;
  final bool preferredBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _ModalColors.activeRow : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? const Color(0x28FFFFFF) : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (preferredBadge) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _ModalColors.live,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _inter(
                              fontSize: 14,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? _ModalColors.textPrimary
                                  : const Color(0xFFD4D4D8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (detail != null && detail!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(
                          fontSize: 11,
                          color: _ModalColors.textFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                const PlayerSvgIcon(PlayerIcons.activeCheck, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyTrackHint extends StatelessWidget {
  const _EmptyTrackHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: _inter(
            fontSize: 12.5,
            color: _ModalColors.textFaint,
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Links / Sources Switcher Modal (Matches Figma #13161F Design System)
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showPlayerLinksModal(
  BuildContext context, {
  required PlayerSessionController controller,
}) async {
  controller.onLinksModalOpened();
  try {
    await _showLandscapePlayerSheet<void>(
      context,
      builder: (_) => _PlayerLinksSheet(controller: controller),
    );
  } finally {
    controller.onLinksModalClosed();
  }
}

class _PlayerLinksSheet extends StatelessWidget {
  const _PlayerLinksSheet({required this.controller});

  final PlayerSessionController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final modalWidth =
        (size.width * 0.74).clamp(320.0, 680.0).clamp(0.0, size.width - 24);
    final maxH = (size.height * 0.82).clamp(260.0, 500.0);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final st = controller.state;
        final activeKey = st.activeStream?.dedupKey;
        final directStreams = st.rankedStreams
            .where((r) => r.stream.canPlayInternally)
            .toList(growable: false);
        final otherStreams = st.rankedStreams
            .where((r) => !r.stream.canPlayInternally)
            .toList(growable: false);

        return _PlayerModalFrame(
          width: modalWidth,
          maxHeight: maxH,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.hub_rounded,
                  size: 18,
                  color: _ModalColors.textPrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Sources',
                  style: _inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _ModalColors.textPrimary,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _ModalColors.surfaceRow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _ModalColors.hairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (st.isResolvingLinks) ...[
                        const ModalScanPulseDot(size: 6.5),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        '${st.rankedStreams.length}/${StreamPrefetchController.maxRankedStreams}',
                        style: _inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _ModalColors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: st.isResolvingLinks
                      ? Material(
                          key: const ValueKey('stop_scan_btn'),
                          color: _ModalColors.stopFill,
                          borderRadius: BorderRadius.circular(999),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              controller.stopScanning();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _ModalColors.stopBorder,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.stop_rounded,
                                    size: 13,
                                    color: _ModalColors.stop,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Stop Scanning',
                                    style: _inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _ModalColors.stop,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : st.hasMoreSources
                          ? Material(
                              key: const ValueKey('scan_more_btn'),
                              color: _ModalColors.surfaceRow,
                              borderRadius: BorderRadius.circular(999),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.loadMoreSources();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: _ModalColors.hairline,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.radar_rounded,
                                        size: 12.5,
                                        color: _ModalColors.textPrimary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Scan More',
                                        style: _inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _ModalColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('scan_idle_empty'),
                            ),
                ),
                const Spacer(),
                _CloseModalButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          child: st.rankedStreams.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: st.isResolvingLinks
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Finding playable streams...',
                              textAlign: TextAlign.center,
                              style: _inter(
                                fontSize: 13,
                                color: _ModalColors.textMuted,
                              ),
                            ),
                          ],
                        )
                      : (!st.hasAnyStreamAddon
                          ? AppStatusCard.noAddons(
                              compact: true,
                              onInstallAddons: () {
                                final nav = Navigator.of(context);
                                nav.pop();
                                nav.pushReplacement<void, void>(
                                  addonsRoute<void>(const AddonsScreen()),
                                );
                              },
                            )
                          : AppStatusCard.fromError(
                              UserError.noStreams(),
                              compact: true,
                              onAction: () {
                                Navigator.of(context).pop();
                                controller.retryCurrentOrNext();
                              },
                            )),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                  cacheExtent: 300,
                  addAutomaticKeepAlives: false,
                  addSemanticIndexes: false,
                  itemCount: directStreams.length +
                      (otherStreams.isNotEmpty ? 1 + otherStreams.length : 0),
                  itemBuilder: (context, index) {
                    if (index < directStreams.length) {
                      final item = directStreams[index];
                      return Padding(
                        padding: EdgeInsets.only(top: index == 0 ? 0 : 8),
                        child: RepaintBoundary(
                          child: _RankedStreamTile(
                            key: ValueKey(item.dedupKey),
                            ranked: item,
                            isActive: item.dedupKey == activeKey,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).pop();
                              if (item.dedupKey != activeKey) {
                                controller.switchStream(item);
                              }
                            },
                          ),
                        ),
                      );
                    }
                    final otherOffset = index - directStreams.length;
                    if (otherOffset == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                        child: Text(
                          'EXTERNAL / TORRENT (${otherStreams.length})',
                          style: _inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: _ModalColors.textFaint,
                          ),
                        ),
                      );
                    }
                    final ext = otherStreams[otherOffset - 1];
                    return Padding(
                      padding: EdgeInsets.only(top: otherOffset == 1 ? 0 : 8),
                      child: RepaintBoundary(
                        child: _RankedStreamTile(
                          key: ValueKey('ext_${ext.dedupKey}'),
                          ranked: ext,
                          isActive: false,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.of(context).pop();
                            if (ext.stream.canPlayInternally) {
                              controller.switchStream(ext);
                            } else {
                              controller.openExternalStream(ext.stream);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _RankedStreamTile extends StatelessWidget {
  const _RankedStreamTile({
    super.key,
    required this.ranked,
    required this.isActive,
    required this.onTap,
  });

  final RankedStream ranked;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = ranked.stream;
    final isExternalOnly = !s.canPlayInternally;
    final isDead = ranked.probe != null && !ranked.probe!.isAlive;
    final speed = ranked.speedLabel;
    final langLabel = ranked.languageSummaryLabel;

    return Opacity(
      opacity: isDead ? 0.52 : 1.0,
      child: Material(
        color: isActive ? _ModalColors.activeRow : _ModalColors.surfaceRow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    isActive ? const Color(0x4DFFFFFF) : _ModalColors.hairline,
              ),
            ),
            child: Row(
              children: [
                // Resolution / Transport Pill
                Container(
                  constraints: const BoxConstraints(minWidth: 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ranked.meta.resolutionHeight >= 2160
                        ? _ModalColors.cautionFill
                        : (isActive
                            ? _ModalColors.liveFill
                            : const Color(0xFF0E1118)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: ranked.meta.resolutionHeight >= 2160
                          ? _ModalColors.cautionBorder
                          : (isActive
                              ? _ModalColors.liveBorder
                              : _ModalColors.hairline),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ranked.resolutionBadge,
                        style: _inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: ranked.meta.resolutionHeight >= 2160
                              ? _ModalColors.caution
                              : (isActive
                                  ? _ModalColors.live
                                  : _ModalColors.textPrimary),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        s.transport.badgeLabel,
                        style: _inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: _ModalColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Stream title + provider + codec/language/speed pills
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${s.providerName} · ${s.addonName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _ModalColors.textPrimary,
                              ),
                            ),
                          ),
                          if (speed != null)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _ModalColors.liveFill,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _ModalColors.liveBorder,
                                ),
                              ),
                              child: Text(
                                speed,
                                style: _inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _ModalColors.live,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            )
                          else if (isDead)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x28FF4D58),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Offline',
                                style: _inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFFFF8F95),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(
                          fontSize: 11.5,
                          color: _ModalColors.textMuted,
                        ),
                      ),
                      if (langLabel != null ||
                          ranked.codecSummaryBadges.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            if (ranked.isPinnedPreferred1080p)
                              const _TinySourceChip(
                                'PINNED',
                                highlight: true,
                              ),
                            if (langLabel != null)
                              _TinySourceChip(
                                langLabel,
                                highlight: ranked.languageMatchTier ==
                                        LanguageMatchTier.primaryDirect ||
                                    ranked.languageMatchTier ==
                                        LanguageMatchTier.primaryMultiAudio,
                              ),
                            for (final chip in ranked.codecSummaryBadges)
                              _TinySourceChip(chip),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                if (isActive)
                  const PlayerSvgIcon(PlayerIcons.activeCheck, size: 20)
                else if (isExternalOnly)
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: _ModalColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TinySourceChip extends StatelessWidget {
  const _TinySourceChip(this.label, {this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlight ? _ModalColors.liveFill : const Color(0xFF222736),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: highlight ? _ModalColors.liveBorder : _ModalColors.hairline,
        ),
      ),
      child: Text(
        label,
        style: _inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: highlight ? _ModalColors.live : _ModalColors.textMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Playback Speed & Settings Modals
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showPlayerSpeedModal(
  BuildContext context, {
  required PlayerSessionController controller,
}) =>
    _showLandscapePlayerSheet<void>(
      context,
      builder: (_) => _PlayerSpeedSheet(controller: controller),
    );

class _PlayerSpeedSheet extends StatelessWidget {
  const _PlayerSpeedSheet({required this.controller});
  final PlayerSessionController controller;

  static const _rates = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final modalWidth = (size.width * 0.44).clamp(280.0, 400.0);
    final maxH = (size.height * 0.76).clamp(220.0, 420.0);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final cur = controller.state.playbackSpeed;
        return _PlayerModalFrame(
          width: modalWidth,
          maxHeight: maxH,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Playback Speed',
                    style: _inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _ModalColors.textPrimary,
                    ),
                  ),
                ),
                _CloseModalButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            shrinkWrap: true,
            itemCount: _rates.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, i) {
              final r = _rates[i];
              final label = r == 1.0 ? '1x · Normal' : '${r}x';
              final selected = (cur - r).abs() < 0.01;
              return _TrackOptionRow(
                title: label,
                selected: selected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.setSpeed(r);
                  Navigator.of(context).pop();
                },
              );
            },
          ),
        );
      },
    );
  }
}

Future<void> showPlayerSettingsModal(
  BuildContext context, {
  required PlayerSessionController controller,
  required PlaybackPreferences initialPrefs,
  required VoidCallback onOpenLanguagePicker,
}) =>
    _showLandscapePlayerSheet<void>(
      context,
      builder: (_) => _PlayerSettingsSheet(
        controller: controller,
        initialPrefs: initialPrefs,
        onOpenLanguagePicker: onOpenLanguagePicker,
      ),
    );

class _PlayerSettingsSheet extends StatefulWidget {
  const _PlayerSettingsSheet({
    required this.controller,
    required this.initialPrefs,
    required this.onOpenLanguagePicker,
  });

  final PlayerSessionController controller;
  final PlaybackPreferences initialPrefs;
  final VoidCallback onOpenLanguagePicker;

  @override
  State<_PlayerSettingsSheet> createState() => _PlayerSettingsSheetState();
}

class _PlayerSettingsSheetState extends State<_PlayerSettingsSheet> {
  late bool _autoPlayNext;
  late bool _autoSkipIntroRecap;
  late bool _autoSkipOutro;
  late bool _hwDecode;

  @override
  void initState() {
    super.initState();
    _autoPlayNext = widget.initialPrefs.autoPlayNextEpisode;
    _autoSkipIntroRecap = widget.initialPrefs.autoSkipIntroRecap;
    _autoSkipOutro = widget.initialPrefs.autoSkipOutro;
    _hwDecode = widget.initialPrefs.hardwareDecoding;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final modalWidth =
        (size.width * 0.56).clamp(300.0, 500.0).clamp(0.0, size.width - 24);
    final maxH = (size.height * 0.80).clamp(240.0, 440.0);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final st = widget.controller.state;
        return _PlayerModalFrame(
          width: modalWidth,
          maxHeight: maxH,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Player Settings',
                    style: _inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _ModalColors.textPrimary,
                    ),
                  ),
                ),
                _CloseModalButton(onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            shrinkWrap: true,
            children: [
              Row(
                children: [
                  Text(
                    'SCREEN RESOLUTION & ASPECT',
                    style: _inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: _ModalColors.textFaint,
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: _ModalColors.surfaceRow,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.controller.resetVideoResolutionToDefault();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: st.fitMode ==
                                    PlayerSessionController.defaultFitMode
                                ? _ModalColors.hairline
                                : const Color(0x55FFFFFF),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restart_alt_rounded,
                              size: 13,
                              color: st.fitMode ==
                                      PlayerSessionController.defaultFitMode
                                  ? _ModalColors.textMuted
                                  : _ModalColors.textPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Reset to Default',
                              style: _inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: st.fitMode ==
                                        PlayerSessionController.defaultFitMode
                                    ? _ModalColors.textMuted
                                    : _ModalColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < VideoFitMode.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.controller.setFitMode(VideoFitMode.values[i]);
                        },
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: st.fitMode == VideoFitMode.values[i]
                                ? Colors.white
                                : _ModalColors.surfaceRow,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _ModalColors.hairline),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            VideoFitMode.values[i].label,
                            style: _inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: st.fitMode == VideoFitMode.values[i]
                                  ? Colors.black
                                  : _ModalColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _VolumeBoosterSection(
                boostPercent: st.volumeBoostPercent,
                onChanged: (v) =>
                    widget.controller.setVolumeBoost(v, persist: false),
                onChangeEnd: (v) =>
                    widget.controller.setVolumeBoost(v, persist: true),
                onPresetSelected: (v) {
                  HapticFeedback.selectionClick();
                  widget.controller.setVolumeBoost(v, persist: true);
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.subtitles_rounded),
                  title: const Text('Subtitle appearance'),
                  subtitle: const Text('Size, position, color & opacity'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showCaptionEditor(context)),
              const SizedBox(height: 12),
              const SeekIntervalPicker(),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Auto-play next episode',
                  style: _inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ModalColors.textPrimary,
                  ),
                ),
                value: _autoPlayNext,
                activeThumbColor: Colors.white,
                onChanged: (v) {
                  setState(() => _autoPlayNext = v);
                  widget.controller.setAutoPlayNext(v);
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Auto-skip intro & recap',
                  style: _inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ModalColors.textPrimary,
                  ),
                ),
                value: _autoSkipIntroRecap,
                activeThumbColor: Colors.white,
                onChanged: (v) {
                  setState(() => _autoSkipIntroRecap = v);
                  widget.controller.setAutoSkipIntroRecap(v);
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Auto-skip outro',
                  style: _inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ModalColors.textPrimary,
                  ),
                ),
                value: _autoSkipOutro,
                activeThumbColor: Colors.white,
                onChanged: (v) {
                  setState(() => _autoSkipOutro = v);
                  widget.controller.setAutoSkipOutro(v);
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Hardware decoding',
                  style: _inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ModalColors.textPrimary,
                  ),
                ),
                value: _hwDecode,
                activeThumbColor: Colors.white,
                onChanged: (v) {
                  setState(() => _hwDecode = v);
                  widget.controller.setHardwareDecoding(v);
                },
              ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onOpenLanguagePicker();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: _ModalColors.hairline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.translate_rounded, size: 16),
                label: Text(
                  'Change Watch Languages',
                  style: _inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VolumeBoosterSection extends StatelessWidget {
  const _VolumeBoosterSection({
    required this.boostPercent,
    required this.onChanged,
    required this.onChangeEnd,
    required this.onPresetSelected,
  });

  final int boostPercent;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;
  final ValueChanged<int> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final isBoosted = boostPercent > 100;
    final db = ((boostPercent - 100) * 0.06).toStringAsFixed(1);
    final accent = boostPercent > 200 ? _ModalColors.caution : _ModalColors.live;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _ModalColors.surfaceRow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBoosted
              ? accent.withValues(alpha: 0.35)
              : _ModalColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isBoosted ? Icons.volume_up_rounded : Icons.volume_down_rounded,
                size: 16,
                color: isBoosted ? accent : _ModalColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'VOLUME BOOSTER',
                style: _inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: _ModalColors.textFaint,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isBoosted
                      ? accent.withValues(alpha: 0.14)
                      : const Color(0xFF0E1118),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isBoosted
                        ? accent.withValues(alpha: 0.38)
                        : _ModalColors.hairline,
                  ),
                ),
                child: Text(
                  isBoosted ? '$boostPercent% (+$db dB)' : 'Off · 100%',
                  style: _inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isBoosted ? accent : _ModalColors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: isBoosted ? accent : Colors.white,
              inactiveTrackColor: const Color(0x26FFFFFF),
              thumbColor: Colors.white,
              overlayColor: (isBoosted ? accent : Colors.white)
                  .withValues(alpha: 0.16),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              min: PlaybackPreferences.minVolumeBoostPercent.toDouble(),
              max: PlaybackPreferences.maxVolumeBoostPercent.toDouble(),
              divisions: 20,
              value: boostPercent.toDouble(),
              label: '$boostPercent%',
              onChanged: (v) => onChanged(v.round()),
              onChangeEnd: (v) => onChangeEnd(v.round()),
            ),
          ),
          Row(
            children: [
              for (var i = 0;
                  i < PlaybackPreferences.volumeBoostPresets.length;
                  i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onPresetSelected(
                      PlaybackPreferences.volumeBoostPresets[i],
                    ),
                    child: Container(
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: boostPercent ==
                                PlaybackPreferences.volumeBoostPresets[i]
                            ? Colors.white
                            : const Color(0xFF0E1118),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: _ModalColors.hairline),
                      ),
                      child: Text(
                        '${PlaybackPreferences.volumeBoostPresets[i]}%',
                        style: _inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: boostPercent ==
                                  PlaybackPreferences.volumeBoostPresets[i]
                              ? Colors.black
                              : _ModalColors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (isBoosted) ...[
            const SizedBox(height: 6),
            Text(
              boostPercent > 200
                  ? 'High boost · peak limiter active to reduce distortion.'
                  : 'Real libmpv software boost with peak limiter.',
              style: _inter(
                fontSize: 10,
                color: _ModalColors.textFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
