// 讓遊戲填滿整個螢幕：直拿手機時把畫面轉 90 度、避開瀏海、第一次點擊進全螢幕。
// shRot() 會被引擎的畫布尺寸與觸控換算用到（tools/build_web.sh 匯出後會把呼叫點接進 index.js）。
(function () {
  var touch = window.matchMedia && matchMedia('(pointer: coarse)').matches, doc = document, el = doc.documentElement, box = null, auto = touch, last = 0;
  window.shRot = function () { return touch && window.innerHeight > window.innerWidth * 1.05; };
  window.shTurn = function (canvas) {      // 引擎每次更新畫布大小時呼叫
    var r = window.shRot(), t = r ? 'rotate(90deg)' : '', x = r ? window.innerWidth + 'px' : '0px';
    if (canvas.style.transform !== t) canvas.style.transform = t; if (canvas.style.left !== x) canvas.style.left = x;
  };
  window.shPos = function (evt, rect, canvas) {      // 螢幕座標 → 畫布座標（畫面轉了 90 度的時候）
    return [(evt.clientY - rect.top) * canvas.width / rect.height, (rect.right - evt.clientX) * canvas.height / rect.width];
  };
  function isFull() { return doc.fullscreenElement || doc.webkitFullscreenElement; }
  function can() { return !!(doc.fullscreenEnabled || doc.webkitFullscreenEnabled) && !!(el.requestFullscreen || el.webkitRequestFullscreen); }
  function lock() { try { if (screen.orientation && screen.orientation.lock) screen.orientation.lock('landscape').catch(function () {}); } catch (e) {} }
  function full() {
    if (!can()) return; last = Date.now(); var f = el.requestFullscreen || el.webkitRequestFullscreen;
    try { var p = f.call(el, { navigationUI: 'hide' }); if (p && p.then) p.then(lock).catch(function () {}); else lock(); } catch (e) {}
  }
  window.shFit = {
    can: can,
    full: function () {      // 規則頁的「全螢幕」按鈕：開關；自己關掉之後就不再自動進全螢幕
      if (Date.now() - last < 1500) return; auto = !isFull() && touch;
      if (isFull()) (doc.exitFullscreen || doc.webkitExitFullscreen).call(doc); else full();
    },
    get: function () {      // 遊戲畫面的 左,上,右,下 要避開多少，以及畫面寬度（CSS 像素）
      box = box || doc.getElementById('inset'); var c = box ? getComputedStyle(box) : null, p = function (k) { return c ? parseFloat(c['padding' + k]) || 0 : 0; };
      var T = p('Top'), R = p('Right'), B = p('Bottom'), L = p('Left');
      return (window.shRot() ? [T, R, B, L, window.innerHeight] : [L, T, R, B, window.innerWidth]).join(',');
    }
  };
  if (touch) ['pointerup', 'touchend'].forEach(function (e) { doc.addEventListener(e, function () { if (auto && !isFull() && Date.now() - last > 400) full(); }, true); });
  ['gesturestart', 'dblclick', 'contextmenu'].forEach(function (e) { doc.addEventListener(e, function (v) { v.preventDefault(); }); });
})();
