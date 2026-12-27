import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { z } from 'zod';
import { createBroker } from './broker.js';

const port = Number(process.env.FITNESS_MCP_PORT ?? 8741);
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Invalid FITNESS_MCP_PORT');
const broker = createBroker(process.env.FITNESS_MCP_TOKEN);
const mcp = new McpServer({ name: 'train-libre', version: '1.0.0' });

function register(name, description, schema, readOnlyHint = true) {
  mcp.registerTool(name, {
    description, inputSchema: z.strictObject(schema),
    annotations: { readOnlyHint, openWorldHint: false },
  }, async (args, { signal }) => {
    try {
      const data = await broker.submit(name, args, signal);
      return { content: [{ type: 'text', text: JSON.stringify(data) }] };
    } catch (error) {
      return { isError: true, content: [{ type: 'text', text: error.message }] };
    }
  });
}

const date = z.iso.date().optional();
const id = z.string().trim().min(1).max(256);
const amount = z.number().nonnegative();
register('get_weight_history', 'Read weight measurements for the last N days (default 30).', {
  days: z.int().min(1).max(365).default(30),
});
register('get_daily_nutrition', 'Read nutrition for a local date (default today).', { date });
register('get_weekly_progress', 'Read seven days of progress starting on a local date (default last seven days).', {
  startDate: date,
});
register('log_meal', 'Log one meal on the given local date (default today). Confirm quantities before writing.', {
  date, name: id, calories: amount, proteinG: amount, carbsG: amount.optional(), fatG: amount.optional(),
}, false);
register('create_workout_plan', 'Create a training plan from a Train Libre v1 shared plan JSON object.', {
  plan: z.object({ v: z.literal(1), t: z.literal('plan'), n: id.max(200),
    d: z.object({ kind: z.enum(['week', 'sequence']), days: z.array(z.record(z.string(), z.unknown()).nullable()).min(1).max(14) }).passthrough(),
  }),
}, false);
register('update_exercise_targets', 'Replace targets for one exercise in a saved routine. Supply the complete list of sets.', {
  routineId: id, exerciseId: id, sets: z.array(z.strictObject({
    type: z.enum(['normal', 'warmup', 'failure', 'dropset']),
    reps: z.string().max(64).optional(), weight: amount.optional(),
    repMin: z.int().nonnegative().optional(), repMax: z.int().nonnegative().optional(),
    rpe: z.number().min(6).max(10).optional(),
  })).min(1).max(100),
}, false);

broker.server.listen(port, '127.0.0.1', async () => {
  await mcp.connect(new StdioServerTransport());
});
process.stdin.once('end', () => {
  broker.server.close();
  broker.server.closeAllConnections();
});
