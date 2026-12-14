const views = {
  candidates: [document.getElementById('inbox-view-candidates'), document.getElementById('inbox-workspace')],
  settings: [document.getElementById('inbox-view-rss'), document.getElementById('inbox-rss-settings')],
  keywords: [document.getElementById('inbox-view-keywords'), document.getElementById('inbox-rss-keywords')]
};
const actions = document.getElementById('rss-settings-actions');
const addButton = document.getElementById('inbox-start-add');
const sourceFields = document.getElementById('rss-source-fields');
const sourceList = document.getElementById('rss-source-list');
const sourceStatus = document.getElementById('rss-source-status');
const fields = document.getElementById('rss-keywords-fields');
const status = document.getElementById('rss-keywords-status');
const copy = document.getElementById('rss-copy');
const download = document.getElementById('rss-download');

const names = {direct:'직접 키워드', context:'문맥 키워드', anchors:'문맥 단어·기업명'};
const retentionFields = document.getElementById('rss-retention-fields');
const retentionDays = document.getElementById('rss-retention-days');
const keywordList = document.getElementById('rss-keyword-list');
const keywordCount = document.getElementById('rss-keyword-count');
const keywordFeedback = document.getElementById('rss-keyword-feedback');
const search = document.getElementById('rss-keyword-search');
const keywordInput = document.getElementById('rss-keyword-input');
const keywordSubmit = document.getElementById('rss-keyword-submit');
const keywordCancel = document.getElementById('rss-keyword-cancel');
const typeButtons = document.querySelectorAll('#rss-keyword-types button[data-keyword-type]');
const defaultRetentionDays = 55;
let keywordType = 'direct';
let editIndex = null;
let keywords;
let storedSettings;
let loading = false;
let sources = [];
let feedReceived;
let sourceSelection;

function setView(view) {
  for (const [name, [button, section]] of Object.entries(views)) {
    const selected = name === view;
    section.hidden = !selected;
    button.setAttribute('aria-pressed', String(selected));
  }
  actions.hidden = view === 'candidates';
  addButton.hidden = view !== 'candidates';
  if (view !== 'candidates') loadSettings();
}

function sourceUrl(value) {
  try {
    const url = new URL(value);
    if (['https:', 'http:'].includes(url.protocol) && !url.username && !url.password) return url.href;
  } catch { /* An invalid address is omitted from the displayed catalog. */ }
  return '';
}

function renderSourceChoices() {
  const editable = sources.some(source => source.id);
  const configured = sourceSelection || (Array.isArray(storedSettings?.enabledSources)
    ? new Set(storedSettings.enabledSources) : null);
  sourceFields.disabled = !storedSettings || !editable;
  sourceList.replaceChildren();
  for (const source of sources) {
    const item = document.createElement('li');
    const label = document.createElement('label');
    const name = source.name + (source.section ? ' · ' + source.section : '');
    if (source.id) {
      const checkbox = document.createElement('input');
      checkbox.type = 'checkbox';
      checkbox.value = source.id;
      checkbox.checked = configured ? configured.has(source.id) : source.selected;
      label.append(checkbox);
    }
    label.append(document.createTextNode(name));
    const link = document.createElement('a');
    link.href = source.url;
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
    link.textContent = 'RSS';
    link.setAttribute('aria-label', name + ' RSS 원본');
    item.append(label, link);
    const state = document.createElement('span');
    state.className = 'rss-source-state';
    state.textContent = source.failed ? '최근 수집 실패'
      : source.active ? '현재 수집 중'
      : source.requiresPublisherApproval ? '사용 허용 범위 확인 대기'
      : '현재 수집 중지';
    item.append(state);
    sourceList.append(item);
  }
  sourceStatus.textContent = editable ? '현재 운영에서 수집하는 출처 ' + sources.filter(source => source.active).length + '곳'
    : sources.length ? '현재 운영 목록입니다. 출처별 편집 정보가 제공되면 선택할 수 있습니다.'
    : feedReceived === undefined ? '운영 출처를 불러오는 중입니다.'
    : feedReceived ? '표시할 수집 출처가 없습니다.' : '수집 출처 정보를 불러오지 못했습니다.';
}

