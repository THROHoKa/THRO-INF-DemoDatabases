'use strict';

const main = document.querySelector('#main');
const dbgate = document.querySelector('#dbgate');
let renderId = 0;

function element(tag, text, className) {
  const item = document.createElement(tag);
  if (text) item.textContent = text;
  if (className) item.className = className;
  return item;
}

function link(label, href, className = '') {
  const item = element('a', label, className);
  item.href = href;
  return item;
}

async function request(path, settings) {
  const response = await fetch(path, settings);
  const data = await response.json();
  if (!response.ok) throw Object.assign(new Error(data.message || 'The lab could not complete the request.'), {code: data.code});
  return data;
}

function showHome(lab) {
  main.append(element('h1', 'Database exercises'));
  const units = element('section', '', 'panel-section');
  units.append(element('h2', 'Interactive quizzes'));
  const grid = element('div', '', 'quiz-grid');
  for (const quiz of lab.quizzes) {
    const card = element('article', '', 'quiz-card');
    const cardHeader = element('div', '', 'card-header');
    cardHeader.append(element('span', quiz.database, 'database-name'));
    if (quiz.passed) cardHeader.append(element('span', 'Passed', 'pass'));
    card.append(cardHeader, element('h3', quiz.title), element('p', quiz.summary),
      element('p', quiz.score + ' / ' + quiz.total + ' points', 'score'));
    card.append(link(quiz.passed ? 'View result' : quiz.score ? 'Continue quiz' : 'Start quiz',
      '#quiz=' + quiz.id, 'button'));
    grid.append(card);
  }
  units.append(grid);
  main.append(units);

  const resources = element('section', '', 'panel-section');
  resources.append(element('h2', 'SQL exercise files'));
  const repositories = element('div', '', 'material-list');
  for (const group of lab.materials) {
    const row = element('section', '', 'material-row');
    row.append(element('h3', group.folder === 'Bikestore' ? 'BikeStore' : group.folder));
    const links = element('div', '', 'material-links');
    for (const name of group.names) {
      const titles = {'Basic SQL Queries_task.sql': 'Basic SQL',
        'Advanced SQL Queries_task.sql': 'Advanced SQL', 'Divisions SQL_task.sql': 'Relational division', 'Division SQL Queries_task.sql': 'Relational division', 'Recursion SQL Queries_task.sql': 'Recursion', 'Advanced Recursion SQL Queries_task.sql': 'Advanced recursion'};
      links.append(link(titles[name],
        '/materials/' + encodeURIComponent(group.folder) + '/' + encodeURIComponent(name)));
    }
    row.append(links);
    repositories.append(row);
  }
  resources.append(repositories);
  main.append(resources);
}

function showQuiz(state, id) {
  main.append(link('← All exercises', '#', 'back-link'));
  main.append(element('p', state.database, 'database-name'), element('h1', state.title));
  if (state.passed) {
    const result = element('div', '', 'completion');
    result.append(element('span', 'Passed', 'pass'),
      element('h2', state.score + ' / ' + state.total + ' points'),
      link('Back to start', '#', 'button'));
    main.append(result);
    return;
  }

  const question = state.question;
  const layout = element('div', '', 'quiz-layout');
  const workspace = element('section', '', 'workspace');
  const tracker = element('div', '', 'tracker');
  tracker.append(element('span', 'Question ' + (question.index + 1) + ' of ' + state.total),
    element('span', state.score + ' / ' + state.total + ' points'));
  const progress = element('progress');
  progress.max = state.total;
  progress.value = state.score;
  progress.setAttribute('aria-label', 'Quiz progress');
  workspace.append(tracker, progress, element('h2', question.task));

  const form = element('form');
  const editor = element('div', '', 'sql-editor');
  editor.append(element('pre', question.prefix));
  const entryLabel = element('label', 'Enter the ' + question.kind + ' fragment', 'input-label');
  const entry = element('textarea');
  entryLabel.htmlFor = 'fragment';
  entry.id = 'fragment';
  entry.required = true;
  entry.maxLength = 700;
  entry.spellcheck = false;
  entry.setAttribute('autocapitalize', 'off');
  editor.append(entryLabel, entry);
  if (question.suffix) editor.append(element('pre', question.suffix));
  const actions = element('div', '', 'actions');
  const submit = element('button', 'Check answer', 'button');
  submit.type = 'submit';
  actions.append(submit);
  const feedback = element('div', '', 'feedback');
  feedback.setAttribute('role', 'status');
  form.append(editor, actions, feedback);
  workspace.append(form);

  const sidebar = element('aside', '', 'schema');
  sidebar.append(element('h2', 'Table definitions'));
  const tables = element('div', '', 'schema-grid');
  for (const [table, columns] of question.schema) {
    const tableCard = element('section', '', 'schema-table');
    tableCard.append(element('h3', table));
    const list = element('ul');
    for (const column of columns) list.append(element('li', column));
    tableCard.append(list);
    tables.append(tableCard);
  }
  sidebar.append(tables);
  layout.append(workspace, sidebar);
  main.append(layout);

  form.addEventListener('submit', async event => {
    event.preventDefault();
    submit.disabled = true;
    feedback.className = 'feedback';
    feedback.textContent = 'Checking…';
    try {
      const result = await request('/api/answers', {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({id, index: question.index, fragment: entry.value})
      });
      feedback.className = 'feedback success';
      feedback.textContent = result.message + ' ' + result.rows + ' row(s). ' +
        result.score + ' / ' + result.total + ' points.';
      entry.readOnly = true;
      const next = element('button', result.passed ? 'View result' : 'Next question', 'button');
      next.type = 'button';
      next.addEventListener('click', render);
      actions.replaceChildren(next);
      next.focus();
    } catch (error) {
      feedback.className = 'feedback error';
      feedback.textContent = (error.code ? error.code + ' · ' : '') + error.message;
      submit.disabled = false;
      entry.focus();
    }
  });
}

async function render() {
  const ticket = ++renderId;
  const id = new URLSearchParams(location.hash.slice(1)).get('quiz');
  main.replaceChildren(element('p', 'Loading…'));
  try {
    const lab = await request('/api/lab');
    const state = id ? await request('/api/quiz/' + encodeURIComponent(id)) : null;
    if (ticket !== renderId) return;
    dbgate.href = 'http://' + location.hostname + ':' + lab.dbgatePort;
    dbgate.target = '_blank';
    dbgate.rel = 'noopener';
    dbgate.hidden = false;
    main.replaceChildren();
    if (state) showQuiz(state, id); else showHome(lab);
  } catch (error) {
    if (ticket === renderId) main.replaceChildren(element('p', error.message, 'error'));
  }
}

window.addEventListener('hashchange', render);
render();
