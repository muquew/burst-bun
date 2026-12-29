// 两台设备怎么接上：先到牵线的地方（worker.js）碰头，再直连。游戏里联机用的也是这一个文件（tools/tune_web.py 打包时塞进网页）。
const SOON = 8000; // 牵线那边多久不理就算连不上
const TRY = 20000; // 碰上头以后，这么久还没直连上就算不行

// 说得清原因的错：server 牵线的连不上或者满了，gone 没这间房，taken 有人了，path 两边的网络直连不了，left 对面走了
export class Trouble extends Error {
  constructor(why, more = '') {
    super(why + (more && '：' + more));
    this.why = why;
  }
}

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
    throw new Trouble('server', e.name);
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

export class Link {
  // url 是牵线的网址，ice 是查地址的 STUN
  constructor({ url, ice }) {
    this.url = url;
    this.ice = ice;
    this.onmeet = this.onopen = this.ondata = this.ontalk = this.onclose = () => {};
    this.over = false;
  }

  // 开一间房，给出房号
  async host() {
    this.at = await ask(this.url, 'open');
    this.#meet();
    return this.at.room;
  }

  async join(code) {
    this.at = await ask(this.url, 'join', { room: code.trim() });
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
          if (x.hi) {
            this.onmeet();
            this.#start();
          }
          if (x.bye) return this.close(new Trouble('left'));
          if (x.note) await this.#take(JSON.parse(x.note));
        }
      } catch (e) {
        if (this.live || this.over) return;
        if (e.why !== 'server' || ++lost > 3) return this.close(e);
        await new Promise((r) => setTimeout(r, 1000 * lost));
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

  #say(x) {
    ask(this.url, 'say', { ...this.#id(), note: JSON.stringify(x) }).catch(() => {});
  }

  #start() {
    return (this.ready ||= this.#dial().catch((e) => this.close(new Trouble('path', e.message))));
  }

  async #dial() {
    // 开房的可能还在别的应用里转链接，等他回来再开始掐表
    if (this.at.seat === 0) this.#hurry();
    this.early = [];
    // 证书先做好再开工，见 #settle
    const cert = await RTCPeerConnection.generateCertificate({
      name: 'ECDSA',
      namedCurve: 'P-256',
    });
    if (this.over) return;
    const pc = (this.pc = new RTCPeerConnection({ iceServers: this.ice, certificates: [cert] }));
    pc.onicecandidate = (e) => e.candidate && this.#say({ ice: e.candidate.toJSON() });
    pc.onconnectionstatechange = () => {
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
    ch.onclose = () => this.close(new Trouble('left'));
    // 要紧的话走另一条：慢一点，但一句都不丢，先说的先到
    const talk = (this.talk = pc.createDataChannel('talk', { negotiated: true, id: 1 }));
    talk.onmessage = (e) => this.ontalk(e.data);
    ch.onopen = talk.onopen = () => {
      if (this.live || ch.readyState !== 'open' || talk.readyState !== 'open') return;
      clearTimeout(this.timer);
      this.live = true;
      this.hung?.abort();
      ask(this.url, 'done', this.#id()).catch(() => {}); // 两边都说好了，那边就把房间删掉
      this.onopen(this.at.seat);
    };
    if (this.at.seat === 0) {
      await this.#settle();
      this.#say({ sdp: pc.localDescription.toJSON() });
    }
  }

  // Chrome 偶尔会说“身份还没备好”，等一小会儿再来就行，别当成连不上
  async #settle() {
    for (let i = 1; ; i++) {
      try {
        return await this.pc.setLocalDescription();
      } catch (e) {
        if (this.over || i > 6) throw e;
        await new Promise((r) => setTimeout(r, 60 * i));
      }
    }
  }

  #hurry() {
    this.timer ||= setTimeout(() => this.close(new Trouble('path')), TRY);
  }

  async #take(x) {
    await this.#start();
    if (this.over) return;
    this.#hurry();
    if (x.sdp) {
      await this.pc.setRemoteDescription(x.sdp);
      if (x.sdp.type === 'offer') {
        await this.#settle();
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
    clearTimeout(this.timer);
    this.hung?.abort();
    if (this.at && !this.live) {
      fetch(this.url + '/bye', {
        method: 'POST',
        body: JSON.stringify(this.#id()),
        keepalive: true,
      }).catch(() => {});
    }
    this.pc?.close();
    this.onclose(why);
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
