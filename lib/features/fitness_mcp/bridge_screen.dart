import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'handlers.dart';

class FitnessBridgeScreen extends StatefulWidget {
  const FitnessBridgeScreen({super.key});

  @override
  State<FitnessBridgeScreen> createState() => _FitnessBridgeScreenState();
}

class _FitnessBridgeScreenState extends State<FitnessBridgeScreen> {
  final _url = TextEditingController(text: 'http://127.0.0.1:8741');
  final _token = TextEditingController();
  http.Client? _client;
  String _status = 'Disconnected';
  static const _reads = {
    'get_daily_nutrition',
    'get_weight_history',
    'get_weekly_progress',
  };

  @override
  void dispose() {
    _client?.close();
    _client = null;
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  void _stop(String message) {
    _client?.close();
    setState(() {
      _client = null;
      _status = message;
    });
  }

  Future<bool> _approve(String tool, Map<String, dynamic> args) async {
    final summary = switch (tool) {
      'log_meal' =>
        'Log ${args["name"]} · ${args["calories"]} kcal, ${args["proteinG"]} g protein',
      'create_workout_plan' => 'Save training plan · ${args["plan"]["n"]}',
      'update_exercise_targets' =>
        'Replace exercise targets · ${args["sets"].length} sets',
      _ => tool,
    };
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Allow this change?'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(summary),
                ExpansionTile(
                  title: const Text('Request details'),
                  children: [
                    Text(const JsonEncoder.withIndent('  ').convert(args)),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Reject'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Apply'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _connect() async {
    final uri = Uri.tryParse(_url.text.trim());
    final token = _token.text.trim();
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path != '' && uri.path != '/') ||
        !(uri.scheme == 'https' ||
            (uri.scheme == 'http' && uri.host == '127.0.0.1'))) {
      return _stop('Use an HTTPS origin or HTTP on 127.0.0.1.');
    }
    if (!RegExp(r'^[A-Za-z0-9_-]{32,256}$').hasMatch(token)) {
      return _stop('Enter a token of 32–256 letters, digits, _ or -.');
    }
    final client = http.Client();
    setState(() {
      _client = client;
      _status = 'Connecting…';
    });
    bool active() => mounted && _client == client;
    Future<http.Response> post(String path, Object body) async {
      final req = http.Request('POST', uri.resolve(path))
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode(body);
      return client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    }

    try {
      var first = true;
      while (active()) {
        final response = await post('/poll', {});
        if (!active()) return;
        if (response.statusCode == 204) {
          if (first) {
            setState(() => _status = 'Connected · Waiting for requests');
          }
          first = false;
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        if (response.statusCode != 200) {
          return _stop(
            'Connection refused (HTTP ${response.statusCode}). Check the token.',
          );
        }
        first = false;
        final job = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
        final tool = job['tool'] as String;
        final args = job['arguments'] as Map<String, dynamic>;
        final reply = <String, dynamic>{'id': job['id']};
        setState(() => _status = 'Requested · $tool');
        if (!_reads.contains(tool) && !await _approve(tool, args)) {
          reply['error'] = 'Declined on device';
        } else {
          if (!active() || !mounted) return;
          try {
            reply['result'] = await handleFitnessTool(context, tool, args);
          } on FormatException catch (e) {
            reply['error'] = e.message;
          } catch (_) {
            reply['error'] = 'Train Libre could not complete the request';
          }
        }
        if (!active()) return;
        final ack = await post('/result', reply);
        if (!active()) return;
        if (ack.statusCode != 200) {
          return _stop(
            'Result not acknowledged. Check your log before retrying.',
          );
        }
        setState(
          () => _status =
              '${reply.containsKey("error") ? "Not applied" : "Completed"} · $tool',
        );
      }
    } catch (_) {
      if (active()) {
        _stop(
          'Connection lost. Check the server and your log before retrying.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fitness MCP')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(_status, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          const Text(
            'While connected, your assistant can read weight, nutrition and workout progress. You review each change before it is saved. Leave this screen to disconnect.',
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _url,
            enabled: _client == null,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Server address',
              helperText: 'Use a trusted HTTPS server on a physical iPhone.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _token,
            enabled: _client == null,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Pairing token'),
            onSubmitted: (_) => _connect(),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _client == null ? _connect : () => _stop('Disconnected'),
            child: Text(_client == null ? 'Connect' : 'Disconnect'),
          ),
        ],
      ),
    ),
  );
}
