// swiftlint:disable line_length
extension HTMLAssets {
    static let styles = #"""
        :root {
          color-scheme: light dark;
          --canvas: oklch(97.8% 0.006 155);
          --surface: oklch(99.2% 0.004 155);
          --surface-muted: oklch(95.2% 0.008 155);
          --ink: oklch(23% 0.018 155);
          --ink-muted: oklch(48% 0.018 155);
          --line: oklch(87% 0.014 155);
          --accent: oklch(52% 0.13 154);
          --accent-soft: oklch(91% 0.04 154);
          --safe: oklch(55% 0.13 150);
          --review: oklch(67% 0.13 78);
          --keep: oklch(53% 0.07 250);
          --unknown: oklch(60% 0.02 155);
          --critical: oklch(55% 0.17 28);
          --shadow: 0 14px 38px oklch(35% 0.03 155 / 0.08);
          --radius: 14px;
        }

        html[data-theme="dark"] {
          color-scheme: dark;
          --canvas: oklch(16% 0.012 155);
          --surface: oklch(20% 0.014 155);
          --surface-muted: oklch(24% 0.016 155);
          --ink: oklch(93% 0.01 155);
          --ink-muted: oklch(71% 0.016 155);
          --line: oklch(33% 0.018 155);
          --accent: oklch(72% 0.13 154);
          --accent-soft: oklch(28% 0.055 154);
          --safe: oklch(72% 0.13 150);
          --review: oklch(78% 0.13 78);
          --keep: oklch(72% 0.08 250);
          --unknown: oklch(68% 0.02 155);
          --critical: oklch(70% 0.17 28);
          --shadow: 0 18px 46px oklch(4% 0.01 155 / 0.35);
        }

        @media (prefers-color-scheme: dark) {
          html[data-theme="auto"] {
            color-scheme: dark;
            --canvas: oklch(16% 0.012 155);
            --surface: oklch(20% 0.014 155);
            --surface-muted: oklch(24% 0.016 155);
            --ink: oklch(93% 0.01 155);
            --ink-muted: oklch(71% 0.016 155);
            --line: oklch(33% 0.018 155);
            --accent: oklch(72% 0.13 154);
            --accent-soft: oklch(28% 0.055 154);
            --safe: oklch(72% 0.13 150);
            --review: oklch(78% 0.13 78);
            --keep: oklch(72% 0.08 250);
            --unknown: oklch(68% 0.02 155);
            --critical: oklch(70% 0.17 28);
            --shadow: 0 18px 46px oklch(4% 0.01 155 / 0.35);
          }
        }

        * { box-sizing: border-box; }
        html { background: var(--canvas); scroll-behavior: smooth; }
        body {
          margin: 0;
          color: var(--ink);
          background: var(--canvas);
          font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif;
          font-size: 16px;
          line-height: 1.55;
          text-rendering: optimizeLegibility;
        }
        button, input { font: inherit; }
        button { color: inherit; }
        a { color: var(--accent); }
        [hidden] { display: none !important; }

        .skip-link {
          position: fixed;
          inset: 12px auto auto 12px;
          z-index: 20;
          padding: 9px 12px;
          color: var(--surface);
          background: var(--ink);
          border-radius: 8px;
          transform: translateY(-160%);
        }
        .skip-link:focus { transform: translateY(0); }

        .report-header {
          border-bottom: 1px solid var(--line);
          background: var(--surface);
        }
        .header-inner, main, .report-footer {
          width: min(1180px, calc(100% - 40px));
          margin-inline: auto;
        }
        .header-inner { padding: 54px 0 38px; }
        .eyebrow {
          margin: 0 0 8px;
          color: var(--accent);
          font-size: 0.75rem;
          font-weight: 750;
          letter-spacing: 0.12em;
          text-transform: uppercase;
        }
        h1, h2, h3, p { margin-top: 0; }
        h1 { margin-bottom: 10px; font-size: 2rem; line-height: 1.16; letter-spacing: -0.025em; }
        h2 { margin-bottom: 20px; font-size: 1.45rem; line-height: 1.2; letter-spacing: -0.018em; }
        h3 { font-size: 1.05rem; line-height: 1.3; }
        .lede { max-width: 68ch; margin-bottom: 22px; color: var(--ink-muted); }
        .header-meta { display: flex; flex-wrap: wrap; gap: 8px 18px; margin: 0; padding: 0; }
        .header-meta div { display: flex; gap: 7px; min-width: 0; }
        .header-meta dt { color: var(--ink-muted); }
        .header-meta dd { margin: 0; font-weight: 650; overflow-wrap: anywhere; }

