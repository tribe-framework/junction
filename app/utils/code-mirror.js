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
    import('@codemirror/theme-one-dark'),
  ]);
  return Object.assign({}, ...modules);
}

export default class CodeMirror {
  states = new Map();
  path = null;

  constructor(library, parent, { dark, onChange, onSave }) {
    this.library = library;
    this.theme = new library.Compartment();
    this.dark = dark;
    this.onChange = onChange;
    this.onSave = onSave;
    this.view = new library.EditorView({ parent });
  }

  create(content, language) {
    const {
      EditorState,
      EditorView,
      basicSetup,
      indentWithTab,
      keymap,
      oneDark,
    } = this.library;
    return EditorState.create({
      doc: content,
      extensions: [
        basicSetup,
        keymap.of([
          {
            key: 'Mod-s',
            preventDefault: true,
            run: () => {
              this.onSave();
              return true;
            },
          },
          indentWithTab,
        ]),
        language,
        this.theme.of(this.dark ? oneDark : []),
        EditorView.theme({
          '&': { height: '100%', fontSize: '14px' },
          '.cm-scroller': { overflow: 'auto' },
        }),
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
    this.setDark(this.dark);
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

  setDark(dark) {
    this.dark = dark;
    this.view.dispatch({
      effects: this.theme.reconfigure(dark ? this.library.oneDark : []),
    });
  }

  destroy() {
    this.view.destroy();
  }
}
