// 抢在画面出来之前定好用哪种语言，免得先闪一下另一种、背景图下两遍
(() => {
  let old = '';
  try {
    old = localStorage.lang || '';
  } catch {}
  const l = /^(zh|en)$/.test(old) ? old : /^zh/i.test(navigator.language) ? 'zh' : 'en';
  document.documentElement.lang = l === 'zh' ? 'zh-CN' : 'en';
  document.documentElement.dataset.sky = l;
})();
