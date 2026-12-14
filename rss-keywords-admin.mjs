const panel = document.getElementById('inbox-keywords');
const fields = document.getElementById('rss-keywords-fields');
const status = document.getElementById('rss-keywords-status');
const copy = document.getElementById('rss-copy');
const download = document.getElementById('rss-download');
const names = {direct:'직접 키워드', context:'문맥 키워드', anchors:'문맥 단어·기업명'};
const inputs = Object.fromEntries(Object.keys(names).map(name => [name, document.getElementById('rss-' + name)]));
let loaded = false;
let loading = false;

function normalize(value) {
  return value.normalize('NFKC').toLowerCase().replace(/[^\p{L}\p{N}]/gu, '');
}

function settingsFromInputs() {
  const settings = {version:1};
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
  try {
    const settings = settingsFromInputs();
    status.textContent = '키워드 ' + (settings.direct.length + settings.context.length)
      + '개 · 문맥 단어와 기업명 ' + settings.anchors.length + '개';
    copy.disabled = download.disabled = false;
  } catch (error) {
    status.textContent = error.message;
    copy.disabled = download.disabled = true;
  }
}

async function loadSettings() {
  if (!panel.open || loaded || loading) return;
  loading = true;
  status.textContent = '수집 키워드를 불러오는 중입니다.';
  try {
    const response = await fetch('./rss-keywords.json', {cache:'no-cache', signal:AbortSignal.timeout(7000)});
    if (!response.ok) throw Error('HTTP ' + response.status);
    const settings = await response.json();
    if (settings.version !== 1 || !Object.keys(inputs).every(name => Array.isArray(settings[name]))) {
      throw Error('파일 형식이 올바르지 않습니다.');
    }
    for (const [name, input] of Object.entries(inputs)) input.value = settings[name].join('\n');
    fields.disabled = false;
    loaded = true;
    updateStatus();
  } catch {
    status.textContent = '키워드 파일을 불러오지 못했습니다. 접었다 다시 열어 주세요.';
  } finally {
    loading = false;
  }
}

function serializeSettings() {
  return JSON.stringify(settingsFromInputs(), null, 2) + '\n';
}

panel.addEventListener('toggle', loadSettings);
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
