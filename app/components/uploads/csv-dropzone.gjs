import Component from '@glimmer/component';
import { action } from '@ember/object';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import Papa from 'papaparse';

export default class CsvDropzoneComponent extends Component {
  @tracked isDragging = false;
  @tracked isReading = false;

  read(file) {
    if (!file) return;
    this.isReading = true;
    Papa.parse(file, {
      header: true,
      skipEmptyLines: true,
      dynamicTyping: true,
      complete: ({ data, errors, meta }) => {
        this.isReading = false;
        this.args.onRead({ rows: data, headers: meta.fields ?? [], errors });
      },
      error: (error) => {
        this.isReading = false;
        this.args.onRead({ rows: [], headers: [], errors: [error] });
      },
    });
  }

  @action
  pick(event) {
    this.read(event.target.files[0]);
    event.target.value = '';
  }

  @action
  dragOver(event) {
    event.preventDefault();
    this.isDragging = true;
  }

  @action
  dragLeave() {
    this.isDragging = false;
  }

  @action
  drop(event) {
    event.preventDefault();
    this.isDragging = false;
    this.read(event.dataTransfer?.files?.[0]);
  }

  <template>
    <div
      class="dropzone {{if this.isDragging 'dropzone-active'}}"
      {{on "dragover" this.dragOver}}
      {{on "dragleave" this.dragLeave}}
      {{on "drop" this.drop}}
    >
      {{#if this.isReading}}
        Reading the CSV file
      {{else}}
        <div>Drop a CSV file here</div>
        <label class="button button-quiet">
          Select a CSV file
          <input
            type="file"
            class="visually-hidden"
            accept=".csv"
            {{on "change" this.pick}}
          />
        </label>
      {{/if}}
    </div>
  </template>
}
