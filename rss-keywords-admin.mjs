const panel = document.getElementById('inbox-rss-settings');
const workspace = document.getElementById('inbox-workspace');
const listButton = document.getElementById('inbox-view-candidates');
const settingsButton = document.getElementById('inbox-view-rss');
const addButton = document.getElementById('inbox-start-add');
const sourceFields = document.getElementById('rss-source-fields');
const sourceList = document.getElementById('rss-source-list');
const sourceStatus = document.getElementById('rss-source-status');
const fields = document.getElementById('rss-keywords-fields');
const status = document.getElementById('rss-keywords-status');
const copy = document.getElementById('rss-copy');
const download = document.getElementById('rss-download');

const names = {direct:'직접 키워드', context:'문맥 키워드', anchors:'문맥 단어·기업명'};
const inputs = Object.fromEntries(Object.keys(names).map(name => [name, document.getElementById('rss-' + name)]));
let storedSettings;
let loading = false;
let sources = [];
let feedReceived;
let sourceSelection;

function setView(showSettings) {
  workspace.hidden = showSettings;
  panel.hidden = !showSettings;
  addButton.hidden = showSettings;
  listButton.setAttribute('aria-pressed', String(!showSettings));
  settingsButton.setAttribute('aria-pressed', String(showSettings));
  if (showSettings) loadSettings();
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

function settingsFromInputs() {
  const settings = {...storedSettings};
  if (sourceSelection) settings.enabledSources = [...sourceSelection];
  const seen = new Set();
  for (const [name, input] of Object.entries(inputs)) {
    const values = input.value.split(/\r?\n/).map(value => value.trim()).filter(Boolean);
    if (values.length > 300) throw Error(names[name] + '은 최대 300개까지 입력할 수 있어요.');
    const listKeys = name === 'anchors' ? new Set() : seen;
    for (const value of values) {
      const key = name === 'direct' && value === '[인사]' ? value : normalize(value);
      if ([...key].length < 2 || value.length > 60) {
        throw Error(names[name] + '에서 검색할 글자가 2개 미만이거나 60자를 넘긴 항목을 확인해 주세요.');
      }
      if (listKeys.has(key)) throw Error('중복 키워드를 확인해 주세요. ' + value);
      listKeys.add(key);
    }
    settings[name] = values;
  }
  if (!seen.size) throw Error('수집 키워드를 하나 이상 입력해 주세요.');
  return settings;
}

function updateStatus() {
  if (!storedSettings) return;
  try {
    const settings = settingsFromInputs();
    const selected = sourceSelection ? ' · 편집한 수집 대상 ' + sourceSelection.size + '곳' : '';
    status.textContent = '키워드 ' + (settings.direct.length + settings.context.length)
      + '개 · 문맥 단어와 기업명 ' + settings.anchors.length + '개' + selected;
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
    if (settings.version !== 1 || !Object.keys(inputs).every(name => Array.isArray(settings[name]))) {
      throw Error('파일 형식이 올바르지 않습니다.');
    }
    storedSettings = settings;
    for (const [name, input] of Object.entries(inputs)) input.value = settings[name].join('\n');
    fields.disabled = false;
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

listButton.addEventListener('click', () => setView(false));
settingsButton.addEventListener('click', () => setView(true));
sourceFields.addEventListener('change', () => {
  sourceSelection = new Set(Array.from(sourceList.querySelectorAll('input:checked'), input => input.value));
  updateStatus();
});
fields.addEventListener('input', updateStatus);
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
