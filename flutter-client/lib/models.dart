import 'dart:convert';

class Session {
  final String sessionId;
  final String wsUrl;
  final DateTime createdAt;

  Session({
    required this.sessionId,
    required this.wsUrl,
    required this.createdAt,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      sessionId: json['sessionId'],
      wsUrl: json['wsUrl'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class SessionInfo {
  final String sessionId;
  final DateTime createdAt;
  final DateTime lastActiveAt;

  SessionInfo({
    required this.sessionId,
    required this.createdAt,
    required this.lastActiveAt,
  });

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    return SessionInfo(
      sessionId: json['sessionId'],
      createdAt: DateTime.parse(json['createdAt']),
      lastActiveAt: DateTime.parse(json['lastActiveAt']),
    );
  }
}

class ActionResponse {
  final bool ok;
  final String commandId;
  final Map<String, dynamic>? extra;

  ActionResponse({required this.ok, required this.commandId, this.extra});

  factory ActionResponse.fromJson(Map<String, dynamic> json) {
    return ActionResponse(
      ok: json['ok'],
      commandId: json['commandId'],
      extra: json
        ..remove('ok')
        ..remove('commandId'),
    );
  }
}

class ScreenshotResponse extends ActionResponse {
  final String mimeType;
  final String dataBase64;

  ScreenshotResponse({
    required super.ok,
    required super.commandId,
    required this.mimeType,
    required this.dataBase64,
  });

  factory ScreenshotResponse.fromJson(Map<String, dynamic> json) {
    return ScreenshotResponse(
      ok: json['ok'],
      commandId: json['commandId'],
      mimeType: json['mimeType'],
      dataBase64: json['dataBase64'],
    );
  }
}

class EvaluateResponse extends ActionResponse {
  final dynamic result;

  EvaluateResponse({
    required super.ok,
    required super.commandId,
    required this.result,
  });

  factory EvaluateResponse.fromJson(Map<String, dynamic> json) {
    return EvaluateResponse(
      ok: json['ok'],
      commandId: json['commandId'],
      result: json['result'],
    );
  }
}

class ContentResponse {
  final String content;

  ContentResponse({required this.content});

  factory ContentResponse.fromJson(Map<String, dynamic> json) {
    return ContentResponse(content: json['content']);
  }
}

abstract class EngineEvent {
  final String sessionId;
  final DateTime ts;

  EngineEvent({required this.sessionId, required this.ts});

  factory EngineEvent.fromJson(Map<String, dynamic> json) {
    final event = json['event'];
    final data = json['data'];
    final sessionId = json['sessionId'];
    final ts = DateTime.parse(json['ts']);

    switch (event) {
      case 'console':
        return ConsoleEvent(
          sessionId: sessionId,
          ts: ts,
          type: data['type'],
          text: data['text'],
        );
      case 'pageError':
        return ErrorEvent(
          sessionId: sessionId,
          ts: ts,
          message: data['message'],
          stack: data['stack'],
        );
      case 'request':
        return RequestEvent(
          sessionId: sessionId,
          ts: ts,
          url: data['url'],
          method: data['method'],
          headers: data['headers'],
        );
      case 'response':
        return ResponseEvent(
          sessionId: sessionId,
          ts: ts,
          url: data['url'],
          status: data['status'],
          headers: data['headers'],
        );
      case 'navigation':
        return NavigationEvent(sessionId: sessionId, ts: ts, url: data['url']);
      case 'progress':
        return ProgressEvent(
          sessionId: sessionId,
          ts: ts,
          stage: data['stage'],
          message: data['message'],
          commandId: data['commandId'],
        );
      case 'error':
        return ApiErrorEvent(
          sessionId: sessionId,
          ts: ts,
          errorCode: data['errorCode'],
          message: data['message'],
          commandId: data['commandId'],
        );
      default:
        throw UnsupportedError('Unknown event: $event');
    }
  }
}

class ConsoleEvent extends EngineEvent {
  final String type;
  final String text;

  ConsoleEvent({
    required super.sessionId,
    required super.ts,
    required this.type,
    required this.text,
  });
}

class ErrorEvent extends EngineEvent {
  final String message;
  final String? stack;

  ErrorEvent({
    required super.sessionId,
    required super.ts,
    required this.message,
    this.stack,
  });
}

class RequestEvent extends EngineEvent {
  final String url;
  final String method;
  final Map<String, String> headers;

  RequestEvent({
    required super.sessionId,
    required super.ts,
    required this.url,
    required this.method,
    required this.headers,
  });
}

class ResponseEvent extends EngineEvent {
  final String url;
  final int status;
  final Map<String, String> headers;

  ResponseEvent({
    required super.sessionId,
    required super.ts,
    required this.url,
    required this.status,
    required this.headers,
  });
}

class NavigationEvent extends EngineEvent {
  final String url;

  NavigationEvent({
    required super.sessionId,
    required super.ts,
    required this.url,
  });
}

class ProgressEvent extends EngineEvent {
  final String stage;
  final String message;
  final String? commandId;

  ProgressEvent({
    required super.sessionId,
    required super.ts,
    required this.stage,
    required this.message,
    this.commandId,
  });
}

class ApiErrorEvent extends EngineEvent {
  final String errorCode;
  final String message;
  final String? commandId;

  ApiErrorEvent({
    required super.sessionId,
    required super.ts,
    required this.errorCode,
    required this.message,
    this.commandId,
  });
}

class EngineApiException implements Exception {
  final int status;
  final String errorCode;
  final String detail;
  final String? commandId;

  EngineApiException({
    required this.status,
    required this.errorCode,
    required this.detail,
    this.commandId,
  });

  factory EngineApiException.fromJson(Map<String, dynamic> json) {
    return EngineApiException(
      status: json['status'],
      errorCode: json['errorCode'],
      detail: json['detail'],
      commandId: json['commandId'],
    );
  }

  @override
  String toString() => 'EngineApiException: $errorCode - $detail';
}

// Request models

class CreateSessionRequest {
  final bool? headless;
  final String? channel;
  final Proxy? proxy;
  final Map<String, dynamic>? contextOptions;
  final PageOptions? page;

  CreateSessionRequest({
    this.headless,
    this.channel,
    this.proxy,
    this.contextOptions,
    this.page,
  });

  Map<String, dynamic> toJson() {
    return {
      if (headless != null) 'headless': headless,
      if (channel != null) 'channel': channel,
      if (proxy != null) 'proxy': proxy!.toJson(),
      if (contextOptions != null) 'contextOptions': contextOptions,
      if (page != null) 'page': page!.toJson(),
    };
  }
}

class Proxy {
  final String server;
  final String? username;
  final String? password;

  Proxy({required this.server, this.username, this.password});

  Map<String, dynamic> toJson() {
    return {
      'server': server,
      if (username != null) 'username': username,
      if (password != null) 'password': password,
    };
  }
}

class PageOptions {
  final String? url;

  PageOptions({this.url});

  Map<String, dynamic> toJson() {
    return {if (url != null) 'url': url};
  }
}

class NavigateRequest {
  final String url;
  final int? timeoutMs;

  NavigateRequest({required this.url, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {'url': url, if (timeoutMs != null) 'timeoutMs': timeoutMs};
  }
}

class ClickRequest {
  final String selector;
  final int? timeoutMs;

  ClickRequest({required this.selector, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {
      'selector': selector,
      if (timeoutMs != null) 'timeoutMs': timeoutMs,
    };
  }
}

class FillRequest {
  final String selector;
  final String value;
  final int? timeoutMs;

  FillRequest({required this.selector, required this.value, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {
      'selector': selector,
      'value': value,
      if (timeoutMs != null) 'timeoutMs': timeoutMs,
    };
  }
}

class PressRequest {
  final String selector;
  final String key;
  final int? timeoutMs;

  PressRequest({required this.selector, required this.key, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {
      'selector': selector,
      'key': key,
      if (timeoutMs != null) 'timeoutMs': timeoutMs,
    };
  }
}

class WaitForSelectorRequest {
  final String selector;
  final int? timeoutMs;

  WaitForSelectorRequest({required this.selector, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {
      'selector': selector,
      if (timeoutMs != null) 'timeoutMs': timeoutMs,
    };
  }
}

class EvaluateRequest {
  final String expression;
  final dynamic arg;
  final int? timeoutMs;

  EvaluateRequest({required this.expression, this.arg, this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {
      'expression': expression,
      if (arg != null) 'arg': arg,
      if (timeoutMs != null) 'timeoutMs': timeoutMs,
    };
  }
}

class ScreenshotRequest {
  final int? timeoutMs;

  ScreenshotRequest({this.timeoutMs});

  Map<String, dynamic> toJson() {
    return {if (timeoutMs != null) 'timeoutMs': timeoutMs};
  }
}

class EventConfig {
  final bool? console;
  final bool? pageError;
  final bool? request;
  final bool? response;
  final bool? navigation;
  final bool? progress;
  final bool? screenshotThumbnails;

  EventConfig({
    this.console,
    this.pageError,
    this.request,
    this.response,
    this.navigation,
    this.progress,
    this.screenshotThumbnails,
  });

  Map<String, dynamic> toJson() {
    return {
      if (console != null) 'console': console,
      if (pageError != null) 'pageError': pageError,
      if (request != null) 'request': request,
      if (response != null) 'response': response,
      if (navigation != null) 'navigation': navigation,
      if (progress != null) 'progress': progress,
      if (screenshotThumbnails != null)
        'screenshotThumbnails': screenshotThumbnails,
    };
  }
}
