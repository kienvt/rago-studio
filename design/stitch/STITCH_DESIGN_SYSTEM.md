---
name: Civic Ledger
colors:
  surface: '#f8f9fb'
  surface-dim: '#d9dadc'
  surface-bright: '#f8f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#edeef0'
  surface-container-high: '#e7e8ea'
  surface-container-highest: '#e1e2e4'
  on-surface: '#191c1e'
  on-surface-variant: '#414751'
  inverse-surface: '#2e3132'
  inverse-on-surface: '#f0f1f3'
  outline: '#727783'
  outline-variant: '#c1c6d3'
  surface-tint: '#005fae'
  primary: '#004886'
  on-primary: '#ffffff'
  primary-container: '#0060af'
  on-primary-container: '#c6dbff'
  inverse-primary: '#a5c8ff'
  secondary: '#bb0027'
  on-secondary: '#ffffff'
  secondary-container: '#e51a38'
  on-secondary-container: '#fffbff'
  tertiary: '#5d4300'
  on-tertiary: '#ffffff'
  tertiary-container: '#7a5a00'
  on-tertiary-container: '#ffd47c'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#d4e3ff'
  primary-fixed-dim: '#a5c8ff'
  on-primary-fixed: '#001c3a'
  on-primary-fixed-variant: '#004785'
  secondary-fixed: '#ffdad8'
  secondary-fixed-dim: '#ffb3b1'
  on-secondary-fixed: '#410007'
  on-secondary-fixed-variant: '#92001d'
  tertiary-fixed: '#ffdea0'
  tertiary-fixed-dim: '#fbbc0e'
  on-tertiary-fixed: '#261a00'
  on-tertiary-fixed-variant: '#5c4300'
  background: '#f8f9fb'
  on-background: '#191c1e'
  surface-variant: '#e1e2e4'
typography:
  headline-lg:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '600'
    lineHeight: 36px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Inter
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.015em
  headline-sm:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: -0.01em
  title-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 22px
  title-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  body-lg:
    fontFamily: Inter
    fontSize: 15px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 18px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
  mono-md:
    fontFamily: JetBrains Mono
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 20px
  mono-sm:
    fontFamily: JetBrains Mono
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
  mono-xs:
    fontFamily: JetBrains Mono
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1.5rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

This design system is built for a desktop enterprise AI workspace—combining the dense, keyboard-first precision of Linear and Zed IDE with the structured, citation-grounded clarity of NotebookLM. It targets government, legal, and enterprise analysts who require high-trust, auditable AI interactions, strict data classification visibility, and zero visual distraction.

The aesthetic is **Minimalist Flat Light Mode**:
- **High-Contrast & Crisp:** Pure white (`#FFFFFF`) work surfaces sit atop a cool neutral canvas (`#F7F8FA`), separated by sharp `1px` borders (`#DFE3EA`) rather than drop shadows.
- **No Visual Noise:** Heavy blurs, glassmorphism, and decorative gradients are strictly prohibited. Depth is communicated through surface stepping and hairline dividers.
- **Auditable & Structured:** Technical metadata, tool calls, citations, and masked PII tokens are treated as first-class UI citizens, rendered in monospace with distinct semantic badges.

## Colors

The palette prioritizes legibility, strict contrast, and immediate semantic scanning for classification levels and sensitive data.

### Surfaces & Borders
- **Canvas Background:** `#F7F8FA` — The base application shell, sidebar, and workspace backdrop.
- **Primary Surface:** `#FFFFFF` — Elevated cards, document panels, and the prompt composer.
- **Subtle Surface:** `#EEF1F5` — Hover states, inactive tabs, and secondary containers.
- **Crisp Border:** `#DFE3EA` — Universal `1px` structural divider for panels, cards, and inputs.

### Typography
- **Text Primary:** `#111827` — Headings, primary body copy, and active workspace titles.
- **Text Secondary:** `#4B5563` — Supporting descriptions, metadata, and inactive navigation labels.
- **Text Muted:** `#6B7280` — Timestamps, placeholders, and subtle helper text.

### Accents
- **Primary Accent (Deep Blue):** `#0060AF` for primary actions, active states, and focus rings, paired with `#EFF6FF` for active row/pill tints.
- **Secondary Accent (Crimson Red):** `#E31837` for secondary highlights, critical semantic accents, and supporting interactive states.
- **Tertiary Accent (Amber Gold):** `#F5B700` for cautionary highlights, status indicators, and supplementary accents.

### Classification Badges
- **CÔNG KHAI:** `#059669` text on `#ECFDF5` background.
- **NỘI BỘ:** `#2563EB` text on `#EFF6FF` background.
- **HẠN CHẾ:** `#D97706` text on `#FFFBEB` background.
- **MẬT:** `#DC2626` text on `#FEF2F2` background.

