'use strict';

const fs = require('node:fs');

function words(value) {
  return (String(value || '').normalize('NFKC').toLowerCase().match(/[가-힣a-z0-9]+/g) || []);
}

function features(article) {
  const counts = new Map();
  for (const [value, weight] of [[article.title, 3], [article.summary, 1]]) {
    const tokens = words(value).slice(0, weight === 3 ? 40 : 45);
    for (const token of tokens) {
      if (token.length < 2) continue;
      const keys = ['w:' + token];
      for (let width = 2; width <= 4; width++) {
        for (let i = 0; i + width <= token.length; i++) keys.push('c:' + token.slice(i, i + width));
      }
      for (const key of keys) counts.set(key, Math.max(weight, counts.get(key) || 0));
    }
  }
  return counts;
}

function archiveRows(rows) {
  const result = [];
  const seenTitles = new Set();
  const seenUrls = new Set();
  for (const row of [...rows].sort((a, b) => a.period.localeCompare(b.period))) {
    const title = words(row.title).join('');
    if (!title || seenTitles.has(title) || (row.url && seenUrls.has(row.url))) continue;
    const grams = new Set();
    for (let i = 0; i + 3 <= title.length; i++) grams.add(title.slice(i, i + 3));
    if (grams.size >= 12 && result.some(other => {
      if (Math.abs(other.grams.size - grams.size) > 12) return false;
      let shared = 0;
      for (const key of grams) if (other.grams.has(key)) shared++;
      return 2 * shared / (other.grams.size + grams.size) >= 0.82;
    })) continue;
    seenTitles.add(title);
    if (row.url) seenUrls.add(row.url);
    result.push({...row, grams});
  }
  return result;
}

function train(rows) {
  const labels = [...new Set(rows.map(row => row.category))].sort();
  const documents = rows.map(features);
  const frequency = new Map();
  for (const doc of documents) for (const key of doc.keys()) frequency.set(key, (frequency.get(key) || 0) + 1);
  const vocabulary = new Map();
  for (const [key, count] of frequency) {
    if (count >= 2) vocabulary.set(key, [vocabulary.size, Math.log((rows.length + 1) / (count + 1)) + 1]);
  }
  function encode(doc) {
    const values = new Map();
    let sum = 0;
    for (const [key, count] of doc) {
      const word = vocabulary.get(key);
      if (!word) continue;
      const weight = word[1] * (count === 3 ? 2.5 : 1);
      values.set(word[0], weight);
      sum += weight * weight;
    }
    if (sum) for (const [key, value] of values) values.set(key, value / Math.sqrt(sum));
    return values;
  }

  const encoded = documents.map(encode);
  const weights = labels.map(() => new Float64Array(vocabulary.size));
  const bias = new Float64Array(labels.length);
  const expected = rows.map(row => labels.indexOf(row.category));
  const classSizes = labels.map((_, index) => expected.filter(label => label === index).length);
  function probabilities(vector) {
    const scores = weights.map((category, index) => {
      let score = bias[index];
      for (const [key, value] of vector) score += category[key] * value;
      return score;
    });
    const peak = Math.max(...scores);
    const exp = scores.map(score => Math.exp(score - peak));
    const sum = exp.reduce((total, score) => total + score, 0);
    return exp.map(score => score / sum);
  }
  if (rows.length >= 30 && labels.length >= 2) {
    for (let pass = 0; pass < 26; pass++) {
      for (let step = 0; step < rows.length; step++) {
        const index = (pass * 29 + (pass % 2 ? rows.length - 1 - step : step)) % rows.length;
        const vector = encoded[index];
        if (!vector.size) continue;
        const actual = expected[index];
        const probs = probabilities(vector);
        const classWeight = Math.max(0.6, Math.min(2, Math.sqrt(rows.length / (labels.length * classSizes[actual]))));
        const rate = classWeight * 0.27 / (1 + pass * 0.06);
        for (let label = 0; label < labels.length; label++) {
          const gradient = rate * ((label === actual ? 1 : 0) - probs[label]);
          bias[label] += gradient;
          for (const [key, value] of vector) weights[label][key] += gradient * value;
        }
      }
    }
  }

  return function recommend(article) {
    const vector = encode(features(article));
    if (!vector.size || rows.length < 30 || labels.length < 2) return null;
    const ranked = probabilities(vector).map((score, index) => ({score, label:labels[index], count:classSizes[index]}))
      .sort((a, b) => b.score - a.score);
    const neighbours = encoded.map((other, index) => {
      let similarity = 0;
      for (const [key, value] of vector) similarity += (other.get(key) || 0) * value;
      return {similarity, label:rows[index].category};
    }).sort((a, b) => b.similarity - a.similarity).slice(0, 3);
    return {model:ranked[0], margin:ranked[0].score - ranked[1].score, neighbours};
  };
}

function neighbourChoice(result, threshold) {
  if (!result) return null;
  const eligible = result.neighbours.filter(item => item.similarity >= threshold);
  const vote = new Map();
  for (const item of eligible) vote.set(item.label, (vote.get(item.label) || 0) + 1);
  const label = [...vote].find(([, count]) => count >= 2);
  return label ? {label:label[0], count:label[1], total:eligible.length} : null;
}

