// 網頁版配樂：播到哪首才下載 music/<代號>.mp3，交給瀏覽器解碼並無縫循環。
// Godot 的 scripts/Sfx.gd 會呼叫 play / warm / fresh / on；循環點由 data/music.json 帶進來。
(function () {
  var touch = window.matchMedia && matchMedia('(pointer: coarse)').matches, KEEP = touch ? 2 : 3;
  var ctx = null, out = null, on = true, cur = null, want = 0, bytes = {}, bufs = {}, used = [], pos = {}, err = {};
  function ac() {
    if (ctx) return ctx;
    var C = window.AudioContext || window.webkitAudioContext; if (!C) return null;
    ctx = new C(); out = ctx.createGain(); out.gain.value = on ? 1 : 0; out.connect(ctx.destination); return ctx;
  }
  function wake() { if (ctx && ctx.state !== 'running' && !document.hidden) ctx.resume().catch(function () {}); }
  ['pointerdown', 'pointerup', 'touchend', 'keydown'].forEach(function (e) { document.addEventListener(e, wake, true); });
  document.addEventListener('visibilitychange', function () { if (!ctx) return; if (document.hidden) ctx.suspend().catch(function () {}); else wake(); });

  function get(n) {
    if (!bytes[n]) bytes[n] = fetch('music/' + n + '.mp3').then(function (r) { if (!r.ok) throw new Error('music ' + r.status); return r.arrayBuffer(); }).catch(function (e) { delete bytes[n]; throw e; });
    return bytes[n];
  }
  function decode(b) {      // 手機用 32 kHz 解碼，記憶體少三分之一
    var C = window.OfflineAudioContext || window.webkitOfflineAudioContext, d = touch && C ? new C(2, 1, 32000) : ctx;
    return new Promise(function (ok, no) { var p = d.decodeAudioData(b.slice(0), ok, no); if (p && p.then) p.then(ok, no); });
  }
  function load(n) {
    if (!bufs[n]) bufs[n] = get(n).then(decode).catch(function (e) { delete bufs[n]; throw e; });
    used = used.filter(function (k) { return k !== n; }); used.push(n);
    while (used.length > KEEP) { var i = used.findIndex(function (k) { return k !== n && !(cur && cur.n === k); }); if (i < 0) break; delete bufs[used[i]]; used.splice(i, 1); }
    return bufs[n];
  }
  function where(c) { var t = c.from + Math.max(0, ctx.currentTime - c.t0); return c.loop >= 0 && t > c.end ? c.loop + (t - c.end) % (c.end - c.loop) : t; }
  function fade(c, s) { var t = ctx.currentTime, g = c.g.gain, v = g.value; g.cancelScheduledValues(t); g.setValueAtTime(v, t); g.linearRampToValueAtTime(0, t + s); try { c.s.stop(t + s + 0.05); } catch (e) {} }
  function leave() { if (cur) { pos[cur.n] = where(cur); fade(cur, 0.7); cur = null; } }

  window.shMusic = {
    play: function (n, loop, len, from, vol) {
      if (!ac()) return; var my = ++want; wake();
      load(n).then(function (b) {
        if (my !== want) return; leave();
        var s = ctx.createBufferSource(), g = ctx.createGain(), t = ctx.currentTime + 0.02, end = Math.min(len || b.duration, b.duration), at = from >= 0 ? from : pos[n] || 0;
        s.buffer = b; if (loop >= 0) { s.loop = true; s.loopStart = loop; s.loopEnd = end; }
        g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + (from >= 0 ? 0.25 : 0.8));
        s.connect(g); g.connect(out); s.start(t, at < b.duration ? at : 0); cur = { n: n, s: s, g: g, t0: t, from: at, loop: loop, end: end }; delete err[n];
      }).catch(function () {      // 網路不穩：上一首淡出，三秒後再試，最多三次
        if (my !== want) return; leave(); err[n] = (err[n] || 0) + 1;
        if (err[n] < 4) setTimeout(function () { if (my === want) window.shMusic.play(n, loop, len, from, vol); }, 3000);
      });
    },
    warm: function (n) { if (ac()) load(n).catch(function () {}); },
    fresh: function () { pos = {}; },
    on: function (v) { on = !!v; if (out) out.gain.setTargetAtTime(on ? 1 : 0, ctx.currentTime, 0.05); },
    state: function () { return { n: cur && cur.n, at: cur ? where(cur) : 0, on: on, ctx: ctx && ctx.state, decoded: used.slice(), out: out }; }
  };
})();
