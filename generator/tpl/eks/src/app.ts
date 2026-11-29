import express from 'express';

export function createApp() {
  const app = express();
  app.use(express.json());

  app.get('/healthz', (_req, res) => res.json({ ok: true }));
  app.get('/readyz', (_req, res) => res.json({ ready: true }));
  app.get('/status', (_req, res) => res.json({ service: '__NAME__', ok: true }));

  return app;
}
