# Pause — Product & UX Redesign

## Product direction
Pause is a digital-wellbeing companion that helps people interrupt automatic app-opening behavior and choose how they want to spend their attention. It is not a punitive blocker or a screen-time leaderboard.

## Experience principles
1. Calm, not clinical: use warm neutrals, deep ink, restrained sage, generous whitespace, and deliberate motion.
2. Encourage agency: language should invite reflection, never shame users for proceeding.
3. One moment, one decision: the intervention flow prioritizes breathing, then a clear intention choice.
4. Progress over perfection: celebrate pauses and intentional choices; avoid streak pressure and arbitrary scores.
5. Privacy is a product feature: keep the local-first promise visible and explain Accessibility permission in plain language.
6. Accessible by default: readable type, clear contrast, large touch targets, reduced-motion fallback, and layouts that adapt to small devices.

## Navigation model
- Today: daily reflection, a single progress insight, recent activity, and a shortcut to configure protected apps.
- Insights: trends and patterns, framed as observations rather than grades.
- Apps: protected app selection and management.
- Settings: intervention duration, grace period, custom intentions, permission status, privacy.

The intervention flow remains outside the tab shell:
Protected app launch → breathing pause → intention selection → proceed to app or return to home.

## Visual direction
- Background: warm off-white (#F7F7F4)
- Primary text: ink (#18211D)
- Secondary text: muted slate (#66716B)
- Primary accent: calm sage (#6D8A78)
- Accent surface: pale sage (#EAF0EA)
- Card surface: white (#FFFFFF)
- Borders: soft neutral (#E7EAE5)
- Typography: Inter for UI; a restrained serif accent only where it supports reflection.
- Shape language: 18–24px card radius, 14–16px controls, subtle elevation, consistent 8pt spacing.
- Motion: short, purposeful transitions; breathing animation remains slow and ambient.

## Audit findings
- The existing dashboard overweights a circular success-rate visualization and a four-card metric grid. It reads like a performance dashboard rather than a calm wellbeing companion.
- The intervention's breathing animation is distinctive, but quote, countdown, and other supporting elements should remain visually subordinate.
- Intent selection uses generic full-width buttons and embeds statistics in the decision moment. The decision should be immediate and emotionally neutral.
- Onboarding currently explains mechanics and permission but does not first establish the user's personal reason to use Pause.
- Four equally weighted bottom tabs dilute the primary Today experience; configuration is useful but should feel secondary.
- Existing theme already has a good minimalist foundation, but uses multiple independent sizing formulas and inconsistent card treatments.

## Redesign sequence
1. Establish design tokens and reusable surfaces.
2. Redesign Today dashboard and navigation shell.
3. Redesign breathing intervention and intention selection.
4. Redesign onboarding, protected-app setup, insights, and settings.
5. Validate permission and interruption flows, small-screen layouts, accessibility, and reduced-motion behavior.

## Non-goals
- No cloud account or analytics requirement.
- No gamified punishment, guilt copy, or competitive leaderboard.
- No change to the Android AccessibilityService interception contract during visual redesign.
