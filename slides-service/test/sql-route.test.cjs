'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');
const { spawnSync } = require('node:child_process');
const { createSlideSqlServer } = require('../../portal/slide-sql.cjs');
const { createSlideServers } = require('../server.cjs');

const eagleQuery = 'SELECT prey.Name AS Prey, prey.CompoundName AS Habitat ' +
  'FROM dbo.Relishes AS r JOIN dbo.Animal AS prey ON prey.Name = r.PreyName ' +
  "WHERE r.HunterName = 'Skye the Golden Eagle' ORDER BY prey.Name;";

const validator = process.env.SLIDE_SQL_VALIDATOR_DLL || '/app/validator/SlideSqlValidator.dll';

test('ScriptDom accepts exercise SELECTs and rejects work outside them', () => {
  for (const [accepted, text] of [
    [true, eagleQuery],
    [true, "SELECT COUNT(*) AS Total, 'DROP TABLE' AS Label FROM dbo.Animal; -- harmless"],
    [true, 'SELECT a.Name FROM dbo.Animal AS a WHERE a.Name IN (SELECT r.PreyName FROM dbo.Relishes AS r);'],
    [false, 'SELECT FROM dbo.Animal;'],
    [false, 'SELECT Name INTO #a FROM dbo.Animal;'],
    [false, 'SELECT Name FROM dbo.Animal; SELECT Name FROM dbo.Relishes;'],
    [false, 'SELECT Name FROM dbo.Animal;\nGO 5\n'],
    [false, 'UPDATE dbo.Animal SET Name=Name WHERE 1=0;'],
    [false, 'SELECT * FROM sys.tables;'],
    [false, 'SELECT * FROM Other.dbo.Animal;'],
    [false, 'SELECT * FROM dbo.Keeper;'],
    [false, 'SELECT @@SERVERNAME;'],
    [false, "SELECT SERVERPROPERTY('ServerName');"],
    [false, 'SELECT Name FROM dbo.Animal WITH (UPDLOCK);'],
    [false, 'SELECT Name FROM dbo.Animal FOR JSON PATH;'],
    [false, 'SELECT Name FROM dbo.Animal OPTION (RECOMPILE);'],
    [false, 'SELECT NEXT VALUE FOR dbo.Seq;'],
    [false, 'SELECT @animal = Name FROM dbo.Animal;'],
    [false, "SELECT * FROM OPENROWSET(BULK 'doc.txt', SINGLE_CLOB) AS f;"]
  ]) {
    const process = spawnSync('dotnet', [validator], { input: text, encoding: 'utf8' });
    assert.equal(process.status, accepted ? 0 : 2, text + '\n' + process.stderr);
  }
});

async function listen(t, server) {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  return 'http://127.0.0.1:' + server.address().port;
}

test('Viewer enforces origin and relays bounded array results and sanitized errors', async t => {
  let executed = 0;
  const lab = await listen(t, createSlideSqlServer({
    validate: async source => source !== 'bad',
    run: async source => {
      executed++;
      if (source === 'timeout') throw Object.assign(new Error('internal timeout'), { code: 'ETIMEOUT' });
      if (source === 'offline') throw Object.assign(new Error('private database connection'), { code: 'ELOGIN' });
      return { columns: ['Name', 'Name'], rows: source === 'empty' ? [] : Array.from({ length: 101 }, () => ['Flick', null]) };
    }
  }));
  const page = await listen(t, createSlideServers({ slideSqlServiceUrl: lab }).viewer);
  const post = (body, origin = page) => fetch(page + '/api/slide-sql/run', {
    method: 'POST', headers: { Origin: origin, 'Content-Type': 'application/json' },
    body: JSON.stringify(body)
  });
  assert.equal((await post({ dataset: 'zoo', sql: eagleQuery }, lab)).status, 403);
  assert.equal((await post({ dataset: 'zoo', sql: 'SELECT 1', extra: true })).status, 400);
  assert.equal((await post({ dataset: 'zoo', sql: '1'.repeat(10001) })).status, 400);
  assert.equal((await post({ dataset: 'Zoo', sql: eagleQuery })).status, 400);
  assert.equal((await post({ dataset: 'zoo', sql: 'bad' })).status, 422);
  assert.equal(executed, 0);
  const result = await post({ dataset: 'zoo', sql: eagleQuery });
  assert.equal(result.status, 200);
  const body = await result.json();
  assert.deepEqual(body.columns, ['Name', 'Name']);
  assert.deepEqual(body.rows, Array.from({ length: 100 }, () => ['Flick', null]));
  assert.equal(body.truncated, true);
  const empty = await post({ dataset: 'zoo', sql: 'empty' });
  assert.deepEqual(await empty.json(), { columns: ['Name', 'Name'], rows: [], truncated: false });
  const timeout = await post({ dataset: 'zoo', sql: 'timeout' });
  assert.equal(timeout.status, 504);
  assert.deepEqual(await timeout.json(), { message: 'The query timed out.' });
  const offline = await post({ dataset: 'zoo', sql: 'offline' });
  assert.equal(offline.status, 503);
  assert.deepEqual(await offline.json(), { message: 'The slide database is temporarily unavailable.' });
});
