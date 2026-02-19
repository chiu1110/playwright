@Tags(['integration'])
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'package:playwright_engine_client/client.dart';
import 'package:playwright_engine_client/models.dart';

const _baseHttp = 'http://127.0.0.1:8787';
const _baseWs = 'ws://127.0.0.1:8787';

void main() {
  Process? serverProcess;
  var startedProcess = false;

  setUpAll(() async {
    final healthy = await _waitForHealth(Duration(seconds: 1));
    if (!healthy) {
      serverProcess = await Process.start(
        'node',
        ['server.js'],
        workingDirectory: '../nodejs-engine',
        runInShell: true,
      );
      startedProcess = true;
      final ok = await _waitForHealth(Duration(seconds: 20));
      if (!ok) {
        final stderr =
            await serverProcess!.stderr.transform(utf8.decoder).join();
        throw StateError('Server failed to start. stderr: $stderr');
      }
    }
  });

  tearDownAll(() async {
    if (startedProcess && serverProcess != null) {
      serverProcess!.kill(ProcessSignal.sigint);
      await serverProcess!.exitCode.timeout(const Duration(seconds: 10));
    }
  });

  group('Real service integration', () {
    test('full flow: create session, navigate, actions, and delete', () async {
      final client = PlaywrightEngineClient(_baseHttp);
      String? sessionId;
      try {
        final session = await client.createSession(headless: false);
        sessionId = session.sessionId;
        expect(session.sessionId, isNotEmpty);

        final html = Uri.encodeComponent('''
        <html>
          <body>
            <input id="name" />
            <button id="btn" onclick="document.body.setAttribute('data-clicked','1')">Go</button>
            <div id="ready">ready</div>
          </body>
        </html>
      ''');
        await client.navigate(
          session.sessionId,
          'data:text/html,$html',
        );

        await client.fill(session.sessionId, '#name', 'Alice');
        await client.press(session.sessionId, '#name', 'Enter');
        await client.click(session.sessionId, '#btn');
        await client.waitForSelector(session.sessionId, '#ready');

        final evalResp = await client.evaluate(
          session.sessionId,
          'document.querySelector("#name").value',
        );
        expect(evalResp.result, 'Alice');

        final shot = await client.screenshot(session.sessionId);
        expect(shot.mimeType, 'image/png');
        expect(shot.dataBase64, isNotEmpty);

        await client.updateEventConfig(
          session.sessionId,
          EventConfig(console: true, navigation: true, progress: true),
        );

        final info = await client.getSession(session.sessionId);
        expect(info.sessionId, session.sessionId);

        final sessions = await client.listSessions();
        expect(
          sessions.any((s) => s.sessionId == session.sessionId),
          true,
        );
      } finally {
        if (sessionId != null) {
          await client.deleteSession(sessionId);
        }
        client.dispose();
      }
    }, timeout: Timeout(Duration(minutes: 2)));

    test('connectEvents receives console event', () async {
      final client = PlaywrightEngineClient(_baseHttp);
      final eventClient = PlaywrightEngineClient(_baseWs);
      String? sessionId;
      try {
        final session = await client.createSession(headless: true);
        sessionId = session.sessionId;

        final stream = eventClient.connectEvents(session.sessionId);

        await client.evaluate(session.sessionId, 'console.log("hi")');

        final event = await stream
            .firstWhere((e) => e is ConsoleEvent)
            .timeout(const Duration(seconds: 5));
        expect(event, isA<ConsoleEvent>());
      } finally {
        if (sessionId != null) {
          await client.deleteSession(sessionId);
        }
        client.dispose();
        eventClient.dispose();
      }
    }, timeout: Timeout(Duration(minutes: 2)));

    test('getSession for missing id returns error', () async {
      final client = PlaywrightEngineClient(_baseHttp);
      expect(
        () => client.getSession('missing-session'),
        throwsA(isA<EngineApiException>()),
      );
      client.dispose();
    });

    test('search for programming (local page)', () async {
      final client = PlaywrightEngineClient(_baseHttp);
      String? sessionId;
      try {
        final session = await client.createSession(headless: true);
        sessionId = session.sessionId;

        final html = Uri.encodeComponent('''
<!doctype html>
<html>
  <body>
    <form id="form">
      <input id="q" name="q" />
      <button id="submit" type="submit">Search</button>
    </form>
    <div id="search" hidden>
      <div class="result">programming languages</div>
      <div class="result">programming tutorials</div>
    </div>
    <script>
      const form = document.getElementById('form');
      form.addEventListener('submit', (e) => {
        e.preventDefault();
        document.getElementById('search').hidden = false;
      });
    </script>
  </body>
</html>
''');

        await client.navigate(session.sessionId, 'data:text/html,$html');
        await client.waitForSelector(session.sessionId, '#q', timeoutMs: 10000);
        await client.fill(session.sessionId, '#q', 'programming');
        await client.press(session.sessionId, '#q', 'Enter');
        await client.waitForSelector(
          session.sessionId,
          '#search .result',
          timeoutMs: 10000,
        );
      } finally {
        if (sessionId != null) {
          await client.deleteSession(sessionId);
        }
        client.dispose();
      }
    }, timeout: Timeout(Duration(minutes: 3)));
  });
}

Future<bool> _waitForHealth(Duration timeout) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    try {
      final request = await HttpClient().getUrl(Uri.parse('$_baseHttp/health'));
      final response = await request.close();
      if (response.statusCode == 200) {
        return true;
      }
    } catch (_) {
      // ignore until timeout
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  return false;
}
