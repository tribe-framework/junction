const load = {
  gjs: async () => (await import('codemirror-lang-glimmer-js')).gjs(),
  gts: async () => (await import('codemirror-lang-glimmer-js')).gts(),
  js: async (options) =>
    (await import('@codemirror/lang-javascript')).javascript(options),
  php: async () => (await import('@codemirror/lang-php')).php(),
  html: async () => (await import('@codemirror/lang-html')).html(),
  css: async () => (await import('@codemirror/lang-css')).css(),
  scss: async (options) =>
    (await import('@codemirror/lang-sass')).sass(options),
  json: async () => (await import('@codemirror/lang-json')).json(),
  md: async () => (await import('@codemirror/lang-markdown')).markdown(),
  yaml: async () => (await import('@codemirror/lang-yaml')).yaml(),
  xml: async () => (await import('@codemirror/lang-xml')).xml(),
};

const LANGUAGES = {
  ...load,
  mjs: load.js,
  cjs: load.js,
  'php-dist': load.js,
  storylang: load.js,
  ts: () => load.js({ typescript: true }),
  jsx: () => load.js({ jsx: true }),
  sass: () => load.scss({ indented: true }),
  htm: load.html,
  hbs: load.html,
  webmanifest: load.json,
  yml: load.yaml,
  svg: load.xml,
};

export async function loadLanguage(path) {
  const extension = path.split('/').pop().split('.').pop().toLowerCase();
  return Object.hasOwn(LANGUAGES, extension) ? LANGUAGES[extension]() : [];
}

const triangle = (points) => ({
  content: '""',
  display: 'inline-block',
  width: 'calc(var(--code-font-size) * 0.95)',
  height: 'calc(var(--code-font-size) * 0.95)',
  backgroundColor: 'currentColor',
  clipPath: `polygon(${points})`,
});

const MONOKAI = {
  '&': {
    height: '100%',
    fontSize: 'var(--code-font-size)',
    color: '#f8f8f2',
    backgroundColor: '#272822',
  },
  '&.cm-focused': { outline: 'none' },
  '.cm-scroller': {
    overflow: 'auto',
    fontFamily: '"IBM Plex Mono", monospace',
    fontWeight: '300',
  },
  '.cm-content': { caretColor: '#f8f8f0' },
  '.cm-cursor, .cm-dropCursor': { borderLeftColor: '#f8f8f0' },
  '&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground':
    { backgroundColor: '#49483e' },
  '.cm-activeLine': { backgroundColor: '#ffffff12' },
  '.cm-gutters': {
    color: '#90908a',
    backgroundColor: '#272822',
    border: 'none',
  },
  '.cm-activeLineGutter': { color: '#f8f8f2', backgroundColor: '#3e3d32' },
  '.cm-foldGutter .cm-gutterElement': { padding: '0 4px', cursor: 'pointer' },
  '.cm-foldGutter .cm-gutterElement:hover': { color: '#f8f8f2' },
  '.cm-foldGutter span': { fontSize: '0' },
  '.cm-foldGutter span[title="Fold line"]::before': triangle(
    '0 15%, 100% 15%, 50% 90%',
  ),
  '.cm-foldGutter span[title="Unfold line"]::before': {
    ...triangle('15% 0, 90% 50%, 15% 100%'),
    color: '#e6db74',
  },
  '.cm-foldPlaceholder': {
    color: '#272822',
    backgroundColor: '#e6db74',
    border: 'none',
    padding: '0 6px',
  },
  '&.cm-focused .cm-matchingBracket': {
    color: 'inherit',
    backgroundColor: '#49483e',
    outline: '1px solid #90908a',
  },
  '&.cm-focused .cm-nonmatchingBracket': {
    color: '#f8f8f0',
    backgroundColor: '#f92672',
  },
  '.cm-selectionMatch': { backgroundColor: '#e6db7433' },
  '.cm-searchMatch': {
    backgroundColor: 'transparent',
    outline: '1px solid #e6db74',
  },
  '.cm-searchMatch-selected': { backgroundColor: '#e6db7466' },
  '.cm-panels': { color: '#f8f8f2', backgroundColor: '#1e1f1c' },
  '.cm-panels.cm-panels-top': { borderBottom: '1px solid #3b3a32' },
  '.cm-panel.cm-search': { padding: '6px 28px 6px 8px' },
  '.cm-panel.cm-search [name=close]': {
    color: '#f8f8f2',
    fontSize: '20px',
    right: '8px',
  },
  '.cm-textfield': {
    color: '#f8f8f2',
    backgroundColor: '#272822',
    border: '1px solid #75715e',
  },
  '.cm-button': {
    color: '#f8f8f2',
    backgroundImage: 'none',
    backgroundColor: '#3e3d32',
    border: '1px solid #75715e',
  },
  '.cm-tooltip': {
    color: '#f8f8f2',
    backgroundColor: '#1e1f1c',
    border: '1px solid #3b3a32',
  },
  '.cm-tooltip-autocomplete > ul > li[aria-selected]': {
    color: '#f8f8f2',
    backgroundColor: '#49483e',
  },
};

