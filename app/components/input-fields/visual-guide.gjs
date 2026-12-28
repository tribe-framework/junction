import Component from '@glimmer/component';
import { action } from '@ember/object';
import { concat, fn, get } from '@ember/helper';
import { on } from '@ember/modifier';
import CopyButton from '../ui/copy-button.gjs';
import Toggle from '../ui/toggle.gjs';

const DEFAULTS = {
  colorPrimary: '#000000',
  colorSecondary: '#cccccc',
  colorSuccess: '#00ff00',
  colorInfo: '#0000ff',
  colorWarning: '#ffff00',
  colorDanger: '#ff0000',
  colorDark: '#333333',
  colorLight: '#eeeeee',
  isRounded: false,
  importFontURL1:
    'https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:ital,wght@0,100;0,200;0,300;0,400;0,500;0,600;0,700;1,100;1,200;1,300;1,400;1,500;1,600;1,700&display=swap',
  importFontURL2: '',
  fontFamily1: '"IBM Plex Mono", serif',
  fontFamily2: '"IBM Plex Mono", serif',
};

const INPUTS = [
  { key: 'colorPrimary', label: 'Primary colour', type: 'color' },
  { key: 'colorSecondary', label: 'Secondary colour', type: 'color' },
  { key: 'colorInfo', label: 'Info colour', type: 'color' },
  { key: 'colorSuccess', label: 'Success colour', type: 'color' },
  { key: 'colorWarning', label: 'Warning colour', type: 'color' },
  { key: 'colorDanger', label: 'Danger colour', type: 'color' },
  { key: 'colorDark', label: 'Dark colour', type: 'color' },
  { key: 'colorLight', label: 'Light colour', type: 'color' },
  { key: 'importFontURL1', label: 'Font URL 1', type: 'url' },
  { key: 'fontFamily1', label: 'Font family 1', type: 'text' },
  { key: 'importFontURL2', label: 'Font URL 2', type: 'url' },
  { key: 'fontFamily2', label: 'Font family 2', type: 'text' },
];

export default class VisualGuideFieldComponent extends Component {
  get guide() {
    return this.args.values[this.args.field.input_slug] || DEFAULTS;
  }

  get scss() {
    let font1 = '';
    if (this.guide.importFontURL1) {
      font1 = `@import url('${this.guide.importFontURL1}');`;
    }

    let font2 = '';
    if (this.guide.importFontURL2) {
      font2 = `
@import url('${this.guide.importFontURL2}');`;
    }

    return (
      font1 +
      font2 +
      `

$font-family-sans-serif: ${this.guide.fontFamily1} !default;
$display-font-family: ${this.guide.fontFamily2} !default;

$primary: ${this.guide.colorPrimary} !default;
$secondary: ${this.guide.colorSecondary} !default;
$info: ${this.guide.colorInfo} !default;
$success: ${this.guide.colorSuccess} !default;
$warning: ${this.guide.colorWarning} !default;
$danger: ${this.guide.colorDanger} !default;
$light: ${this.guide.colorDark} !default;
$dark: ${this.guide.colorLight} !default;

$enable-rounded: ${this.guide.isRounded} !default;
$enable-negative-margins: true !default;
$enable-cssgrid: true !default;

$spacer: 1rem !default;
$spacers: (
  0: 0,
  1: $spacer * .25,
  2: $spacer * .5,
  3: $spacer,
  4: $spacer * 1.5,
  5: $spacer * 3,
  6: $spacer * 4.5,
  7: $spacer * 6,
  8: $spacer * 7.5,
  9: $spacer * 9,
  10: $spacer * 12,
) !default;

@import "node_modules/bootstrap/scss/bootstrap";
@import "node_modules/animate.css/animate";
	    `
    );
  }
  @action
  set(key, value) {
    this.args.onChange(this.args.field.input_slug, {
      ...this.guide,
      [key]: value,
    });
  }

  @action
  update(key, event) {
    this.set(key, event.target.value);
  }

  <template>
    <div class="guide">
      {{#each INPUTS as |input|}}
        <label for={{concat @inputId "-" input.key}}>
          <span class="muted">{{input.label}}</span>
          <input
            id={{concat @inputId "-" input.key}}
            type={{input.type}}
            class="field"
            value={{get this.guide input.key}}
            {{on "change" (fn this.update input.key)}}
          />
        </label>
      {{/each}}
      <label class="check"><Toggle
          @value={{this.guide.isRounded}}
          @onToggle={{fn this.set "isRounded"}}
        />
        Rounded corners</label>
    </div>
    <div class="block-head">
      <span class="muted">app.scss</span>
      <CopyButton @text={{this.scss}} @label="Copy" />
    </div>
    <pre class="output">{{this.scss}}</pre>
  </template>
}
