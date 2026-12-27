// The page at a board and the score on the screen. The server decides everything.
const root = document.getElementById('app')
const hud = document.getElementById('hud')
const S = { labels: {}, config: {}, data: null, bet: 0, legs: 1, sets: 1, busy: false, err: null }
let clockTimer = null, poll = null, shown = false, paused = false

const t = (key, ...args) => {
  let text = S.labels[key] ?? key
  for (const a of args) text = text.replace('%s', () => a)
  return text
}
const money = n => '$' + Number(n || 0).toLocaleString('en-US')
const list = v => Array.isArray(v) ? v : []

function h(tag, props, ...kids) {
  const el = document.createElement(tag)
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null) continue
    if (k === 'class') el.className = v
    else if (k === 'text') el.textContent = v
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v)
    else if (k.includes('-') || k === 'role') el.setAttribute(k, v)
    else el[k] = v
  }
  for (const kid of kids.flat()) if (kid) el.append(kid)
  return el
}
function icon(...paths) {
  const NS = 'http://www.w3.org/2000/svg', el = document.createElementNS(NS, 'svg')
  el.setAttribute('viewBox', '0 0 24 24')
  el.setAttribute('class', 'icon')
  el.setAttribute('aria-hidden', 'true')
  for (const d of paths) {
    const p = document.createElementNS(NS, 'path')
    p.setAttribute('d', d)
    el.append(p)
  }
  return el
}
const CLOSE = ['M6 6l12 12M18 6L6 18']
const TARGET = ['M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18', 'M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8', 'M12 12h.01']

async function post(name, body = {}) {
  try {
    const res = await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(body) })
    return (await res.json()) || {}
  } catch {
    return { ok: false, err: 'err_generic' }
  }
}

/* ------------------------------------------------------------ the page */
async function refresh() {
  const res = await post('page')
  if (root.hidden || !res.ok || JSON.stringify(res) === JSON.stringify(S.data)) return
  S.data = res
  draw()
}
async function ask(name, body) {
  if (S.busy) return
  S.busy = true
  const res = await post(name, body)
  S.busy = false
  if (root.hidden || res.ok) return
  S.err = t(res.err || 'err_generic', res.arg ?? '')
  draw()
  refresh()
}
const fact = (label, value) => h('div', { class: 'fact' }, h('span', { text: label }), h('b', { text: value }))
const btn = (text, onclick, cls = '', disabled = false) => h('button', { class: 'btn ' + cls, text, onclick, disabled })
const choice = (label, key) => h('div', { class: 'field' }, h('span', { text: label }), h('div', { class: 'seg', role: 'group', 'aria-label': label },
  list(S.config[key]).map(v => h('button', { text: String(v), 'aria-pressed': String(v === S[key]), onclick: () => { S[key] = v; draw() } }))))

function offer(o) {
  return h('section', { class: 'card open' },
    h('b', { text: o.mine ? t('waiting') : t('looking', o.name) }),
    fact(t('bet'), o.bet ? money(o.bet) : t('no_bet')), o.bet ? fact(t('pot'), money(o.bet * 2)) : null,
    fact(t('legs'), String(o.legs)), fact(t('sets'), String(o.sets)),
    h('div', { class: 'acts' }, o.mine ? btn(t('stop_waiting'), () => ask('leave'))
      : btn(o.bet ? t('play_for', money(o.bet)) : t('play'), () => ask('join', { id: o.id }), 'go', o.bet > S.data.money)),
    !o.mine && o.bet > S.data.money ? h('p', { class: 'help', text: t('err_money') }) : null)
}
function setUp() {
  const c = S.config
  const input = h('input', { type: 'number', id: 'bet', min: 0, max: c.maxBet, step: 50, value: S.bet, oninput: e => { S.bet = Math.max(0, Math.min(c.maxBet, Math.floor(Number(e.target.value) || 0))) } })
  return h('section', { class: 'card' }, h('b', { text: t('new_game') }),
    c.maxBet > 0 ? h('label', { class: 'field' }, h('span', { text: `${t('bet')} (${t('up_to', money(c.maxBet))})` }), input) : null,
    c.maxBet > 0 ? h('p', { class: 'help', text: t('bet_help') }) : null,
    choice(t('legs'), 'legs'), choice(t('sets'), 'sets'),
    h('div', { class: 'acts' }, btn(t('find'), () => ask('host', { bet: S.bet, legs: S.legs, sets: S.sets }), 'go'), c.practice ? btn(t('practice'), () => ask('practice')) : null))
}
function draw() {
  const d = S.data
  if (!d) return
  const active = [...root.querySelectorAll('button, input')].indexOf(document.activeElement), said = document.activeElement?.textContent
  root.replaceChildren(
    h('header', { class: 'head' }, h('span', { class: 'logo' }, icon(...TARGET)), h('div', {}, h('h1', { text: t('title') }), h('small', { text: d.name })),
      h('button', { class: 'x', title: t('close'), 'aria-label': t('close'), onclick: () => post('close') }, icon(...CLOSE))),
    h('div', { class: 'body' },
      S.err ? h('p', { class: 'err', text: S.err, role: 'alert' }) : null,
      d.playing ? h('p', { text: t('in_use') }) : d.open ? offer(d.open) : setUp(),
      h('p', { class: 'help', text: [t('rules', S.config.points), S.config.double ? t('rules_double') : ''].join(' ') }),
      h('p', { class: 'help', text: t('how') })))
  const again = active >= 0 && root.querySelectorAll('button, input')[active]
  if (again && again.textContent === said) again.focus({ preventScroll: true })
}

