export type Response = { status: number; body: unknown };

export async function route(method: string, path: string, _body: unknown): Promise<Response> {
  if (method === 'GET' && path === '/status') return { status: 200, body: { service: '__NAME__', ok: true } };
  return { status: 404, body: { error: 'route not found' } };
}
