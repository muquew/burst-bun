// 两台设备怎么接上：先到牵线的地方（worker.js）碰头，再直连。游戏里联机用的也是这一个文件（tools/tune_web.py 打包时塞进网页）。
const SOON = 8000; // 牵线那边多久不理就算连不上
const TRY = 20000; // 碰上头以后，这么久还没直连上就算不行

// 说得清原因的错：server 牵线的连不上或者满了，gone 没这间房，taken 有人了，path 两边的网络直连不了，left 对面走了
export class Trouble extends Error {
  constructor(why, more = '', lost = false) {
    super(why + (more && '：' + more));
    this.why = why;
    this.lost = lost; // 是网不好没送到，再送一次多半就行
  }
}

const rest = (ms) => new Promise((r) => setTimeout(r, ms));

// 老一点的 iPhone 没有 AbortSignal.timeout，自己掐表
async function ask(url, path, body = {}, wait = SOON, stop = new AbortController()) {
  const timer = setTimeout(() => stop.abort(), wait);
  let r;
  try {
    r = await fetch(url + '/' + path, {
      method: 'POST',
      body: JSON.stringify(body),
      signal: stop.signal,
    });
  } catch (e) {
    throw new Trouble('server', e.name, true);
  } finally {
    clearTimeout(timer);
  }
  let o;
  try {
    o = await r.json(); // 超出额度时回的是一张网页，不是 JSON
  } catch {
    throw new Trouble('server', 'HTTP ' + r.status);
  }
  if (r.ok) return o;
  throw new Trouble({ gone: 'gone', taken: 'taken' }[o.error] || 'server', o.error);
}

// 送不到就再送，一共三回。头一回打开网页时，后面还在下游戏，挤得慢是常事
async function sure(url, path, body) {
  for (let i = 1; ; i++) {
    try {
      return await ask(url, path, body, SOON + 4000 * (i - 1));
    } catch (e) {
      if (!e.lost || i === 3) throw e;
      await rest(700 * i);
    }
  }
}

export class Link {
  // url 是牵线的网址，ice 是查地址的 STUN
  constructor({ url, ice }) {
    this.url = url;
    this.ice = ice;
    this.onmeet = this.onoff = this.onopen = this.ondata = this.ontalk = this.onclose = () => {};
    this.over = false;
    this.turn = 0; // 第几回接线
    this.early = [];
    this.read = new Set(); // 看过的纸条
    // 关掉网页、刷新，都跟那边说一声，别让朋友干等，也把位子腾出来
    this.quit = () => this.close(new Trouble('left'));
    addEventListener('pagehide', this.quit);
  }

  // 开一间房，给出房号。old 是刚才那间：手机把网页收走又重开了，接着等
  async host(old) {
    this.at = old || (await sure(this.url, 'open', { again: true }));
    if (this.over) return this.#bye();
    this.#meet();
    return this.at.room;
  }

  async join(code) {
    this.at = await sure(this.url, 'join', { room: code.trim() });
    if (this.over) return this.#bye();
    this.#meet();
    this.#start();
  }

  // 一直听着对面递过来什么
  async #meet() {
    let since = 0;
    let lost = 0;
    while (!this.over && !this.live) {
      try {
        const { list, next } = await ask(
          this.url,
          'hear',
          { ...this.#id(), since },
          40000,
          this.#hang(),
        );
        since = next;
        lost = 0;
        for (const x of list) {
          if (x.off) {
            this.#reset();
            this.onoff(x.off);
          }
          if (x.hi) {
            this.#reset();
            this.round = x.hi;
            this.onmeet();
            this.#start();
          }
          if (x.bye) return this.close(new Trouble('left'));
          if (x.note) await this.#take(JSON.parse(x.note));
        }
      } catch (e) {
        if (this.live || this.over) return;
        // 刚从别的应用切回来，手机的网要缓几秒
        if (e.why !== 'server' || ++lost > 8) return this.close(e);
        await rest(Math.min(1000 * lost, 3000));
      }
    }
  }

