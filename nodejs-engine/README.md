# Playwright Engine (Node.js)

A Node.js HTTP + WebSocket server that provides a Playwright-based browser automation API.

## Installation

```bash
npm install
npx playwright install
```

## Running

```bash
npm start
```

The server will run on http://127.0.0.1:8787 with WebSocket on ws://127.0.0.1:8787/ws.

## API

See openapi.yaml for the full OpenAPI 3.1 specification.

Endpoints:
- GET /health
- POST /sessions (create session)
- GET /sessions (list sessions)
- GET /sessions/{sessionId} (get session info)
- DELETE /sessions/{sessionId} (delete session)
- POST /sessions/{sessionId}/actions/* (various actions)
- GET /sessions/{sessionId}/actions/content
- PUT /sessions/{sessionId}/events/config

WebSocket events are emitted based on session event config.