const express = require('express');
const http = require('http');
const { WebSocketServer } = require('ws');
const { chromium } = require('playwright');
const { v4: uuidv4 } = require('uuid');

const app = express();
app.use(express.json());

const PORT = 8787;
const sessions = new Map(); // sessionId -> { browser, context, page, createdAt, lastActiveAt, eventConfig, wsClients }

app.get('/health', (req, res) => res.json({ status: 'ok' }));

Sessions:

app.get('/sessions', (req, res) => {

    const list = Array.from(sessions.entries()).map(([id, s]) => ({

        sessionId: id,

        createdAt: s.createdAt,

        lastActiveAt: s.lastActiveAt

    }));

    res.json(list);

});

app.post('/sessions', async (req, res) => {

    try {

        const { headless = true, channel = 'chromium', proxy, contextOptions = {}, page: pageOpts } = req.body;

        const browser = await chromium.launch({ headless, channel, proxy });

        const context = await browser.newContext(contextOptions);

        const page = await context.newPage();

        if (pageOpts?.url) {

            await page.goto(pageOpts.url);

        }

        const sessionId = uuidv4();

        const createdAt = new Date().toISOString();

        const eventConfig = { console: true, pageError: true, request: false, response: false, navigation: true, progress: true, screenshotThumbnails: false };

        sessions.set(sessionId, { browser, context, page, createdAt, lastActiveAt: createdAt, eventConfig, wsClients: new Set() });

        // Setup event listeners

        setupPageEvents(sessionId);

        res.status(201).json({ sessionId, wsUrl: `ws://127.0.0.1:${PORT}/ws?sessionId=${sessionId}`, createdAt });

    } catch (e) {

        res.status(400).json({ title: 'Bad Request', status: 400, detail: e.message, errorCode: 'CREATE_SESSION_FAILED' });

    }

});

function setupPageEvents(sessionId) {

    const s = sessions.get(sessionId);

    if (!s) return;

    const { page, eventConfig, wsClients } = s;

    page.on('console', msg => {

        if (eventConfig.console) {

            emitEvent(wsClients, sessionId, 'console', { type: msg.type(), text: msg.text() });

        }

    });

    page.on('pageerror', err => {

        if (eventConfig.pageError) {

            emitEvent(wsClients, sessionId, 'pageError', { message: err.message, stack: err.stack });

        }

    });

    page.on('request', req => {

        if (eventConfig.request) {

            emitEvent(wsClients, sessionId, 'request', { url: req.url(), method: req.method(), headers: req.headers() });

        }

    });

    page.on('response', res => {

        if (eventConfig.response) {

            emitEvent(wsClients, sessionId, 'response', { url: res.url(), status: res.status(), headers: res.headers() });

        }

    });

    page.on('framenavigated', frame => {

        if (eventConfig.navigation && frame === page.mainFrame()) {

            emitEvent(wsClients, sessionId, 'navigation', { url: frame.url() });

        }

    });

}

function emitEvent(wsClients, sessionId, event, data) {

    const msg = { type: 'event', sessionId, event, ts: new Date().toISOString(), data };

    wsClients.forEach(ws => {

        if (ws.readyState === ws.OPEN) {

            ws.send(JSON.stringify(msg));

        }

    });

}

function emitProgress(wsClients, sessionId, stage, message, commandId) {

    const s = sessions.get(sessionId);

    if (s?.eventConfig.progress) {

        emitEvent(wsClients, sessionId, 'progress', { stage, message, commandId });

    }

}

app.get('/sessions/:sessionId', (req, res) => {

    const { sessionId } = req.params;

    const s = sessions.get(sessionId);

    if (!s) return res.status(404).json({ title: 'Not Found', status: 404, detail: 'Session not found', errorCode: 'SESSION_NOT_FOUND' });

    res.json({ sessionId, createdAt: s.createdAt, lastActiveAt: s.lastActiveAt });

});

app.delete('/sessions/:sessionId', async (req, res) => {

    const { sessionId } = req.params;

    const s = sessions.get(sessionId);

    if (!s) return res.status(404).json({ title: 'Not Found', status: 404, detail: 'Session not found', errorCode: 'SESSION_NOT_FOUND' });

    await s.browser.close();

    sessions.delete(sessionId);

    res.json({ ok: true });

});

// Actions

