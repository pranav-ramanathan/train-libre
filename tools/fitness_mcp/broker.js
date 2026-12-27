import { randomUUID, timingSafeEqual } from 'node:crypto';
import { createServer } from 'node:http';

const maxBytes = 512 * 1024;

export function createBroker(token, timeoutMs = 120000) {
  if (!/^[A-Za-z0-9_-]{32,256}$/.test(token ?? '')) {
    throw new Error('Set FITNESS_MCP_TOKEN to 32–256 random URL-safe characters.');
  }
  const expected = Buffer.from('Bearer ' + token);
  const pending = new Map();

  function submit(tool, args, signal) {
    signal.throwIfAborted();
    if (pending.size >= 8) throw new Error('Too many pending requests.');
    const id = randomUUID();
    const body = JSON.stringify({ id, tool, arguments: args });
    if (Buffer.byteLength(body) > maxBytes) throw new Error('Request too large.');
    return new Promise((resolve, reject) => {
      const finish = (error, result) => {
        clearTimeout(timer);
        signal.removeEventListener('abort', abort);
        pending.delete(id);
        if (error !== undefined) reject(new Error(error));
        else resolve(result);
      };
      const abort = () => finish('Request cancelled.');
      const job = { id, body, delivered: false, finish };
      // A dropped connection after dispatch may have committed a write. Never replay.
      const timer = setTimeout(() => finish(job.delivered
        ? 'App did not confirm. Check Train Libre before retrying any changes.'
        : 'No app connected. Open the Train Libre bridge and verify its token.'), timeoutMs);
      signal.addEventListener('abort', abort, { once: true });
      pending.set(id, job);
    });
  }

  const server = createServer({ requestTimeout: 10000 }, async (req, res) => {
    function reply(status, body) {
      res.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
      res.end(body);
    }
    const auth = Buffer.from(req.headers.authorization ?? '');
    if (req.headers.origin || auth.length !== expected.length || !timingSafeEqual(auth, expected)) {
      return reply(401);
    }
    if (req.method !== 'POST') return reply(405);
    if (req.url === '/poll') {
      req.resume();
      for (const job of pending.values()) {
        if (job.delivered) return reply(204);
        job.delivered = true;
        return reply(200, job.body);
      }
      return reply(204);
    }
    if (req.url !== '/result') return reply(404);
    try {
      const chunks = [];
      let size = 0;
      for await (const chunk of req) {
        size += chunk.length;
        if (size > maxBytes) return reply(413);
        chunks.push(chunk);
      }
      const data = JSON.parse(Buffer.concat(chunks).toString('utf8'));
      const job = pending.get(data.id);
      if (!job?.delivered) return reply(404);
      if (('error' in data) === ('result' in data) ||
          ('error' in data && typeof data.error !== 'string')) return reply(400);
      job.finish(data.error, data.result);
      reply(200, '{}');
    } catch {
      reply(400);
    }
  });
  return { server, submit };
}
