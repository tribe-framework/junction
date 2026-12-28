import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import Papa from 'papaparse';
import AsyncButton from '../ui/async-button.gjs';
import CsvDropzone from '../uploads/csv-dropzone.gjs';
import TrackPage from './page.gjs';

const STAMPS = ['updated_on', 'created_on', 'type'];

const isPlain = (field) => !['json', 'array'].includes(field.var_type);

const toCell = (value) => {
  if (value === undefined) return '';
  if (value === null || typeof value !== 'object') return value;
  if (Array.isArray(value.blocks)) {
    return value.blocks
      .map(({ data }) => String(data.text ?? '').replace(/<\/?[^>]+(>|$)/g, ''))
      .join('\n');
  }
  return JSON.stringify(value);
};

export default class TrackCsvComponent extends Component {
  @service object;
  @service store;
  @service track;

  @tracked file = null;
  @tracked savedCount = 0;
  @tracked isSaving = false;
  @tracked isDone = false;

  get importable() {
    return this.track.current.modules
      .filter(
        (field) =>
          isPlain(field) &&
          field.input_multiple !== true &&
          !['file_uploader', 'editorjs'].includes(field.input_type) &&
          !STAMPS.includes(field.input_slug),
      )
      .map((field) => field.input_slug);
  }

  download(rows, name) {
    const now = new Date();
    const link = document.createElement('a');
    link.href = URL.createObjectURL(
      new Blob([Papa.unparse(rows)], { type: 'text/csv;charset=utf-8;' }),
    );
    link.download = `${name}_${now.toISOString().split('T')[0]}_${Math.floor(now / 1000)}.csv`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 60000);
  }

  @action
  downloadFormat() {
    const { current, slug } = this.track;
    this.download(
      [
        [
          'id',
          ...current.modules.filter(isPlain).map((field) => field.input_slug),
        ],
      ],
      `format_${slug}`,
    );
  }

  @action
  async export() {
    const { current, slug } = this.track;
    const objects = await this.store.query(slug, {
      sort: '-id',
      show_public_objects_only: false,
      page: { limit: -1, offset: 0 },
    });
    const columns = [
      ...new Set([
        'id',
        'type',
        'slug',
        'created_on',
        'updated_on',
        ...current.modules.map((field) => field.input_slug),
      ]),
    ];
    this.download(
      [
        columns,
        ...objects.map((object) =>
          columns.map((column) => toCell(object.modules[column])),
        ),
      ],
      slug,
    );
  }

  @action
  read(file) {
    this.file = file;
    this.savedCount = 0;
    this.isDone = false;
  }

  @action
  clear() {
    this.file = null;
  }

  @action
  async import() {
    const { slug } = this.track;
    const { headers, rows } = this.file;
    const kept = [
      ...(headers.includes('id') ? ['id', 'slug'] : []),
      ...this.importable,
    ];
    this.isSaving = true;
    try {
      await Promise.all(
        rows.map(async (row) => {
          const modules = Object.fromEntries(
            Object.entries(row).filter(([key]) => kept.includes(key)),
          );
          if (modules.id) {
            const record = await this.store.findRecord(
              slug,
              String(modules.id),
            );
            record.modules = modules;
            await record.save();
          } else {
            delete modules.id;
            await this.store.createRecord(slug, { modules }).save();
          }
          this.savedCount += 1;
        }),
      );
      this.isDone = true;
      this.file = null;
    } finally {
      this.isSaving = false;
      await this.object.changed();
      this.track.load();
    }
  }

  <template>
    <TrackPage>
      <:default>
        <section class="block">
          <h2 class="section-title">Import</h2>
          <p>Download the
            <button
              type="button"
              class="text-button link"
              {{on "click" this.downloadFormat}}
            >CSV format</button>, fill it, and upload it here. If you use the id
            column, the record with the same ID is replaced.</p>

          {{#if this.file}}
            <p role="status">{{this.file.rows.length}}
              records with
              {{this.file.headers.length}}
              columns are ready.</p>
            {{#if this.file.errors.length}}
              <div class="notice notice-danger">
                {{#each this.file.errors as |error|}}
                  <div>{{error.message}}</div>
                {{/each}}
              </div>
            {{/if}}
            {{#if this.isSaving}}
              <progress
                max={{this.file.rows.length}}
                value={{this.savedCount}}
              ></progress>
            {{/if}}
            <div class="actions">
              <AsyncButton class="button" @onClick={{this.import}}>Save these
                records</AsyncButton>
              <button
                type="button"
                class="text-button"
                disabled={{this.isSaving}}
                {{on "click" this.clear}}
              >Use a different file</button>
            </div>
          {{else}}
            {{#if this.isDone}}
              <p class="notice" role="status">{{this.savedCount}}
                records are saved.</p>
            {{/if}}
            <CsvDropzone @onRead={{this.read}} />
          {{/if}}
        </section>

        <section class="block">
          <h2 class="section-title">Export</h2>
          <p class="muted">Every record of the track, with every field.</p>
          <AsyncButton
            class="button button-quiet"
            @onClick={{this.export}}
          >Export all {{this.track.total}}</AsyncButton>
        </section>
      </:default>
    </TrackPage>
  </template>
}
