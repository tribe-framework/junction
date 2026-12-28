import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array } from '@ember/helper';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';
import notEq from 'ember-truth-helpers/helpers/not-eq';
import AsyncButton from '../ui/async-button.gjs';
import UploadDropzone from '../uploads/dropzone.gjs';
import FilterBar from './filter-bar.gjs';
import TrackPage from './page.gjs';
import Pager from './pager.gjs';
import TableHead from './table-head.gjs';
import TableRow from './table-row.gjs';

export default class TrackObjectsComponent extends Component {
  @service object;
  @service track;

  get fields() {
    const { current, showsAllFields } = this.track;
    return current.modules.filter(
      (field) => showsAllFields || field.list_field || field.input_primary,
    );
  }

  get isTrash() {
    return this.track.slug === 'deleted_record';
  }

  get columnCount() {
    return this.fields.length + 1;
  }

  @action
  async removeSelected() {
    const { selection, slug } = this.track;
    const question = this.isTrash
      ? `Permanently delete ${selection.length} selected objects?`
      : `Delete ${selection.length} selected objects?`;
    if (!confirm(question)) return;
    await this.object.remove(slug, selection);
    this.track.selectNone();
    this.track.load();
  }

  <template>
    <TrackPage @isSheet={{true}}>
      <:default>
        {{#if (eq this.track.slug "file_record")}}
          <UploadDropzone @onUpload={{this.track.load}} />
        {{/if}}

        {{#each (array this.track.slug) key="@identity" as |slug|}}
          <FilterBar @slug={{slug}} />
        {{/each}}

        <div
          class="sheet-scroll sheet-fill {{if this.track.isLoading 'is-stale'}}"
        >
          <table class="sheet">
            <TableHead @fields={{this.fields}} />
            <tbody>
              {{#each this.track.objects key="id" as |object|}}
                <TableRow
                  @object={{object}}
                  @track={{this.track.current}}
                  @fields={{this.fields}}
                />
              {{else}}
                <tr><td class="muted" colspan={{this.columnCount}}>{{if
                      this.track.isLoading
                      "Loading"
                      "No objects yet."
                    }}</td></tr>
              {{/each}}
            </tbody>
          </table>
        </div>
      </:default>
      <:foot>
        {{#if this.track.selection.length}}
          {{#if this.isTrash}}
            <AsyncButton class="button" @onClick={{this.removeSelected}}>Delete
              permanently</AsyncButton>
          {{else}}
            {{#if (notEq this.track.current.editable false)}}
              <LinkTo @route="desk.track.selection" class="button">Edit together</LinkTo>
            {{/if}}
            <AsyncButton
              class="text-button danger"
              @onClick={{this.removeSelected}}
            >Delete</AsyncButton>
          {{/if}}
          <span class="muted">{{this.track.selection.length}} selected</span>
          <AsyncButton
            class="text-button"
            @onClick={{this.track.selectAll}}
          >Select all {{this.track.total}}</AsyncButton>
          <button
            type="button"
            class="text-button"
            {{on "click" this.track.selectNone}}
          >Select none</button>
        {{else}}
          {{#unless this.track.current.readonly}}
            <LinkTo
              @route="desk.object"
              @models={{array this.track.slug "new"}}
              class="button"
            >New {{this.track.current.name}}</LinkTo>
          {{/unless}}
          {{#if this.isTrash}}
            <span class="muted">Select objects to delete them permanently.</span>
          {{/if}}
        {{/if}}
        <Pager />
      </:foot>
    </TrackPage>
  </template>
}
