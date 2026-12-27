import minimap from './code-mirror-minimap.js';

const FONT = 'Menlo, "DejaVu Sans Mono", Consolas, monospace';

const BASE = '#343e48';
const PANEL = '#293039';
const BORDER = '#21282f';
const HIGHLIGHT = '#53616f';
const GUIDE = '#4f5964';
const TEXT = '#f4f6f9';
const WHITE = '#ffffff';
const GREY = '#b9bec9';
const RED = '#f7777d';
const VERMILION = '#ff9274';
const ORANGE = '#ffbe74';
const GREEN = '#addba9';
const TEAL = '#6ecaca';
const BLUE = '#79a8e1';
const PINK = '#d4aad4';

const QUOTED = new Set([
  'AttributeValue',
  'PropertyName',
  'QuotedLiteral',
  'String',
  'StringLiteral',
  'TemplateString',
]);

const caret = (points) => ({
  content: '""',
  display: 'inline-block',
  width: 'calc(var(--code-font-size) * 0.95)',
  height: 'calc(var(--code-font-size) * 0.95)',
  verticalAlign: 'middle',
  transform: 'translateY(calc(var(--code-font-size) * -0.24))',
  backgroundColor: 'currentColor',
  clipPath: `polygon(${points})`,
});

const RULES = {
  '&': {
    height: '100%',
    fontSize: 'var(--code-font-size)',
    color: TEXT,
    backgroundColor: BASE,
  },
  '&.cm-focused': { outline: 'none' },
  '.cm-scroller': { overflow: 'auto', fontFamily: FONT, lineHeight: '1.2' },
  '.cm-content': { padding: '0', caretColor: ORANGE },
  '.cm-line': { position: 'relative', padding: '0 0.2em' },
  '.cm-line.code-guides::before': {
    content: '""',
    position: 'absolute',
    top: '0',
    bottom: '0',
    left: '0.2em',
    width: 'calc(var(--code-guides) - 2px)',
    pointerEvents: 'none',
    backgroundImage: `repeating-linear-gradient(to right, ${GUIDE} 0 var(--code-dot), transparent var(--code-dot) var(--code-unit))`,
    maskImage:
      'repeating-linear-gradient(to bottom, #000 0 var(--code-dot), transparent var(--code-dot) calc(var(--code-dot) * 2))',
  },
  '.cm-cursor, .cm-dropCursor': {
    boxSizing: 'content-box',
    marginTop: '-0.2em',
    paddingBottom: '0.4em',
    borderLeft: `1.2px solid ${ORANGE}`,
  },
  '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground':
    { backgroundColor: HIGHLIGHT },
  '.cm-activeLine': { backgroundColor: 'transparent' },
  '.cm-gutters': { color: '#9299a3', backgroundColor: BASE, border: 'none' },
  '.cm-activeLineGutter': { color: '#d5dae1', backgroundColor: HIGHLIGHT },
  '.cm-lineNumbers .cm-gutterElement': {
    minWidth: 'calc(0.77em + 2ch)',
    padding: '0 0 0 0.77em',
  },
  '.cm-foldGutter .cm-gutterElement': {
    width: '1em',
    padding: '0',
    textAlign: 'center',
    cursor: 'pointer',
  },
  '.cm-foldGutter .cm-gutterElement:hover': { color: TEXT },
  '.cm-foldGutter span': { fontSize: '0' },
  '.cm-foldGutter span[title="Fold line"]::before': caret(
    '0 15%, 100% 15%, 50% 90%',
  ),
  '.cm-foldGutter span[title="Unfold line"]::before': {
    ...caret('15% 0, 90% 50%, 15% 100%'),
    color: ORANGE,
  },
  '.cm-foldPlaceholder': {
    color: BASE,
    backgroundColor: ORANGE,
    border: 'none',
    margin: '0',
    padding: '0 0.4em',
    fontSize: '0.8em',
    lineHeight: '1',
  },
  '&.cm-focused .cm-matchingBracket': {
    backgroundColor: 'transparent',
    boxShadow: 'inset 0 -1px currentColor',
  },
  '&.cm-focused .cm-nonmatchingBracket': {
    color: WHITE,
    backgroundColor: RED,
  },
  '.cm-selectionMatch': {
    backgroundColor: 'transparent',
    outline: `1px solid ${HIGHLIGHT}`,
  },
  '.cm-searchMatch': {
    backgroundColor: 'transparent',
    outline: `1px solid ${ORANGE}`,
  },
  '.cm-searchMatch-selected': { backgroundColor: `${ORANGE}55` },
  '.cm-panels': { color: TEXT, backgroundColor: PANEL },
  '.cm-panels.cm-panels-top': { borderBottom: `1px solid ${BORDER}` },
  '.cm-panel.cm-search': { padding: '6px 28px 6px 8px' },
  '.cm-panel.cm-search [name=close]': {
    color: TEXT,
    fontSize: '20px',
    right: '8px',
  },
  '.cm-textfield': {
    color: TEXT,
    backgroundColor: BASE,
    border: `1px solid ${HIGHLIGHT}`,
  },
  '.cm-button': {
    color: TEXT,
    backgroundImage: 'none',
    backgroundColor: HIGHLIGHT,
    border: `1px solid ${HIGHLIGHT}`,
  },
  '.cm-tooltip': {
    color: TEXT,
    backgroundColor: PANEL,
    border: `1px solid ${BORDER}`,
  },
  '.cm-tooltip-autocomplete > ul > li[aria-selected]': {
    color: TEXT,
    backgroundColor: HIGHLIGHT,
  },
  '.code-teal, .code-teal *': { color: TEAL },
  '.code-red, .code-red *': { color: RED },
  '.code-grey, .code-grey *': { color: GREY },
  '.code-text, .code-text *': { color: TEXT },
};