  // 挂着等纸条的那个请求。连上了、散了都得掐掉：浏览器同时只许开几个，占着不放，下一局就发不出去了
  #hang() {
    return (this.hung = new AbortController());
  }

  #id() {
    return { room: this.at.room, key: this.at.key };
  }

  // 可能送了两回，每张都编个号，那边见过的就不再看
  #say(x) {
    const note = JSON.stringify({ id: Math.random().toString(36).slice(2, 9), ...x });
    sure(this.url, 'say', { ...this.#id(), round: this.round, note }).catch(() => {});
  }

  #start() {
    const turn = this.turn;
    return (this.ready ||= this.#dial().catch(
      (e) => turn === this.turn && this.close(new Trouble('path', e.message)),
    ));
  }

  // 对面走了、换人了、重来了：这一头收掉，等着重接
  #reset() {
    this.turn++;
    clearTimeout(this.timer);
    this.pc?.close();
    this.pc = this.ch = this.talk = this.ready = this.timer = null;
    this.early = [];
  }

  async #dial() {
    const turn = this.turn;
    const stale = () => this.over || turn !== this.turn;
    // 开房的可能还在别的应用里转链接，等他回来再开始掐表
    if (this.at.seat === 0) this.#hurry();
    // 证书先做好再开工，见 #settle
    const cert = await RTCPeerConnection.generateCertificate({
      name: 'ECDSA',
      namedCurve: 'P-256',
    });
    if (stale()) return;
    const pc = (this.pc = new RTCPeerConnection({ iceServers: this.ice, certificates: [cert] }));
    pc.onicecandidate = (e) => {
      if (e.candidate && !stale()) this.#say({ ice: e.candidate.toJSON() });
    };
    pc.onconnectionstatechange = () => {
      if (stale()) return;
      if (pc.connectionState === 'failed') this.close(new Trouble(this.live ? 'left' : 'path'));
    };
    // 丢了不补、不排队：下一条马上就来，补旧的反而更慢
    const ch = (this.ch = pc.createDataChannel('play', {
      negotiated: true,
      id: 0,
      ordered: false,
      maxRetransmits: 0,
    }));
    ch.binaryType = 'arraybuffer';
    ch.onmessage = (e) => this.ondata(e.data);
    ch.onclose = () => stale() || this.close(new Trouble('left'));
    // 要紧的话走另一条：慢一点，但一句都不丢，先说的先到
    const talk = (this.talk = pc.createDataChannel('talk', { negotiated: true, id: 1 }));
    talk.onmessage = (e) => this.ontalk(e.data);
    ch.onopen = talk.onopen = () => {
      if (stale() || this.live || ch.readyState !== 'open' || talk.readyState !== 'open') return;
      clearTimeout(this.timer);
      this.live = true;
      this.hung?.abort();
      sure(this.url, 'done', this.#id()).catch(() => {}); // 两边都说好了，那边就把房间删掉
      this.onopen(this.at.seat);
    };
    if (this.at.seat === 0) {
      await this.#settle(pc);
      if (!stale()) this.#say({ sdp: pc.localDescription.toJSON() });
    }
  }

  // Chrome 偶尔会说“身份还没备好”，等一小会儿再来就行，别当成连不上
  async #settle(pc) {
    for (let i = 1; ; i++) {
      try {
        return await pc.setLocalDescription();
      } catch (e) {
        if (this.over || i > 6) throw e;
        await rest(60 * i);
      }
    }
  }

  // 进房的先认输，好让开房的那边接着等
  #hurry() {
    const most = this.at.seat === 0 ? TRY + 4000 : TRY;
    this.timer ||= setTimeout(() => this.close(new Trouble('path')), most);
  }

  async #take(x) {
    if (x.id) {
      if (this.read.has(x.id)) return;
      this.read.add(x.id);
    }
    // 开房的网页重开过，从头再接一遍
    if (x.sdp?.type === 'offer' && this.pc?.remoteDescription) this.#reset();
    await this.#start();
    if (this.over || !this.pc) return;
    this.#hurry();
    if (x.sdp) {
      await this.pc.setRemoteDescription(x.sdp);
      if (x.sdp.type === 'offer') {
        await this.#settle(this.pc);
        this.#say({ sdp: this.pc.localDescription.toJSON() });
      }
      for (const c of this.early.splice(0)) await this.pc.addIceCandidate(c).catch(() => {});
    } else if (x.ice) {
      // 地址比说明先到，就先收着
      if (this.pc.remoteDescription) await this.pc.addIceCandidate(x.ice).catch(() => {});
      else this.early.push(x.ice);
    }
  }

  // 网慢时前面的还堆着没发走，就先不发：越堆越慢，反正下一条马上就来
  send(data) {
    if (this.ch?.readyState === 'open' && this.ch.bufferedAmount < 3000) this.ch.send(data);
  }

  say(text) {
    if (this.talk?.readyState === 'open') this.talk.send(text);
  }

  // 走的是哪种路：host 同一个网里直接到，srflx 穿过路由器，relay 中转
  async path() {
    const all = await this.pc.getStats();
    const pair = [...all.values()].find(
      (s) => s.type === 'candidate-pair' && s.nominated && s.state === 'succeeded',
    );
    if (!pair) return null;
    const kind = (id) => all.get(id)?.candidateType || '?';
    return { mine: kind(pair.localCandidateId), theirs: kind(pair.remoteCandidateId) };
  }

  close(why) {
    if (this.over) return;
    this.over = true;
    removeEventListener('pagehide', this.quit);
    clearTimeout(this.timer);
    this.hung?.abort();
    if (this.at && !this.live) this.#bye(why?.why);
    this.pc?.close();
    this.onclose(why);
  }

  #bye(why) {
    fetch(this.url + '/bye', {
      method: 'POST',
      body: JSON.stringify({ ...this.#id(), why }),
      keepalive: true,
    }).catch(() => {});
  }
}

// 一个 STUN 问一问：答不答、多久答、说我在外面是哪个端口
export async function look(url) {
  const pc = new RTCPeerConnection({ iceServers: [{ urls: url }] });
  pc.createDataChannel('x');
  const t = performance.now();
  const out = await new Promise((done) => {
    setTimeout(() => done(null), 3000);
    pc.onicecandidate = (e) => {
      if (e.candidate?.type === 'srflx') done({ ms: Math.round(performance.now() - t) });
    };
    pc.setLocalDescription();
  });
  pc.close();
  return out;
}

// 同一个口子问两家，外面看到的端口不一样，多半是最难直连的那种网络。有好几张网卡时会看错，只当参考
export async function strict(urls) {
  const pc = new RTCPeerConnection({ iceServers: [{ urls }] });
  pc.createDataChannel('x');
  const seen = new Map();
  await new Promise((done) => {
    setTimeout(done, 3000);
    pc.onicecandidate = (e) => {
      const c = e.candidate;
      if (!c) return done();
      if (c.type !== 'srflx' || c.protocol !== 'udp') return;
      const from = c.relatedPort || 0;
      seen.set(from, (seen.get(from) || new Set()).add(c.port));
    };
    pc.setLocalDescription();
  });
  pc.close();
  if (!seen.size) return null;
  return [...seen.values()].some((s) => s.size > 1);
}
