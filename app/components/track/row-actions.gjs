import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { array, fn } from '@ember/helper';
import { on } from '@ember/modifier';
import eq from 'ember-truth-helpers/helpers/eq';
import fileUrl from '../../helpers/file-url.js';
import AsyncButton from '../ui/async-button.gjs';

export default class TrackRowActionsComponent extends Component {
  @service blueprints;
  @service object;
  @service track;

  get canCopy() {
    const { field, track } = this.args;
    return !track.sendable && !field.input_unique && !track.readonly;
  }

  get viewUrl() {
    const { object, track } = this.args;
    if (track.slug === 'file_record') return fileUrl(object.modules.url);
    if (!track.url) return null;
    const separator = /[/=]$/.test(track.url) ? '' : '/';
    return track.url + separator + object.modules.slug;
  }

  @action
  async copy() {
    const { object } = this.args;
    if (!confirm(`Make a copy of ${this.object.titleOf(object)}?`)) return;
    await this.object.copy(object);
    this.track.load();
  }

  @action
  async restore() {
    await this.object.restore(this.args.object);
    this.track.load();
  }

  <template>
    {{#if (eq @track.slug "deleted_record")}}
      <AsyncButton @onClick={{this.restore}}>Restore</AsyncButton>
    {{/if}}
    {{#if (eq @track.slug "blueprint_record")}}
      <button
        type="button"
        {{on "click" (fn this.blueprints.changeBlueprint @object)}}
      >Use</button>
      <button
        type="button"
        {{on "click" (fn this.blueprints.download @object)}}
      >Download</button>
    {{/if}}
    {{#if this.viewUrl}}
      <a
        href={{this.viewUrl}}
        target="_blank"
        rel="noopener noreferrer"
      >View</a>
    {{/if}}
    {{#if this.canCopy}}
      <AsyncButton @onClick={{this.copy}}>Copy</AsyncButton>
    {{/if}}
    <LinkTo
      @route="desk.object-json"
      @models={{array @track.slug @object.id}}
    >JSON</LinkTo>
  </template>
}
