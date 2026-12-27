import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { once } from 'node:events';
import { createServer } from 'node:net';
import { test } from 'node:test';
import { setTimeout as delay } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';
import { createBroker } from './broker.js';

const token = randomBytes(32).toString('hex');
async function listen(server) {
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  return server.address().port;
}

test('reject missing credentials, expire undispatched work and allow cancellation', async (t) => {
  assert.throws(() => createBroker(''));
  const { server, submit } = createBroker(token, 25);
  await listen(server);
  t.after(() => server.close());
  const controller = new AbortController();
  await assert.rejects(submit('test', {}, controller.signal), /No app/);
  const next = submit('test', {}, controller.signal);
  controller.abort();
  await assert.rejects(next, /cancelled/);
});

test('stdio MCP tools through authenticated app poll and result', { timeout: 10000 }, async (t) => {
  const socket = createServer();
  const port = await listen(socket);
  socket.close();
  const client = new Client({ name: 'test', version: '1' });
  t.after(() => client.close());
  await client.connect(new StdioClientTransport({
    command: process.execPath, args: [fileURLToPath(new URL('./server.js', import.meta.url))],
    env: { FITNESS_MCP_TOKEN: token, FITNESS_MCP_PORT: String(port) },
  }));
  function post(path, body, key = token) {
    return fetch('http://127.0.0.1:' + port + path, {
      method: 'POST', headers: { Authorization: 'Bearer ' + key }, body: JSON.stringify(body),
    });
  }
  const cases = {
    get_weight_history: { days: 5 },
    get_weekly_progress: {},
    get_daily_nutrition: { date: '2026-12-28' },
    log_meal: { name: 'Breakfast', calories: 400, proteinG: 30 },
    create_workout_plan: { plan: { v: 1, t: 'plan', n: 'Test', d: { kind: 'sequence', days: [
      { v: 1, t: 'routine', n: 'A', d: { exercises: [{ name: 'Squat', sets: [{ type: 'normal' }] }] } },
    ] } } },
    update_exercise_targets: { routineId: 'r', exerciseId: 'e', sets: [{ type: 'normal', reps: '8-12' }] },
  };
  assert.deepEqual((await client.listTools()).tools.map(t => t.name).sort(), Object.keys(cases).sort());
  assert.equal((await post('/poll', {}, 'x'.repeat(64))).status, 401);
  assert.equal((await client.callTool({ name: 'get_daily_nutrition', arguments: { date: 'bad' } })).isError, true);
  for (const [name, args] of Object.entries(cases)) {
    const call = client.callTool({ name, arguments: args });
    let poll;
    do {
      await delay(5);
      poll = await post('/poll');
    } while (poll.status === 204);
    const job = await poll.json();
    assert.equal(job.tool, name);
    assert.deepEqual(job.arguments, args);
    assert.equal((await post('/poll')).status, 204);
    assert.equal((await post('/result', { id: job.id })).status, 400);
    const failed = name === 'log_meal';
    const reply = { id: job.id, ...(failed ? { error: 'Declined' } : { result: { ok: true } }) };
    assert.equal((await post('/result', reply)).status, 200);
    assert.equal((await post('/result', reply)).status, 404);
    const result = await call;
    assert.equal(Boolean(result.isError), failed);
    assert.equal(result.content[0].text, failed ? 'Declined' : '{"ok":true}');
  }
});
