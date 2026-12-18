import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../addons/domain/models/addon_models.dart';
import '../../../addons/domain/models/stream_models.dart';
import '../../domain/models/player_models.dart';
import '../screens/player_screen.dart';

Uri? mediaUri(String input) {
  final uri = Uri.tryParse(input.trim());
  return uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

Future<void> openMediaLink(BuildContext context) async {
  final value = await showDialog<(Uri, Uri?)>(
      context: context, builder: (_) => const _LinkDialog());
  if (value == null || !context.mounted) return;
  final (media, captions) = value;
  // Private links often include signed tokens. Never put the URL in history.
  final id = 'link.${sha256.convert(utf8.encode(media.toString()))}';
  final saved = (await SharedPreferences.getInstance()).getInt(id) ?? 0;
  if (!context.mounted) return;
  final path = media.path.toLowerCase();
  final stream = ResolvedStream(
      id: id,
      architecture: AddonArchitecture.stremio,
      addonId: 'jflix.direct',
      addonName: 'Open link',
      providerName: media.host,
      title: media.host,
      url: media.toString(),
      transport: path.endsWith('.m3u8')
          ? StreamTransport.hls
          : path.endsWith('.mpd')
              ? StreamTransport.dash
              : StreamTransport.directHttp,
      subtitles: [
        if (captions != null)
          ResolvedSubtitle(
              url: captions.toString(),
              language: 'und',
              sourceName: 'Open link',
              label: 'Linked subtitles')
      ]);
  await Navigator.push(
      context,
      jFlixPlayerRoute(PlaybackLaunchArgs(
          query:
              StreamQuery(mediaType: 'movie', title: media.host, rawMetaId: id),
          initialStream: stream,
          initialPositionMs: saved)));
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();
  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _form = GlobalKey<FormState>();
  final _video = TextEditingController();
  final _captions = TextEditingController();
  @override
  void dispose() {
    _video.dispose();
    _captions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Open link'),
        scrollable: true,
        content: Form(
            key: _form,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text(
                  'Play an MP4, HLS or DASH link. You can add a separate subtitle file.'),
              for (final field in [_video, _captions])
                Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: TextFormField(
                      controller: field,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                          labelText: field == _video
                              ? 'Video URL'
                              : 'SRT or VTT URL (optional)',
                          border: const OutlineInputBorder(),
                          hintText: 'https://'),
                      validator: (v) =>
                          field == _captions && (v ?? '').trim().isEmpty ||
                                  mediaUri(v ?? '') != null
                              ? null
                              : 'Enter an HTTP or HTTPS link',
                    )),
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton.icon(
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play'),
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(context,
                      (mediaUri(_video.text)!, mediaUri(_captions.text)));
                }
              }),
        ],
      );
}