export function renderRssSources(feed) {
  feedReceived = Boolean(feed);
  const catalog = feed && Array.isArray(feed.sourceCatalog) ? feed.sourceCatalog : [];
  const active = feed && Array.isArray(feed.sources) ? feed.sources : [];
  const data = catalog.length ? catalog : active.map(source => ({...source, active:true, selected:true}));
  sources = data.filter(source => source?.name && sourceUrl(source.url)).map(source => ({
    ...source,
    id: typeof source.id === 'string' && /^[a-z][a-z0-9-]{0,63}$/.test(source.id) ? source.id : '',
    url: sourceUrl(source.url)
  }));
  renderSourceChoices();
}

function normalize(value) {
  return value.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]/gu, '');
}

function validateKeywordLists(lists) {
  const seen = new Set();
  for (const [name, values] of Object.entries(lists)) {
    if (values.length > 300) throw Error(names[name] + '은 최대 300개까지 입력할 수 있어요.');
    const listKeys = name === 'anchors' ? new Set() : seen;
    for (const value of values) {
      const key = name === 'direct' && value === '[인사]' ? value : normalize(value);
      if (key.length < 2 || value.length > 60) {
        throw Error(names[name] + '에서 검색할 글자가 2개 미만이거나 60자를 넘긴 항목을 확인해 주세요.');
      }
      if (listKeys.has(key)) throw Error('중복 키워드를 확인해 주세요. ' + value);
      listKeys.add(key);
    }
  }
  if (!seen.size) throw Error('수집 키워드를 하나 이상 입력해 주세요.');
}

function settingsFromInputs() {
  const settings = {...storedSettings, ...keywords, retentionDays: retentionDays.valueAsNumber};
  if (sourceSelection) settings.enabledSources = [...sourceSelection];
  if (!retentionDays.validity.valid || !Number.isInteger(settings.retentionDays)) {
    throw Error('보관 일수를 1~365 사이의 정수로 입력해 주세요.');
  }
  validateKeywordLists(keywords);
  return settings;
}

function renderKeywords() {
  const query = normalize(search.value) || search.value.trim().toLowerCase();
  for (const button of typeButtons) {
    const type = button.dataset.keywordType;
    button.textContent = names[type] + ' (' + keywords[type].length + ')';
    button.setAttribute('aria-pressed', String(type === keywordType));
  }
  const values = keywords[keywordType];
  const rows = [];
  for (const [index, keyword] of values.entries()) {
    if (query && !normalize(keyword).includes(query) && !keyword.toLowerCase().includes(query)) continue;
    const row = document.createElement('li');
    const label = document.createElement('span');
    label.textContent = keyword;
    const buttons = document.createElement('span');
    buttons.className = 'rss-keyword-row-actions';
    for (const [action, caption] of [['edit', '편집'], ['remove', '삭제']]) {
      const button = document.createElement('button');
      button.type = 'button';
      button.className = 'btn rss-action';
      button.dataset.keywordAction = action;
      button.dataset.keywordIndex = String(index);
      button.textContent = caption;
      button.setAttribute('aria-label', keyword + ' ' + caption);
      buttons.append(button);
    }
    row.append(label, buttons);
    rows.push(row);
  }
  keywordList.replaceChildren(...rows);
  keywordCount.textContent = names[keywordType] + ' ' + values.length + '개'
    + (query ? ' · 검색 결과 ' + rows.length + '개' : '');
}

function resetKeywordEditor() {
  editIndex = null;
  keywordInput.value = '';
  document.getElementById('rss-keyword-input-label').textContent = '새 키워드';
  keywordSubmit.textContent = '추가';
  keywordCancel.hidden = true;
}

function applyKeywordChange(values, message) {
  const draft = {...keywords, [keywordType]: values};
  try {
    validateKeywordLists(draft);
  } catch (error) {
    keywordFeedback.textContent = error.message;
    return false;
  }
  keywords = draft;
  keywordFeedback.textContent = message;
  renderKeywords();
  updateStatus();
  return true;
}

function updateStatus() {
  if (!storedSettings) return;
  try {
    const settings = settingsFromInputs();
    const selected = sourceSelection ? ' · 편집한 수집 대상 ' + sourceSelection.size + '곳' : '';
    status.textContent = '키워드 ' + (settings.direct.length + settings.context.length)
      + '개 · 문맥 단어와 기업명 ' + settings.anchors.length + '개 · 보관 ' + settings.retentionDays + '일' + selected;
    copy.disabled = download.disabled = false;
  } catch (error) {
    status.textContent = error.message;
    copy.disabled = download.disabled = true;
  }
}

