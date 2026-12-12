'use strict';

const main = document.querySelector('#main');
const dbgate = document.querySelector('#dbgate');
const navigation = document.querySelectorAll('.lab-nav a');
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

function sectionHeading(title) {
  const header = element('header', '', 'section-heading');
  header.append(element('h1', title));
  main.append(header);
  return header;
}

function showSlides() {
  const section = element('section', '', 'panel-section');
  const header = sectionHeading('Lecture Slides');
  const update = element('button', 'Update Slides', 'button button-outline');
  update.type = 'button';
  update.disabled = true;
  header.append(update);
  const status = element('p', 'Checking for installed slides…', 'slides-status');
  status.setAttribute('role', 'status');
  const decks = element('ul', '', 'slides-list');
  section.append(status, decks);
  main.append(section);

  let revision;
  let renderedRevision;
  let requested = false;
  let timer;
  const refreshStatus = async () => {
    clearTimeout(timer);
    let interval = 10000;
    try {
      const { configured, state, active, lastError, slidesPort } = await request('/api/slides');
      if (!section.isConnected) return;
      const updating = state === 'updating';
      const activeRevision = active?.revision ?? null;
      if (renderedRevision !== activeRevision) {
        renderedRevision = activeRevision;
        const origin = new URL(location.origin);
        origin.port = slidesPort;
        decks.replaceChildren(...(active?.decks ?? []).map(deck => {
          const item = element('li');
          const url = new URL('/revisions/' + activeRevision + '/' + encodeURIComponent(deck.id) + '/index.html', origin);
          const entry = link(deck.title, url.href);
          entry.target = '_blank';
          entry.rel = 'noopener';
          item.append(entry);
          return item;
        }));
      }

      update.disabled = !configured || updating;
      const version = activeRevision ? 'Version ' + activeRevision.slice(0, 7) + '.' : '';
      if (updating) {
        status.textContent = ['Updating slides…', version].filter(Boolean).join(' ');
        interval = 600;
      } else {
        if (lastError) status.textContent = [lastError, version].filter(Boolean).join(' ');
        else if (activeRevision) status.textContent = requested && revision === activeRevision
          ? 'Slides are up to date. ' + version : version;
        else status.textContent = configured ? 'No slides have been published locally yet.' : 'The slide repository is not configured.';
        requested = false;
        revision = activeRevision;
      }
    } catch (error) {
      if (!section.isConnected) return;
      status.textContent = error.message;
      update.disabled = false;
    } finally {
      if (section.isConnected) timer = setTimeout(() => { if (section.isConnected) refreshStatus(); }, interval);
    }
  };

  update.addEventListener('click', async () => {
    clearTimeout(timer);
    update.disabled = true;
    status.textContent = 'Updating slides…';
    try {
      await request('/api/slides/update', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: '{}'
      });
      requested = true;
      await refreshStatus();
    } catch (error) {
      status.textContent = error.message;
      update.disabled = false;
    }
  });
  refreshStatus();
}

function quizUrl(id) {
  return '#quiz=' + encodeURIComponent(id);
}

const fileTitles = {
  'Basic SQL Queries_task.sql': 'Basic SQL',
  'Advanced SQL Queries_task.sql': 'Advanced SQL',
  'Divisions SQL_task.sql': 'Relational division',
  'Division SQL Queries_task.sql': 'Relational division',
  'Recursion SQL Queries_task.sql': 'Recursion',
  'Advanced Recursion SQL Queries_task.sql': 'Advanced recursion'
};

function databaseName(folder) {
  return folder === 'Bikestore' ? 'BikeStore' : folder;
}

function fileLinks(group) {
  const links = element('ul', '', 'resource-links');
  for (const name of group.names) {
    const item = element('li');
    const material = encodeURIComponent(group.folder) + '/' + encodeURIComponent(name);
    const title = fileTitles[name] || name;
    const open = link(title, '/open-in-dbgate/' + material);
    open.target = '_blank';
    open.rel = 'noopener';
    open.title = 'Open in DbGate';
    const download = link('Download', '/materials/' + material, 'resource-download');
    download.setAttribute('aria-label', 'Download ' + title + ' for ' + databaseName(group.folder));
    item.append(open, download);
    links.append(item);
  }
  return links;
}

