'use strict';

const crypto = require('node:crypto');
const http = require('node:http');
const { execFile } = require('node:child_process');

const maxSql = 10000;
const maxBody = 64 * 1024;
const maxRows = 100;
const maxConcurrent = 2;
const datasets = new Map([
  ['zoo', { database: 'Zoo', user: 'demo_slide_zoo', salt: 'demo-slide-sql:' }],
  ['advanced-sql', { database: 'BikeStore', user: 'demo_slide_advanced', salt: 'demo-slide-sql:advanced:' }],
  ['bikestore-abc', { database: 'BikeStore', user: 'demo_slide_abc', salt: 'demo-slide-sql:abc:' }],
  ['advanced-sql-trigger', { database: 'BikeStore', user: 'demo_slide_trigger', salt: 'demo-slide-sql:trigger:' }]
]);
const triggerActions = new Set(['audit', 'insert', 'delete', 'update']);

function validateSelect(text, dataset = 'zoo') {
  return new Promise((resolve, reject) => {
    const validator = execFile('dotnet', [process.env.SLIDE_SQL_VALIDATOR_DLL || '/app/validator/SlideSqlValidator.dll', dataset], {
      timeout: 1400,
      windowsHide: true
    }, error => {
      if (!error) resolve(true);
      else if (error.code === 2) resolve(false);
      else reject(error);
    });
    validator.stdin.on('error', () => {});
    validator.stdin.end(text, 'utf8');
  });
}

function createSlideSqlRunners(quizPassword, { server = 'mssql', port = 1433 } = {}) {
  const sql = require('mssql');
  const connections = new Map();

  async function getPool(dataset) {
    if (!connections.has(dataset)) {
      const { database, user, salt } = datasets.get(dataset);
      const password = 'Slide7_' + crypto.createHash('sha256').update(salt + quizPassword).digest('hex');
      const pool = new sql.ConnectionPool({
        server, port, database, user, password,
        options: { encrypt: true, trustServerCertificate: true, enableQuotedIdentifier: true },
        pool: { min: 0, max: maxConcurrent, idleTimeoutMillis: 30000 },
        connectionTimeout: 1500,
        requestTimeout: 4000
      });
      pool.on('error', error => console.error('Slide SQL pool error:', error.code || error.name));
      connections.set(dataset, pool.connect().catch(error => {
        connections.delete(dataset);
        throw error;
      }));
    }
    return connections.get(dataset);
  }

  return {
    async run(text, dataset) {
      const pool = await getPool(dataset);
      const request = pool.request();
      request.arrayRowMode = true;
      // SET options in this dynamic SQL batch are restored when sp_executesql returns.
      const statement = 'SET NOCOUNT ON; SET LOCK_TIMEOUT 1500; SET ROWCOUNT ' + (maxRows + 1) + ';\n' + text;
      request.input('stmt', sql.NVarChar(sql.MAX), statement);
      const { recordset } = await request.execute('sys.sp_executesql');
      return {
        columns: recordset.columns.map(column => column.name),
        rows: recordset.map(row => row.map(value => Buffer.isBuffer(value) ? '0x' + value.toString('hex') : value))
      };
    },
    async runTrigger(action, enabled) {
      const pool = await getPool('advanced-sql-trigger');
      const request = pool.request();
      request.arrayRowMode = true;
      request.input('operation', sql.VarChar(8), action);
      request.input('audit_enabled', sql.Bit, enabled);
      const { recordsets } = await request.execute('dbo.runTriggerDemo');
      const [products, audit, inserted, deleted] = recordsets;
      return { products: [...products], audit: [...audit], inserted: [...inserted], deleted: [...deleted] };
    }
  };
}

async function readJson(request) {
  const parts = [];
  let length = 0;
  for await (const chunk of request.iterator({ destroyOnReturn: false })) {
    length += chunk.length;
    if (length > maxBody) {
      request.resume();
      throw new Error('Request too large');
    }
    parts.push(chunk);
  }
  return JSON.parse(Buffer.concat(parts).toString('utf8'));
}

function send(response, status, value) {
  response.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  response.end(JSON.stringify(value));
}

function createSlideSqlServer({ run, runTrigger, validate = validateSelect }) {
  let active = 0;
  return http.createServer({ requestTimeout: 7500 }, async (request, response) => {
    if (request.method !== 'POST' || request.url !== '/api/slide-sql/run') {
      return send(response, 404, { message: 'Slide SQL route not found.' });
    }

    let input;
    try { input = await readJson(request); }
    catch { return send(response, 400, { message: 'Send a JSON request with a dataset and SQL text.' }); }
    if (!input || typeof input !== 'object' || !datasets.has(input.dataset)) {
      return send(response, 400, { message: 'Choose a supported slide dataset.' });
    }
    const trigger = input.dataset === 'advanced-sql-trigger';
    if (trigger) {
      if (Object.keys(input).length !== 3 || !triggerActions.has(input.action) || typeof input.enabled !== 'boolean') {
        return send(response, 400, { message: 'Choose a trigger example and its enabled state.' });
      }
      if (!runTrigger) return send(response, 503, { message: 'This lab does not have the trigger example installed.' });
    } else if (Object.keys(input).length !== 2 || typeof input.sql !== 'string' ||
      input.sql.length > maxSql || !input.sql.trim()) {
      return send(response, 400, { message: 'Enter SQL text of up to 10,000 characters.' });
    }
    if (active >= maxConcurrent) return send(response, 429, { message: 'The lab is busy. Try again shortly.' });

    active++;
    try {
      if (trigger) return send(response, 200, await runTrigger(input.action, input.enabled));
      if (!await validate(input.sql, input.dataset)) {
        return send(response, 422, { message: 'Enter one read-only SELECT on the allowed tables and functions.' });
      }
      const { columns, rows } = await run(input.sql, input.dataset);
      return send(response, 200, { columns, rows: rows.slice(0, maxRows), truncated: rows.length > maxRows });
    } catch (error) {
      if (error.code === 'ETIMEOUT' || [1222, 50011].includes(error.number)) {
        return send(response, 504, { message: 'The query timed out.' });
      }
      if (error.code === 'EREQUEST') {
        return send(response, 422, { message: 'SQL Server could not run the query. Check the columns and expressions.' });
      }
      console.error('Slide SQL unavailable:', error.code || error.name);
      return send(response, 503, { message: 'The slide database is temporarily unavailable.' });
    } finally {
      active--;
    }
  });
}

module.exports = { createSlideSqlServer, createSlideSqlRunners };
