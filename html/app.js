// The two puzzles: the circuit board and the password. The server checks every answer.
const box = document.getElementById('game')
let labels = {}
let game = null // { key(code), stop() }

const t = (key, ...args) => {
  let text = labels[key] ?? key
  for (const a of args) text = text.replace('%s', () => a)
  return text
}
function h(tag, props, ...kids) {
  const el = document.createElement(tag)
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null) continue
    if (k === 'class') el.className = v
    else if (k === 'text') el.textContent = v
    else el.setAttribute(k, v)
  }
  for (const kid of kids) if (kid) el.append(kid)
  return el
}
function s(tag, props, ...kids) {
  const el = document.createElementNS('http://www.w3.org/2000/svg', tag)
  for (const [k, v] of Object.entries(props || {})) el.setAttribute(k, v)
  el.append(...kids)
  return el
}
async function post(name, body = {}) {
  try {
    const res = await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(body) })
    return (await res.json()) || {}
  } catch {
    return { ok: false }
  }
}
const sound = name => { post('sound', { name }) }
const keys = (...list) => h('div', { class: 'keys' }, ...list.map(([k, text]) => h('span', {}, h('kbd', { text: k }), ' ' + t(text))))

/* ---------------------------------------------------------------- what both have: time, tries, a line of text and the end */
function frame(kind, seconds, tries, middle, help, keyRow) {
  const time = h('b'), left = h('b', { text: tries }), state = h('div', { class: 'state', role: 'status', text: t(help) })
  const f = { over: false, busy: false }
  box.className = kind
  box.replaceChildren(h('h2', { text: t(kind + '_title') }), ...middle,
    h('div', { class: 'row' }, h('span', { text: t('time') }), time), h('div', { class: 'row' }, h('span', { text: t('tries') }), left), state, keyRow)
  f.say = (text, look) => { state.textContent = (look === 'bad' ? '✕ ' : look === 'good' ? '✓ ' : '') + text; state.className = 'state' + (look ? ' ' + look : '') }
  let wait
  f.end = (how, text) => { // shows how it ended for a moment
    if (f.over) return
    f.over = true
    if (!text) return post('end', { how })
    f.say(text, how === 'solved' ? 'good' : 'bad')
    sound(how === 'solved' ? 'Success' : 'Fail')
    wait = setTimeout(() => post('end', { how }), 1300)
  }
  const till = performance.now() + seconds * 1000
  const tick = () => {
    if (f.over) return
    const n = Math.max(0, Math.ceil((till - performance.now()) / 1000))
    time.textContent = (n <= 10 ? '! ' : '') + n + ' s'
    time.className = n <= 10 ? 'low' : ''
    if (n <= 0 && !f.busy) f.end('failed', t('time_up'))
  }
  tick()
  const timer = setInterval(tick, 200)
  f.stop = () => { f.over = true; clearInterval(timer); clearTimeout(wait) }
  // Sends an answer. wrong(res) shows what was wrong with it.
  f.send = async (value, wrong) => {
    f.busy = true
    const res = await post('try', { value })
    f.busy = false
    if (f.over) return
    if (res.ok) return f.end('solved', t(kind + '_done'))
    if (res.tries !== undefined) left.textContent = res.tries
    if (res.wrong) wrong(res)
    if (res.over) return f.end('failed', t('locked'))
    if (!res.wrong) return f.say(t('again'), 'bad')
    sound(kind === 'circuit' ? 'Error' : 'Bad_Guess')
    f.say(t(kind + '_wrong'), 'bad')
  }
  return f
}

