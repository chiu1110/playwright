import 'package:test/test.dart';

import 'package:playwright_engine_client/models.dart';

void main() {
  group('Models fromJson/toJson', () {
    test('Session.fromJson parses fields', () {
      final session = Session.fromJson({
        'sessionId': 's1',
        'wsUrl': 'ws://localhost/ws',
        'createdAt': '2024-01-01T00:00:00.000Z',
      });

      expect(session.sessionId, 's1');
      expect(session.wsUrl, 'ws://localhost/ws');
    });

    test('SessionInfo.fromJson parses fields', () {
      final info = SessionInfo.fromJson({
        'sessionId': 's1',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'lastActiveAt': '2024-01-01T00:01:00.000Z',
      });

      expect(info.sessionId, 's1');
    });

    test('ActionResponse.fromJson keeps extra fields', () {
      final resp = ActionResponse.fromJson({
        'ok': true,
        'commandId': 'c1',
        'foo': 'bar',
      });

      expect(resp.ok, true);
      expect(resp.commandId, 'c1');
      expect(resp.extra?['foo'], 'bar');
    });

    test('ScreenshotResponse.fromJson parses fields', () {
      final resp = ScreenshotResponse.fromJson({
        'ok': true,
        'commandId': 'c1',
        'mimeType': 'image/png',
        'dataBase64': 'AAA=',
      });

      expect(resp.mimeType, 'image/png');
    });

    test('EvaluateResponse.fromJson parses fields', () {
      final resp = EvaluateResponse.fromJson({
        'ok': true,
        'commandId': 'c1',
        'result': 123,
      });

      expect(resp.result, 123);
    });

    test('ContentResponse.fromJson parses fields', () {
      final resp = ContentResponse.fromJson({'content': '<html/>'});
      expect(resp.content, '<html/>');
    });
  });

  group('EngineEvent factory', () {
    test('parses console event', () {
      final event = EngineEvent.fromJson({
        'event': 'console',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {'type': 'log', 'text': 'hello'},
      });

      expect(event, isA<ConsoleEvent>());
    });

    test('parses pageError event', () {
      final event = EngineEvent.fromJson({
        'event': 'pageError',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {'message': 'boom', 'stack': 'trace'},
      });

      expect(event, isA<ErrorEvent>());
    });

    test('parses request event', () {
      final event = EngineEvent.fromJson({
        'event': 'request',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {
          'url': 'https://example.com',
          'method': 'GET',
          'headers': {'a': 'b'},
        },
      });

      expect(event, isA<RequestEvent>());
    });

    test('parses response event', () {
      final event = EngineEvent.fromJson({
        'event': 'response',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {
          'url': 'https://example.com',
          'status': 200,
          'headers': {'a': 'b'},
        },
      });

      expect(event, isA<ResponseEvent>());
    });

    test('parses navigation event', () {
      final event = EngineEvent.fromJson({
        'event': 'navigation',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {'url': 'https://example.com'},
      });

      expect(event, isA<NavigationEvent>());
    });

    test('parses progress event', () {
      final event = EngineEvent.fromJson({
        'event': 'progress',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {
          'stage': 'start',
          'message': 'working',
          'commandId': 'c1',
        },
      });

      expect(event, isA<ProgressEvent>());
    });

    test('parses error event', () {
      final event = EngineEvent.fromJson({
        'event': 'error',
        'sessionId': 's1',
        'ts': '2024-01-01T00:00:00.000Z',
        'data': {
          'errorCode': 'E1',
          'message': 'fail',
          'commandId': 'c1',
        },
      });

      expect(event, isA<ApiErrorEvent>());
    });

    test('throws on unknown event', () {
      expect(
        () => EngineEvent.fromJson({
          'event': 'unknown',
          'sessionId': 's1',
          'ts': '2024-01-01T00:00:00.000Z',
          'data': {},
        }),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });

  group('Request models', () {
    test('CreateSessionRequest toJson omits nulls', () {
      final json = CreateSessionRequest(
        headless: true,
        channel: 'chrome',
        proxy: Proxy(server: 'http://proxy'),
        contextOptions: {'foo': 'bar'},
        page: PageOptions(url: 'https://example.com'),
      ).toJson();

      expect(json['headless'], true);
      expect(json['channel'], 'chrome');
      expect(json['proxy'], isA<Map<String, dynamic>>());
      expect(json['contextOptions'], isA<Map<String, dynamic>>());
      expect(json['page'], isA<Map<String, dynamic>>());
    });

    test('Proxy toJson includes optional fields', () {
      final json = Proxy(
        server: 'http://proxy',
        username: 'u',
        password: 'p',
      ).toJson();

      expect(json['server'], 'http://proxy');
      expect(json['username'], 'u');
      expect(json['password'], 'p');
    });

    test('PageOptions toJson includes url', () {
      final json = PageOptions(url: 'https://example.com').toJson();
      expect(json['url'], 'https://example.com');
    });

    test('NavigateRequest toJson includes url and timeout', () {
      final json = NavigateRequest(url: 'https://example.com', timeoutMs: 10)
          .toJson();
      expect(json['url'], 'https://example.com');
      expect(json['timeoutMs'], 10);
    });

    test('ClickRequest toJson includes selector', () {
      final json = ClickRequest(selector: '#a', timeoutMs: 10).toJson();
      expect(json['selector'], '#a');
      expect(json['timeoutMs'], 10);
    });

    test('FillRequest toJson includes selector and value', () {
      final json = FillRequest(
        selector: '#a',
        value: 'v',
        timeoutMs: 10,
      ).toJson();
      expect(json['selector'], '#a');
      expect(json['value'], 'v');
      expect(json['timeoutMs'], 10);
    });

    test('PressRequest toJson includes selector and key', () {
      final json = PressRequest(
        selector: '#a',
        key: 'Enter',
        timeoutMs: 10,
      ).toJson();
      expect(json['selector'], '#a');
      expect(json['key'], 'Enter');
      expect(json['timeoutMs'], 10);
    });

    test('WaitForSelectorRequest toJson includes selector', () {
      final json =
          WaitForSelectorRequest(selector: '.ready', timeoutMs: 10).toJson();
      expect(json['selector'], '.ready');
      expect(json['timeoutMs'], 10);
    });

    test('EvaluateRequest toJson includes expression and arg', () {
      final json =
          EvaluateRequest(expression: '1+1', arg: 1, timeoutMs: 10).toJson();
      expect(json['expression'], '1+1');
      expect(json['arg'], 1);
      expect(json['timeoutMs'], 10);
    });

    test('ScreenshotRequest toJson includes timeout', () {
      final json = ScreenshotRequest(timeoutMs: 10).toJson();
      expect(json['timeoutMs'], 10);
    });

    test('EventConfig toJson includes enabled flags', () {
      final json = EventConfig(
        console: true,
        pageError: false,
        request: true,
        response: true,
        navigation: false,
        progress: true,
        screenshotThumbnails: true,
      ).toJson();

      expect(json['console'], true);
      expect(json['pageError'], false);
      expect(json['request'], true);
      expect(json['response'], true);
      expect(json['navigation'], false);
      expect(json['progress'], true);
      expect(json['screenshotThumbnails'], true);
    });
  });

  test('EngineApiException toString formats message', () {
    final ex = EngineApiException(
      status: 400,
      errorCode: 'BAD',
      detail: 'Invalid',
    );

    expect(ex.toString(), 'EngineApiException: BAD - Invalid');
  });
}