const monokaiStyles = (tags) => [
  { tag: tags.comment, color: '#75715e' },
  {
    tag: [tags.string, tags.special(tags.string), tags.regexp],
    color: '#e6db74',
  },
  {
    tag: [
      tags.number,
      tags.bool,
      tags.null,
      tags.atom,
      tags.escape,
      tags.unit,
      tags.color,
      tags.constant(tags.name),
    ],
    color: '#ae81ff',
  },
  {
    tag: [
      tags.keyword,
      tags.operator,
      tags.tagName,
      tags.heading,
      tags.processingInstruction,
    ],
    color: '#f92672',
  },
  {
    tag: [tags.definitionKeyword, tags.typeName],
    color: '#66d9ef',
    fontStyle: 'italic',
  },
  {
    tag: [
      tags.function(tags.variableName),
      tags.function(tags.propertyName),
      tags.standard(tags.name),
      tags.link,
      tags.url,
    ],
    color: '#66d9ef',
  },
  {
    tag: [
      tags.className,
      tags.attributeName,
      tags.function(tags.definition(tags.variableName)),
      tags.function(tags.definition(tags.propertyName)),
    ],
    color: '#a6e22e',
  },
  { tag: [tags.self, tags.labelName], color: '#fd971f' },
  { tag: tags.emphasis, fontStyle: 'italic' },
  { tag: tags.strong, color: '#fd971f' },
  { tag: tags.strikethrough, textDecoration: 'line-through' },
  { tag: tags.invalid, color: '#f8f8f0', backgroundColor: '#f92672' },
];

export async function loadCodeMirror() {
  const modules = await Promise.all([
    import('codemirror'),
    import('@codemirror/state'),
    import('@codemirror/view'),
    import('@codemirror/commands'),
    import('@codemirror/language'),
    import('@codemirror/search'),
    import('@lezer/highlight'),
  ]);
  return Object.assign({}, ...modules);
}

export default class CodeMirror {
  states = new Map();
  path = null;

  constructor(library, parent, { wrap, onChange }) {
    this.library = library;
    this.wrapping = new library.Compartment();
    this.wrap = wrap;
    this.theme = [
      library.EditorView.theme(MONOKAI, { dark: true }),
      library.syntaxHighlighting(
        library.HighlightStyle.define(monokaiStyles(library.tags)),
      ),
    ];
    this.onChange = onChange;
    this.view = new library.EditorView({ parent });
  }

  create(content, language) {
    const {
      EditorState,
      EditorView,
      basicSetup,
      indentWithTab,
      keymap,
      search,
    } = this.library;
    return EditorState.create({
      doc: content,
      extensions: [
        basicSetup,
        keymap.of([indentWithTab]),
        search({ top: true }),
        language,
        this.theme,
        this.wrapping.of(this.wrap ? EditorView.lineWrapping : []),
        EditorView.updateListener.of((update) => {
          if (update.docChanged) this.onChange(this.path);
        }),
      ],
    });
  }

  keep() {
    if (this.path !== null) this.states.set(this.path, this.view.state);
  }

  open(path, content, language) {
    this.keep();
    this.path = path;
    const state = this.states.get(path) ?? this.create(content, language);
    this.states.set(path, state);
    this.view.setState(state);
    this.setWrap(this.wrap);
    this.view.focus();
  }

  text(path) {
    this.keep();
    return this.states.get(path).sliceDoc();
  }

  close(path) {
    this.states.delete(path);
    if (this.path === path) {
      this.path = null;
      this.view.setState(this.library.EditorState.create());
    }
  }

  setWrap(wrap) {
    this.wrap = wrap;
    this.view.dispatch({
      effects: this.wrapping.reconfigure(
        wrap ? this.library.EditorView.lineWrapping : [],
      ),
    });
  }

  toggleSearch() {
    const { searchPanelOpen, openSearchPanel, closeSearchPanel } = this.library;
    if (searchPanelOpen(this.view.state)) closeSearchPanel(this.view);
    else openSearchPanel(this.view);
  }

  goTo(number, query) {
    const { doc } = this.view.state;
    const line = doc.line(Math.min(number, doc.lines));
    const index = line.text.toLowerCase().indexOf(query.toLowerCase());
    const anchor = Math.min(line.from + Math.max(index, 0), line.to);
    const head = index < 0 ? anchor : Math.min(anchor + query.length, line.to);
    this.view.dispatch({
      selection: { anchor, head },
      effects: this.library.EditorView.scrollIntoView(anchor, { y: 'center' }),
    });
    this.view.focus();
  }

  destroy() {
    this.view.destroy();
  }
}
