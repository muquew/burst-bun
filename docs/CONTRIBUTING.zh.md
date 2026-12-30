# 参与说明

[English](CONTRIBUTING.md)

谢谢你对《撑爆》有兴趣。中文英文都行。

## 报毛病、提问、出主意

开一个 [issue](https://github.com/muquew/burst-bun/issues)。报毛病时说清楚：做了什么、结果怎样、用的什么设备和浏览器、版本号是多少（标题页点“i”，在作者页靠下的地方）。如果是卡顿，在设置里打开“显示帧率”，把数字也写上。

## 代码

这不是开源项目，保留所有权利，见 [LICENSE](../LICENSE)。改动还是欢迎的：你提交的代码版权归你，同时你允许它用在这个游戏里。动手之前，请先开 issue 商量好。

1. 先看[它是怎么转起来的](architecture.zh.md)和[几条规矩](developing.zh.md#几条规矩)。
2. 一个 pull request 只做一件事。
3. 排好格式，跑测试，要全过：

   ```bash
   tools/format.sh
   tests/run.sh
   ```

4. 动了操作、页面或加载页，再跑一遍浏览器测试：

   ```bash
   tests/web/run.sh
   ```

5. 玩的人看得出来的改动，在两份更新记录的“未发布”下面各记一条。

## 翻译

见[加一种语言](translating.zh.md)。不会写代码也能做。

## 文档

每份文档都有英文（`X.md`）和中文（`X.zh.md`）两份，要一起改。`tests/run.sh` 会查：链接和文件在不在，两份的章节和命令一不一样，数字和游戏对不对得上。
