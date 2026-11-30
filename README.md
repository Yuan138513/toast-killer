# 金阳光去后台提示（LSPosed 模块）

屏蔽「光大证券金阳光」切到后台时自己弹出的 Toast：

> 光大证券金阳光已进入后台运行

## 原理

用 root + frida 抓到的调用链表明，这条提示是 App 进程自己调用
`Toast.makeText(Context, CharSequence, int)` 弹出的（SystemUI 只负责渲染），
所以 hosts / 去广告模块 / AppOps 都拦不住。

模块在 App 进程里 hook 两个方法：

1. `Toast.makeText`：把 Toast 对象和文案记进一个 `WeakHashMap`；
2. `Toast.show`：如果文案包含「进入后台运行」，直接 `setResult(null)` 丢弃。

只对 `com.hundsun.stockwinner.gdzq` 生效，其他应用不受影响。

## 构建

推送到 GitHub 后，Actions 会自动构建，产物在每次运行页面的 **Artifacts**
里（`gdzq-toast-killer-apk`）。

本地构建需要 JDK 17 + Android SDK：

```bash
gradle assembleRelease
# 产物：app/build/outputs/apk/release/app-release.apk
```

## 安装

1. 手机已 root，并装好 LSPosed（本仓库只提供模块，不含 LSPosed）；
2. 安装构建出的 APK；
3. 打开 LSPosed → 模块 → 启用「金阳光去后台提示」；
4. 作用域勾选「光大证券金阳光」（`com.hundsun.stockwinner.gdzq`）；
5. 强制停止金阳光，重新打开，切后台验证。

日志过滤 `GDZQ` 可以看到 hook 是否生效。

## 注意

- 只匹配「进入后台运行」这一个文案，App 其他 Toast 不受影响；
- 如果 App 更新后改了文案或改用自定义 view，需要同步调整 `Hook.java` 里的 `KEYWORD`。
