# Design System: Sabarmati Transit Editorial

High-contrast, sunlit-legible urban mobility design system crafted for **Ahmedabad Indicator** — an offline-first public transit guide covering **AMTS City Bus**, **BRTS Janmarg**, and **Ahmedabad Metro** across Ahmedabad & Gandhinagar in English and Gujarati (`ગુજરાતી`).

## 1. Visual Theme & Atmosphere

- **Surface Temperature**: Light-mode **Warm Alabaster (`#F7F7F4`)** canvas paired with crisp **Pure White (`#FFFFFF`)** structural cards and **Deep Ink Charcoal (`#111827`)** boarding-pass hero surfaces.
- **Physical Metaphor**: Swiss railway indicator board meets modern pocket transit pass — sharp grid alignment, strong left-to-right journey timelines, bold tabular route numbers, and instant outdoor readability under bright Gujarat sunlight.
- **Anti-Clutter Principle**: No decorative bloat, no floating pill soup, no fake ticketing/wallet/profile chrome. Every badge, strip, and divider communicates direction, mode, frequency, or transfer clarity.

## 2. Color Palette & Roles

### Primary Foundation
- **Warm Alabaster (`#F7F7F4`)**: App scaffold background — reduces harsh glare compared to sterile `#FFFFFF` while preserving outdoor contrast.
- **Pure White (`#FFFFFF`)**: Primary card, bottom sheet, and list surface with `1px` `#E2E0D8` structural borders.
- **Soft Sand Inset (`#EFEFE9`)**: Input wells, search fields, inactive segmented tracks, and recessed metadata strips.
- **Deep Ink Charcoal (`#111827`)**: Primary action buttons, hero boarding-pass card background, and high-emphasis headers.

### Accent & Interactive
- **Emerald-Teal (`#0F766E`)**: Primary interactive transit accent, active filter indicator, GPS radar highlight, and focus rings (`#14B8A6` bright indicator on dark hero cards; `#F0FDFA` soft container tint with `#99F6E4` border).
- **Sabarmati Saffron (`#EA580C`)**: High-visibility secondary highlight for pro-tips, fastest/recommended highlights, and swap/attention accents (`#FFF7ED` soft background).

### Typography & Text Hierarchy
- **Ink Primary (`#111827`)**: Headings, stop names, and route titles.
- **Slate Secondary (`#4B5563`)**: Subtitles, Gujarati secondary stop names, intermediate stop counts, and metadata.
- **Muted Stone (`#6B7280`)**: Captions, timestamps, and disclaimers (`#E2E0D8` hairline borders).

### Official Transit Mode & Status Encoding
- **Ahmedabad Metro (`#0284C7`)**: Sky Cobalt — Blue Line (`#0284C7`), Red Line (`#DC2626`), Phase 2 (`#D97706`), GIFT City Branch (`#7C3AED`).
- **BRTS Janmarg (`#DC2626`)**: Crimson Red — dedicated corridor stations and routes.
- **AMTS City Bus (`#16A34A`)**: Emerald Green — city bus stops and numbers.
- **Origin / Boarding (`#10B981`)** and **Destination / Alight (`#EF4444`)**: Halo timeline pins for `From ➔ To` directionality.

## 3. Typography Rules

- **Plus Jakarta Sans** (Display & Headlines): `800` weight app titles (`18px–22px`, `-0.02em` tracking) and section headers (`16px–18px`, `700`).
- **Inter** (UI & Bilingual Body): `600` weight primary stop/route names (`14px–15px`), `500` weight secondary Gujarati script & descriptions (`12px–13px`), `700` weight uppercase micro-labels (`10px–11px`, `+0.06em` tracking).
- **JetBrains Mono** (Tabular Transit Readouts): `700`–`800` weight route numbers (`101sh`, `16D`, `50`), fares (`₹4`, `₹22`), durations (`18 mins`), and stop counts (`3,258 Stops`) for instant scannability.

## 4. Component Stylings

- **Hero Journey / Boarding Card**: `#111827` Charcoal surface or crisp `#FFFFFF` card with `20px` radius, `1px` structural hairline border, subtle `12px` low-opacity shadow (`rgba(17, 24, 39, 0.06)`), and clear visual stepper connecting Origin (`#10B981`) ➔ Destination (`#EF4444`).
- **Route Number Badges**: Bold square-rounded color-coded shields (`10px–12px` radius, `JetBrains Mono` white bold route number on `#0284C7` / `#DC2626` / `#16A34A`).
- **Segmented Controls & Mode Filters**: Clean recessed `#EFEFE9` track (`14px` radius) with crisp `#FFFFFF` active pill or solid mode-colored active chip (`44px` minimum touch height).
- **Buttons**: `52px` tall `14px` rounded primary CTA (`#111827` fill, `#FFFFFF` label, `#14B8A6` directional icon); `44px` secondary outlined buttons (`1px` `#E2E0D8`).
- **Inputs & Pickers**: `#EFEFE9` inset container (`14px` radius), `48px` minimum height, `1.5px` `#0F766E` active focus ring, clear bilingual primary + secondary lines.
- **Status & Frequency Pills**: Compact `8px` or `9999px` chips (`Every 8-10m`, `4 trips/day`, `Direct`, `Fastest`, `Pocket Friendly`).

## 5. Layout Principles

- **Mobile-First Grid**: `390px` reference phone viewport (`4px` / `8px` spacing scale, `16px` horizontal page margins, `12px–16px` vertical section gaps, max `820px` centered column on tablet/desktop web).
- **Touch Targets & Bilingual Breathing Room**: Minimum `48x48px` interactive targets; generous vertical spacing so two-line English + Gujarati stop names never clip or collide.
- **Scannable Hierarchy**: Put the primary commuter task first on every screen (Trip search on Home, Filter + Best cards on Results, Step-by-step boarding/alighting timeline on Journey Details, Mode filter + searchable directory on Explorer & Stop Picker).

## 6. Design System Notes for Stitch Generation

- **Atmosphere keywords**: Swiss transit editorial, Warm Alabaster `#F7F7F4` canvas, Pure White `#FFFFFF` hairline-bordered cards, Deep Ink Charcoal `#111827` boarding-pass hero, Emerald-Teal `#0F766E` & Sabarmati Saffron `#EA580C` accents, bold color-coded Metro/BRTS/AMTS shields.
- **Strict product scope**: Offline-first Ahmedabad transit utility ONLY. Include English/ગુજરાતી language toggle, real route/stop/fare/timetable/GPS-nearby actions — never invent Ticket QR wallets, online bookings, live bus maps, social feeds, or user profile tabs.
