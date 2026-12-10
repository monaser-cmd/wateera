package com.voidnest.wateera

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/**
 * الشاشة الهادية اللي بتغطي التطبيق الممنوع.
 * بتتبني بالكود من غير XML، عشان مفيش ملفات layout تحتاج صيانة.
 */
class QuietOverlay(
    private val context: Context,
    private val onEnd: () -> Unit
) {

    private val windowManager =
        context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var view: View? = null

    fun show() {
        if (view != null) return
        val root = build()
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            android.graphics.PixelFormat.OPAQUE
        ).apply {
            gravity = Gravity.CENTER
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
        try {
            windowManager.addView(root, params)
            view = root
        } catch (_: Exception) {
            view = null
        }
    }

    fun hide() {
        val current = view ?: return
        try {
            windowManager.removeView(current)
        } catch (_: Exception) {
        }
        view = null
    }

    private fun build(): View {
        val root = FrameLayout(context).apply {
            setBackgroundColor(WARM_WHITE)
        }

        val column = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(32), dp(32), dp(32), dp(32))
        }

        column.addView(dots())
        column.addView(
            text("الهدوء شغّال", 26f, INK, Typeface.BOLD).apply {
                setPadding(0, dp(28), 0, 0)
            }
        )
        column.addView(
            text(
                "التطبيق ده مقفول لحد آخر الجلسة. ارجع لوتيرة وكمّل اللي بدأته.",
                16f,
                INK_SOFT,
                Typeface.NORMAL
            ).apply {
                gravity = Gravity.CENTER
                setPadding(0, dp(12), 0, 0)
                setLineSpacing(dp(6).toFloat(), 1f)
            }
        )
        column.addView(
            Button(context).apply {
                text = "إنهاء الهدوء"
                isAllCaps = false
                typeface = Typeface.DEFAULT_BOLD
                setTextColor(0xFF07060B.toInt())
                background = GradientDrawable().apply {
                    cornerRadius = dp(28).toFloat()
                    setColor(GREEN)
                }
                setPadding(dp(28), dp(14), dp(28), dp(14))
                setOnClickListener { onEnd() }
                (layoutParams as? LinearLayout.LayoutParams)?.topMargin = dp(32)
            }.apply {
                val params = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
                params.topMargin = dp(32)
                layoutParams = params
            }
        )

        root.addView(
            column,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER
            )
        )
        return root
    }

    /** خمس نقط على خط واحد منحني — نفس فكرة الأيقونة. */
    private fun dots(): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        val heights = listOf(0, 6, 12, 18, 24)
        heights.forEach { offset ->
            val dot = View(context).apply {
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(GOLD)
                }
                layoutParams = LinearLayout.LayoutParams(dp(9), dp(9)).apply {
                    bottomMargin = dp(offset)
                    if (offset > 0) marginStart = dp(10)
                }
            }
            row.addView(dot)
        }
        return row
    }

    private fun text(value: String, size: Float, color: Int, style: Int): TextView =
        TextView(context).apply {
            text = value
            textSize = size
            setTextColor(color)
            typeface = Typeface.create(Typeface.SANS_SERIF, style)
            gravity = Gravity.CENTER
        }

    private fun dp(value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()

    companion object {
        private const val WARM_WHITE = 0xFF07060B.toInt()
        private const val INK = 0xFFF4F1FA.toInt()
        private const val INK_SOFT = 0xFFA79DBE.toInt()
        private const val GREEN = 0xFFC084FC.toInt()
        private const val GOLD = 0xFFF0ABFC.toInt()
    }
}