function decide(result, mode, threshold) {
  const neighbour = neighbourChoice(result, threshold.similarity);
  if (!neighbour) return null;
  if (mode === 'similarity') return neighbour.label;
  const model = result.model;
  return model.label === neighbour.label && model.count >= 8 &&
    model.score >= threshold.probability && result.margin >= threshold.margin ? model.label : null;
}

function assess(records, mode, threshold) {
  const result = {correct:0, wrong:0, review:0, newCorrect:0, newWrong:0};
  for (const {article, recommendation} of records) {
    const byRule = !article.reviewNeeded && article.ruleCategory !== '기타';
    const label = byRule ? article.ruleCategory : mode === 'rules' ? null : decide(recommendation, mode, threshold);
    if (!label) result.review++;
    else if (label === article.category) {
      result.correct++;
      if (!byRule) result.newCorrect++;
    } else {
      result.wrong++;
      if (!byRule) result.newWrong++;
    }
  }
  return result;
}

function validate(rows) {
  const dates = [...new Set(rows.map(row => row.period))].sort();
  if (dates.length < 9) throw Error('Not enough distinct editions for chronological verification');
  const validateAfter = dates[Math.floor(dates.length * 0.6)];
  const testAfter = dates[Math.floor(dates.length * 0.8)];
  const trainBefore = boundary => train(rows.filter(row => row.period < boundary));
  const tuningModel = trainBefore(validateAfter);
  const testModel = trainBefore(testAfter);
  // Use titles alone on holdouts: older edition summaries may contain editorial interpretations.
  function records(input, recommend) {
    return input.map(article => ({article, recommendation:article.reviewNeeded ?
      recommend({title:article.title}) : null}));
  }
  const tuning = records(rows.filter(row => row.period >= validateAfter && row.period < testAfter), tuningModel);
  const test = records(rows.filter(row => row.period >= testAfter), testModel);
  const choices = [];
  for (const similarity of [0.16, 0.22, 0.28, 0.34, 0.40]) {
    for (const probability of [0.27, 0.35, 0.45, 0.55, 0.65]) {
      for (const margin of [0.08, 0.12, 0.18]) choices.push({similarity, probability, margin});
    }
  }
  const report = {};
  for (const mode of ['rules','similarity','hybrid']) {
    const best = choices.map(threshold => ({threshold, score:assess(tuning, mode, threshold)}))
      .filter(choice => choice.score.newWrong === 0)
      .sort((a, b) => b.score.newCorrect - a.score.newCorrect || b.threshold.similarity - a.threshold.similarity ||
        b.threshold.probability - a.threshold.probability || b.threshold.margin - a.threshold.margin)[0];
    report[mode] = {threshold:best?.threshold || {similarity:1.01,probability:1.01,margin:1.01},
      tuning:best?.score, test:assess(test, mode, best?.threshold || {similarity:1.01,probability:1.01,margin:1.01})};
  }
  return {articles:rows.length,tuningCount:tuning.length,testCount:test.length,validateAfter,testAfter,report};
}

// Lowest similarity in the validation grid; used only to show suggestions, never to auto-classify.
const SUGGESTION_SIMILARITY = 0.16;
// Past editions: below 35% the model was right about half the time; at 35%+ about 60%. Hide weaker guesses.
const SUGGESTION_PROBABILITY = 0.35;

function recommendAll(rows, candidates, threshold, active) {
  const recommend = train(rows);
  return candidates.map(candidate => {
    const prediction = recommend(candidate);
    if (!prediction) return {url:candidate.url,category:'기타',reviewNeeded:true,classificationReason:'유사 기사·모델 근거 부족'};
    const automatic = active ? decide(prediction, 'hybrid', threshold) : null;
    const similar = neighbourChoice(prediction, active ? threshold.similarity : SUGGESTION_SIMILARITY);
    const model = prediction.model;
    // Similar-article votes alone were right less than half the time, so they only back up the model.
    const suggested = model.score >= SUGGESTION_PROBABILITY;
    const details = [
      suggested && '분류 모델 · ' + model.label + ' ' + Math.round(model.score * 100) + '%',
      suggested && similar?.label === model.label && '유사 기사 ' + similar.total + '건 중 ' + similar.count + '건 같은 분류'
    ].filter(Boolean);
    if (automatic) return {url:candidate.url,category:automatic,reviewNeeded:false,classificationReason:details.join(' / ')};
    return {url:candidate.url,category:'기타',reviewNeeded:true,classificationReason:details.length ? '추천 · ' + details.join(' / ') : '유사 기사·모델 근거 부족'};
  });
}

const payload = JSON.parse(fs.readFileSync(0, 'utf8').replace(/^\uFEFF/, ''));
const rows = archiveRows(payload.archive);
const mode = process.argv[2];
if (mode === 'validate') {
  process.stdout.write(JSON.stringify(validate(rows)));
} else if (mode === 'auto') {
  // Re-check on past editions every run. Auto-classify only when the hybrid made no new mistakes
  // on either holdout and actually helped on the latest one; otherwise only show suggestions.
  const report = validate(rows);
  const hybrid = report.report.hybrid;
  const active = Boolean(hybrid.tuning && hybrid.test.newWrong === 0 && hybrid.test.newCorrect > 0);
  const results = recommendAll(rows, payload.candidates, hybrid.threshold, active);
  process.stdout.write(JSON.stringify({active, threshold:hybrid.threshold, validation:report, results}));
} else {
  throw Error('Unknown classification command');
}
