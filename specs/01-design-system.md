# Design system: Quiet Precision

Swiss editorial minimalism. Typography first, hairlines instead of cards, large readable measurements, one accent, generous spacing. Tokens are in `lib/core/theme/tokens.dart`.

## Colour
| Token | Light | Dark |
|---|---|---|
| Background | Ivory `#FAF7F0` | Charcoal `#111512` |
| Paper (surface) | `#F1EDE1` | `#1A201B` |
| Hairline | `#E2DCCB` | `#2C342D` |
| Ink | `#1A1F19` | `#EDEAE1` |
| Ink 2 / Ink 3 | `#4F564D` / `#686E64` | `#BDBBB1` / `#9A9D92` |
| Primary (Forest) | `#1F4D3A` | `#86BC97` (on `#0E1A12`) |
| Sage / tint | `#A9BBA3` / `#E3EADB` | `#5E7A63` / `#223028` |

One primary accent. Error `#B3412F`. No gradients; minimal shadow.

## Type
Manrope 800 for numbers and titles; Inter 400-600 for text. Eyebrow labels: Inter 11 / 600, caps, 0.12em tracking. Display 56/40, headline 28, title 20/16, body 16/14, caption 12.

## Layout
4pt grid. Page gutter 20. Editorial grid: left-aligned columns, hairline rules between sections. Touch targets at least 48.

## Components
Material 3 customised: bottom navigation with five destinations (Today, Progress, History, Goals, Settings), filled primary buttons radius 8, hairline-divided lists, line icons (Lucide style, 24 grid, stroke 1.75), subtle progress bars.

## Rules
Measurements outrank decoration. No health score. Light and dark parity on every screen. Reference boards: `specs/design`.
