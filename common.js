/* ============================================================
   common.js — 5e HP Forge v2.0 (2026 redesign)
   Shared across all subpages: dark mode, nav highlight,
   footer year, mobile nav toggle. Loaded as external file
   for CSP compliance (script-src 'self').
   ============================================================ */
(function () {
  'use strict';

  var KEY = 'ddhp_dark';

  function applyDark(on) {
    document.body.classList.toggle('dark', on);
    var btn = document.getElementById('btnDarkToggle');
    if (btn) {
      btn.setAttribute('aria-pressed', String(on));
      btn.textContent = on ? '☀️' : '🌙';
    }
  }

  var stored = null;
  try { stored = localStorage.getItem(KEY); } catch (err) { }
  applyDark(stored === 'true');

  document.addEventListener('DOMContentLoaded', function () {
    var toggle = document.getElementById('btnDarkToggle');
    if (toggle) {
      toggle.addEventListener('click', function () {
        var on = !document.body.classList.contains('dark');
        applyDark(on);
        try { localStorage.setItem(KEY, String(on)); } catch (err) { }
      });
    }

    /* Auto-update footer year */
    var fy = document.getElementById('footerYear');
    if (fy) fy.textContent = new Date().getFullYear();

    /* Mark current page's nav link */
    var here = location.pathname.split('/').pop();
    var links = document.querySelectorAll('.site-nav a');
    for (var i = 0; i < links.length; i++) {
      var target = links[i].getAttribute('href') || '';
      if (target === here || (here === '' && (target === '/' || target === './'))) {
        links[i].classList.add('current');
        links[i].setAttribute('aria-current', 'page');
      }
    }

    /* Sync dark mode across tabs */
    window.addEventListener('storage', function (e) {
      if (e.key === KEY) applyDark(e.newValue === 'true');
    });
  });
})();