async function loadSettings() {
  if (storedSettings || loading) return;
  loading = true;
  status.textContent = '수집 설정을 불러오는 중입니다.';
  try {
    const response = await fetch('./rss-keywords.json', {cache:'no-cache', signal:AbortSignal.timeout(7000)});
    if (!response.ok) throw Error('HTTP ' + response.status);
    const settings = await response.json();
    if (settings.version !== 1 || !Object.keys(names).every(name => Array.isArray(settings[name]))) {
      throw Error('파일 형식이 올바르지 않습니다.');
    }
    const lists = Object.fromEntries(Object.keys(names).map(name => [name, settings[name]]));
    validateKeywordLists(lists);
    storedSettings = settings;
    keywords = lists;
    retentionDays.value = settings.retentionDays ?? defaultRetentionDays;
    fields.disabled = retentionFields.disabled = false;
    renderKeywords();
    renderSourceChoices();
    updateStatus();
  } catch {
    status.textContent = '수집 설정을 불러오지 못했습니다. 후보 목록으로 돌아갔다가 다시 열어 주세요.';
  } finally {
    loading = false;
  }
}

function serializeSettings() {
  return JSON.stringify(settingsFromInputs(), null, 2) + '\n';
}

for (const [view, [button]] of Object.entries(views)) {
  button.addEventListener('click', () => setView(view));
}
retentionDays.addEventListener('input', updateStatus);
document.getElementById('rss-retention-reset').addEventListener('click', () => {
  retentionDays.value = defaultRetentionDays;
  updateStatus();
});
sourceFields.addEventListener('change', () => {
  sourceSelection = new Set(Array.from(sourceList.querySelectorAll('input:checked'), input => input.value));
  updateStatus();
});
for (const button of typeButtons) {
  button.addEventListener('click', () => {
    if (keywordType === button.dataset.keywordType) return;
    keywordType = button.dataset.keywordType;
    search.value = '';
    keywordFeedback.textContent = '';
    resetKeywordEditor();
    renderKeywords();
  });
}
search.addEventListener('input', renderKeywords);
keywordCancel.addEventListener('click', () => {
  resetKeywordEditor();
  keywordFeedback.textContent = '';
  keywordInput.focus();
});
document.getElementById('rss-keyword-form').addEventListener('submit', event => {
  event.preventDefault();
  const value = keywordInput.value.trim();
  if (!value) {
    keywordFeedback.textContent = '키워드를 입력해 주세요.';
    return;
  }
  const values = [...keywords[keywordType]];
  const adding = editIndex === null;
  if (adding) values.push(value);
  else values[editIndex] = value;
  if (applyKeywordChange(values, value + (adding ? ' 추가됨' : ' 수정됨'))) {
    resetKeywordEditor();
    keywordInput.focus();
  }
});
keywordList.addEventListener('click', event => {
  const button = event.target.closest('button[data-keyword-action]');
  if (!button) return;
  const index = Number(button.dataset.keywordIndex);
  const values = [...keywords[keywordType]];
  const value = values[index];
  if (button.dataset.keywordAction === 'edit') {
    editIndex = index;
    keywordInput.value = value;
    document.getElementById('rss-keyword-input-label').textContent = '키워드 편집';
    keywordSubmit.textContent = '수정';
    keywordCancel.hidden = false;
    keywordFeedback.textContent = '';
    keywordInput.focus();
    return;
  }
  values.splice(index, 1);
  if (!applyKeywordChange(values, value + ' 삭제됨')) return;
  if (editIndex === index) resetKeywordEditor();
  else if (editIndex !== null && editIndex > index) editIndex--;
  search.focus();
});
copy.addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(serializeSettings());
    status.textContent = '설정을 복사했습니다. GitHub 편집 화면에 붙여넣어 적용해 주세요.';
  } catch {
    status.textContent = '복사에 실패했습니다. 설정 파일 내려받기를 이용해 주세요.';
  }
});
download.addEventListener('click', () => {
  const url = URL.createObjectURL(new Blob([serializeSettings()], {type:'application/json;charset=utf-8'}));
  const link = document.createElement('a');
  link.href = url;
  link.download = 'rss-keywords.json';
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
});
