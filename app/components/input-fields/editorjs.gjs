import Component from '@glimmer/component';
import { service } from '@ember/service';
import { modifier } from 'ember-modifier';
import ENV from 'junction/config/environment';
import EditorJS from '@editorjs/editorjs';
import ImageTool from '@editorjs/image';
import Header from '@editorjs/header';
import RawTool from '@editorjs/raw';
import CodeTool from '@editorjs/code';
import Marker from '@editorjs/marker';
import Quote from '@editorjs/quote';
import Delimiter from '@editorjs/delimiter';
import List from '@editorjs/list';
import AttachesTool from '@editorjs/attaches';
import FootnotesTune from '@editorjs/footnotes';
import Table from '@editorjs/table';
import Hyperlink from 'editorjs-hyperlink';

export default class EditorjsFieldComponent extends Component {
  @service editorjs;

  mount = modifier((element) => {
    const { field, values } = this.args;
    const slug = field.input_slug;
    const value = values[slug];
    const editor = new EditorJS({
      holder: element,
      data: value?.blocks ? value : {},
      placeholder: field.input_placeholder ?? 'Type here...',
      tools: this.tools,
    });
    this.editorjs.instances[slug] = editor;
    return () => {
      if (this.editorjs.instances[slug] === editor) {
        delete this.editorjs.instances[slug];
      }
      editor.isReady.then(() => editor.destroy()).catch(() => {});
    };
  });

  get tools() {
    const options = this.args.field.input_options ?? {};
    const endpoint = ENV.TribeENV.API_URL + '/uploads.php';
    return {
      paragraph: { tunes: ['footnotes'] },
      header: {
        class: Header,
        config: {
          placeholder: options.header_placeholder ?? 'Enter a header',
          defaultLevel: 4,
        },
      },
      image: {
        class: ImageTool,
        config: {
          types: 'image/*, video/*',
          captionPlaceholder: options.image_caption_placeholder ?? 'Caption',
          endpoints: { byFile: endpoint, byUrl: endpoint },
        },
      },
      attaches: { class: AttachesTool, config: { endpoint } },
      quote: {
        class: Quote,
        inlineToolbar: true,
        config: {
          quotePlaceholder: 'Enter a quote',
          captionPlaceholder:
            options.quote_caption_placeholder ?? "Quote's author",
        },
      },
      hyperlink: Hyperlink,
      table: Table,
      delimiter: Delimiter,
      Marker: { class: Marker },
      list: {
        class: List,
        inlineToolbar: true,
        config: { defaultStyle: 'unordered' },
      },
      raw: {
        class: RawTool,
        config: { placeholder: 'Embed code or any HTML code' },
      },
      code: {
        class: CodeTool,
        config: { placeholder: 'Inline code for display within text' },
      },
      footnotes: {
        class: FootnotesTune,
        config: { placeholder: 'Footnotes' },
      },
    };
  }

  <template>
    <div id={{@inputId}} class="rich-text" {{this.mount}}></div>
  </template>
}
