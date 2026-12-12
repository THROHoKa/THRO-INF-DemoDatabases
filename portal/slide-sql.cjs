'use strict';

const crypto = require('node:crypto');
const http = require('node:http');
const { execFile } = require('node:child_process');

const maxSql = 10000;
const maxBody = 64 * 1024;
const maxRows = 100;
const maxConcurrent = 2;
const datasets = new Map([['zoo', 'Zoo']]);

function validateSelect(text) {
  return new Promise((resolve, reject) => {
    const validator = execFile('dotnet', [process.env.SLIDE_SQL_VALIDATOR_DLL || '/app/validator/SlideSqlValidator.dll'], {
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

function createZooRunner(quizPassword, { server = 'mssql', port = 1433 } = {}) {
  const sql = require('mssql');
  const password = 'Slide7_' + crypto.createHash('sha256')
    .update('demo-slide-sql:' + quizPassword).digest('hex');
  const database = datasets.get('zoo');
  let connection;

  async function getPool() {
    if (!connection) {
      const pool = new sql.ConnectionPool({
        server, port, database, user: 'demo_slide_zoo', password,
        options: { encrypt: true, trustServerCertificate: true, enableQuotedIdentifier: true },
        pool: { min: 0, max: maxConcurrent, idleTimeoutMillis: 30000 },
        connectionTimeout: 1500,
        requestTimeout: 4000
      });
      pool.on('error', error => console.error('Slide SQL pool error:', error.code || error.name));
      connection = pool.connect().catch(error => {
        connection = undefined;
        throw error;
      });
    }
    return connection;
  }

  return async function run(text) {
    const pool = await getPool();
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

function createSlideSqlServer({ run, validate = validateSelect }) {
  let active = 0;
  return http.createServer({ requestTimeout: 7500 }, async (request, response) => {
    if (request.method !== 'POST' || request.url !== '/api/slide-sql/run') {
      return send(response, 404, { message: 'Slide SQL route not found.' });
    }

    let input;
    try { input = await readJson(request); }
    catch { return send(response, 400, { message: 'Send a JSON request with a dataset and SQL text.' }); }
    if (!input || Object.keys(input).length !== 2 || !datasets.has(input.dataset) ||
        typeof input.sql !== 'string' || input.sql.length > maxSql || !input.sql.trim()) {
      return send(response, 400, { message: 'Use dataset zoo and SQL text of up to 10,000 characters.' });
    }
    if (active >= maxConcurrent) return send(response, 429, { message: 'The lab is busy. Try again shortly.' });

    active++;
    try {
      if (!await validate(input.sql)) {
        return send(response, 422, { message: 'Enter one read-only SELECT on the allowed Zoo tables.' });
      }
      const { columns, rows } = await run(input.sql);
      return send(response, 200, { columns, rows: rows.slice(0, maxRows), truncated: rows.length > maxRows });
    } catch (error) {
      if (error.code === 'ETIMEOUT' || error.number === 1222) {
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

module.exports = { createSlideSqlServer, createZooRunner };
