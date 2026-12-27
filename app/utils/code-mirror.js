import createTheme, { detectIndent } from './code-mirror-theme.js';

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
    this.theme = createTheme(library);
    this.onChange = onChange;
    this.view = new library.EditorView({ parent });
  }

  create(content, language) {
    const {
      EditorState,
      EditorView,
      basicSetup,
      indentUnit,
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
        indentUnit.of(detectIndent(content)),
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