const styles = (tags) => [
  { tag: [tags.comment, tags.separator, tags.punctuation], color: GREY },
  { tag: tags.derefOperator, color: GREY },
  {
    tag: [
      tags.string,
      tags.special(tags.string),
      tags.regexp,
      tags.attributeValue,
    ],
    color: GREEN,
  },
  {
    tag: [tags.number, tags.unit, tags.color, tags.constant(tags.name)],
    color: ORANGE,
  },
  {
    tag: [tags.bool, tags.null, tags.atom, tags.self],
    color: RED,
    fontStyle: 'italic',
  },
  {
    tag: [tags.keyword, tags.modifier, tags.escape, tags.attributeName],
    color: PINK,
  },
  { tag: tags.function(tags.punctuation), color: PINK },
  { tag: [tags.operator, tags.definitionOperator], color: VERMILION },
  { tag: [tags.operatorKeyword, tags.definitionKeyword], color: PINK },
  { tag: [tags.tagName, tags.labelName], color: RED },
  { tag: [tags.angleBracket, tags.processingInstruction], color: TEAL },
  { tag: [tags.brace, tags.paren, tags.squareBracket], color: WHITE },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.standard(tags.name),
      tags.link,
      tags.url,
    ],
    color: BLUE,
  },
  { tag: tags.typeName, color: BLUE, fontStyle: 'italic' },
  {
    tag: [
      tags.function(tags.definition(tags.variableName)),
      tags.function(tags.definition(tags.propertyName)),
      tags.definition(tags.className),
      tags.heading,
    ],
    color: TEAL,
  },
  { tag: tags.className, color: ORANGE },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strong, fontWeight: 'bold' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.invalid, color: WHITE, backgroundColor: RED },
];

