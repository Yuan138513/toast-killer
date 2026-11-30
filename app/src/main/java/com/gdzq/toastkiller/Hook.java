package com.gdzq.toastkiller;

import android.content.Context;

import java.util.Collections;
import java.util.Map;
import java.util.WeakHashMap;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * 通用「后台运行」Toast 拦截器。
 *
 * 不绑定任何包名：凡是在 LSPosed 作用域里勾选的应用，都会装上 hook。
 * 只要 Toast 文案里包含下面的关键字，就丢弃不显示。
 */
public class Hook implements IXposedHookLoadPackage {

    /** 命中任意一个关键字就丢弃；可按需增删。 */
    private static final String[] KEYWORDS = {
            "进入后台运行",
            "已到后台运行",
            "切换到后台运行",
            "后台运行中"
    };

    private static final Map<Object, String> TEXTS =
            Collections.synchronizedMap(new WeakHashMap<Object, String>());

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) {
        // 不碰系统进程，避免影响系统级提示
        if ("android".equals(lpparam.packageName)
                || "com.android.systemui".equals(lpparam.packageName)) {
            return;
        }

        try {
            XposedHelpers.findAndHookMethod("android.widget.Toast", lpparam.classLoader,
                    "makeText", Context.class, CharSequence.class, int.class,
                    new XC_MethodHook() {
                        @Override
                        protected void afterHookedMethod(MethodHookParam param) {
                            Object toast = param.getResult();
                            CharSequence text = (CharSequence) param.args[1];
                            if (toast != null && text != null) {
                                TEXTS.put(toast, text.toString());
                            }
                        }
                    });

            XposedHelpers.findAndHookMethod("android.widget.Toast", lpparam.classLoader,
                    "makeText", Context.class, int.class, int.class,
                    new XC_MethodHook() {
                        @Override
                        protected void afterHookedMethod(MethodHookParam param) {
                            Object toast = param.getResult();
                            if (toast == null) {
                                return;
                            }
                            try {
                                Context ctx = (Context) param.args[0];
                                int resId = (Integer) param.args[1];
                                TEXTS.put(toast, ctx.getString(resId));
                            } catch (Throwable ignored) {
                            }
                        }
                    });

            XposedHelpers.findAndHookMethod("android.widget.Toast", lpparam.classLoader,
                    "show", new XC_MethodHook() {
                        @Override
                        protected void beforeHookedMethod(MethodHookParam param) {
                            String text = TEXTS.remove(param.thisObject);
                            if (text != null && matches(text)) {
                                XposedBridge.log("[ToastKiller] dropped: " + text);
                                param.setResult(null);
                            }
                        }
                    });
        } catch (Throwable t) {
            XposedBridge.log("[ToastKiller] hook failed in " + lpparam.packageName + ": " + t);
        }
    }

    private static boolean matches(String text) {
        for (String k : KEYWORDS) {
            if (text.contains(k)) {
                return true;
            }
        }
        return false;
    }
}
