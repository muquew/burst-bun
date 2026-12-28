// CrazyGames 那份才有：接上它的 SDK。tools/portal.py 会把等号后面的填进 index.html，开门之前等它回话
// 说明见 https://docs.crazygames.com/sdk/intro/ 。有的人装了拦截广告的插件，会连它一起拦掉：那就照没有它的样子玩
const HELLO = async () => {
  const late = new Promise((f) => setTimeout(f, 8000)); // 最多等这么久，别把人堵在门外
  await Promise.race([
    new Promise((f) => {
      const s = document.createElement('script');
      s.src = 'https://sdk.crazygames.com/crazygames-sdk-v3.js';
      s.onload = s.onerror = f;
      document.head.append(s);
    }),
    late,
  ]);
  const sdk = window.CrazyGames && window.CrazyGames.SDK;
  if (!sdk) return;
  const ok = await Promise.race([
    Promise.resolve(sdk.init()).then(
      () => true,
      () => false,
    ),
    late,
  ]);
  if (!ok || !['crazygames', 'local'].includes(sdk.environment)) return;
  // 存档放进它那里：登录了跟着账号走，没登录它自己存在浏览器里。提交时没选“Data Module”，一碰就报错，那就还存在老地方
  try {
    const has = sdk.data.getItem('burstSave');
    window.burstBag = sdk.data;
    // 上回没连上它，进度存在了老地方：搬过去
    const old = localStorage.burstSave;
    if (old && !has) {
      sdk.data.setItem('burstSave', old);
      localStorage.removeItem('burstSave');
    }
  } catch (e) {
    console.warn(e);
  }
  // 打起来了、停下来了，都告诉它一声
  window.burstPlay = (on) => {
    try {
      on ? sdk.game.gameplayStart() : sdk.game.gameplayStop();
    } catch (e) {}
  };
  // 它网页上的静音
  const hush = (s) => {
    window.burstMute = !!(s && s.muteAudio);
    if (window.burstQuiet) window.burstQuiet(window.burstMute);
  };
  try {
    hush(sdk.game.settings);
    sdk.game.addSettingsChangeListener(hush);
  } catch (e) {}
};
