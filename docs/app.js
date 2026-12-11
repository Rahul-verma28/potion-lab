// Conditionally load popover polyfill only if native Popover API is missing.
if (!Object.hasOwn(HTMLElement.prototype, 'popover')) {
  import('https://unpkg.com/@oddbird/popover-polyfill@latest/dist/popover.min.js');
}

// Responsive navigation bar measurement (Modern Web Guidance pattern).
(function initNavbar() {
  const header = document.querySelector('.site-header');
  const inner = header?.querySelector('.header-inner');
  const menu = document.getElementById('site-menu');
  if (!header || !inner || !menu) return;

  let wasWide = null;
  function updateNavLayout() {
    header.classList.add('is-measuring');
    header.classList.add('is-wide');
    menu.removeAttribute('popover');

    const wide = inner.scrollWidth <= inner.clientWidth;
    if (!wide) {
      header.classList.remove('is-wide');
      menu.setAttribute('popover', 'auto');
    }

    if (wasWide !== wide) {
      wasWide = wide;
    }
    requestAnimationFrame(() => header.classList.remove('is-measuring'));
  }

  const ro = new ResizeObserver(updateNavLayout);
  ro.observe(header);
  ro.observe(menu);
  updateNavLayout();
})();

// World Theme Switcher (mirrors the 3 themes inside Potion Lab).
(function initWorlds() {
  const buttons = document.querySelectorAll('[data-set-world]');
  if (!buttons.length) return;

  function applyWorld(world) {
    if (world === 'study') {
      document.documentElement.removeAttribute('data-world');
    } else {
      document.documentElement.setAttribute('data-world', world);
    }
    buttons.forEach((btn) => {
      btn.setAttribute('aria-pressed', btn.dataset.setWorld === world ? 'true' : 'false');
    });
  }

  buttons.forEach((btn) => {
    btn.addEventListener('click', () => applyWorld(btn.dataset.setWorld));
  });
})();

// Playable Mini Potion Puzzle Demo directly on the webpage.
(function initMiniPuzzle() {
  const row = document.getElementById('mini-bottle-row');
  const statusEl = document.getElementById('mini-status');
  const resetBtn = document.getElementById('mini-reset');
  if (!row || !statusEl || !resetBtn) return;

  const COLORS = {
    emerald: 'linear-gradient(180deg, #43d3a2, #009e73 45%, #006b4e)',
    amber: 'linear-gradient(180deg, #ffd166, #e69f00 45%, #b57800)',
    sky: 'linear-gradient(180deg, #8ad4f5, #56b4e9 45%, #2b83b8)',
  };

  const INITIAL = [
    ['emerald', 'amber', 'sky', 'emerald'],
    ['sky', 'emerald', 'amber', 'sky'],
    ['amber', 'sky', 'emerald', 'amber'],
    [],
    [],
  ];

  let tubes = [];
  let selected = -1;
  let moves = 0;

  function cloneInitial() {
    return INITIAL.map((t) => [...t]);
  }

  function isSolvedTube(t) {
    return t.length === 4 && t.every((c) => c === t[0]);
  }

  function isWon() {
    return tubes.every((t) => t.length === 0 || isSolvedTube(t));
  }

  function topRun(t) {
    if (!t.length) return 0;
    const top = t[t.length - 1];
    let n = 0;
    for (let i = t.length - 1; i >= 0 && t[i] === top; i--) n++;
    return n;
  }

  function pour(from, to) {
    if (from === to) return false;
    const src = tubes[from];
    const dst = tubes[to];
    if (!src.length || dst.length >= 4) return false;
    const color = src[src.length - 1];
    if (dst.length && dst[dst.length - 1] !== color) return false;
    const room = 4 - dst.length;
    const count = Math.min(topRun(src), room);
    for (let i = 0; i < count; i++) {
      dst.push(src.pop());
    }
    moves++;
    return true;
  }

  function render(shakeIdx = -1) {
    row.innerHTML = '';
    tubes.forEach((tube, idx) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'bottle-btn';
      if (isSolvedTube(tube)) btn.classList.add('is-solved');
      if (idx === shakeIdx) btn.classList.add('is-shake');
      btn.setAttribute('aria-pressed', idx === selected ? 'true' : 'false');
      btn.setAttribute(
        'aria-label',
        `Bottle ${idx + 1}: ${tube.length ? tube.join(', ') : 'empty'}`
      );

      tube.forEach((color) => {
        const unit = document.createElement('span');
        unit.className = 'potion-unit';
        unit.style.background = COLORS[color];
        btn.appendChild(unit);
      });

      btn.addEventListener('click', () => handleTap(idx));
      row.appendChild(btn);
    });

    if (isWon()) {
      statusEl.textContent = `Solved in ${moves} moves! Golden corks sealed!`;
    } else if (selected !== -1) {
      statusEl.textContent = `Moves: ${moves} — Tap another bottle to pour`;
    } else {
      statusEl.textContent = `Moves: ${moves} — Tap a bottle to pick up`;
    }
  }

  function handleTap(idx) {
    if (isWon()) return;
    if (selected === -1) {
      if (!tubes[idx].length) {
        render(idx);
        return;
      }
      selected = idx;
      render();
      return;
    }
    if (selected === idx) {
      selected = -1;
      render();
      return;
    }
    const ok = pour(selected, idx);
    selected = -1;
    render(ok ? -1 : idx);
  }

  function reset() {
    tubes = cloneInitial();
    selected = -1;
    moves = 0;
    render();
  }

  resetBtn.addEventListener('click', reset);
  reset();
})();
