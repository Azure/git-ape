const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const { searchSkills, validatePacks } = require('../../.github/skills/git-ape-skills/scripts/skills');

const root = path.resolve(__dirname, '..', '..');
const skillRoot = path.join(root, '.github', 'community-skills', 'agent-builder');
const skill = fs.readFileSync(path.join(skillRoot, 'SKILL.md'), 'utf8');
const routes = fs.readFileSync(path.join(skillRoot, 'references', 'routes-and-delivery.md'), 'utf8');
const acceptance = fs.readFileSync(path.join(skillRoot, 'references', 'acceptance.md'), 'utf8');
const registry = JSON.parse(fs.readFileSync(path.join(root, '.github', 'skills', 'registry.json'), 'utf8'));

test('agent building and publishing searches discover the opt-in skill, not a core installation', () => {
  for (const query of ['agent building', 'CAF adoption', 'WIQD', 'Agent Framework', 'marketplace readiness']) {
    const matches = searchSkills(registry, query).filter(entry => entry.name === 'agent-builder');
    assert.equal(matches.length, 1, `Missing or duplicated result for ${query}`);
    assert.equal(matches[0].tier, 'community');
    assert.equal(matches[0].bundled, false);
  }
  assert.equal(fs.existsSync(path.join(root, '.github', 'skills', 'agent-builder')), false);
  const docs = fs.readFileSync(path.join(root, 'website', 'docs', 'skills', 'community', 'agent-builder.md'), 'utf8');
  for (const reference of ['routes-and-delivery.md', 'acceptance.md']) {
    assert.ok(docs.includes(`https://github.com/Azure/git-ape/blob/main/.github/community-skills/agent-builder/references/${reference}`));
  }
});

test('agent builder ships all references and resolves WIQD through explicit skill composition', () => {
  for (const [file, text] of [
    ['SKILL.md', skill],
    [path.join('references', 'routes-and-delivery.md'), routes],
    [path.join('references', 'acceptance.md'), acceptance],
  ]) {
    for (const [, target] of text.matchAll(/\[[^\]]*\]\(([^)]+)\)/g)) {
      if (/^https:\/\//.test(target) || target.startsWith('#')) continue;
      const resolved = path.resolve(skillRoot, path.dirname(file), target.split('#')[0]);
      assert.ok(resolved.startsWith(`${skillRoot}${path.sep}`), `External dependency: ${target}`);
      assert.ok(fs.statSync(resolved).isFile(), `Missing reference: ${target}`);
    }
  }
  assert.match(skill, /invoke the available `wiqd` skill for the selected lifecycle operation/);
  assert.match(skill, /If unavailable, block the dependent route/);
  assert.match(skill, /Do not automatically install it/);
});

test('agent-building pack includes the builder and WIQD without bundling either into core', () => {
  const pack = JSON.parse(fs.readFileSync(path.join(root, '.github', 'skill-packs', 'agent-building', 'pack.json'), 'utf8'));
  assert.deepEqual(pack.skills, ['agent-builder', 'wiqd']);
  assert.deepEqual(validatePacks([pack], registry.skills), [pack]);
  assert.deepEqual(registry.packs.find(entry => entry.name === pack.name), pack);
  assert.ok(searchSkills(registry, 'agent-building').some(entry => entry.kind === 'pack' && entry.name === pack.name));
  assert.match(routes, /install only the missing\s+member through the single-skill flow/);
});

test('tool and publication routing cannot equate custom engines, tenant delivery and public certification', () => {
  const prose = `${skill} ${routes}`.replace(/\s+/g, ' ');
  for (const clause of [
    'A justified no-build recommendation is a valid outcome',
    'not WIQD plugin conversion',
    'Do not apply plugin commands to an agent project',
    'Sharing is not submission; submission is not approval',
    'This skill stops at the public submission hand-off',
    'not public-store submission, certification or approval',
    'Do not run `wiqd plugin publish` for public listing',
  ]) {
    assert.ok(prose.includes(clause), `Missing routing boundary: ${clause}`);
  }
});

test('instructional gates separate offline work, approved side effects and unverified behaviour', () => {
  const prose = `${skill} ${routes}`.replace(/\s+/g, ' ');
  for (const clause of [
    'explicit source validation is the default',
    'Do not invoke `wiqd auth login` from an agent',
    'Tenant-wide sharing requires explicit tenant-wide audience confirmation',
    'Any source or ZIP change invalidates its previous package-validation evidence',
    'Reconcile ambiguous remote outcomes before retrying',
    'instructional community skill, not an executable access-control boundary',
    'Do not deploy production Azure',
    'Keep Microsoft 365 lifecycle records separate from Azure deployment `state.json`',
  ]) {
    assert.ok(prose.includes(clause), `Missing safeguard: ${clause}`);
  }
  assert.match(acceptance, /remain unexecuted/);
  assert.match(acceptance, /Structured rubber-duck review/);
});
