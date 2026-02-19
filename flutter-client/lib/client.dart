import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'models.dart';

class PlaywrightEngineClient {
  final String baseUrl;
  final http.Client _httpClient;

  PlaywrightEngineClient(this.baseUrl, {http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  Future<Session> createSession({
    bool? headless,
    String? channel,
    Proxy? proxy,
    Map<String, dynamic>? contextOptions,
    PageOptions? page,
  }) async {
    final request = CreateSessionRequest(
      headless: headless,
      channel: channel,
      proxy: proxy,
      contextOptions: contextOptions,
      page: page,
    );
    final response = await _post('/sessions', request.toJson());
    return Session.fromJson(response);
  }

  Future<void> deleteSession(String sessionId) async {
    await _delete('/sessions/$sessionId');
  }

  Future<SessionInfo> getSession(String sessionId) async {
    final response = await _get('/sessions/$sessionId');
    return SessionInfo.fromJson(response);
  }

  Future<List<SessionInfo>> listSessions() async {
    final response = await _get('/sessions');
    return (response as List).map((e) => SessionInfo.fromJson(e)).toList();
  }

  Future<ActionResponse> navigate(
    String sessionId,
    String url, {
    int? timeoutMs,
  }) async {
    final request = NavigateRequest(url: url, timeoutMs: timeoutMs);
    final response = await _post(
      '/sessions/$sessionId/actions/navigate',
      request.toJson(),
    );
    return ActionResponse.fromJson(response);
  }

  Future<ActionResponse> click(
    String sessionId,
    String selector, {
    int? timeoutMs,
  }) async {
    final request = ClickRequest(selector: selector, timeoutMs: timeoutMs);
    final response = await _post(
      '/sessions/$sessionId/actions/click',
      request.toJson(),
    );
    return ActionResponse.fromJson(response);
  }

  Future<ActionResponse> fill(
    String sessionId,
    String selector,
    String value, {
    int? timeoutMs,
  }) async {
    final request = FillRequest(
      selector: selector,
      value: value,
      timeoutMs: timeoutMs,
    );
    final response = await _post(
      '/sessions/$sessionId/actions/fill',
      request.toJson(),
    );
    return ActionResponse.fromJson(response);
  }

  Future<ActionResponse> press(
    String sessionId,
    String selector,
    String key, {
    int? timeoutMs,
  }) async {
    final request = PressRequest(
      selector: selector,
      key: key,
      timeoutMs: timeoutMs,
    );
    final response = await _post(
      '/sessions/$sessionId/actions/press',
      request.toJson(),
    );
    return ActionResponse.fromJson(response);
  }

  Future<ActionResponse> waitForSelector(
    String sessionId,
    String selector, {
    int? timeoutMs,
  }) async {
    final request = WaitForSelectorRequest(
      selector: selector,
      timeoutMs: timeoutMs,
    );
    final response = await _post(
      '/sessions/$sessionId/actions/waitForSelector',
      request.toJson(),
    );
    return ActionResponse.fromJson(response);
  }

  Future<EvaluateResponse> evaluate(
    String sessionId,
    String expression, {
    dynamic arg,
    int? timeoutMs,
  }) async {
    final request = EvaluateRequest(
      expression: expression,
      arg: arg,
      timeoutMs: timeoutMs,
    );
    final response = await _post(
      '/sessions/$sessionId/actions/evaluate',
      request.toJson(),
    );
    return EvaluateResponse.fromJson(response);
  }

  Future<ScreenshotResponse> screenshot(
    String sessionId, {
    int? timeoutMs,
  }) async {
    final request = ScreenshotRequest(timeoutMs: timeoutMs);
    final response = await _post(
      '/sessions/$sessionId/actions/screenshot',
      request.toJson(),
    );
    return ScreenshotResponse.fromJson(response);
  }

  Future<ContentResponse> getContent(String sessionId) async {
    final response = await _get('/sessions/$sessionId/actions/content');
    return ContentResponse.fromJson(response);
  }

  Future<void> updateEventConfig(String sessionId, EventConfig config) async {
    await _put('/sessions/$sessionId/events/config', config.toJson());
  }

  Stream<EngineEvent> connectEvents(String sessionId) {
    final channel = WebSocketChannel.connect(
      Uri.parse('$baseUrl/ws?sessionId=$sessionId'),
    );
    return channel.stream.map((message) {
      final json = jsonDecode(message);
      return EngineEvent.fromJson(json);
    });
  }

  Future<dynamic> _get(String path) async {
    final response = await _httpClient.get(Uri.parse('$baseUrl$path'));
    return _handleResponse(response);
  }

  Future<dynamic> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  Future<dynamic> _put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _httpClient.put(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  Future<dynamic> _delete(String path) async {
    final response = await _httpClient.delete(Uri.parse('$baseUrl$path'));
    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final errorJson = jsonDecode(response.body);
      throw EngineApiException.fromJson(errorJson);
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
