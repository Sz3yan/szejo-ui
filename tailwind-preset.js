const space = Object.fromEntries([1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => [`space-${n}`, `var(--space-${n})`]));

module.exports = {
  theme: {
    extend: {
      colors: {
        bg: 'var(--bg)',
        'bg-elev': 'var(--bg-elev)',
        fg: 'var(--fg)',
        'fg-muted': 'var(--fg-muted)',
        'fg-faint': 'var(--fg-faint)',
        line: 'var(--line)',
        'line-strong': 'var(--line-strong)',
        ambient: 'var(--ambient)',
        accent: 'var(--accent)',
        'accent-fg': 'var(--accent-fg)',
        focus: 'var(--focus)',
        ocean: 'var(--accent-ocean)',
        moss: 'var(--accent-moss)',
        coral: 'var(--accent-coral)',
        violet: 'var(--accent-violet)',
        graphite: 'var(--accent-graphite)',
        glass: {
          DEFAULT: 'var(--glass-bg)',
          strong: 'var(--glass-bg-strong)',
          rim: 'var(--glass-rim)',
          edge: 'var(--glass-edge)',
          fg: 'var(--glass-fg)',
          'fg-muted': 'var(--glass-fg-muted)',
        },
      },
      fontFamily: {
        sans: ['var(--font)'],
        mono: ['ui-monospace', "'SF Mono'", 'Menlo', 'Consolas', 'monospace'],
      },
      fontSize: {
        sm: 'var(--fs-sm)',
        md: 'var(--fs-md)',
        lg: 'var(--fs-lg)',
      },
      borderRadius: {
        chip: 'var(--radius-chip)',
        panel: 'var(--radius-panel)',
        hero: 'var(--radius-hero)',
        pill: '999px',
      },
      spacing: { ...space, gutter: 'var(--gutter)' },
      maxWidth: {
        page: 'var(--page-max)',
      },
      boxShadow: {
        soft: 'var(--shadow-soft)',
        float: 'var(--shadow-float)',
      },
      transitionTimingFunction: {
        out: 'var(--ease-out)',
        spring: 'var(--ease-spring)',
      },
    },
  },
};
