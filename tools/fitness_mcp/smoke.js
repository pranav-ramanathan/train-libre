import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';
import { fileURLToPath } from 'node:url';
import { readFileSync } from 'node:fs';
import { createInterface } from 'node:readline/promises';
import { randomUUID } from 'node:crypto';
import assert from 'node:assert/strict';

const plan = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const tag = 'SIM-' + randomUUID().slice(0, 8);
plan.n = tag + ' ' + plan.n;
for (const day of plan.d.days) if (day) day.n = tag + ' ' + day.n;
const target = plan.d.days.find(Boolean).n;
const client = new Client({ name: 'train-libre-e2e', version: '1.0.0' });
async function run(name, args = {}) {
  console.log('Calling', name);
  const result = await client.callTool({ name, arguments: args }, undefined, { timeout: 130000 });
  if (result.isError) throw new Error(result.content[0].text);
  console.log(result.content[0].text);
  return JSON.parse(result.content[0].text);
}
try {
  await client.connect(new StdioClientTransport({
    command: process.execPath, args: [fileURLToPath(new URL('./server.js', import.meta.url))],
    env: { FITNESS_MCP_TOKEN: process.env.FITNESS_MCP_TOKEN ?? '', FITNESS_MCP_PORT: process.env.FITNESS_MCP_PORT ?? '8741' },
  }));
  const lines = createInterface({ input: process.stdin, output: process.stdout });
  try {
    await lines.question('Simulator only. Connect the app and press Enter to log a test meal, import a plan and change its first target.\n');
  } finally {
    lines.close();
  }
  await run('get_weight_history');
  await run('log_meal', { name: tag + ' Test snack', calories: 165, proteinG: 10, carbsG: 20, fatG: 5 });
  await run('get_daily_nutrition');
  await run('create_workout_plan', { plan });
  const { routines } = await run('get_weekly_progress');
  const routine = routines.find(r => r.name === target);
  assert.ok(routine, 'Imported routine missing, refusing to edit unrelated targets.');
  const updated = await run('update_exercise_targets', {
    routineId: routine.routineId, exerciseId: routine.exercises[0].exerciseId,
    sets: [{ type: 'normal', reps: '9' }, { type: 'normal', reps: '10' }],
  });
  assert.equal(updated.exercises[0].sets.length, 2);
  console.log('Completed all six tools for', tag);
} finally {
  await client.close();
}