        .report-tools {
          position: sticky;
          top: 0;
          z-index: 10;
          border-bottom: 1px solid var(--line);
          background: color-mix(in oklch, var(--canvas) 92%, transparent);
          backdrop-filter: blur(12px);
        }
        .tools-inner {
          display: flex;
          align-items: end;
          width: min(1180px, calc(100% - 40px));
          margin-inline: auto;
          padding: 13px 0;
          gap: 10px;
        }
        .search-field { flex: 1 1 340px; }
        .search-field label { display: block; margin-bottom: 4px; color: var(--ink-muted); font-size: 0.75rem; }
        .search-field input {
          width: 100%;
          padding: 9px 11px;
          color: var(--ink);
          background: var(--surface);
          border: 1px solid var(--line);
          border-radius: 9px;
        }
        .tool-button {
          padding: 9px 12px;
          background: var(--surface);
          border: 1px solid var(--line);
          border-radius: 9px;
          cursor: pointer;
        }
        .tool-button:hover { border-color: var(--accent); background: var(--accent-soft); }
        :focus-visible { outline: 3px solid color-mix(in oklch, var(--accent) 70%, transparent); outline-offset: 3px; }
        .search-status { width: min(1180px, calc(100% - 40px)); margin: 0 auto; padding: 0 0 8px; color: var(--ink-muted); font-size: 0.8rem; }

        main { padding: 42px 0 72px; }
        .report-section { padding: 34px 0; border-bottom: 1px solid var(--line); }
        .section-heading { display: flex; align-items: baseline; justify-content: space-between; gap: 20px; }
        .section-note { max-width: 62ch; color: var(--ink-muted); }

        .overview-list {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          margin: 0;
          background: var(--surface);
          border: 1px solid var(--line);
          border-radius: var(--radius);
          box-shadow: var(--shadow);
          overflow: hidden;
        }
        .overview-list div { min-width: 0; padding: 18px; border-bottom: 1px solid var(--line); }
        .overview-list div:not(:nth-child(3n)) { border-right: 1px solid var(--line); }
        .overview-list dt { color: var(--ink-muted); font-size: 0.78rem; }
        .overview-list dd { margin: 4px 0 0; font-size: 1.08rem; font-weight: 720; overflow-wrap: anywhere; }

        .storage-metrics { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 10px; }
        .storage-metric { padding: 17px; background: var(--surface); border: 1px solid var(--line); border-radius: 11px; }
        .storage-metric p { margin: 0; color: var(--ink-muted); font-size: 0.78rem; }
        .storage-metric strong { display: block; margin-top: 7px; font-size: 1.2rem; }
        .tone-safe strong { color: var(--safe); }
        .tone-review strong { color: var(--review); }
        .tone-keep strong { color: var(--keep); }
        .tone-unknown strong { color: var(--unknown); }

        .chart-grid { display: grid; grid-template-columns: minmax(240px, 0.75fr) minmax(0, 1.4fr); gap: 24px; margin-top: 24px; }
        .chart-panel { padding: 20px; background: var(--surface-muted); border-radius: var(--radius); }
        .chart-panel h3 { margin-bottom: 12px; }
        .chart { display: block; width: 100%; height: auto; overflow: visible; }
        .chart text { fill: var(--ink-muted); font-family: inherit; font-size: 13px; }
        .chart .bar { fill: var(--accent); }
        .chart .track { fill: var(--line); }
        .chart .safe { fill: var(--safe); stroke: var(--safe); }
        .chart .review { fill: var(--review); stroke: var(--review); }
        .chart .keep { fill: var(--keep); stroke: var(--keep); }
        .chart .unknown { fill: var(--unknown); stroke: var(--unknown); }
        .chart-legend { display: flex; flex-wrap: wrap; gap: 8px 16px; margin: 14px 0 0; padding: 0; list-style: none; }
        .chart-legend li { color: var(--ink-muted); font-size: 0.8rem; }
        .legend-dot { display: inline-block; width: 9px; height: 9px; margin-right: 6px; border-radius: 50%; background: currentColor; }

