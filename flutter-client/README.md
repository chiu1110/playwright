# Playwright Engine Client (Flutter/Dart)

A Dart client library for interacting with the Playwright Engine server.

## Installation

Add to your pubspec.yaml:

```yaml
dependencies:
  playwright_engine_client:
    path: ../flutter-client
```

Or publish and use from pub.dev.

## Usage

```dart
import 'package:playwright_engine_client/client.dart';
import 'package:playwright_engine_client/models.dart';

void main() async {
  final client = PlaywrightEngineClient('http://127.0.0.1:8787');

  final session = await client.createSession();
  print('Session: ${session.sessionId}');

  final eventStream = client.connectEvents(session.sessionId);
  eventStream.listen((event) {
    print('Event: $event');
  });

  await client.navigate(session.sessionId, 'https://example.com');
  final screenshot = await client.screenshot(session.sessionId);

  await client.deleteSession(session.sessionId);
  client.dispose();
}
```

## API

- `PlaywrightEngineClient(baseUrl)`: Constructor
- `createSession(...)`: Create a new browser session
- `deleteSession(sessionId)`: Delete a session
- `getSession(sessionId)`: Get session info
- `listSessions()`: List all sessions
- Action methods: `navigate`, `click`, `fill`, `press`, `waitForSelector`, `evaluate`, `screenshot`
- `getContent(sessionId)`: Get page content
- `updateEventConfig(sessionId, config)`: Update event config
- `connectEvents(sessionId)`: Stream of events from WebSocket

## Running Example

```bash
cd example
dart run example.dart
```

Ensure the Node.js server is running first.