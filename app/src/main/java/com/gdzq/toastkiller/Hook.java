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
 * 只对光大证券金阳光生效：
 * 拦截 Toast.makeText 记下文案，在 Toast.show 时如果文案包含“进入后台运行”就直接丢弃。
 */
public class Hook implements IXposedHookLoadPackage {

    private static final String TARGET = "com.hundsun.stockwinner.gdzq";
    private static final String KEYWORD = "进入后台运行";
    private static final Map<Object, String> TEXTS =
            Collections.synchronizedMap(new WeakHashMap<Object, String>());

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) {
        if (!TARGET.equals(lpparam.packageName)) {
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
                            if (text != null && text.contains(KEYWORD)) {
                                XposedBridge.log("[GDZQ] dropped toast: " + text);
                                param.setResult(null);
                            }
                        }
                    });

            XposedBridge.log("[GDZQ] toast hooks installed");
        } catch (Throwable t) {
            XposedBridge.log("[GDZQ] hook failed: " + t);
        }
    }
}
