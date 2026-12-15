/**
 * The theme builder's starting field values, read from a theme's tokens.
 *
 * Ported from spec's packages/theme-builder/theme-fields.js (I-9945), plus
 * the motion and shadow presets, which spec's copy leaves at their defaults.
 * Pure (no runtime import), so a unit test loads it as it is.
 * theme-builder.js passes it the '__builder__' theme that
 * startBuilderPreview() copied, and ThemeBuilder's @state starts from the
 * result. A token that is missing, or is not a plain hex color (a reference
 * such as "severity.info-color", an rgba()), keeps that field's default.
 */

/** ThemeBuilder's own starting values: what it shows with no theme to read. */
export const BUILDER_FIELD_DEFAULTS = Object.freeze({
  primaryHex:       '#1677ff',
  bgHex:            '#ffffff',
  surfaceHex:       '#f7f7f8',
  surfaceRaisedHex: '#ffffff',
  borderHex:        '#dce0e5',
  textPrimaryHex:   '#202732',
  textSecondaryHex: '#496183',
  radiusPreset:     'default',
  fontPreset:       'system',
  motionPreset:     'normal',
  shadowPreset:     'default',
});

/** Each color field and the registry key its token flattens to (`semantic.x` is `x`). */
const COLOR_KEYS = {
  primaryHex:       'interactive',
  bgHex:            'background',
  surfaceHex:       'surface',
  surfaceRaisedHex: 'surface-raised',
  borderHex:        'border',
  textPrimaryHex:   'text-primary',
  textSecondaryHex: 'text-secondary',
};

/** `radius.md` of each preset applyRadiusPreset() writes, in px (pill is 9999px). */
const RADIUS_MD = { sharp: 0, default: 8, rounded: 14, pill: 9999 };

/** The first family of each font preset applyFontFamily() writes. */
const FONT_FIRST_FAMILY = {
  system: '-apple-system', inter: 'inter', rounded: 'nunito', serif: 'georgia',
  mono: 'jetbrains mono', poppins: 'poppins', 'dm-sans': 'dm sans',
  jakarta: 'plus jakarta sans', manrope: 'manrope', lato: 'lato',
  'open-sans': 'open sans', 'ibm-plex': 'ibm plex sans', rubik: 'rubik',
  outfit: 'outfit', raleway: 'raleway',
};

/** `transition.subtle`'s duration under each motion preset applyMotionPreset() writes, in ms. */
const MOTION_SUBTLE_MS = { fast: 75, normal: 150, slow: 300 };

/** The strongest shadow alpha in `elevation.raised` of each preset applyElevationPreset() writes. */
const SHADOW_RAISED_ALPHA = { subtle: 0.05, default: 0.08, bold: 0.14 };

/** A #rgb or #rrggbb color as lowercase #rrggbb (what a color input takes), else null. */
function asHex(value) {
  if (typeof value !== 'string') return null;
  const v = value.trim();
  if (/^#[0-9a-fA-F]{6}$/.test(v)) return v.toLowerCase();
  if (/^#[0-9a-fA-F]{3}$/.test(v)) return ('#' + v[1] + v[1] + v[2] + v[2] + v[3] + v[3]).toLowerCase();
  return null;
}

/** The name in `table` whose value is nearest `x` (ties keep `fallback`). */
function nearest(table, x, fallback) {
  let best = fallback;
  for (const [name, v] of Object.entries(table)) {
    if (Math.abs(x - v) < Math.abs(x - table[best])) best = name;
  }
  return best;
}

/** The preset whose `radius.md` is nearest the theme's (ties keep 'default'), else null. */
function radiusPresetOf(md) {
  const px = typeof md === 'string' ? parseFloat(md) : NaN;
  if (!Number.isFinite(px)) return null;
  return nearest(RADIUS_MD, px, 'default');
}

/** The preset whose first font family is the theme's `font.body` first family, else null. */
function fontPresetOf(body) {
  if (typeof body !== 'string') return null;
  const first = body.split(',')[0].trim().replace(/^['"]|['"]$/g, '').toLowerCase();
  for (const [name, family] of Object.entries(FONT_FIRST_FAMILY)) {
    if (family === first) return name;
  }
  return null;
}

/** 'instant' for `none`, else the preset whose `transition.subtle` duration is nearest, else null. */
function motionPresetOf(subtle) {
  if (typeof subtle !== 'string') return null;
  if (subtle.trim() === 'none') return 'instant';
  const m = /(\d+(?:\.\d+)?)ms/.exec(subtle);
  if (!m) return null;
  const ms = parseFloat(m[1]);
  return ms === 0 ? 'instant' : nearest(MOTION_SUBTLE_MS, ms, 'normal');
}

/** 'flat' for `none`, else the preset whose strongest `elevation.raised` alpha is nearest, else null. */
function shadowPresetOf(raised) {
  if (typeof raised !== 'string') return null;
  if (raised.trim() === 'none') return 'flat';
  const alphas = [...raised.matchAll(/rgba\([^)]*,\s*([\d.]+)\s*\)/g)].map(m => parseFloat(m[1]));
  if (alphas.length === 0) return null;
  return nearest(SHADOW_RAISED_ALPHA, Math.max(...alphas), 'default');
}

/**
 * The builder's field values for `tokens` (a registry theme map, or
 * undefined), each falling back to BUILDER_FIELD_DEFAULTS.
 */
export function builderFieldsFrom(tokens) {
  const out = { ...BUILDER_FIELD_DEFAULTS };
  if (!tokens || typeof tokens !== 'object') return out;
  for (const [field, key] of Object.entries(COLOR_KEYS)) {
    const hex = asHex(tokens[key]);
    if (hex) out[field] = hex;
  }
  out.radiusPreset = radiusPresetOf(tokens['radius-md']) ?? out.radiusPreset;
  out.fontPreset = fontPresetOf(tokens['font-body']) ?? out.fontPreset;
  out.motionPreset = motionPresetOf(tokens['transition-subtle']) ?? out.motionPreset;
  out.shadowPreset = shadowPresetOf(tokens['elevation-raised']) ?? out.shadowPreset;
  return out;
}
