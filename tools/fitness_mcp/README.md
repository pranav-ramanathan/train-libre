# Train Libre companion

This MCP server uses stdio to talk to a local assistant. The modified Train Libre app polls a loopback HTTP endpoint. No public endpoint, phone database access, cloud account or background sync is needed for the simulator. The App Store build does not contain this bridge.

## Setup

1. Install Node 22 or later. Run `npm ci --ignore-scripts` and `npm test` in this directory.
2. Generate a dedicated secret with `openssl rand -hex 32`. Store it in your local secret manager. Keep it out of Git, shared logs, and assistant prompts.
3. Configure a single MCP host to run `node /absolute/path/to/train-libre/tools/fitness_mcp/server.js`. Pass the secret as the environment variable `FITNESS_MCP_TOKEN`. The optional `FITNESS_MCP_PORT` defaults to 8741. Allow at least 130 seconds for calls that need approval. Restart the host to apply changes.
4. Open the bridge in the modified app's settings. For the iOS simulator on the same Mac, use `http://127.0.0.1:8741`. Supply the same token and connect. Keep the screen open during tool calls. Each write needs approval. Leave the screen to disconnect.

Connecting permits the assistant to read personal health and workout data during the session. Results go to the host, which may send them to a model or retain logs. Use a trusted host. The server holds requests in memory, processes one at a time, and never automatically replays a delivered change. After a timeout or disconnection, verify the app state before repeating a write.

### Physical phone

Loopback on an iPhone points to the phone itself. For a physical phone use a **trusted HTTPS reverse proxy** on a private network, forwarding only POST /poll and POST /result to 127.0.0.1:8741 on the Mac. Use a certificate and hostname trusted by the phone, preserve the Authorization header, disable request/response logging and caching, and restrict access to your devices. Set the phone's bridge URL to that HTTPS origin. Keep the server bound to loopback. This project does not deploy the proxy or configure iOS signing.

## Tools

- `get_weight_history` accepts days (1–365, default 30).
- `get_daily_nutrition` accepts an optional local date (YYYY-MM-DD).
- `get_weekly_progress` accepts an optional startDate and returns seven days plus current routines and exercise IDs.
- `log_meal` accepts name, calories, proteinG, optional carbsG, fatG and date. It logs a snack. Missing carbs and fat default to zero.
- `create_workout_plan` accepts a plan object in Train Libre's v1 share format. Review all matches before importing. The imported plan starts inactive.
- `update_exercise_targets` takes routineId and exerciseId strings from weekly progress and replaces the complete sets array for that routine exercise. Use the routine-specific ID, not a catalog ID.

## Development checks

With the token exported and no other host using the port, run `node call.js </dev/null` to list tools or `node call.js get_daily_nutrition </dev/null` to read today's totals. Pipe a JSON arguments object into stdin to supply arguments.

For a disposable simulator database only, run `node smoke.js /path/to/week.json` with a Train Libre plan containing a strength exercise in the first routine. Connect and press Enter. The script prints results, inserts a tagged test snack, imports a tagged plan and edits the first exercise of its first routine. Test records remain in the simulator for inspection.