## Typography

The type system pairs **Inter** for clean, high-density UI and prose with **JetBrains Mono** for technical, auditable, and structured tokens.

- **UI & Prose (`Inter`):** Used for all navigation, workspace headings, AI responses, and form controls. Tight negative letter-spacing (`-0.01em` to `-0.02em`) on headings keeps multi-panel headers compact.
- **Technical & Governance (`JetBrains Mono`):** Strictly applied to code blocks, tool-call logs, inline citations (e.g., `[1]`), PII masked tokens (e.g., `[PERSON_01]`), and classification badge labels.
- **Desktop-First Scale:** Sizes are calibrated for high-resolution desktop monitors, favoring `13px–14px` for dense operational views and `15px` for long-form reading.

## Layout & Spacing

The workspace uses a **Fluid Grid** optimized for multi-pane desktop layouts (e.g., collapsible left navigation, central AI thread/document canvas, and right-hand citation/inspector drawer).

- **Grid & Rhythm:** A 12-column fluid grid with `16px` (`1rem`) gutters and `24px` (`1.5rem`) outer margins.
- **Component Density:** Internal component padding relies on `space-sm` (`8px`) and `space-md` (`16px`) to maintain a compact, information-rich IDE feel without crowding.
- **Responsive Adaptation:** On narrower viewports or split-screen desktop windows (`< 1024px`), the inspector drawer collapses into a toggleable slide-over panel, and outer margins tighten to `16px`.

## Elevation & Depth

This design system rejects drop shadows, ambient glows, and backdrop blurs in favor of **Crisp Borders** and **Tonal Layering**:

- **Flat Hierarchy:** All elevation is communicated by stepping between `#F7F8FA` (canvas), `#FFFFFF` (active surface), and `#EEF1F5` (subtle/recessed surface).
- **1px Structural Borders:** Every card, panel, sidebar, and input container is bounded by a crisp `1px solid #DFE3EA` border.
- **Focus & Active States:** Interactive focus uses a sharp `2px` ring in `#0060AF` with a `1px` offset, ensuring immediate keyboard-navigation visibility.

## Shapes

Corner radii are restrained and functional, distinguishing between structural containers, interactive inputs, and semantic inline tokens:

- **Cards & Panels (`8px` / `0.5rem`):** Applied to workspace cards, citation previews, and modal dialogs.
- **Input Composer (`10px`):** Slightly softer radius for the primary AI prompt composer to anchor it as the focal interactive zone.
- **Classification Pills (`999px`):** Full pill shape for `CÔNG KHAI`, `NỘI BỘ`, `HẠN CHẾ`, and `MẬT` badges so they stand out cleanly from rectangular containers.
- **PII Masked Tokens (`4px`):** Tight, code-like radius for inline `[PII_TOKEN]` pills, aligning them visually with monospace text.

## Components

### Buttons
- **Primary:** `#0060AF` background, `#FFFFFF` text, `8px` radius, `space-sm` vertical / `space-md` horizontal padding.
- **Secondary / Ghost:** `#FFFFFF` background with `1px solid #DFE3EA` border, `#111827` text; hover shifts background to `#EEF1F5`.

### Classification Badges & Chips
- **Classification Pills:** `999px` radius, `mono-xs` (`11px` JetBrains Mono, uppercase), `2px 8px` padding, using the exact semantic foreground/background pairs (`CÔNG KHAI`, `NỘI BỘ`, `HẠN CHẾ`, `MẬT`).
- **PII Masked Token Pill:** `4px` radius, `mono-sm` (`12px` JetBrains Mono), `#E31837` text on `#FEF2F2` background with a `1px solid #FECACA` border.

### Input Composer & Fields
- **Prompt Composer:** `#FFFFFF` background, `1px solid #DFE3EA` border, `10px` radius, `space-md` padding. Focus state transitions border to `#0060AF`.
- **Standard Inputs:** `8px` radius, `#FFFFFF` background, `1px solid #DFE3EA` border, `#6B7280` placeholder text.

### Cards, Lists & Tables
- **Cards & Panels:** `#FFFFFF` surface, `1px solid #DFE3EA` border, `8px` radius, `space-md` internal padding.
- **Lists & Tool Logs:** Compact rows separated by `1px solid #DFE3EA` hairlines; active or selected rows use `#EFF6FF` background with `#0060AF` accent text.

### Checkboxes & Radio Buttons
- `1px solid #DFE3EA` border on `#FFFFFF` surface (`4px` radius for checkboxes, `999px` for radios). Checked state fills with `#0060AF` and a `#FFFFFF` indicator.