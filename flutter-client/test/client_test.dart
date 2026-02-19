import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'package:playwright_engine_client/client.dart';
import 'package:playwright_engine_client/models.dart';

void main() {
  group('PlaywrightEngineClient http methods', () {
    test('createSession posts to /sessions and parses Session', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), 'http://localhost:3000/sessions');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['headless'], true);
        expect(body['channel'], 'chrome');
        return http.Response(
          jsonEncode({
            'sessionId': 's1',
            'wsUrl': 'ws://localhost/ws?s1',
            'createdAt': '2024-01-01T00:00:00.000Z',
          }),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final session = await client.createSession(
        headless: true,
        channel: 'chrome',
      );

      expect(session.sessionId, 's1');
      expect(session.wsUrl, 'ws://localhost/ws?s1');
      client.dispose();
    });

    test('deleteSession sends DELETE to /sessions/{id}', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.toString(), 'http://localhost:3000/sessions/abc');
        return http.Response(jsonEncode({}), 204);
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      await client.deleteSession('abc');
      client.dispose();
    });

    test('getSession gets /sessions/{id} and parses SessionInfo', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), 'http://localhost:3000/sessions/abc');
        return http.Response(
          jsonEncode({
            'sessionId': 'abc',
            'createdAt': '2024-01-01T00:00:00.000Z',
            'lastActiveAt': '2024-01-01T00:01:00.000Z',
          }),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final session = await client.getSession('abc');
      expect(session.sessionId, 'abc');
      client.dispose();
    });

    test('listSessions gets /sessions and parses list', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), 'http://localhost:3000/sessions');
        return http.Response(
          jsonEncode([
            {
              'sessionId': 'a',
              'createdAt': '2024-01-01T00:00:00.000Z',
              'lastActiveAt': '2024-01-01T00:01:00.000Z',
            },
          ]),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final sessions = await client.listSessions();
      expect(sessions, hasLength(1));
      expect(sessions.first.sessionId, 'a');
      client.dispose();
    });

    test('navigate posts to /actions/navigate', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/navigate',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['url'], 'https://example.com');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c1'}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.navigate('abc', 'https://example.com');
      expect(response.ok, true);
      expect(response.commandId, 'c1');
      client.dispose();
    });

    test('click posts to /actions/click', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/click',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['selector'], '#btn');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c2'}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.click('abc', '#btn');
      expect(response.commandId, 'c2');
      client.dispose();
    });

    test('fill posts to /actions/fill', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/fill',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['selector'], '#name');
        expect(body['value'], 'Alice');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c3'}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.fill('abc', '#name', 'Alice');
      expect(response.commandId, 'c3');
      client.dispose();
    });

    test('press posts to /actions/press', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/press',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['selector'], '#input');
        expect(body['key'], 'Enter');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c4'}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.press('abc', '#input', 'Enter');
      expect(response.commandId, 'c4');
      client.dispose();
    });

    test('waitForSelector posts to /actions/waitForSelector', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/waitForSelector',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['selector'], '.ready');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c5'}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.waitForSelector('abc', '.ready');
      expect(response.commandId, 'c5');
      client.dispose();
    });

    test('evaluate posts to /actions/evaluate', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/evaluate',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['expression'], '1+1');
        return http.Response(
          jsonEncode({'ok': true, 'commandId': 'c6', 'result': 2}),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.evaluate('abc', '1+1');
      expect(response.result, 2);
      client.dispose();
    });

    test('screenshot posts to /actions/screenshot', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/screenshot',
        );
        return http.Response(
          jsonEncode({
            'ok': true,
            'commandId': 'c7',
            'mimeType': 'image/png',
            'dataBase64': 'AAA=',
          }),
          200,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.screenshot('abc');
      expect(response.mimeType, 'image/png');
      client.dispose();
    });

    test('getContent gets /actions/content', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/actions/content',
        );
        return http.Response(jsonEncode({'content': '<html/>'}), 200);
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      final response = await client.getContent('abc');
      expect(response.content, '<html/>');
      client.dispose();
    });

    test('updateEventConfig puts to /events/config', () async {
      final mock = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(
          request.url.toString(),
          'http://localhost:3000/sessions/abc/events/config',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['console'], true);
        return http.Response(jsonEncode({}), 200);
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      await client.updateEventConfig('abc', EventConfig(console: true));
      client.dispose();
    });

    test('throws EngineApiException on non-2xx', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 400,
            'errorCode': 'BAD_REQUEST',
            'detail': 'Invalid',
          }),
          400,
        );
      });

      final client = PlaywrightEngineClient(
        'http://localhost:3000',
        httpClient: mock,
      );

      expect(
        () async => client.listSessions(),
        throwsA(isA<EngineApiException>()),
      );
      client.dispose();
    });
  });

  group('PlaywrightEngineClient events', () {
    test('connectEvents maps websocket messages to EngineEvent', () async {
      final server = await HttpServer.bind('127.0.0.1', 0);
      server.transform(WebSocketTransformer()).listen((socket) {
        final payload = jsonEncode({
          'event': 'console',
          'sessionId': 's1',
          'ts': '2024-01-01T00:00:00.000Z',
          'data': {'type': 'log', 'text': 'hi'},
        });
        socket.add(payload);
        socket.close();
      });

      final client = PlaywrightEngineClient('ws://127.0.0.1:${server.port}');

      final event = await client.connectEvents('s1').first;
      expect(event, isA<ConsoleEvent>());
      await server.close();
      client.dispose();
    });
  });
}
