import { createApp } from './app.js';

const port = Number(process.env.PORT ?? 8080);
const server = createApp().listen(port, () => {
  console.log(JSON.stringify({ level: 'info', msg: `__NAME__ listening on ${port}` }));
});

process.on('SIGTERM', () => {
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(1), 20_000).unref();
});
