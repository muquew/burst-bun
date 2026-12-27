# 参与说明

[English](CONTRIBUTING.md)

谢谢你对《撑爆》有兴趣。中文英文都行。

## 提问、报毛病、出主意

开一个 [issue](https://github.com/muquew/burst-bun/issues)。报毛病时说清楚：做了什么、结果怎样、用的什么设备和浏览器、版本号是多少（标题页点“i”，在作者页靠下的地方）。如果是卡顿，在设置里打开“显示帧率”，把数字也写上。

## 代码

这不是开源项目，保留所有权利，见 [LICENSE](LICENSE)。改动还是欢迎的：你提交的代码版权归你，同时你允许它用在这个游戏里。动手写代码之前，请先开 issue 商量好。

1. 看一遍[开发说明](docs/developing.zh.md)，尤其是“几条规矩”。
2. 一个 pull request 只做一件事。
3. 排好代码格式，用什么工具见[几条规矩](docs/developing.zh.md#几条规矩)。
4. 跑测试，要全过：

   ```bash
   tests/run.sh
   ```

5. 动了操作、页面或加载页，再跑一遍浏览器测试：

   ```bash
   tests/web/run.sh
   ```

6. 玩家看得出来的改动，在 `CHANGELOG.md` 和 `CHANGELOG.zh.md` 的“未发布”下面各记一条。

## 翻译

见[加一种语言](docs/translating.zh.md)。不会写代码也能做。

## 文档

每份文档都有英文（`X.md`）和中文（`X.zh.md`）两个文件，要一起改。`tests/run.sh` 会查：链接和文件名在不在、两个文件的章节和命令一不一样、里面的数字和游戏对不对得上。
