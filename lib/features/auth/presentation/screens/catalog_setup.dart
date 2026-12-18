import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/api_constants.dart';

class CatalogSetup {
  static const _channel = MethodChannel('jflix/launcher');
  static final revision = ValueNotifier(0);
  static Future<void> restore() async {
    if (ApiConstants.buildKey.isNotEmpty) return;
    try {
      ApiConstants.tmdbApiKey =
          await _channel.invokeMethod<String>('readCatalogKey') ?? '';
    } on PlatformException {
      // e.g. a backup restored onto a device without the original keystore.
      ApiConstants.tmdbApiKey = '';
    } on MissingPluginException {
      ApiConstants.tmdbApiKey = '';
    }
  }

  static Future<void> change(String value) async {
    await _channel.invokeMethod<void>('setCatalogKey', {'value': value});
    ApiConstants.tmdbApiKey = value;
    revision.value++;
  }

  static Future<void> configure(BuildContext context) => showDialog<void>(
      context: context, builder: (context) => const _KeyDialog());
}

class _KeyDialog extends StatefulWidget {
  const _KeyDialog();
  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _field = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _field.text.trim();
    if (!RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(key)) {
      setState(() => _error = 'Enter a 32-character TMDB v3 API key.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final dio = Dio(BaseOptions(
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        followRedirects: false));
    try {
      await dio.get('${ApiConstants.tmdbBaseUrl}/configuration',
          queryParameters: {'api_key': key});
      if (mounted) await CatalogSetup.change(key);
    } on DioException catch (e) {
      if (mounted)
        setState(() => _error = e.response?.statusCode == 401
            ? 'TMDB rejected this key.'
            : 'Could not reach TMDB. Try again.');
    } on PlatformException {
      if (mounted)
        setState(
            () => _error = 'Could not save this key securely on this device.');
    } finally {
      dio.close(force: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Connect TMDB'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
                'Use your TMDB v3 API key to enable account sign-in, synced lists and personalized recommendations. JFlix encrypts the key on this device.'),
            const SizedBox(height: 16),
            TextField(
                controller: _field,
                enabled: !_busy,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                    labelText: 'API key',
                    errorMaxLines: 3,
                    errorText: _error,
                    border: const OutlineInputBorder())),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Checking…' : 'Continue')),
          ]);
}
