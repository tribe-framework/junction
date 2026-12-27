const WIDTH = 113;
const LINE = 2;
const PADDING = 3;
const MAX_CHARS = 200000;

export default function minimap(library, { rules, eachToken, colors }) {
  const { EditorView, ViewPlugin, highlightTree, syntaxTree, tagHighlighter } =
    library;
  const highlighter = tagHighlighter(
    rules
      .filter((rule) => rule.color)
      .map(({ tag, color }) => ({ tag, class: color })),
  );

  class Minimap {
    constructor(view) {
      this.view = view;
      this.canvas = document.createElement('canvas');
      this.canvas.className = 'code-minimap';
      this.canvas.ariaHidden = 'true';
      this.canvas.addEventListener('pointerdown', this.grab);
      this.canvas.addEventListener('pointermove', this.drag);
      this.canvas.addEventListener('pointerup', this.release);
      this.canvas.addEventListener('pointercancel', this.release);
      this.canvas.addEventListener('wheel', this.wheel, { passive: false });
      view.scrollDOM.addEventListener('scroll', this.schedule);
      view.dom.append(this.canvas);
      this.tree = syntaxTree(view.state);
      this.schedule();
    }

    update({ docChanged, geometryChanged, state }) {
      const tree = syntaxTree(state);
      if (!docChanged && !geometryChanged && tree === this.tree) return;
      this.tree = tree;
      this.schedule();
    }

    destroy() {
      cancelAnimationFrame(this.frame);
      this.view.scrollDOM.removeEventListener('scroll', this.schedule);
      this.canvas.remove();
    }

    schedule = () => {
      cancelAnimationFrame(this.frame);
      this.frame = requestAnimationFrame(() => this.draw());
    };

    measure() {
      const { scrollDOM, state, documentPadding } = this.view;
      const { scrollTop, scrollHeight, clientHeight } = scrollDOM;
      const lineAt = (height) =>
        state.doc.lineAt(
          this.view.lineBlockAtHeight(height - documentPadding.top).from,
        ).number;
      const range = Math.max(scrollHeight - clientHeight, 0);
      const ratio = range ? Math.min(scrollTop / range, 1) : 0;
      const total = state.doc.lines * LINE;
      const extent = Math.min(total, clientHeight);
      const first = lineAt(scrollTop);
      const last = lineAt(scrollTop + clientHeight - 1);
      const size = Math.min(Math.max((last - first + 1) * LINE, 12), extent);
      return {
        range,
        extent,
        size,
        height: clientHeight,
        offset: ratio * (total - extent),
        top: ratio * (extent - size),
      };
    }

    draw() {
      const { canvas, view } = this;
      if (!canvas.offsetParent) return;
      const { height, offset, top, size, range } = this.measure();
      const scale = window.devicePixelRatio;
      canvas.style.top = `${view.scrollDOM.offsetTop}px`;
      canvas.style.width = `${WIDTH}px`;
      canvas.style.height = `${height}px`;
      canvas.width = Math.round(WIDTH * scale);
      canvas.height = Math.round(height * scale);
      const context = canvas.getContext('2d');
      context.scale(scale, scale);
      if (range) {
        context.fillStyle = colors.view;
        context.fillRect(0, top, WIDTH, size);
      }
      this.drawText(context, offset, height);
    }

    drawText(context, offset, height) {
      const { state } = this.view;
      const { doc, tabSize } = state;
      const first = Math.floor(offset / LINE) + 1;
      const last = Math.min(doc.lines, Math.ceil((offset + height) / LINE) + 1);
      const from = doc.line(first).from;
      const to = doc.line(last).to;
      const paint = [];
      if (to - from <= MAX_CHARS) {
        const fill = (color, start, end) => {
          paint.fill(color, Math.max(start, from) - from, end - from);
        };
        paint.length = to - from;
        highlightTree(
          this.tree,
          highlighter,
          (start, end, classes) => fill(classes.split(' ').pop(), start, end),
          from,
          to,
        );
        eachToken(state, from, to, (name, start, end) =>
          fill(colors[name], start, end),
        );
      }
      const columns = WIDTH - PADDING;
      for (let number = first; number <= last; number++) {
        const line = doc.line(number);
        const y = (number - 1) * LINE - offset;
        const { text } = line;
        for (let i = 0, column = 0; i < text.length && column < columns; i++) {
          if (text[i] === '\t') {
            column += tabSize - (column % tabSize);
            continue;
          }
          if (text[i] !== ' ') {
            context.globalAlpha = /[\p{L}\p{N}]/u.test(text[i]) ? 0.62 : 0.4;
            context.fillStyle = paint[line.from + i - from] ?? colors.text;
            context.fillRect(PADDING + column, y, 1, LINE * 0.8);
          }
          column++;
        }
      }
    }

    grab = (event) => {
      if (event.button !== 0) return;
      event.preventDefault();
      const { top, size, offset, height } = this.measure();
      const y = event.offsetY;
      this.held = y - top;
      if (this.held < 0 || this.held > size) {
        const { doc } = this.view.state;
        const number = Math.floor((offset + Math.min(y, height)) / LINE) + 1;
        const { from } = doc.line(Math.min(number, doc.lines));
        this.view.dispatch({
          effects: EditorView.scrollIntoView(from, { y: 'center' }),
        });
        this.held = null;
      }
      this.canvas.setPointerCapture(event.pointerId);
    };

    drag = (event) => {
      if (!this.canvas.hasPointerCapture(event.pointerId)) return;
      const { top, size, extent, range } = this.measure();
      this.held ??= Math.min(Math.max(event.offsetY - top, 0), size);
      if (extent <= size) return;
      const ratio = (event.offsetY - this.held) / (extent - size);
      this.view.scrollDOM.scrollTop = ratio * range;
    };

    release = (event) => {
      this.canvas.releasePointerCapture(event.pointerId);
    };

    wheel = (event) => {
      event.preventDefault();
      const unit = event.deltaMode === 1 ? this.view.defaultLineHeight : 1;
      this.view.scrollDOM.scrollTop += event.deltaY * unit;
    };
  }

  return ViewPlugin.fromClass(Minimap);
}