function eachToken(syntaxTree, state, start, end, emit) {
  const visit = ({ name, from, to, node }) => {
    const first = state.sliceDoc(from, from + 1);
    if (QUOTED.has(name) && /["'`]/.test(first)) {
      emit('teal', from, from + 1);
      if (to - from > 1 && state.sliceDoc(to - 1, to) === first) {
        emit('teal', to - 1, to);
      }
    } else if (name === 'ComponentName') {
      emit('red', from, to);
    } else if (name === 'Is') {
      emit('grey', from, to);
    } else if (name === 'SelfClosingEndTag') {
      emit('text', from, from + 1);
    } else if (name === 'AttributeName' && first === '@') {
      emit('text', from, from + 1);
    } else if (
      name === 'TagName' &&
      node.parent.parent?.parent?.name === 'Document' &&
      state.sliceDoc(from, to) === 'template'
    ) {
      emit('teal', from, to);
    }
  };
  syntaxTree(state).iterate({ from: start, to: end, enter: visit });
}

function tokens({ Decoration, ViewPlugin, syntaxTree }) {
  const marks = Object.fromEntries(
    ['teal', 'red', 'grey', 'text'].map((name) => [
      name,
      Decoration.mark({ class: `code-${name}` }),
    ]),
  );

  const build = ({ state, visibleRanges }) => {
    const ranges = [];
    for (const { from, to } of visibleRanges) {
      eachToken(syntaxTree, state, from, to, (name, start, end) =>
        ranges.push(marks[name].range(start, end)),
      );
    }
    return Decoration.set(ranges, true);
  };

  return ViewPlugin.define(
    (view) => ({
      tree: syntaxTree(view.state),
      decorations: build(view),
      update({ docChanged, viewportChanged, state, view }) {
        const tree = syntaxTree(state);
        if (!docChanged && !viewportChanged && tree === this.tree) return;
        this.tree = tree;
        this.decorations = build(view);
      },
    }),
    { decorations: (plugin) => plugin.decorations },
  );
}

function guides({ Decoration, ViewPlugin, getIndentUnit, countColumn }) {
  const build = ({ state, visibleRanges }) => {
    const { doc, tabSize } = state;
    const unit = getIndentUnit(state);
    const indentOf = ({ text }) =>
      /\S/.test(text) ? countColumn(/^\s*/.exec(text)[0], tabSize) : null;
    const nearest = (number, step) => {
      for (let n = number; n > 0 && n <= doc.lines; n += step) {
        const indent = indentOf(doc.line(n));
        if (indent !== null) return indent;
      }
      return 0;
    };
    const ranges = [];
    let below = null;
    for (const { from, to } of visibleRanges) {
      let previous = null;
      for (let pos = from; pos <= to;) {
        const line = doc.lineAt(pos);
        let indent = indentOf(line);
        if (indent === null) {
          previous ??= nearest(line.number, -1);
          below ??= nearest(line.number, 1);
          indent = Math.max(previous, below);
        } else {
          previous = indent;
          below = null;
        }
        if (indent > 0) {
          ranges.push(
            Decoration.line({
              class: 'code-guides',
              attributes: {
                style: `--code-guides:${indent}ch;--code-unit:${unit}ch`,
              },
            }).range(line.from),
          );
        }
        pos = line.to + 1;
      }
      below = null;
    }
    return Decoration.set(ranges, true);
  };

  return ViewPlugin.define(
    (view) => ({
      decorations: build(view),
      update({ docChanged, viewportChanged, view }) {
        if (docChanged || viewportChanged) this.decorations = build(view);
      },
    }),
    { decorations: (plugin) => plugin.decorations },
  );
}

function brackets({ Decoration, bracketMatching }) {
  const mark = (name) => Decoration.mark({ class: name });
  const matching = mark('cm-matchingBracket');
  const nonmatching = mark('cm-nonmatchingBracket');
  return bracketMatching({
    renderMatch: ({ start, end, matched }, { doc }) =>
      [start, end]
        .filter(
          (side) => side && !/[<>]/.test(doc.sliceString(side.from, side.to)),
        )
        .map(({ from, to }) =>
          (matched ? matching : nonmatching).range(from, to),
        ),
  });
}

export function detectIndent(content) {
  const [, indent] = /^(\t| {2,8})(?=[^\s*])/m.exec(content) ?? [];
  return indent ?? '  ';
}

export default function createTheme(library) {
  const { EditorView, HighlightStyle, syntaxHighlighting, syntaxTree, tags } =
    library;
  const rules = styles(tags);
  return [
    EditorView.theme(RULES, { dark: true }),
    syntaxHighlighting(HighlightStyle.define(rules)),
    tokens(library),
    guides(library),
    brackets(library),
    minimap(library, {
      rules,
      eachToken: (...args) => eachToken(syntaxTree, ...args),
      colors: {
        teal: TEAL,
        red: RED,
        grey: GREY,
        text: TEXT,
        view: `${HIGHLIGHT}88`,
      },
    }),
  ];
}
