# 后台运行提示拦截（LSPosed 模块）

拦截各应用切到后台时自己弹出的 Toast，例如：

> 光大证券金阳光已进入后台运行

## 原理

用 root + frida 抓过调用链：这类提示是 **App 进程自己**调用
`Toast.makeText(Context, CharSequence, int)` 弹出的（SystemUI 只负责渲染），
所以 hosts、去广告模块、AppOps 都拦不住，只能 hook。

模块在作用域内的每个应用进程里 hook 两个方法：

1. `Toast.makeText`：把 Toast 对象与文案记进一个 `WeakHashMap`；
2. `Toast.show`：文案命中关键字就 `setResult(null)` 丢弃，其余 Toast 正常显示。

不绑定包名，**作用域完全由用户在 LSPosed 里勾选**。

## 默认关键字

在 `Hook.java` 的 `KEYWORDS` 里，可自行增删：

```
进入后台运行
已到后台运行
切换到后台运行
后台运行中
```

## 构建

推送后 GitHub Actions 自动构建，产物在运行页面的 **Artifacts**
（`toast-killer-apk`）。

本地构建需要 JDK 21 + Android SDK 37（AGP 9.x）：

```bash
gradle assembleRelease
# app/build/outputs/apk/release/app-release.apk
```

## 安装与使用

1. 手机已 root，并装好 LSPosed；
2. 安装 APK；
3. LSPosed → 模块 → 启用「后台运行提示拦截」；
4. 作用域里**勾选你想生效的应用**（比如光大证券金阳光）；
5. 强制停止目标应用，重新打开，切后台验证。

日志过滤 `ToastKiller` 可看到丢弃记录。

## 注意

- 只匹配文案，不改动应用逻辑；
- 若某应用的提示改成了自定义 View 或换用别的文案，需要相应调整 `KEYWORDS`；
- 不建议把系统应用全部勾上，避免误伤系统提示（模块本身已跳过 `android` 与 `com.android.systemui`）。
