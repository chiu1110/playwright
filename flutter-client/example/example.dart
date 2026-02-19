import 'dart:async';
import '../lib/client.dart';
import '../lib/models.dart';

void main() async {
  const baseUrl = 'http://127.0.0.1:8787';
  final client = PlaywrightEngineClient(baseUrl);

  try {
    // Create session
    final session = await client.createSession(headless: false);
    print('Created session: ${session.sessionId}');

    // Connect events
    final eventStream = client.connectEvents(session.sessionId);
    final subscription = eventStream.listen((event) {
      if (event is ConsoleEvent) {
        print('Console: ${event.type} - ${event.text}');
      } else if (event is ProgressEvent) {
        print('Progress: ${event.stage} - ${event.message}');
      } else if (event is NavigationEvent) {
        print('Navigation: ${event.url}');
      }
    });

    // Navigate to example.com
    await client.navigate(session.sessionId, 'https://example.com');
    print('Navigated to https://example.com');

    // Take screenshot
    final screenshot = await client.screenshot(session.sessionId);
    print('Screenshot taken, base64 length: ${screenshot.dataBase64.length}');

    // Close session
    await client.deleteSession(session.sessionId);
    print('Session deleted');

    subscription.cancel();
  } catch (e) {
    print('Error: $e');
  } finally {
    client.dispose();
  }
}