function showQuizzes(lab) {
  sectionHeading('Interactive Quizzes');
  const grid = element('div', '', 'quiz-grid');
  for (const quiz of lab.quizzes) {
    const card = element('article', '', 'quiz-card');
    const cardHeader = element('div', '', 'card-header');
    cardHeader.append(element('span', quiz.database, 'database-name'));
    if (quiz.passed) cardHeader.append(element('span', 'Passed', 'pass'));
    card.append(cardHeader, element('h2', quiz.title), element('p', quiz.summary),
      element('p', quiz.score + ' / ' + quiz.total + ' points', 'score'));
    card.append(link(quiz.passed ? 'View result' : quiz.score ? 'Continue quiz' : 'Start quiz',
      quizUrl(quiz.id), 'button'));
    grid.append(card);
  }
  main.append(grid);
}

function showSqlFiles(lab) {
  sectionHeading('SQL Files');
  const downloads = element('div', '', 'material-list');
  for (const group of lab.materials) {
    const row = element('section', '', 'material-row');
    row.append(element('h2', databaseName(group.folder)), fileLinks(group));
    downloads.append(row);
  }
  main.append(downloads);
}

function showExercises(lab) {
  sectionHeading('Exercises');
  const groups = new Map(lab.materials.map(group => [databaseName(group.folder), { files: group, quizzes: [] }]));
  for (const quiz of lab.quizzes) {
    if (!groups.has(quiz.database)) groups.set(quiz.database, { quizzes: [] });
    groups.get(quiz.database).quizzes.push(quiz);
  }

  const grid = element('div', '', 'exercise-grid');
  for (const [database, group] of groups) {
    const card = element('article', '', 'exercise-card');
    card.append(element('h2', database));
    if (group.quizzes.length) {
      const quizzes = element('ul', '', 'exercise-quizzes');
      for (const quiz of group.quizzes) {
        const row = element('li');
        row.append(link(quiz.title, quizUrl(quiz.id)));
        quizzes.append(row);
      }
      card.append(element('h3', 'Quizzes'), quizzes);
    }
    if (group.files) card.append(element('h3', 'SQL Files'), fileLinks(group.files));
    grid.append(card);
  }
  main.append(grid);
}

function showQuiz(state, id) {
  main.append(link('← Interactive Quizzes', '#quizzes', 'back-link'));
  const header = sectionHeading(state.title);
  header.prepend(element('p', state.database, 'database-name'));
  if (state.passed) {
    const result = element('div', '', 'completion');
    result.append(element('span', 'Passed', 'pass'),
      element('h2', state.score + ' / ' + state.total + ' points'),
      link('Back to quizzes', '#quizzes', 'button'));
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
  const hash = location.hash.slice(1);
  const id = new URLSearchParams(hash).get('quiz');
  const renderSection = { slides: showSlides, quizzes: showQuizzes, 'sql-files': showSqlFiles, exercises: showExercises };
  const section = id ? 'quizzes' : Object.hasOwn(renderSection, hash) ? hash : 'exercises';
  for (const item of navigation) {
    if (item.dataset.section === section) item.setAttribute('aria-current', 'page');
    else item.removeAttribute('aria-current');
  }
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
    if (state) showQuiz(state, id);
    else renderSection[section](lab);
    if (ticket > 1) main.focus();
  } catch (error) {
    if (ticket === renderId) main.replaceChildren(element('p', error.message, 'error'));
  }
}

document.querySelector('.skip-link').addEventListener('click', event => {
  event.preventDefault();
  main.focus();
  main.scrollIntoView();
});
window.addEventListener('hashchange', render);
render();