/* ------------------------------------------------------------ the score */
const RING = { triple: 'T', double: 'D' }
const dartName = d => d.ring === 'miss' ? t('miss') : d.ring === 'bull' || d.ring === 'outer' ? t(d.ring) : (RING[d.ring] || '') + d.n
function panel(d) {
  clearInterval(clockTimer)
  const s = d.state
  shown = !!s
  hud.className = ['right', 'left', 'top-left'].includes(d.position) ? d.position : 'right'
  hud.hidden = !shown || paused
  if (!s) return hud.replaceChildren()
  const clock = h('span', { class: 'clock' })
  if (s.left > 0) {
    const till = performance.now() + s.left
    const tick = () => {
      const sec = Math.max(0, Math.ceil((till - performance.now()) / 1000))
      clock.textContent = s.waiting ? `${Math.floor(sec / 60)}:${String(sec % 60).padStart(2, '0')}` : String(sec)
      clock.classList.toggle('low', !s.waiting && sec <= 5)
    }
    tick()
    clockTimer = setInterval(tick, 250)
  }
  const leave = d.command ? h('small', { text: t('leave_hint', d.command) }) : null
  if (s.waiting) return hud.replaceChildren(h('div', { class: 'top' }, h('h3', { text: t('waiting') }), clock), fact(t('bet'), s.bet ? money(s.bet) : t('no_bet')), h('small', { text: t('wait_help') }), leave || '')
  const mine = s.turn === s.side, darts = list(s.darts), say = list(s.say)
  hud.replaceChildren(
    h('div', { class: 'top' }, h('h3', { text: s.bet ? t('playing_for', money(s.bet * 2)) : t('title') }), clock),
    ...list(s.names).map((name, i) => h('div', { class: 'side' + (s.turn === i + 1 ? ' turn' : '') }, h('span', { class: 'mark', text: s.turn === i + 1 ? '▸' : '' }),
      h('span', { class: 'who' }, name, s.names.length > 1 ? h('small', { text: (s.setsTo > 1 ? `${t('sets')} ${s.sets[i]}/${s.setsTo}  ` : '') + `${t('legs')} ${s.legs[i]}/${s.legsTo}` }) : null),
      h('span', { class: 'left', text: s.phase === 'bull' ? '–' : String(s.points[i]) }))),
    s.phase === 'bull' ? '' : h('div', { class: 'darts' }, [0, 1, 2].map(i => darts[i] ? h('div', { class: 'dart hit' }, h('b', { text: String(darts[i].points) }), h('small', { text: dartName(darts[i]) })) : h('div', { class: 'dart' }))),
    say.length ? h('p', { class: 'say', text: t(...say) }) : '',
    h('small', { text: mine ? t('controls') : t('their_turn', s.names[s.turn - 1]) }),
    !mine && leave || '')
}

window.addEventListener('message', ({ data }) => {
  if (data.labels) S.labels = data.labels
  if (data.action === 'open') {
    S.config = data.config
    S.data = data.data
    S.err = null
    S.bet = data.config.bet
    if (!list(S.config.legs).includes(S.legs)) S.legs = S.config.legs[0]
    if (!list(S.config.sets).includes(S.sets)) S.sets = S.config.sets[0]
    root.hidden = false
    draw()
    clearInterval(poll)
    poll = setInterval(() => { if (document.activeElement?.id !== 'bet' && !S.busy) refresh() }, 3000)
  } else if (data.action === 'close') {
    root.hidden = true
    clearInterval(poll)
  } else if (data.action === 'panel') panel(data)
  else if (data.action === 'hide') { paused = data.hidden === true; hud.hidden = !shown || paused }
})
window.addEventListener('keydown', e => { if (e.key === 'Escape' && !root.hidden) post('close') })
