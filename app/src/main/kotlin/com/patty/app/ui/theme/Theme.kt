package com.patty.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

/** Quiet Precision tokens. Source of truth: docs/design/System.dc.html */
object PattyColors {
    val Ivory = Color(0xFFFAF7F0); val Paper = Color(0xFFF1EDE1); val Hairline = Color(0xFFE2DCCB)
    val Ink = Color(0xFF1A1F19); val Ink2 = Color(0xFF4F564D); val Ink3 = Color(0xFF686E64)
    val Forest = Color(0xFF1F4D3A); val Sage = Color(0xFFA9BBA3); val SageTint = Color(0xFFE3EADB)

    val Charcoal = Color(0xFF111512); val Surface = Color(0xFF1A201B); val HairlineDark = Color(0xFF2C342D)
    val InkDark = Color(0xFFEDEAE1); val ForestLifted = Color(0xFF86BC97); val OnForestLifted = Color(0xFF0E1A12)
}

private val Light = lightColorScheme(
    primary = PattyColors.Forest, onPrimary = PattyColors.Ivory,
    background = PattyColors.Ivory, onBackground = PattyColors.Ink,
    surface = PattyColors.Ivory, onSurface = PattyColors.Ink,
    surfaceVariant = PattyColors.Paper, onSurfaceVariant = PattyColors.Ink2,
    secondary = PattyColors.Sage, secondaryContainer = PattyColors.SageTint,
    outline = PattyColors.Hairline,
)

private val Dark = darkColorScheme(
    primary = PattyColors.ForestLifted, onPrimary = PattyColors.OnForestLifted,
    background = PattyColors.Charcoal, onBackground = PattyColors.InkDark,
    surface = PattyColors.Charcoal, onSurface = PattyColors.InkDark,
    surfaceVariant = PattyColors.Surface, outline = PattyColors.HairlineDark,
)

@Composable
fun PattyTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (dark) Dark else Light, content = content)
}
