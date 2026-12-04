import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

const sender = fileURLToPath(new URL('../build/mirror-me/build/bin/sender/MirrorMe.Sender.exe', import.meta.url));
function run(args, command) {
  const result = spawnSync(sender, args, {
    input: command ? JSON.stringify(command) + '\n' : '',
    encoding: 'utf8', windowsHide: true, timeout: 10000,
  });
  assert.ifError(result.error);
  const events = result.stdout.trim().split('\n').filter(Boolean).map(JSON.parse);
  return { code: result.status, events };
}

test('display selection self-check runs without capture', () => {
  const result = run(['--self-check-displays']);
  assert.equal(result.code, 0);
  assert.equal(result.events[0].status, 'ok');
});

test('incomplete display option fails before processing commands', () => {
  const result = run(['--display']);
  assert.equal(result.code, 1);
  assert.match(result.events[0].error, /Use --list-displays/);
});

test('conflicting display IDs fail before network or capture', () => {
  const result = run(['--display', 'first'], {
    protocol: 1, commandName: 'start', target: {}, displayId: 'second',
  });
  assert.equal(result.code, 1);
  assert.match(result.events[0].error, /selected display IDs disagree/);
  assert.deepEqual(result.events.map(event => event.status), ['error']);
});

test('missing display cannot silently select the primary', () => {
  const result = run(['--display', 'pairplay-test-missing-display'], {
    protocol: 1, commandName: 'start', target: {},
  });
  assert.equal(result.code, 1);
  assert.match(result.events[0].error, /selected display is no longer available/);
  assert.deepEqual(result.events.map(event => event.status), ['error']);
});