        .applications { display: grid; gap: 12px; }
        details.application { background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); overflow: clip; }
        details.application[open] { box-shadow: var(--shadow); }
        details.application summary { display: grid; grid-template-columns: minmax(0, 1.6fr) repeat(4, minmax(92px, 0.55fr)) auto; gap: 16px; align-items: center; padding: 18px 20px; cursor: pointer; list-style: none; }
        details.application summary::-webkit-details-marker { display: none; }
        details.application summary::after { content: "+"; justify-self: end; color: var(--accent); font-size: 1.25rem; font-weight: 700; }
        details.application[open] summary::after { content: "−"; }
        .application-name { min-width: 0; font-weight: 740; overflow-wrap: anywhere; }
        .summary-value span { display: block; color: var(--ink-muted); font-size: 0.72rem; }
        .summary-value strong { font-size: 0.92rem; }
        .application-body { padding: 0 20px 24px; border-top: 1px solid var(--line); }
        .application-columns { display: grid; grid-template-columns: minmax(220px, 0.72fr) minmax(0, 1.28fr); gap: 28px; padding-top: 22px; }

        .data-list { margin: 0; }
        .data-list div { display: grid; grid-template-columns: minmax(120px, 1fr) auto; gap: 16px; padding: 9px 0; border-bottom: 1px solid var(--line); }
        .data-list dt { color: var(--ink-muted); }
        .data-list dd { margin: 0; text-align: right; font-weight: 650; }
        .rule-list { display: flex; flex-wrap: wrap; gap: 7px; margin: 14px 0 0; padding: 0; list-style: none; }
        .rule-list li { padding: 4px 8px; color: var(--ink-muted); background: var(--surface-muted); border-radius: 6px; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 0.75rem; overflow-wrap: anywhere; }

        .explanation-list { display: grid; gap: 14px; }
        .explanation { padding: 16px; background: var(--surface-muted); border-radius: 10px; }
        .explanation h4 { margin: 0 0 10px; font-size: 0.95rem; }
        .explanation p { max-width: 72ch; margin-bottom: 9px; }
        .explanation p:last-child { margin-bottom: 0; }
        .explanation-meta { display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 11px; }
        .pill { display: inline-flex; padding: 3px 8px; border: 1px solid var(--line); border-radius: 999px; font-size: 0.72rem; font-weight: 700; }
        .pill.safe { color: var(--safe); }
        .pill.review { color: var(--review); }
        .pill.keep { color: var(--keep); }
        .secondary { color: var(--ink-muted); font-size: 0.82rem; overflow-wrap: anywhere; }

        .recommendation-list { display: grid; gap: 8px; }
        .recommendation-row { display: grid; grid-template-columns: minmax(0, 1.6fr) repeat(4, minmax(92px, 0.55fr)); gap: 16px; align-items: center; padding: 14px 16px; background: var(--surface); border: 1px solid var(--line); border-radius: 10px; }
        .recommendation-row h3 { margin: 0 0 3px; }
        .recommendation-row p { margin: 0; }

        .rule-grid { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); margin: 0; background: var(--surface-muted); border-radius: var(--radius); overflow: hidden; }
        .rule-grid div { padding: 17px; border-bottom: 1px solid var(--line); }
        .rule-grid div:not(:nth-child(4n)) { border-right: 1px solid var(--line); }
        .rule-grid dt { color: var(--ink-muted); font-size: 0.76rem; }
        .rule-grid dd { margin: 4px 0 0; font-size: 1.05rem; font-weight: 720; }

        .warning-list { display: grid; gap: 10px; padding: 0; list-style: none; }
        .warning-item { padding: 15px 17px; background: color-mix(in oklch, var(--review) 10%, var(--surface)); border: 1px solid color-mix(in oklch, var(--review) 38%, var(--line)); border-radius: 10px; }
        .warning-item strong, .warning-item span { display: block; overflow-wrap: anywhere; }
        .warning-item span { margin-top: 4px; color: var(--ink-muted); }
        .empty-state { padding: 26px; color: var(--ink-muted); background: var(--surface-muted); border-radius: var(--radius); text-align: center; }

        .report-footer { padding: 24px 0 44px; color: var(--ink-muted); font-size: 0.8rem; }

        @media (max-width: 820px) {
          .overview-list, .rule-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
          .overview-list div, .rule-grid div:not(:nth-child(4n)) { border-right: 0; }
          .overview-list div:nth-child(odd), .rule-grid div:nth-child(odd) { border-right: 1px solid var(--line); }
          .storage-metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); }
          .chart-grid, .application-columns { grid-template-columns: 1fr; }
          details.application summary, .recommendation-row { grid-template-columns: minmax(0, 1fr) auto; }
          details.application summary .summary-value:nth-of-type(n + 2) { display: none; }
          .recommendation-row .secondary { display: none; }
        }

        @media (max-width: 560px) {
          .header-inner, main, .report-footer, .tools-inner, .search-status { width: min(100% - 24px, 1180px); }
          .header-inner { padding: 36px 0 28px; }
          main { padding-top: 24px; }
          .tools-inner { align-items: stretch; flex-direction: column; }
          .search-field { flex-basis: auto; }
          .overview-list, .rule-grid, .storage-metrics { grid-template-columns: 1fr; }
          .overview-list div, .overview-list div:nth-child(odd), .rule-grid div, .rule-grid div:nth-child(odd) { border-right: 0; }
          details.application summary { grid-template-columns: minmax(0, 1fr) auto; padding: 15px; }
          details.application summary .summary-value { display: none; }
          .application-body { padding-inline: 15px; }
          .recommendation-row { grid-template-columns: 1fr; }
        }

        @media (prefers-reduced-motion: reduce) {
          html { scroll-behavior: auto; }
        }

        @media print {
          :root, html[data-theme] { color-scheme: light; --canvas: oklch(98% 0.004 155); --surface: oklch(99% 0.002 155); --surface-muted: oklch(95% 0.006 155); --ink: oklch(20% 0.012 155); --ink-muted: oklch(42% 0.014 155); --line: oklch(82% 0.012 155); --shadow: none; }
          body { font-size: 11pt; }
          .report-tools, .skip-link { display: none !important; }
          .header-inner, main, .report-footer { width: 100%; }
          .header-inner { padding: 24px 0; }
          main { padding: 0; }
          .report-section { break-inside: avoid; padding: 22px 0; }
          details.application { break-inside: avoid; }
          details.application > :not(summary) { display: block !important; }
          details.application summary::after { display: none; }
          .chart-panel, .storage-metric, details.application, .recommendation-row { box-shadow: none; }
          .report-footer { padding: 20px 0; }
        }
        """#
}
// swiftlint:enable line_length