/* ---------------------------------------------------------------- the circuit board: move the blocks until one line runs through */
function circuit({ blocks, start, places, rows, from, to, tries, seconds }) {
  const W = 74, R = 34, SIDE = 46, TALL = rows - places + 1 // a block, a row, both ends, and rows on a block
  const width = SIDE * 2 + W * blocks.length, height = R * rows + 28
  const y = row => 14 + R * (row + 0.5)
  const path = ([a, b]) => `M0 ${R * (a + 0.5)}H16L${W - 16} ${R * (b + 0.5)}H${W}`
  const moved = [...start]
  let at = 0
  const groups = blocks.map((lines, i) => s('g', { class: 'block' }, s('rect', { x: 1.5, y: 1.5, width: W - 3, height: R * TALL - 3, rx: 8 }),
    ...lines.map(l => s('path', { class: 'wire', d: path(l) })),
    ...lines.flatMap(l => [s('circle', { class: 'pin', cx: 5, cy: R * (l[0] + 0.5), r: 5 }), s('circle', { class: 'pin', cx: W - 5, cy: R * (l[1] + 0.5), r: 5 })])))
  const ends = [s('path', { class: 'wire', d: `M14 ${y(from)}H${SIDE}` }), s('path', { class: 'wire', d: `M${width - SIDE} ${y(to)}H${width - 14}` }),
    s('circle', { class: 'pin on', cx: 14, cy: y(from), r: 9 }), s('circle', { class: 'pin on', cx: width - 14, cy: y(to), r: 9 })]
  const lit = s('g'), arrows = s('g')
  const board = s('svg', { width, height, viewBox: `0 0 ${width} ${height}`, role: 'img', 'aria-label': t('circuit_title') }, ...ends, ...groups, lit, arrows)
  const f = frame('circuit', seconds, tries, [board], 'circuit_help', keys(['A D', 'key_block'], ['W S', 'key_move'], ['Enter', 'key_test'], ['X', 'key_stop']))
  const show = () => {
    groups.forEach((g, i) => { g.setAttribute('transform', `translate(${SIDE + W * i} ${14 + R * moved[i]})`); g.setAttribute('class', 'block' + (i === at ? ' at' : '')) })
    const x = SIDE + W * (at + 0.5), top = 14 + R * moved[at], low = top + R * TALL
    arrows.replaceChildren(...[moved[at] > 0 && s('path', { class: 'arrow', d: `M${x - 8} ${top - 3}h16l-8 -9z` }), moved[at] < places - 1 && s('path', { class: 'arrow', d: `M${x - 8} ${low + 3}h16l-8 9z` })].filter(Boolean))
  }
  // Lights the line from the start as far as the current gets.
  const light = () => {
    let row = from
    const parts = [s('path', { class: 'lit', d: `M14 ${y(from)}H${SIDE}` })]
    for (let i = 0; i < blocks.length; i++) {
      const line = blocks[i].find(l => l[0] + moved[i] === row)
      if (!line) return cross(parts, SIDE + W * i, row)
      parts.push(s('path', { class: 'lit', d: path(line), transform: `translate(${SIDE + W * i} ${14 + R * moved[i]})` }))
      row = line[1] + moved[i]
    }
    if (row !== to) return cross(parts, width - SIDE, row)
    lit.replaceChildren(...parts, s('path', { class: 'lit', d: `M${width - SIDE} ${y(to)}H${width - 14}` }))
  }
  const cross = (parts, x, row) => lit.replaceChildren(...parts, s('path', { class: 'cross', d: `M${x - 8} ${y(row) - 8}l16 16m0 -16l-16 16` }))
  show()
  return {
    stop: f.stop,
    key: code => {
      if (f.over || f.busy) return
      const side = { KeyA: -1, ArrowLeft: -1, KeyD: 1, ArrowRight: 1 }[code], move = { KeyW: -1, ArrowUp: -1, KeyS: 1, ArrowDown: 1 }[code]
      if (side && blocks[at + side]) { at += side; sound('Nav') }
      else if (move && moved[at] + move >= 0 && moved[at] + move < places) {
        moved[at] += move
        lit.replaceChildren()
        f.say(t('circuit_help'))
        sound(move < 0 ? 'Move_Circuit_Up' : 'Move_Circuit_Down')
      } else if (code === 'Enter' || code === 'NumpadEnter' || code === 'Space') { sound('Test'); light(); return f.send(moved, () => {}) }
      else if (code === 'KeyX' || code === 'Escape') return f.end('stopped')
      show()
    }
  }
}

/* ---------------------------------------------------------------- the password: letters in the right order. Right ones stay */
function password({ letters, tries, seconds }) {
  const n = letters.length
  const slots = Array(n).fill(-1), fixed = Array(n).fill(false), not = letters.map(() => new Set()) // slots: which letter lies there
  let at = 0
  const tiles = slots.map(() => h('div')), notes = slots.map(() => h('div', { class: 'not' })), pool = letters.map(c => h('div', { text: c }))
  const f = frame('password', seconds, tries, [h('div', { class: 'slots' }, ...tiles.map((e, i) => h('div', { class: 'slot' }, e, notes[i]))), h('div', { class: 'pool' }, ...pool)],
    'password_help', keys(['A D', 'key_letter'], ['Space', 'key_place'], ['Backspace', 'key_back'], ['Enter', 'key_check'], ['X', 'key_stop']))
  const used = i => slots.includes(i)
  const step = by => { // the next letter that is still free
    for (let k = 1; k <= n; k++) { const i = (at + by * k + n * k) % n; if (!used(i)) { at = i; return } }
  }
  const show = () => {
    const next = slots.indexOf(-1)
    tiles.forEach((e, i) => { e.textContent = slots[i] < 0 ? '' : letters[slots[i]]; e.className = 'tile' + (fixed[i] ? ' fixed' : i === next ? ' next' : '') })
    notes.forEach((e, i) => { e.textContent = !fixed[i] && not[i].size ? '✕ ' + [...not[i]].join(' ') : '' })
    pool.forEach((e, i) => { e.className = 'tile' + (used(i) ? ' used' : i === at ? ' at' : '') })
  }
  show()
  return {
    stop: f.stop,
    key: code => {
      if (f.over || f.busy) return
      const next = slots.indexOf(-1)
      if (code === 'KeyA' || code === 'ArrowLeft') { step(-1); sound('Nav') }
      else if (code === 'KeyD' || code === 'ArrowRight') { step(1); sound('Nav') }
      else if (code === 'Space' && next >= 0) { slots[next] = at; if (slots.includes(-1)) step(1); sound('Set_Char'); f.say(t(slots.includes(-1) ? 'password_help' : 'password_full')) }
      else if (code === 'Backspace') {
        for (let i = n - 1; i >= 0; i--) if (slots[i] >= 0 && !fixed[i]) { at = slots[i]; slots[i] = -1; sound('Remove_Char'); break }
      } else if (code === 'Enter' || code === 'NumpadEnter') {
        if (next >= 0) return f.say(t('password_short'), 'bad')
        return f.send(slots.map(i => i + 1), res => {
          slots.forEach((i, k) => {
            if (res.right[k]) fixed[k] = true
            else { not[k].add(letters[i]); slots[k] = -1 }
          })
          if (used(at)) step(1)
          show()
        })
      } else if (code === 'KeyX' || code === 'Escape') return f.end('stopped')
      show()
    }
  }
}

/* ---------------------------------------------------------------- messages and keys */
function close() {
  game?.stop()
  game = null
  box.hidden = true
  box.replaceChildren()
}
window.addEventListener('message', ({ data }) => {
  if (data.action === 'close') close()
  if (data.action === 'open') {
    close()
    labels = data.labels
    game = { circuit, password }[data.kind](data)
    box.hidden = false
  }
})
window.addEventListener('keydown', e => {
  if (!game) return
  e.preventDefault()
  if (!e.repeat || e.code.startsWith('Arrow')) game.key(e.code)
})