async function handleAction(req, res, actionFn, extra = {}) {

    const { sessionId } = req.params;

    const s = sessions.get(sessionId);

    if (!s) return res.status(404).json({ title: 'Not Found', status: 404, detail: 'Session not found', errorCode: 'SESSION_NOT_FOUND' });

    const commandId = uuidv4();

    s.lastActiveAt = new Date().toISOString();

    emitProgress(s.wsClients, sessionId, 'start', `Starting ${req.route.path}`, commandId);

    try {

        const result = await actionFn(s.page, req.body);

        emitProgress(s.wsClients, sessionId, 'end', `Completed ${req.route.path}`, commandId);

        res.json({ ok: true, commandId, ...result, ...extra });

    } catch (e) {

        emitProgress(s.wsClients, sessionId, 'error', `Failed ${req.route.path}`, commandId);

        emitEvent(s.wsClients, sessionId, 'error', { errorCode: 'ACTION_FAILED', message: e.message, commandId });

        res.status(400).json({ title: 'Bad Request', status: 400, detail: e.message, errorCode: 'ACTION_FAILED', commandId });

    }

}

app.post('/sessions/:sessionId/actions/navigate', (req, res) => {

    handleAction(req, res, async (page, { url, timeoutMs }) => {

        await page.goto(url, { timeout: timeoutMs });

    });

});

app.post('/sessions/:sessionId/actions/click', (req, res) => {

    handleAction(req, res, async (page, { selector, timeoutMs }) => {

        await page.click(selector, { timeout: timeoutMs });

    });

});

app.post('/sessions/:sessionId/actions/fill', (req, res) => {

    handleAction(req, res, async (page, { selector, value, timeoutMs }) => {

        await page.fill(selector, value, { timeout: timeoutMs });

    });

});

app.post('/sessions/:sessionId/actions/press', (req, res) => {

    handleAction(req, res, async (page, { selector, key, timeoutMs }) => {

        await page.press(selector, key, { timeout: timeoutMs });

    });

});

app.post('/sessions/:sessionId/actions/waitForSelector', (req, res) => {

    handleAction(req, res, async (page, { selector, timeoutMs }) => {

        await page.waitForSelector(selector, { timeout: timeoutMs });

    });

});

app.post('/sessions/:sessionId/actions/evaluate', (req, res) => {

    handleAction(req, res, async (page, { expression, arg, timeoutMs }) => {

        // Playwright evaluate only accepts a single argument (no options object).
        // If a timeout is required, it must be enforced externally.
        const result = await page.evaluate(
            new Function('arg', `return (${expression})`),
            arg
        );

        return { result };

    });

});

app.post('/sessions/:sessionId/actions/screenshot', (req, res) => {

    handleAction(req, res, async (page, { timeoutMs }) => {

        const buffer = await page.screenshot({ timeout: timeoutMs });

        return { mimeType: 'image/png', dataBase64: buffer.toString('base64') };

    });

});

app.get('/sessions/:sessionId/actions/content', (req, res) => {

    const { sessionId } = req.params;

    const s = sessions.get(sessionId);

    if (!s) return res.status(404).json({ title: 'Not Found', status: 404, detail: 'Session not found', errorCode: 'SESSION_NOT_FOUND' });

    s.lastActiveAt = new Date().toISOString();

    res.json({ content: s.page.content() });

});

app.put('/sessions/:sessionId/events/config', (req, res) => {

    const { sessionId } = req.params;

    const s = sessions.get(sessionId);

    if (!s) return res.status(404).json({ title: 'Not Found', status: 404, detail: 'Session not found', errorCode: 'SESSION_NOT_FOUND' });

    s.eventConfig = { ...s.eventConfig, ...req.body };

    res.json({ ok: true });

});

// Graceful shutdown

process.on('SIGINT', async () => {

    console.log('Shutting down...');

    for (const s of sessions.values()) {

        await s.browser.close();

    }

    process.exit(0);

});

const server = http.createServer(app);

const wss = new WebSocketServer({ server, path: '/ws' });

server.listen(PORT, () => {

    console.log(`Server running on http://127.0.0.1:${PORT}`);

});

// WS

wss.on('connection', (ws, req) => {

    const url = new URL(req.url, 'http://localhost');

    const sessionId = url.searchParams.get('sessionId');

    if (!sessions.has(sessionId)) {

        ws.close(1008, 'Invalid sessionId');

        return;

    }

    const s = sessions.get(sessionId);

    s.wsClients.add(ws);

    ws.on('message', (data) => {

        try {

            const msg = JSON.parse(data.toString());

            if (msg.type === 'ping') {

                ws.send(JSON.stringify({ type: 'pong', ts: new Date().toISOString() }));

            } else if (msg.type === 'setEventConfig') {

                s.eventConfig = { ...s.eventConfig, ...msg.config };

            }

        } catch (e) {

            // ignore

        }

    });

    ws.on('close', () => {

        s.wsClients.delete(ws);

    });

});
