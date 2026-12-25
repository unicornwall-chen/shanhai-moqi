// 連線傳輸層。在 Claude 頁面上用 room 功能；其他網站（例如 GitHub Pages）用 WebRTC，配對靠 PeerJS 公用伺服器。
// 遊戲每 0.05 秒左右用 poll() 取走狀態與收到的訊息；每則訊息都是完整狀態，掉一兩則沒關係。
(function () {
  var q = [], st = 'idle', kind = '', stop = null, last = null, gen = 0;
  function put(s) { try { var d = typeof s === 'string' ? JSON.parse(s) : s; if (d && typeof d === 'object') { q.push(d); if (q.length > 200) q.shift(); } } catch (e) {} }
  function wait(p, ms) { return Promise.race([p, new Promise(function (r) { setTimeout(function () { r(null); }, ms); })]); }

  async function viaRoom(room, code, my) {
    var r;
    try { r = await room.join('sh-' + code); } catch (e) { if (my === gen) st = e && e.code === 'not_permitted' ? 'none' : 'lost'; return; }
    if (my !== gen) { r.leave().catch(function () {}); return; }
    var seen = {};
    r.onPeers(function (c) {
      c.peers.forEach(function (p) {
        if (p.sameTab || p.kind === 'agent' || !p.presence || !p.presence.s) return;
        var h = p.presence.s.id + ':' + p.presence.s.hb; if (seen[p.peer] === h) return; seen[p.peer] = h; put(p.presence.s);
      });
    }, function () { if (my === gen) st = 'lost'; });
    r.onConnection(function (on) { if (my === gen) st = on ? 'open' : 'lost'; });
    st = r.connected() ? 'open' : 'connecting';
    stop = { send: function (s) { r.presence({ s: JSON.parse(s) }).catch(function () {}); }, close: function () { r.leave().catch(function () {}); } };
    if (last) stop.send(last);
  }

  function viaPeer(code, role, my) {
    var opt = window.SH_PEER || {}, id = 'shanhai-moqi-' + code, peer = null, conn = null, timer = null, dead = false;
    function hook(c) { conn = c; c.on('open', function () { if (dead) return; st = 'open'; if (last) c.send(last); }); c.on('data', put); c.on('close', function () { if (conn === c) { conn = null; if (!dead) st = 'lost'; } }); c.on('error', function () {}); }
    function dial() { if (dead || !peer || peer.disconnected || (conn && conn.open)) return; hook(peer.connect(id, { reliable: true })); }
    function boot() {
      if (dead) return; if (peer) try { peer.destroy(); } catch (e) {}
      peer = role === 'h' ? new Peer(id, opt) : new Peer(opt);
      peer.on('open', function () { if (dead) return; if (role === 'h') { if (st !== 'open') st = 'wait'; } else dial(); });
      if (role === 'h') peer.on('connection', function (c) { if (conn && conn.open) try { conn.close(); } catch (e) {} hook(c); });
      peer.on('disconnected', function () { if (!dead) setTimeout(function () { if (!dead && peer && peer.disconnected && !peer.destroyed) try { peer.reconnect(); } catch (e) {} }, 1500); });
      peer.on('error', function (e) {
        if (dead) return; var t = e && e.type;
        if (t === 'unavailable-id') { st = 'taken'; setTimeout(boot, 4000); }
        else if (t === 'peer-unavailable') st = 'noroom';
        else if (t === 'browser-incompatible') st = 'none';
        else { if (!(conn && conn.open)) st = 'lost'; if (peer.destroyed) setTimeout(boot, 3000); }
      });
    }
    boot(); timer = setInterval(function () { if (role === 'g' && peer && peer.open) dial(); }, 3500);
    stop = { send: function (s) { if (conn && conn.open) conn.send(s); }, close: function () { dead = true; clearInterval(timer); if (peer) try { peer.destroy(); } catch (e) {} } };
  }

  window.shNet = {
    poll: function () { return JSON.stringify({ s: st, k: kind, m: q.splice(0) }); },
    send: function (s) { last = s; if (stop) stop.send(s); },
    close: function () { gen++; if (stop) stop.close(); stop = null; last = null; q.length = 0; st = 'idle'; kind = ''; },
    open: async function (code, role) {
      this.close(); var my = gen; st = 'connecting';
      if (window.claude && window.claude.use) {
        kind = 'room'; var room = null; try { room = await wait(window.claude.use('room'), 15000); } catch (e) {}
        if (my !== gen) return;
        if (room) return viaRoom(room, code, my);
        st = 'none'; return;
      }
      kind = 'peer';
      if (!window.RTCPeerConnection || !window.Peer) { st = 'none'; return; }
      viaPeer(code, role, my);
    }
  };
})();
